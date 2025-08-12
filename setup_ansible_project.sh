#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="/home/dlee1/repo/ansible/intro"
mkdir -p "$ROOT_DIR"/{playbooks,roles/nginx_demo/{tasks,handlers,templates,defaults,vars},inventories/{uat,prod}/group_vars}
cd "$ROOT_DIR"

########################################
# inventories
########################################
cat > inventories/uat/hosts.ini <<'INI'
[local]
localhost ansible_connection=local
INI

cat > inventories/prod/hosts.ini <<'INI'
[local]
localhost ansible_connection=local
INI

cat > inventories/uat/group_vars/all.yml <<'YAML'
demo_page_title: "Hello from UAT"
wsl_user_nginx_port: 8081
YAML

cat > inventories/prod/group_vars/all.yml <<'YAML'
demo_page_title: "Hello from PROD"
wsl_user_nginx_port: 80
YAML

########################################
# playbooks
########################################
cat > playbooks/site.yml <<'YAML'
---
# Orchestrates the whole run by statically importing other plays
- import_playbook: web.yml
- import_playbook: utils.yml
YAML

cat > playbooks/web.yml <<'YAML'
---
- name: Configure web (nginx demo)
  hosts: local
  gather_facts: yes
  become: yes
  roles:
    - role: nginx_demo
YAML

cat > playbooks/utils.yml <<'YAML'
---
- name: Utilities (example placeholder)
  hosts: local
  gather_facts: no
  tasks:
    - name: Show environment summary
      ansible.builtin.debug:
        msg:
          - "User: {{ ansible_user_id | default('unknown') }}"
          - "Home: {{ ansible_env.HOME | default('~') }}"
YAML

########################################
# role: nginx_demo
########################################
# defaults
cat > roles/nginx_demo/defaults/main.yml <<'YAML'
demo_page_title: "Hello from Ansible on WSL"
wsl_user_nginx_dir: "{{ ansible_env.HOME }}/nginx-wsl"
wsl_user_nginx_port: 8080
YAML

# vars (use sparingly; left empty as placeholder)
cat > roles/nginx_demo/vars/main.yml <<'YAML'
# Keep this empty or for rarely changed, higher-precedence values.
YAML

# handlers
cat > roles/nginx_demo/handlers/main.yml <<'YAML'
---
- name: reload nginx
  ansible.builtin.service:
    name: nginx
    state: reloaded
YAML

# tasks: main orchestrates sub-task files
cat > roles/nginx_demo/tasks/main.yml <<'YAML'
---
- import_tasks: install.yml
  tags: [nginx, install]

# Choose runtime mode at execution time
- name: Use systemd path if available
  include_tasks: systemd.yml
  when: ansible_service_mgr | default('') == 'systemd'
  tags: [nginx, run]

- name: Fallback to userspace mode when systemd unavailable
  include_tasks: userspace.yml
  when: ansible_service_mgr | default('') != 'systemd'
  tags: [nginx, run]
YAML

# tasks: install
cat > roles/nginx_demo/tasks/install.yml <<'YAML'
---
- name: Update apt cache (once/day)
  ansible.builtin.apt:
    update_cache: yes
    cache_valid_time: 86400

- name: Install nginx package
  ansible.builtin.apt:
    name: nginx
    state: present
YAML

# tasks: systemd
cat > roles/nginx_demo/tasks/systemd.yml <<'YAML'
---
- name: Drop demo index (systemd)
  ansible.builtin.copy:
    dest: /var/www/html/index.html
    content: |
      <html>
        <head><title>{{ demo_page_title }}</title></head>
        <body style="font-family: sans-serif">
          <h1>{{ demo_page_title }}</h1>
          <p>Managed by Ansible at {{ ansible_date_time.iso8601 }}.</p>
          <p>Service manager: {{ ansible_service_mgr }}</p>
        </body>
      </html>
    mode: "0644"
  notify: reload nginx

- name: Ensure nginx running and enabled (systemd)
  ansible.builtin.service:
    name: nginx
    state: started
    enabled: true
YAML

# tasks: userspace (no systemd)
cat > roles/nginx_demo/tasks/userspace.yml <<'YAML'
---
- name: Create user-space dirs
  ansible.builtin.file:
    path: "{{ item }}"
    state: directory
    mode: "0755"
    owner: "{{ ansible_user_id }}"
  loop:
    - "{{ wsl_user_nginx_dir }}"
    - "{{ wsl_user_nginx_dir }}/logs"
    - "{{ wsl_user_nginx_dir }}/html"
  become: false

- name: Write demo page (userspace)
  ansible.builtin.copy:
    dest: "{{ wsl_user_nginx_dir }}/html/index.html"
    content: |
      <html>
        <head><title>{{ demo_page_title }} (User-space)</title></head>
        <body style="font-family: sans-serif">
          <h1>{{ demo_page_title }} (User-space)</h1>
          <p>Managed by Ansible at {{ ansible_date_time.iso8601 }}.</p>
          <p>No systemd detected. Serving on port {{ wsl_user_nginx_port }}.</p>
        </body>
      </html>
    mode: "0644"
  become: false

- name: Render nginx.conf for userspace
  ansible.builtin.template:
    src: nginx-user.conf.j2
    dest: "{{ wsl_user_nginx_dir }}/nginx.conf"
    mode: "0644"
  become: false

- name: Stop any existing userspace nginx
  ansible.builtin.shell: |
    pgrep -f "{{ wsl_user_nginx_dir }}/nginx.conf" | xargs -r kill -TERM
  changed_when: false
  become: false

- name: Start userspace nginx (foreground detached by WSL shell)
  ansible.builtin.shell: |
    nginx -c "{{ wsl_user_nginx_dir }}/nginx.conf"
  args:
    chdir: "{{ wsl_user_nginx_dir }}"
  become: false
YAML

# templates
cat > roles/nginx_demo/templates/nginx-user.conf.j2 <<'CONF'
# Minimal user-space Nginx config for WSL (no systemd required)
worker_processes  1;

events { worker_connections  1024; }

http {
  include       mime.types;
  default_type  application/octet-stream;
  sendfile      on;

  access_log {{ wsl_user_nginx_dir }}/logs/access.log;
  error_log  {{ wsl_user_nginx_dir }}/logs/error.log;

  server {
    listen {{ wsl_user_nginx_port }};
    server_name localhost;

    root {{ wsl_user_nginx_dir }}/html;
    index index.html;

    location / {
      try_files $uri $uri/ =404;
    }
  }
}

pid {{ wsl_user_nginx_dir }}/nginx.pid;
CONF

echo "✅ Ansible project scaffolded at: $(pwd)"
echo
echo "Next steps:"
echo "  1) Dry run: ansible-playbook -i inventories/uat/hosts.ini playbooks/site.yml --check"
echo "  2) Real run: ansible-playbook -i inventories/uat/hosts.ini playbooks/site.yml -K"
echo "  3) Try PROD vars: ansible-playbook -i inventories/prod/hosts.ini playbooks/site.yml -K"

# 📝 Ansible Cheatsheet

## 1. Basics

**Install Ansible:**
```bash
# macOS
brew install ansible

# Linux
python3 -m pip install --user ansible
```

**Check version:**
```bash
ansible --version
```

---

## 2. Inventory

**INI format:**
```ini
[web]
web1 ansible_host=10.0.0.11 ansible_user=ubuntu ansible_ssh_private_key_file=~/.ssh/id_ed25519

[db]
db1 ansible_host=10.0.0.21 ansible_user=ubuntu
```

**YAML format:**
```yaml
all:
  children:
    web:
      hosts:
        web1:
          ansible_host: 10.0.0.11
```

---

## 3. Ansible Config (`ansible.cfg`)
```ini
[defaults]
inventory = ./inventory.ini
host_key_checking = False
retry_files_enabled = False
stdout_callback = yaml
```

---

## 4. Ad-Hoc Commands

**Ping all hosts:**
```bash
ansible all -m ping
```

**Run a shell command:**
```bash
ansible all -a "uptime"
```

**Become root:**
```bash
ansible all -b -a "whoami"
```

---

## 5. Playbook Structure

**Minimal example (`site.yml`):**
```yaml
- name: Install and configure nginx
  hosts: web
  become: true
  tasks:
    - name: Install nginx
      package:
        name: nginx
        state: present

    - name: Start nginx
      service:
        name: nginx
        state: started
        enabled: true
```

**Run it:**
```bash
ansible-playbook site.yml
```

---

## 6. Variables

**Inline:**
```yaml
vars:
  app_port: 8080
```

**From `group_vars/` or `host_vars/`:**
```
group_vars/web.yml
host_vars/web1.yml
```

---

## 7. Templates (Jinja2)

**`index.html.j2`:**
```html
<h1>{{ site_title }}</h1>
<p>Server: {{ inventory_hostname }}</p>
```

**Task:**
```yaml
- template:
    src: templates/index.html.j2
    dest: /var/www/html/index.html
```

---

## 8. Conditionals

```yaml
- name: Install only on Debian
  apt:
    name: nginx
    state: present
  when: ansible_os_family == "Debian"
```

---

## 9. Handlers

```yaml
tasks:
  - template:
      src: nginx.conf.j2
      dest: /etc/nginx/nginx.conf
    notify: Restart nginx

handlers:
  - name: Restart nginx
    service:
      name: nginx
      state: restarted
```

---

## 10. Environment Switching

**Inventory groups:**
```ini
[uat]
uat-web1

[prod]
prod-web1
```

**Vars:**
```
group_vars/uat.yml
group_vars/prod.yml
```

**Run:**
```bash
ansible-playbook site.yml --limit uat
ansible-playbook site.yml --limit prod
```

---

## 11. Ansible Vault

**Create encrypted vars:**
```bash
ansible-vault create group_vars/prod/vault.yml
```

**Run with vault:**
```bash
ansible-playbook site.yml --ask-vault-pass
```

---

## 12. Useful Flags

- `-i INVENTORY` → specify inventory
- `--limit GROUP` → run only on group/host
- `--check` → dry run
- `-b` → become (sudo)
- `-e VAR=value` → extra vars

---

## 13. Debugging

**Print all facts:**
```bash
ansible all -m setup
```

**Debug a variable:**
```yaml
- debug:
    var: my_variable
```

---

## 14. Best Practices

- Use `package` module for portability
- Keep env-specific vars in `group_vars/`
- Encrypt secrets with Vault
- Use roles for reusable components
- Always test with `--check` first

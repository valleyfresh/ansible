# 📝 Ansible Intro Command

## 1. Base setup
- Create the Conda Environment
```bash
conda create -n ansible-intro python=3.11 -y
conda activate ansible-intro
```

- Install Ansible + Opt extras
```bash
pip install ansible
ansible --version
pip install ansible-lint molecule
```

- Shortcut with environment.yaml
```bash
conda env create -f environment.yml
conda activate ansible-intro
```

## 2. Workspace setup
```bash
mkdir intro && cd intro
touch hosts.ini site.yml
```

```python
ansible/
├── inventories/
│   ├── uat/
│   │   ├── hosts.ini
│   │   └── group_vars/
│   │       └── all.yml            # env-specific vars (e.g., ports, flags)
│   └── prod/
│       ├── hosts.ini
│       └── group_vars/
│           └── all.yml
├── playbooks/
│   ├── site.yml                    # entrypoint that orchestrates everything
│   ├── web.yml                     # a single “web” play (imported by site.yml)
│   └── utils.yml                   # another play (utilities/common)
└── roles/
    └── nginx_demo/
        ├── tasks/
        │   ├── main.yml            # includes sub-task files
        │   ├── install.yml
        │   ├── systemd.yml
        │   └── userspace.yml
        ├── templates/
        │   └── nginx-user.conf.j2
        ├── handlers/
        │   └── main.yml
        ├── defaults/
        │   └── main.yml            # safe, overridable vars
        └── vars/
            └── main.yml            # rarely change; higher precedence

```
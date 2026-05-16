# AGENTS.md — Developer Environment Automation System

This repository defines a reproducible developer environment using:
- Ansible for system provisioning
- Dotfiles for user configuration
- WSL (Ubuntu + Arch) for Linux environments
- Local overrides for machine-specific state
- Optional MCP/AI agent integration for automation

---

# 🧠 System Architecture

The system is layered:

## 1. Personal Dev Layer (portable, push/pull)
- Dotfiles
- Shell configuration (zsh/bash)
- Editor configs (neovim / VSCode)
- Cross-machine CLI tooling
- Bootstrap scripts

Path:
~/dev/personal-dev-env

---

## 2. Work Dev Layer (pull-only on corporate machines)
- Work-specific Ansible roles
- Proxy/certificate configuration
- Internal tooling setup
- WSL work environment configuration

Path:
~/dev/work-dev-env (read-only on work machine)

---

## 3. Local Override Layer (NOT version controlled)
- Secrets (Ansible Vault or local files)
- Machine-specific configuration
- Temporary debugging changes
- Corporate proxy overrides

Path:
~/.local-dev/

---

## 4. Knowledge / AI Brain Layer (local-first)
- Obsidian vault
- MCP tool configurations
- Dev notes and workflows
- System design documentation

Path:
~/vault/

---

# ⚙️ Execution Model

All setup is driven by Ansible:

```text
bootstrap.sh → installs dependencies → runs Ansible playbooks → applies dotfiles → configures system
```


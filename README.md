# Developer Environment Automation

This repository bootstraps a fully reproducible developer environment using Ansible, dotfiles, and WSL-based Linux environments.

It is designed for:
- personal machines (Arch Linux)
- corporate work machines (WSL Ubuntu, pull-only Git access)
- future AI/agent-driven automation workflows

---

# 🧠 Overview

This project provides:

- Automated system provisioning (Ansible)
- Cross-platform dotfile management
- WSL development environment setup
- Work/personal environment separation
- Local override system for machine-specific configuration
- Optional AI agent / MCP integration layer

---

# 🏗️ Architecture

There are three layers:

## 1. Personal Environment (Git-controlled)
- Dotfiles
- Shell configuration
- Editor setup
- General CLI tooling

## 2. Work Environment (pull-only)
- Corporate tooling setup
- Proxy and certificate configuration
- Internal SDKs and CLIs

## 3. Local Environment (not version controlled)
- Secrets
- Machine-specific overrides
- Temporary configuration changes

---

# ⚙️ Quick Start

## 1. Clone repository

```bash
git clone https://github.com/YOU/personal-dev-env
cd personal-dev-env
```

## 2. Run bootstrap

```bash
./bootstrap.sh
```

This will:

- install dependencies
- install Ansible (if needed)
- configure system
- apply dotfiles
- run Ansible playbooks

### Bootstrap Options

```bash
./bootstrap.sh --dry-run    # Preview what would be done (safe)
./bootstrap.sh --help       # Show usage information
```

**Dry-run mode** shows exactly what commands would be executed without making any changes:
- Lists packages that would be installed
- Shows git operations (clone/pull)
- Displays sudo commands that would run
- Runs Ansible playbooks with `--check --diff`

### Environment Variables

```bash
# Override dotfiles repository
DOTFILES_REPO=https://github.com/yourusername/dotfiles.git ./bootstrap.sh

# Use different dotfiles for testing
DOTFILES_REPO=https://github.com/griffdawg123/dotfiles-better.git ./bootstrap.sh

# Override dotfiles directory location (default: ~/.dotfiles)
DOTFILES_DIR=~/my-configs ./bootstrap.sh

# Combine both variables
DOTFILES_REPO=user/repo.git DOTFILES_DIR=~/custom ./bootstrap.sh
```

## 🧩 Ansible Setup

Run manually:

```bash
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml -K
```

Dry run:

```bash
ansible-playbook -i ansible/inventory.ini ansible/playbook.yml --check --diff
```

### Makefile Shortcuts

```bash
make bootstrap           # Run bootstrap script
make bootstrap-dry-run   # Preview bootstrap changes
make test               # Run Docker tests
make help               # Show all available commands
```

## **Personal**
- Arch Linux

**Work**
- Windows + WSL Ubuntu
- Pull-only Git access

**Optional Testing**
- WSL Arch
- Docker (for fast validation)

## 🔐 Secrets

Secrets must NOT be committed.

Use one of:

- Ansible Vault (recommended)
- `~/.local-dev/secrets.yml` (gitignored)

## 🧪 Testing Strategy

This project is tested in layers:

1. Docker (fast validation)

Used for quick Ansible logic testing.

2. WSL Ubuntu (work simulation)

Used to simulate corporate environment constraints.

3. WSL Arch (personal parity)

Used to validate Arch-specific behaviour.

4. Local machine (final validation)

Real execution environment.

## 🤖 AI / Agent Support

This system is designed to work with AI agents capable of:

- executing shell commands
- running Ansible playbooks
- modifying dotfiles locally
- interacting with MCP servers
- reading local Obsidian knowledge base

Agents MUST:

- operate only on local state
- respect Ansible-managed configuration
- never attempt to push to corporate repositories

## A local Obsidian vault can be used for:

- development notes
- system design docs
- automation ideas
- MCP tool documentation
- personal workflows

Location:

```
~/vault/
```

## - Reproducible systems over manual setup
- Declarative configuration over ad-hoc scripts
- Local-first state over remote dependency
- Pull-only compatibility for corporate environments
- AI-assisted automation as a first-class layer

## Planned or supported enhancements:

- MCP tool integration
- AI agent-driven environment setup
- Devcontainer support
- CI validation for Ansible roles
- Multi-machine configuration sync
- Enhanced WSL automation tooling

## A fully reproducible developer environment that can be:

- bootstrapped from scratch
- run across multiple OS environments
- safely adapted to corporate restrictions
- extended with AI automation tooling

#!/bin/bash
set -euo pipefail

# Developer Environment Bootstrap Script
# Idempotent setup for personal/work development environments

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
DOTFILES_REPO="${DOTFILES_REPO:-https://github.com/griffdawg123/dotfiles.git}"
DOTFILES_DIR="${DOTFILES_DIR:-$HOME/.dotfiles}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SUDO_PASSWORD=""
DRY_RUN=false

# Logging functions
log_info() { echo -e "${BLUE}[INFO]${NC} $1"; }
log_success() { echo -e "${GREEN}[SUCCESS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARNING]${NC} $1"; }
log_error() { echo -e "${RED}[ERROR]${NC} $1"; }
log_dry_run() { echo -e "${YELLOW}[DRY-RUN]${NC} Would run: $1"; }

# Show usage information
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --dry-run       Show what would be done without making changes"
    echo "  -h, --help      Show this help message"
    echo ""
    echo "Environment Variables:"
    echo "  DOTFILES_REPO   Override dotfiles repository URL"
    echo "                  (default: https://github.com/griffdawg123/dotfiles.git)"
    echo "  DOTFILES_DIR    Override dotfiles directory location"
    echo "                  (default: ~/.dotfiles)"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Run bootstrap"
    echo "  $0 --dry-run                         # Show what would be done"
    echo "  DOTFILES_REPO=user/repo.git $0       # Use custom dotfiles repo"
    echo "  DOTFILES_DIR=~/my-configs $0         # Use custom directory location"
}

# Detect environment
detect_environment() {
    if [[ -f /etc/arch-release ]]; then
        echo "arch"
    elif [[ -f /etc/debian_version ]]; then
        if grep -q Microsoft /proc/version 2>/dev/null; then
            echo "wsl-ubuntu"
        else
            echo "ubuntu"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "macos"
    else
        echo "unknown"
    fi
}

# Check if command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Check if sudo is needed and prompt for password
setup_sudo() {
    # Check if we need sudo privileges
    if [[ $EUID -eq 0 ]]; then
        log_info "Running as root, no sudo needed"
        return 0
    fi

    # Check if we already have sudo access without password
    if sudo -n true 2>/dev/null; then
        log_info "Sudo access available without password"
        return 0
    fi

    # Prompt for sudo password once
    log_info "This script requires sudo privileges for package installation"
    read -s -p "Please enter your sudo password: " SUDO_PASSWORD
    echo

    # Validate the password
    if ! echo "$SUDO_PASSWORD" | sudo -S true 2>/dev/null; then
        log_error "Invalid sudo password"
        exit 1
    fi

    log_success "Sudo access verified"
}

# Run sudo command with stored password
sudo_run() {
    if [[ "$DRY_RUN" == "true" ]]; then
        log_dry_run "sudo $*"
        return 0
    fi

    if [[ $EUID -eq 0 ]]; then
        # Running as root, no sudo needed
        "$@"
    elif [[ -n "$SUDO_PASSWORD" ]]; then
        # Use stored password
        echo "$SUDO_PASSWORD" | sudo -S "$@"
    else
        # Fall back to regular sudo (shouldn't happen if setup_sudo was called)
        sudo "$@"
    fi
}

# Install system packages based on environment
install_system_packages() {
    local env="$1"
    log_info "Installing system packages for $env environment"

    case "$env" in
        "arch")
            if ! command_exists "pacman"; then
                log_error "Pacman not found on Arch system"
                exit 1
            fi

            # Update package database if it's old
            if [[ ! -f /var/lib/pacman/sync/core.db ]] || [[ $(find /var/lib/pacman/sync/core.db -mtime +1 2>/dev/null) ]]; then
                log_info "Updating package database"
                sudo_run pacman -Sy
            fi

            # Install base packages (including ansible and pipx for Python package management)
            local packages=(git python python-pip python-pipx ansible curl wget base-devel)
            for package in "${packages[@]}"; do
                if ! pacman -Qi "$package" >/dev/null 2>&1; then
                    if [[ "$DRY_RUN" == "true" ]]; then
                        log_dry_run "Install package: $package"
                    else
                        log_info "Installing $package"
                        sudo_run pacman -S --noconfirm "$package"
                    fi
                else
                    log_info "Package $package already installed"
                fi
            done
            ;;

        "ubuntu"|"wsl-ubuntu")
            # Update package list if it's old
            if [[ ! -f /var/lib/apt/lists/lock ]] || [[ $(find /var/lib/apt/lists -name "*Packages" -mtime +1 2>/dev/null | wc -l) -gt 0 ]]; then
                log_info "Updating package list"
                sudo_run apt update
            fi

            # Install base packages
            local packages=(git python3 python3-pip curl wget build-essential)
            for package in "${packages[@]}"; do
                if ! dpkg -l "$package" >/dev/null 2>&1; then
                    if [[ "$DRY_RUN" == "true" ]]; then
                        log_dry_run "Install package: $package"
                    else
                        log_info "Installing $package"
                        sudo_run apt install -y "$package"
                    fi
                else
                    log_info "Package $package already installed"
                fi
            done
            ;;

        "macos")
            if ! command_exists "brew"; then
                log_info "Installing Homebrew"
                /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
            fi

            local packages=(git python3)
            for package in "${packages[@]}"; do
                if ! brew list "$package" >/dev/null 2>&1; then
                    log_info "Installing $package"
                    brew install "$package"
                fi
            done
            ;;

        *)
            log_warning "Unknown environment: $env. Skipping system package installation"
            ;;
    esac
}

# Install Ansible
install_ansible() {
    if command_exists "ansible-playbook"; then
        local version=$(ansible --version | head -n1 | awk '{print $3}')
        log_success "Ansible already installed (version $version)"
        return 0
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
        log_dry_run "Install Ansible via system package manager or pipx"
        return 0
    fi

    local env=$(detect_environment)

    case "$env" in
        "arch")
            # On Arch, Ansible should already be installed via pacman in install_system_packages
            if ! command_exists "ansible-playbook"; then
                log_info "Installing Ansible via pacman"
                sudo_run pacman -S --noconfirm ansible
            fi
            ;;
        "ubuntu"|"wsl-ubuntu")
            log_info "Installing Ansible via pip3 --user"
            # Ubuntu doesn't have the externally-managed-environment restriction
            if command_exists "pip3"; then
                pip3 install --user ansible
            else
                log_error "pip3 not found. Cannot install Ansible"
                exit 1
            fi

            # Add user bin to PATH if not already there
            local user_bin="$HOME/.local/bin"
            if [[ ":$PATH:" != *":$user_bin:"* ]] && [[ -d "$user_bin" ]]; then
                export PATH="$user_bin:$PATH"
                log_info "Added $user_bin to PATH for this session"
            fi
            ;;
        "macos")
            log_info "Installing Ansible via pip3 --user"
            if command_exists "pip3"; then
                pip3 install --user ansible
            else
                log_error "pip3 not found. Cannot install Ansible"
                exit 1
            fi

            # Add user bin to PATH if not already there
            local user_bin="$HOME/.local/bin"
            if [[ ":$PATH:" != *":$user_bin:"* ]] && [[ -d "$user_bin" ]]; then
                export PATH="$user_bin:$PATH"
                log_info "Added $user_bin to PATH for this session"
            fi
            ;;
        *)
            log_warning "Unknown environment: $env. Trying pipx fallback"
            if command_exists "pipx"; then
                log_info "Installing Ansible via pipx"
                pipx install ansible-core
            else
                log_error "Cannot install Ansible - no suitable method found"
                exit 1
            fi
            ;;
    esac

    # Verify installation
    if command_exists "ansible-playbook"; then
        local version=$(ansible --version | head -n1 | awk '{print $3}')
        log_success "Ansible installed successfully (version $version)"
    else
        log_error "Ansible installation failed"
        exit 1
    fi
}

# Clone or update dotfiles
setup_dotfiles() {
    log_info "Setting up dotfiles from $DOTFILES_REPO"

    if [[ -d "$DOTFILES_DIR" ]]; then
        if [[ -d "$DOTFILES_DIR/.git" ]]; then
            log_info "Updating existing dotfiles repository"
            if [[ "$DRY_RUN" == "true" ]]; then
                log_dry_run "cd $DOTFILES_DIR && git fetch origin && git pull"
                return 0
            fi

            cd "$DOTFILES_DIR"
            git fetch origin

            # Only pull if we're on main/master and it's clean
            local current_branch=$(git rev-parse --abbrev-ref HEAD)
            if [[ "$current_branch" == "main" || "$current_branch" == "master" ]]; then
                if git diff-index --quiet HEAD --; then
                    git pull origin "$current_branch"
                    log_success "Dotfiles updated"
                else
                    log_warning "Dotfiles repository has local changes. Skipping pull"
                fi
            else
                log_warning "Not on main/master branch. Skipping pull"
            fi
        else
            log_warning "Dotfiles directory exists but is not a git repository"
        fi
    else
        if [[ "$DRY_RUN" == "true" ]]; then
            log_dry_run "git clone $DOTFILES_REPO $DOTFILES_DIR"
            return 0
        fi

        log_info "Cloning dotfiles repository"
        if git clone "$DOTFILES_REPO" "$DOTFILES_DIR"; then
            log_success "Dotfiles cloned successfully"
        else
            log_error "Failed to clone dotfiles repository"
            log_info "You can set DOTFILES_REPO environment variable to specify your dotfiles repo"
            return 1
        fi
    fi
}

# Run Ansible playbook if it exists
run_ansible() {
    local playbook="$SCRIPT_DIR/ansible/playbook.yml"

    if [[ -f "$playbook" ]]; then
        local inventory="$SCRIPT_DIR/ansible/inventory.ini"

        if [[ "$DRY_RUN" == "true" ]]; then
            log_info "Running Ansible playbook in check mode: $playbook"
            # Run ansible in check mode to show what would be changed
            if command_exists "ansible-playbook"; then
                ansible-playbook -i "$inventory" "$playbook" --check --diff --ask-become-pass
            else
                log_dry_run "ansible-playbook -i $inventory $playbook --check --diff --ask-become-pass"
                log_warning "Ansible not yet installed - install it first to see detailed check mode output"
            fi
            return 0
        fi

        log_info "Running Ansible playbook: $playbook"
        if [[ -n "$SUDO_PASSWORD" ]]; then
            # Pass sudo password to ansible-playbook via --extra-vars
            echo "$SUDO_PASSWORD" | ansible-playbook -i "$inventory" "$playbook" --ask-become-pass
        else
            # No stored password, let ansible prompt
            ansible-playbook -i "$inventory" "$playbook" -K
        fi
    else
        log_warning "Ansible playbook not found at $playbook"
        log_info "Create ansible/playbook.yml to enable automated configuration"
    fi
}

# Main execution
main() {
    if [[ "$DRY_RUN" == "true" ]]; then
        log_info "Starting developer environment bootstrap (DRY RUN)"
        log_warning "This is a dry run - no changes will be made"
    else
        log_info "Starting developer environment bootstrap"
    fi

    # Detect environment
    local env=$(detect_environment)
    log_info "Detected environment: $env"

    # Setup sudo access if needed (skip in dry run)
    if [[ "$DRY_RUN" != "true" ]]; then
        setup_sudo
    else
        log_dry_run "Setup sudo access"
    fi

    # Install system packages
    install_system_packages "$env"

    # Install Ansible
    install_ansible

    # Setup dotfiles (optional - continues even if it fails)
    if ! setup_dotfiles; then
        log_warning "Dotfiles setup failed, but continuing with bootstrap"
    fi

    # Run Ansible if available
    run_ansible

    log_success "Bootstrap completed successfully!"
    log_info "Next steps:"
    echo "  - Review and customize ansible/playbook.yml"
    echo "  - Set DOTFILES_REPO environment variable if needed"
    echo "  - Run './bootstrap.sh' again to apply changes"

    # Clear sensitive data
    SUDO_PASSWORD=""
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        --dry-run)
            DRY_RUN=true
            shift
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            log_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Check if running as root (not recommended)
if [[ $EUID -eq 0 && "$DRY_RUN" != "true" ]]; then
    log_warning "Running as root is not recommended"
    read -p "Continue anyway? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
fi

# Run main function
main
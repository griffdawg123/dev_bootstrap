#!/bin/bash
set -euo pipefail

# Docker Testing Framework for Bootstrap Script

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() { echo -e "${BLUE}[TEST]${NC} $1"; }
log_success() { echo -e "${GREEN}[PASS]${NC} $1"; }
log_warning() { echo -e "${YELLOW}[WARN]${NC} $1"; }
log_error() { echo -e "${RED}[FAIL]${NC} $1"; }

# Test functions
test_container() {
    local service="$1"
    local os_name="$2"

    # Map service names to container names
    local container
    case "$service" in
        "ubuntu-test")
            container="workplace-bootstrap-ubuntu"
            ;;
        "arch-test")
            container="workplace-bootstrap-arch"
            ;;
        *)
            log_error "Unknown service: $service"
            return 1
            ;;
    esac

    log_info "Testing bootstrap script in $os_name container"

    # Start container
    docker-compose -f docker/docker-compose.yml up -d "$service"

    # Wait for container to be ready
    sleep 3

    # Run bootstrap script
    log_info "Running bootstrap script in $container"
    if docker exec "$container" bash -c "cd /workspace && ./bootstrap.sh"; then
        log_success "Bootstrap completed successfully in $os_name"
    else
        log_error "Bootstrap failed in $os_name"
        log_info "Showing last 50 lines of output for debugging:"
        docker exec "$container" bash -c "journalctl --no-pager -n 50" 2>/dev/null || true
        log_info "Container is still running for debugging. Connect with:"
        log_info "  docker exec -it $container bash"
        return 1
    fi

    # Test Ansible installation
    log_info "Verifying Ansible installation in $container"
    if docker exec "$container" bash -c "export PATH=\$HOME/.local/bin:\$PATH && ansible --version"; then
        log_success "Ansible verified in $os_name"
    else
        log_error "Ansible not found in $os_name"
        log_info "Checking if Ansible is installed in ~/.local/bin:"
        docker exec "$container" bash -c "ls -la \$HOME/.local/bin/ | grep ansible || echo 'No ansible found in ~/.local/bin'"
        return 1
    fi

    # Test idempotency - run bootstrap again
    log_info "Testing idempotency in $container"
    if docker exec "$container" bash -c "export PATH=\$HOME/.local/bin:\$PATH && cd /workspace && ./bootstrap.sh"; then
        log_success "Idempotency test passed in $os_name"
    else
        log_error "Idempotency test failed in $os_name"
        return 1
    fi

    return 0
}

cleanup() {
    log_info "Cleaning up containers"
    docker-compose -f docker/docker-compose.yml down -v
}

main() {
    local test_ubuntu=false
    local test_arch=false
    local cleanup_after=true

    # Parse arguments
    while [[ $# -gt 0 ]]; do
        case $1 in
            --ubuntu)
                test_ubuntu=true
                shift
                ;;
            --arch)
                test_arch=true
                shift
                ;;
            --all)
                test_ubuntu=true
                test_arch=true
                shift
                ;;
            --no-cleanup)
                cleanup_after=false
                shift
                ;;
            -h|--help)
                echo "Usage: $0 [--ubuntu] [--arch] [--all] [--no-cleanup]"
                echo "  --ubuntu      Test Ubuntu container only"
                echo "  --arch        Test Arch container only"
                echo "  --all         Test both containers (default)"
                echo "  --no-cleanup  Don't clean up containers after testing"
                exit 0
                ;;
            *)
                log_error "Unknown option: $1"
                exit 1
                ;;
        esac
    done

    # Default to testing all if no specific tests requested
    if [[ "$test_ubuntu" == false && "$test_arch" == false ]]; then
        test_ubuntu=true
        test_arch=true
    fi

    # Build containers
    log_info "Building test containers"
    docker-compose -f docker/docker-compose.yml build

    local all_passed=true

    # Test Ubuntu
    if [[ "$test_ubuntu" == true ]]; then
        if ! test_container "ubuntu-test" "Ubuntu"; then
            all_passed=false
        fi
    fi

    # Test Arch
    if [[ "$test_arch" == true ]]; then
        if ! test_container "arch-test" "Arch Linux"; then
            all_passed=false
        fi
    fi

    # Cleanup
    if [[ "$cleanup_after" == true ]]; then
        cleanup
    else
        log_info "Containers left running (use --no-cleanup was specified)"
        log_info "To connect: docker exec -it workplace-bootstrap-ubuntu bash"
        log_info "To cleanup: docker-compose -f docker/docker-compose.yml down -v"
    fi

    # Final result
    if [[ "$all_passed" == true ]]; then
        log_success "All tests passed!"
        exit 0
    else
        log_error "Some tests failed!"
        exit 1
    fi
}

# Check dependencies
if ! command -v docker >/dev/null; then
    log_error "Docker is required but not installed"
    exit 1
fi

if ! command -v docker-compose >/dev/null; then
    log_error "Docker Compose is required but not installed"
    exit 1
fi

main "$@"
.PHONY: help test test-ubuntu test-arch clean bootstrap

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

bootstrap: ## Run the bootstrap script locally
	./bootstrap.sh

bootstrap-dry-run: ## Run bootstrap in dry-run mode
	./bootstrap.sh --dry-run

test: ## Run all Docker tests
	./test-docker.sh --all

test-ubuntu: ## Run Ubuntu Docker test only
	./test-docker.sh --ubuntu

test-arch: ## Run Arch Linux Docker test only
	./test-docker.sh --arch

test-dev: ## Run tests without cleanup (for development)
	./test-docker.sh --all --no-cleanup

clean: ## Clean up Docker containers and images
	docker-compose -f docker/docker-compose.yml down -v --remove-orphans
	docker system prune -f

build: ## Build Docker test containers
	docker-compose -f docker/docker-compose.yml build

shell-ubuntu: ## Get a shell in Ubuntu test container
	docker-compose -f docker/docker-compose.yml up -d ubuntu-test
	docker exec -it workplace-bootstrap-ubuntu bash

shell-arch: ## Get a shell in Arch test container
	docker-compose -f docker/docker-compose.yml up -d arch-test
	docker exec -it workplace-bootstrap-arch bash
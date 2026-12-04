MAKEFLAGS += --no-builtin-rules
MAKEFLAGS += --warn-undefined-variables
SHELL := /bin/bash
.SHELLFLAGS := -eu -o pipefail -c
ALL_TARGETS := $(shell grep -E -o ^[0-9A-Za-z_-]+: $(MAKEFILE_LIST) | sed 's/://')
.PHONY: $(ALL_TARGETS)
.DEFAULT_GOAL := help

all: check_for_updates format lint build dive trivy test ## Check for updates, format, lint, build, scan image, and test

actionlint: ## Lint GitHub Actions workflow files
	@echo -e "\033[36m$@\033[0m"
	@./tools/actionlint.sh

build: ## Build Docker image
	@echo -e "\033[36m$@\033[0m"
	@./tools/build.sh ghcr.io/shakiyam/license_finder

check_for_action_updates: ## Check for GitHub Actions updates
	@echo -e "\033[36m$@\033[0m"
	@./tools/check_for_action_updates.sh actions/checkout
	@./tools/check_for_action_updates.sh docker/build-push-action
	@./tools/check_for_action_updates.sh docker/login-action
	@./tools/check_for_action_updates.sh docker/setup-buildx-action
	@./tools/check_for_action_updates.sh docker/setup-qemu-action

check_for_image_updates: ## Check for image updates
	@echo -e "\033[36m$@\033[0m"
	@./tools/check_for_image_updates.sh "$$(awk '/^FROM /{print $$2; exit}' Dockerfile)" docker.io/library/ruby:slim

check_for_library_updates: ## Check for library updates
	@echo -e "\033[36m$@\033[0m"
	@./tools/update_gemfile_lock.sh

check_for_updates: check_for_action_updates check_for_image_updates check_for_library_updates ## Check for updates to all dependencies

check_local_image:
	@./tools/check_local_image.sh ghcr.io/shakiyam/license_finder

dive: build ## Analyze Docker image layers
	@echo -e "\033[36m$@\033[0m"
	@./tools/dive.sh --ci ghcr.io/shakiyam/license_finder:latest | awk '/Inefficient Files:/{skip=1} /Results:/{skip=0} !skip'

# --space-redirects=false writes redirects like shfmt does (>/dev/null); dockerfmt 1.0 adds a space by default
dockerfmt: ## Format Dockerfile
	@echo -e "\033[36m$@\033[0m"
	@./tools/dockerfmt.sh -i 2 -n --space-redirects=false -w Dockerfile

format: dockerfmt shfmt yamlfmt ## Run all formatting

hadolint: ## Lint Dockerfile
	@echo -e "\033[36m$@\033[0m"
	@./tools/hadolint.sh Dockerfile

help: ## Print this help
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[0-9A-Za-z_-]+:.*?## / {printf "\033[36m%-30s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

lint: actionlint hadolint markdownlint shellcheck zizmor ## Run all linting

markdownlint: ## Lint Markdown files
	@echo -e "\033[36m$@\033[0m"
	@./tools/markdownlint-cli2.sh "*.md"

shellcheck: ## Lint shell scripts
	@echo -e "\033[36m$@\033[0m"
	@./tools/shellcheck.sh license_finder test_license_finder.sh tools/*.sh

shfmt: ## Format shell scripts
	@echo -e "\033[36m$@\033[0m"
	@./tools/shfmt.sh -l -w -i 2 -ci -bn license_finder test_license_finder.sh tools/*.sh

test: check_local_image ## Test Docker image
	@echo -e "\033[36m$@\033[0m"
	@./test_license_finder.sh

trivy: build ## Scan Docker image for vulnerabilities
	@echo -e "\033[36m$@\033[0m"
	@./tools/trivy.sh image --quiet --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 ghcr.io/shakiyam/license_finder | sed -n '/^Total:/,$$p'

# --image-src remote skips a same-named local build, which trivy prefers by default
trivy_published: ## Scan published Docker image for vulnerabilities
	@echo -e "\033[36m$@\033[0m"
	@./tools/trivy.sh image --quiet --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 --image-src remote ghcr.io/shakiyam/license_finder:latest | sed -n '/^Total:/,$$p'

yamlfmt: ## Format YAML files
	@echo -e "\033[36m$@\033[0m"
	@./tools/yamlfmt.sh .github/zizmor.yml .github/workflows/*.yml

zizmor: ## Lint GitHub Actions workflows for security issues
	@echo -e "\033[36m$@\033[0m"
	@./tools/zizmor.sh --strict-collection --persona=auditor .

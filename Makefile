# Makefile

SHELL := /bin/bash

# Docker image settings (can be overridden via environment or CLI: e.g. `make docker-build IMAGE_TAG=v1 DOCKER_REG=myreg`)
IMAGE_NAME ?= mlopstemplate
IMAGE_TAG ?= latest
DOCKERFILE ?= Dockerfile
DOCKER_REG ?= YOUR_DOCKER_REG


IMAGE ?= $(DOCKER_REG)/$(IMAGE_NAME):$(IMAGE_TAG)


.PHONY: format tests docker-build docker-push docker

format:
	@echo "Formatting code with Ruff..."
	@conda run -n base ruff format
	@echo "Linting code With Ruff ..."
	@conda run -n base ruff check  --fix
	

tests:
	@echo "Dummy tests ..."



docker-build:
	@echo "Building Docker image $(IMAGE) using $(DOCKERFILE)..."
	@docker build -f $(DOCKERFILE) -t $(IMAGE) .


docker-push:
	@echo "Pushing Docker image $(IMAGE)..."
	@docker push $(IMAGE)


docker: docker-build docker-push
	@echo "Docker image $(IMAGE) built and pushed."



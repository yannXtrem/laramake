# Makefile
.PHONY: help build deploy destroy status logs shell

APP_NAME?=laravel-app
IMAGE_TAG?=latest

help:
	@echo "Commands:"
	@echo "  make build    - Build Docker image"
	@echo "  make deploy   - Deploy to Kubernetes"
	@echo "  make destroy  - Delete all resources"
	@echo "  make status   - Show deployment status"
	@echo "  make logs     - Show Laravel logs"
	@echo "  make shell    - Open shell in Laravel pod"

build:
	./scripts/build.sh $(APP_NAME) $(IMAGE_TAG)

deploy:
	./scripts/deploy.sh $(APP_NAME)

destroy:
	kubectl delete namespace laravel-production --ignore-not-found

status:
	kubectl get all -n laravel-production
	kubectl get ingress -n laravel-production

logs:
	kubectl logs -f deployment/laravel-app -n laravel-production

shell:
	kubectl exec -it deployment/laravel-app -n laravel-production -- /bin/sh

migrate:
	kubectl delete job/laravel-migrate -n laravel-production --ignore-not-found
	kubectl apply -f k8s/migration-job.yaml

restart:
	kubectl rollout restart deployment/laravel-app -n laravel-production
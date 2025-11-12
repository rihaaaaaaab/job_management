.PHONY: help build up down restart logs shell composer artisan npm migrate seed fresh test clear

help: ## Show this help message
	@echo 'Usage: make [target]'
	@echo ''
	@echo 'Available targets:'
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  %-15s %s\n", $$1, $$2}' $(MAKEFILE_LIST)

build: ## Build all containers
	docker-compose build

up: ## Start all containers
	docker-compose up -d

down: ## Stop all containers
	docker-compose down

restart: ## Restart all containers
	docker-compose restart

logs: ## Show logs for all containers
	docker-compose logs -f

logs-app: ## Show logs for app container
	docker-compose logs -f app

logs-oracle: ## Show logs for oracle container
	docker-compose logs -f oracle

logs-nginx: ## Show logs for nginx container
	docker-compose logs -f nginx

shell: ## Access bash shell in app container
	docker-compose exec app bash

oracle-shell: ## Access Oracle SQL*Plus
	docker-compose exec oracle sqlplus laravel/laravel_password@FREEPDB1

composer: ## Run composer install
	docker-compose exec app composer install

composer-update: ## Run composer update
	docker-compose exec app composer update

artisan: ## Run artisan command (use CMD variable, e.g., make artisan CMD="migrate")
	docker-compose exec app php artisan $(CMD)

npm: ## Run npm install
	docker-compose exec app npm install

npm-dev: ## Run npm dev
	docker-compose exec app npm run dev

npm-build: ## Build frontend assets
	docker-compose exec app npm run build

migrate: ## Run database migrations
	docker-compose exec app php artisan migrate

migrate-fresh: ## Fresh migration with seed
	docker-compose exec app php artisan migrate:fresh --seed

seed: ## Run database seeders
	docker-compose exec app php artisan db:seed

test: ## Run tests
	docker-compose exec app php artisan test

clear: ## Clear all caches
	docker-compose exec app php artisan cache:clear
	docker-compose exec app php artisan config:clear
	docker-compose exec app php artisan route:clear
	docker-compose exec app php artisan view:clear

fresh: down ## Fresh install - remove volumes and rebuild
	docker-compose down -v
	docker-compose up -d --build

setup: ## Initial setup after clone
	cp .env.example .env
	docker-compose up -d --build
	@echo "Waiting for Oracle to be ready (this may take 5-10 minutes)..."
	@docker-compose exec app php artisan key:generate
	@echo "Setup complete! Run 'make migrate' when Oracle is ready."

perm: ## Fix storage permissions
	docker-compose exec app chmod -R 775 storage bootstrap/cache
	docker-compose exec app chown -R www-data:www-data storage bootstrap/cache

test-db: ## Test database connection
	docker-compose exec app php test-db-connection.php

test-extensions: ## Check PHP extensions
	docker-compose exec app php -m | grep -E "oci8|pdo_oci"

db-status: ## Check Oracle database status
	docker-compose exec oracle healthcheck.sh

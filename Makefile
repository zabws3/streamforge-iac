
# ==========================================
# StreamForge IaC
# ==========================================

.DEFAULT_GOAL := help
SHELL := /bin/sh

DEV_TF_DIR       := terraform/environments/dev
DEV_TF_VAR_FILE  := dev.tfvars
DEV_TF_PLAN      := tfplan
DEV_ENV          := dev

PRO_TF_DIR       := terraform/environments/pro
PRO_TF_VAR_FILE  := pro.tfvars
PRO_TF_PLAN      := tfplan
PRO_ENV          := pro

DOCKER_FORMAT    := table {{.Names}}\t{{.Status}}\t{{.Ports}}

.PHONY: help setup demo destroyall clean \
	dev-init dev-validate dev-plan dev-deploy dev-destroy dev-output dev-ps dev-logs \
	web-logs lb-logs grafana-logs dev-restart \
	pro-init pro-validate pro-plan pro-deploy pro-destroy pro-output pro-ps

help:
	@printf '\n\033[1mStreamForge IaC - Comandos disponibles\033[0m\n'
	@printf '===========================================\n'
	@printf '\n\033[1mEntorno DEV\033[0m\n'
	@printf '  %-18s %s\n' 'make dev-init' 'Inicializar Terraform'
	@printf '  %-18s %s\n' 'make dev-validate' 'Validar la configuracion'
	@printf '  %-18s %s\n' 'make dev-plan' 'Mostrar el plan'
	@printf '  %-18s %s\n' 'make dev-deploy' 'Inicializar, planificar y aplicar'
	@printf '  %-18s %s\n' 'make dev-destroy' 'Destruir DEV'
	@printf '  %-18s %s\n' 'make dev-output' 'Mostrar outputs'
	@printf '  %-18s %s\n' 'make dev-ps' 'Ver solo contenedores DEV'
	@printf '  %-18s %s\n' 'make dev-logs' 'Ver ultimos logs principales'
	@printf '  %-18s %s\n' 'make web-logs' 'Seguir logs de Web 1'
	@printf '  %-18s %s\n' 'make lb-logs' 'Seguir logs del load balancer'
	@printf '  %-18s %s\n' 'make grafana-logs' 'Seguir logs de Grafana'
	@printf '  %-18s %s\n' 'make dev-restart' 'Destruir y reconstruir DEV'
	@printf '\n\033[1mEntorno PRO\033[0m\n'
	@printf '  %-18s %s\n' 'make pro-init' 'Inicializar Terraform'
	@printf '  %-18s %s\n' 'make pro-validate' 'Validar la configuracion'
	@printf '  %-18s %s\n' 'make pro-plan' 'Mostrar el plan'
	@printf '  %-18s %s\n' 'make pro-deploy' 'Inicializar, planificar y aplicar'
	@printf '  %-18s %s\n' 'make pro-destroy' 'Destruir PRO'
	@printf '  %-18s %s\n' 'make pro-output' 'Mostrar outputs'
	@printf '  %-18s %s\n' 'make pro-ps' 'Ver solo contenedores PRO'
	@printf '\n\033[1mGeneral\033[0m\n'
	@printf '  %-18s %s\n' 'make setup' 'Desplegar DEV y PRO y ejecutar la demo'
	@printf '  %-18s %s\n' 'make demo' 'Ejecutar la demo interactiva'
	@printf '  %-18s %s\n' 'make destroyall' 'Destruir los recursos DEV y PRO'
	@printf '  %-18s %s\n' 'make clean' 'Eliminar caches y archivos locales generados'
	@printf '\n'

dev-init:
	terraform -chdir=$(DEV_TF_DIR) init

dev-validate:
	terraform -chdir=$(DEV_TF_DIR) validate

dev-plan:
	terraform -chdir=$(DEV_TF_DIR) plan -var-file=$(DEV_TF_VAR_FILE)

dev-deploy:
	terraform -chdir=$(DEV_TF_DIR) init
	terraform -chdir=$(DEV_TF_DIR) plan -var-file=$(DEV_TF_VAR_FILE) -out=$(DEV_TF_PLAN)
	terraform -chdir=$(DEV_TF_DIR) apply $(DEV_TF_PLAN)

dev-destroy:
	terraform -chdir=$(DEV_TF_DIR) destroy -var-file=$(DEV_TF_VAR_FILE)

dev-output:
	terraform -chdir=$(DEV_TF_DIR) output

dev-ps:
	docker ps -a --filter 'name=^/dev_' --format "$(DOCKER_FORMAT)"

dev-logs:
	docker logs $(DEV_ENV)_web_1
	docker logs $(DEV_ENV)_web_2
	docker logs $(DEV_ENV)_load_balancer
	docker logs $(DEV_ENV)_database

web-logs:
	docker logs -f $(DEV_ENV)_web_1

lb-logs:
	docker logs -f $(DEV_ENV)_load_balancer

grafana-logs:
	docker logs -f $(DEV_ENV)_grafana

dev-restart:
	terraform -chdir=$(DEV_TF_DIR) destroy -var-file=$(DEV_TF_VAR_FILE)
	terraform -chdir=$(DEV_TF_DIR) apply -var-file=$(DEV_TF_VAR_FILE)

pro-init:
	terraform -chdir=$(PRO_TF_DIR) init

pro-validate:
	terraform -chdir=$(PRO_TF_DIR) validate

pro-plan:
	terraform -chdir=$(PRO_TF_DIR) plan -var-file=$(PRO_TF_VAR_FILE)

pro-deploy:
	terraform -chdir=$(PRO_TF_DIR) init
	terraform -chdir=$(PRO_TF_DIR) plan -var-file=$(PRO_TF_VAR_FILE) -out=$(PRO_TF_PLAN)
	terraform -chdir=$(PRO_TF_DIR) apply $(PRO_TF_PLAN)

pro-destroy:
	terraform -chdir=$(PRO_TF_DIR) destroy -var-file=$(PRO_TF_VAR_FILE)

pro-output:
	terraform -chdir=$(PRO_TF_DIR) output

pro-ps:
	docker ps -a --filter 'name=^/pro_' --format "$(DOCKER_FORMAT)"

setup: dev-deploy pro-deploy demo

demo:
	./demo.sh

destroyall:
	docker ps -aq --filter 'name=^/dev_' | xargs -r docker rm -f
	docker ps -aq --filter 'name=^/pro_' | xargs -r docker rm -f
	terraform -chdir=$(DEV_TF_DIR) destroy -var-file=$(DEV_TF_VAR_FILE) -auto-approve
	terraform -chdir=$(PRO_TF_DIR) destroy -var-file=$(PRO_TF_VAR_FILE) -auto-approve

clean:
	rm -rf app/node_modules
	rm -rf terraform/.terraform
	rm -rf terraform/environments/dev/.terraform
	rm -rf terraform/environments/pro/.terraform
	rm -rf terraform/environments/dev/generated
	rm -rf terraform/environments/pro/generated
	rm -f terraform/environments/dev/tfplan
	rm -f terraform/environments/pro/tfplan
	rm -f terraform/environments/dev/terraform.tfstate
	rm -f terraform/environments/dev/terraform.tfstate.backup
	rm -f terraform/environments/pro/terraform.tfstate
	rm -f terraform/environments/pro/terraform.tfstate.backup

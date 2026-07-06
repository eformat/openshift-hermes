# Makefile for deploying Hermes Agent on OpenShift

NAMESPACE     ?= hermes
RELEASE_NAME  ?= hermes
MODEL_NAME    ?= qwen36-27b
MAAS_BASE_URL ?= https://maas.apps.ocp.cloud.rhai-tmm.dev/prelude-maas

.PHONY: help deploy upgrade uninstall status template lint

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-20s\033[0m %s\n", $$1, $$2}'

deploy: ## Deploy Hermes (first time install)
	oc new-project $(NAMESPACE) 2>/dev/null || true
	helm install $(RELEASE_NAME) chart/ \
		--namespace $(NAMESPACE) \
		--set config.model.provider=custom \
		--set config.model.model=$(MODEL_NAME) \
		--set config.model.base_url=$(MAAS_BASE_URL)/$(MODEL_NAME)/v1 \
		--set 'config.model.api_key=$${OPENAI_API_KEY}' \
		--set secretEnv.OPENAI_API_KEY=$${OPENAI_API_KEY} \
		-f values-override.yaml 2>/dev/null || \
	helm install $(RELEASE_NAME) chart/ \
		--namespace $(NAMESPACE) \
		--set config.model.provider=custom \
		--set config.model.model=$(MODEL_NAME) \
		--set config.model.base_url=$(MAAS_BASE_URL)/$(MODEL_NAME)/v1 \
		--set 'config.model.api_key=$${OPENAI_API_KEY}' \
		--set secretEnv.OPENAI_API_KEY=$${OPENAI_API_KEY}

upgrade: ## Upgrade Hermes with latest chart + values
	helm upgrade $(RELEASE_NAME) chart/ \
		--namespace $(NAMESPACE) \
		--reuse-values \
		--set config.model.model=$(MODEL_NAME) \
		--set config.model.base_url=$(MAAS_BASE_URL)/$(MODEL_NAME)/v1

uninstall: ## Uninstall Hermes (keeps PVCs)
	helm uninstall $(RELEASE_NAME) --namespace $(NAMESPACE)

status: ## Show Hermes pods and route
	@echo "=== Pods ===" && oc get pods -n $(NAMESPACE) --no-headers
	@echo "" && echo "=== Route ===" && oc get routes -n $(NAMESPACE) -o custom-columns='NAME:.metadata.name,HOST:.spec.host' --no-headers 2>/dev/null || true

template: ## Render templates locally (dry run)
	helm template $(RELEASE_NAME) chart/ \
		--namespace $(NAMESPACE) \
		--set config.model.model=$(MODEL_NAME) \
		--set config.model.base_url=$(MAAS_BASE_URL)/$(MODEL_NAME)/v1

lint: ## Lint the chart
	helm lint chart/

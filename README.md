# Hermes Agent on OpenShift

Helm chart for deploying [Hermes Agent](https://hermes-agent.nousresearch.com/) on OpenShift with OAuth proxy, persistent storage, custom skills, MCP server integration, and optional MLflow access.

## Quick Start

```bash
# Set your LLM API key
export OPENAI_API_KEY=your-key-here

# Deploy with defaults (qwen36-27b via MaaS)
make deploy

# Check status
make status
```

## Configuration

### LLM Model

```bash
# Use a different model
make deploy MODEL_NAME=kimi-k2-6

# Switch model on existing deployment
make upgrade MODEL_NAME=gemma4
```

### Custom Skills

1. Create a skill file in `chart/files/my-skill/SKILL.md`
2. Add to `values-override.yaml`:

```yaml
skills:
  my-skill:
    filePath: "files/my-skill/SKILL.md"
    configMapKey: "MY_SKILL.md"
    category: "general"
```

3. Create a profile that uses the skill:

```yaml
profiles:
  my-worker:
    description: "Does my custom task"
    skills:
      - my-skill
    cron: |
      #!/bin/bash
      hermes kanban create "Daily task" --assignee my-worker --skill my-skill
```

### MCP Servers

```yaml
config:
  mcp_servers:
    my-mcp:
      url: "http://my-mcp-server.my-namespace.svc.cluster.local:9090/mcp"
```

### MLflow Integration

Grant the Hermes SA access to MLflow, then configure:

```yaml
mlflow:
  trackingUri: "https://mlflow.redhat-ods-applications.svc:8443/mlflow"
  workspace: "my-namespace"
```

The chart creates a RoleBinding in the workspace namespace for `mlflow-operator-mlflow-integration`.

### Values Override

Create `values-override.yaml` for your environment. Example:

```yaml
config:
  model:
    provider: custom
    model: qwen36-27b
    base_url: https://maas.example.com/qwen36-27b/v1
    api_key: "${OPENAI_API_KEY}"

  mcp_servers:
    my-data:
      url: "http://my-mcp-server.my-ns.svc.cluster.local:9090/mcp"

skills:
  my-skill:
    filePath: "files/my-skill/SKILL.md"
    configMapKey: "MY_SKILL.md"
    category: "general"

profiles:
  my-worker:
    description: "Automated task worker"
    skills:
      - my-skill

secretEnv:
  OPENAI_API_KEY: your-key-here
```

## Make Targets

```
  deploy        Deploy Hermes (first time install)
  help          Show this help
  lint          Lint the chart
  status        Show Hermes pods and route
  template      Render templates locally (dry run)
  uninstall     Uninstall Hermes (keeps PVCs)
  upgrade       Upgrade Hermes with latest chart + values
```

## Architecture

```
┌─────────────────────────────────────────┐
│ OpenShift Namespace                     │
│                                         │
│  ┌──────────┐  ┌────────────────────┐   │
│  │ OAuth    │  │ Hermes StatefulSet │   │
│  │ Proxy    │←→│  - Skills (CM)     │   │
│  │ (8443)   │  │  - Profiles        │   │
│  └────┬─────┘  │  - Kanban (SQLite) │   │
│       │        │  - PVC (10Gi)      │   │
│       │        └────────┬───────────┘   │
│  ┌────┴─────┐           │               │
│  │ Route    │    ┌──────┴──────┐        │
│  │ (HTTPS)  │    │ MCP Server  │        │
│  └──────────┘    │ (external)  │        │
│                  └─────────────┘        │
└─────────────────────────────────────────┘
```

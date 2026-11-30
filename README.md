# Deploy and Host Kestra with Railway

Kestra is an open-source orchestration platform: you describe workflows in YAML, run them on schedules, webhooks or events, and follow every execution in a web UI. This template runs Kestra 2.0 with Postgres on Railway, with login credentials generated at deploy time and Python, Shell and Node script tasks ready to use.

## About Hosting Kestra

Kestra (Apache-2.0) is a declarative alternative to Airflow, Prefect and n8n-style automation. Flows are YAML documents with tasks, inputs, triggers, retries, subflows and error handlers; the built-in editor offers autocompletion, topology views and plugin documentation. Hosting it yourself keeps code, credentials and execution data in your own Postgres and storage. On Railway, one service runs Kestra in standalone mode (web server, executor, scheduler, worker and indexer in one JVM) with internal storage on a volume; Postgres holds flows, executions and the task queue.

## Common Use Cases

- Scheduled ETL/ELT jobs and data pipelines with Python, SQL and shell tasks
- Webhook- and event-triggered business automation and API orchestration
- Infrastructure and DevOps runbooks with retries, timeouts and alerts
- Replacing cron scripts with observable, versioned workflows

## Dependencies for Kestra Hosting

- Kestra 2.0.11 (official slim image, pinned by digest) with pinned plugins: script-python, script-shell, script-node 1.18.9, notifications 1.3.0, jdbc-postgres 3.1.3, git 4.6.4
- PostgreSQL 18 (Railway Postgres)

### Deployment Dependencies

- Documentation: https://kestra.io/docs
- Configuration reference: https://kestra.io/docs/configuration
- Plugins: https://kestra.io/plugins
- Source: https://github.com/kestra-io/kestra

### Implementation Details

| Service | What it does | Public |
|---|---|---|
| Kestra | UI, API, scheduler, executor and worker (standalone); internal storage on a volume at `/app/storage` | Yes (port 8080) |
| Postgres | Flows, executions, logs, queue | No |

**First login:** open the Kestra domain and sign in with `KESTRA_ADMIN_EMAIL` and `KESTRA_ADMIN_PASSWORD` from the Kestra service variables (the password is generated). Change the password variable and redeploy to rotate it. A value that does not meet Kestra's rules (8+ characters, an uppercase letter and a digit) never leaves the UI open: the start log explains the fix and the login stays locked.

**Script tasks:** Kestra 2.0 removed global plugin defaults and there is no Docker on Railway, so add `taskRunner: {type: io.kestra.plugin.core.runner.Process}` to every script task (`io.kestra.plugin.scripts.*`). The image includes Python 3.12 (with venv/pip, managed by uv) and Node.js 18 for those tasks; install packages per task with `beforeCommands` or the task's `dependencies`. Without the line the task fails with "Docker socket is not accessible".

**Webhooks:** `/api/v1/main/executions/webhook/{namespace}/{flowId}/{key}` stays reachable without login, protected by the flow's key, as upstream intends.

**More plugins:** plugins live on the volume (`/app/storage/.plugins`), so plugins you install later survive redeploys; the image adds its pinned ones on every start. You can also add `/app/kestra plugins install io.kestra.plugin:{plugin}:{version}` lines to `services/kestra/Dockerfile`. The full upstream image (over 4 GB) is too big for Trial and Free plans.

**Scaling:** standalone mode keeps one replica. For larger loads, raise the plan's RAM and `JAVA_OPTS` MaxRAMPercentage; splitting into separate worker services needs shared S3 internal storage.

**Upgrades:** change `KESTRA_IMAGE` and the plugin versions in the Dockerfile; Kestra migrates the database on start. Read the release notes before major upgrades.

### Why Deploy Kestra on Railway?

Railway gives Kestra a persistent volume, a private Postgres database and HTTPS on a public domain with no servers to manage. Flows, schedules and webhooks run around the clock, and you scale the service's resources from the dashboard when your workloads grow.

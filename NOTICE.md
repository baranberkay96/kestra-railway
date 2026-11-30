# Notice

This repository is a Railway template package for Kestra. It contains configuration, a Dockerfile and a small start wrapper written for this template (MIT-licensed); it does not contain Kestra source code.

| Component | License | Used as |
|---|---|---|
| Kestra 2.0.11 | Apache-2.0 | Official image `kestra/kestra:v2.0.11-slim@sha256:a4c6721a…`, extended with pinned plugins and our start wrapper |
| Kestra plugins (script-python, script-shell, script-node 1.18.9; notifications 1.3.0; jdbc-postgres 3.1.3; git 4.6.4) | Apache-2.0 | Installed from Maven Central at build time |
| PostgreSQL 18 | PostgreSQL License | `ghcr.io/railwayapp-templates/postgres-ssl:18.6` (Railway) |

## Our own code

- `services/kestra/Dockerfile`: pins the image and installs the plugins with retries.
- `services/kestra/railway/start.sh`: validates the login (never starts open), writes `KESTRA_CONFIGURATION` (Postgres repository and queue, local storage on the volume, basic auth, usage reports off), keeps plugins on the volume, waits for Postgres and starts `kestra server standalone`.
- `services/kestra/Dockerfile`: also installs Python 3, venv/pip and Node.js from the base image's Ubuntu archive for Process-runner script tasks.

## Upstream files checked (tag v2.0.11)

- `docker-compose.yml`, `Dockerfile`, `docker/usr/local/bin/docker-entrypoint.sh`, `cli/src/main/resources/application.yml` (basic-auth open URLs, ports)

Kestra is a trademark of Kestra Technologies. This community template is not affiliated with or endorsed by Kestra Technologies.

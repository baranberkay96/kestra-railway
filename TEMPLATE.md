# Kestra 2.0 Workflow Orchestration (Postgres): composer spec

## Listing

| Field | Value |
|---|---|
| Name | **Kestra 2.0 Workflow Orchestration (Postgres)** |
| Description | Declarative YAML workflows, schedules and triggers; login preset. (65 chars) |
| Category | Automation |
| Repo | `baranberkay96/kestra-railway`, root `/services/kestra` |

## Base market templates (checked 2026-11-30)

`kestra` (57 projects, repo build, Postgres 16), `kestra-workflow-engine` (13, `:latest`, no healthcheck), `kestra-orchestration-postgres` (3, v2.0.2-slim, `/ping`). None configure basic auth (Kestra then shows an open setup page) and none can run script tasks without Docker.

## Services

| Service | Source | Port | Healthcheck | Volume |
|---|---|---|---|---|
| Kestra | repo (`FROM kestra/kestra:v2.0.11-slim@sha256:a4c6721a…` + Python 3.12, Node 18, 6 pinned plugins) | 8080 public | `/ping` (900 s) | `/app/storage` |
| Postgres | `postgres-ssl:18.6` | 5432 | — | `/var/lib/postgresql/data` |

## Design

1. Basic auth always configured; invalid email → `admin@example.com`; password without 8+ chars/uppercase/digit → locked random (logged). Default `Kx7-${{secret(24)}}` always satisfies Kestra's rule.
2. Full image is 4.7 GB compressed (rule 33) → slim + selected plugins.
3. Kestra 2.0 removed `pluginDefaults` (flow and global), so script tasks need `taskRunner: Process` per task (README). Interpreters installed from the Ubuntu archive (unpinned, rule 8.27).
4. Plugins dir on the volume (`/app/storage/.plugins`), image jars replaced via a manifest on each start.

## Resources

Measured 2026-11-30: Kestra 0.67 GB idle (JVM, `MaxRAMPercentage=60`), Postgres 0.14 GB → ≈ $8/month. A 1 GB-limit run was started but not measured (API rate limit); Hobby recommended.

## Verification checklist

- [x] SUCCESS, `/ping` 200; API without auth → 401.
- [x] Flow with Log, Shell, Python and Node tasks (Process runner) → SUCCESS; outputs `python ok 3.12.3`, `node ok v18.19.1`.
- [x] Flow persisted across 3 redeploys; `KESTRA_ADMIN_PASSWORD=abc` → SUCCESS with warning, login locked.

## Open questions

- Plugin auto-install on save (UI "Save & Fetch") not exercised; the PUT API did not trigger it.
- RAM under a 1 GB limit not measured.

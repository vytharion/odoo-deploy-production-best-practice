# odoo-deploy-production-best-practice

Companion repository for the article at <https://odoo.nicedx.com/odoo-deploy-production-best-practice/>.

A minimal but production-shaped Odoo 19 stack: multi-worker `odoo.conf`, docker-compose with Postgres and Redis, an nginx reverse proxy that routes longpolling correctly, a Postgres tuning template sized for a 4-vCPU / 8 GB VM, backup and restore scripts, and a small companion addon (`prod_monitor`) that exposes a Prometheus `/metrics` endpoint. Every file is a working starting point, and the article explains the reasoning behind each number.

## What this project demonstrates

1. Sizing Odoo `workers` and worker memory limits so a single deploy survives real traffic without OOM-killing itself.
2. Wiring `longpolling_port = 8072` end-to-end through nginx so chat and live UI updates actually stream.
3. Running Odoo, Postgres, and Redis under a single `docker-compose.yml` with healthchecks and dependency ordering.
4. Tuning Postgres for Odoo write-heavy multi-company workloads (autovacuum, `shared_buffers`, `work_mem`).
5. A nightly backup script that dumps every non-template database and archives the filestore, with rotating retention.
6. A restore script that recreates the database and drops the filestore back in place, safe to re-run.
7. A minimal Odoo addon (`prod_monitor`) that surfaces a Prometheus-scrape-able `/metrics` endpoint gated by an admin toggle.

## Tech stack

- Odoo 19
- PostgreSQL 16
- Redis 7 (session store)
- nginx (reverse proxy + TLS termination)
- docker-compose (single-VM orchestration)
- Prometheus text exposition format for the metrics endpoint

## Prerequisites

- A Linux VM with Docker Engine 24+ and the compose plugin installed (`docker compose version` returns 2.x).
- Ports 80 and 443 reachable from the internet if you plan to terminate TLS with Let's Encrypt.
- `python3` on the host if you want to run the manifest sanity check locally.
- Optional: `certbot` for the TLS certificate, `prometheus` container or binary if you want to actually scrape `/metrics`.

## Quick start

```bash
git clone https://github.com/vytharion/odoo-deploy-production-best-practice.git
cd odoo-deploy-production-best-practice
cp .env.example .env
# Edit .env: replace ODOO_DB_PASSWORD and ODOO_MASTER_PASSWORD with random values.
docker compose up -d
docker compose logs -f odoo | head -30
```

Wait for the log line `HTTP service (werkzeug) running on 0.0.0.0:8069`, then visit `http://127.0.0.1:8069`, create a database, and install the `Production Monitor` addon from Apps.

## Commit walkthrough

Step through the checklist chronologically. Each commit leaves the tree in a runnable state, so you can `git checkout <sha>` at any step and (from step 2 onward) `docker compose up -d` still boots.

| Step | Commit | Description |
|---|---|---|
| 0 | [`f0c0241`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/f0c0241) | init: project scaffold (README + .gitignore) |
| 1 | [`e6ebc3c`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/e6ebc3c) | production `odoo.conf` with `workers = 6` + longpolling on 8072 |
| 2 | [`7af912b`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/7af912b) | docker-compose stack: Postgres 16 + Redis 7 + Odoo 19 with healthchecks |
| 3 | [`409cd44`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/409cd44) | nginx reverse proxy with dedicated `/longpolling` upstream + TLS termination |
| 4 | [`1d3641c`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/1d3641c) | Postgres tuning template sized for 8 GB RAM VM + Odoo autovacuum settings |
| 5 | [`c47b87c`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/c47b87c) | nightly backup + restore scripts (pg_dump + filestore tar + rotation) |
| 6 | [`51fbab8`](https://github.com/vytharion/odoo-deploy-production-best-practice/commit/51fbab8) | `prod_monitor` addon: Prometheus `/metrics` endpoint gated by admin toggle |

To replay a specific step:

```bash
git checkout 409cd44
# inspect config/nginx.conf as it looked at that step
```

## Repo layout

```
odoo-deploy-production-best-practice/
  config/
    odoo.conf                       -> production Odoo config
    nginx.conf                      -> reverse proxy + longpolling
    postgres/
      postgresql.conf.sample        -> Postgres tuning template
  docker-compose.yml                -> 3-service stack (postgres, redis, odoo)
  .env.example                      -> template for local secrets (copy to .env)
  scripts/
    backup.sh                       -> pg_dump + filestore tar + rotate
    restore.sh                      -> recreate DB + drop filestore
  addons/
    prod_monitor/                   -> Odoo 19 addon module
      __manifest__.py
      controllers/metrics.py        -> /metrics HTTP endpoint
      models/res_config_settings.py -> settings toggle + allowlist
      views/res_config_settings_views.xml
      security/ir.model.access.csv
```

## License

MIT.

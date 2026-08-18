#!/usr/bin/env bash
# Nightly Odoo backup: dump each database + rsync filestore to a rotating snapshot.
# Wire into cron (crontab -e):
#   15 2 * * * /opt/odoo-deploy/scripts/backup.sh >> /var/log/odoo-backup.log 2>&1

set -euo pipefail

BACKUP_ROOT="${BACKUP_ROOT:-/var/backups/odoo}"
FILESTORE_ROOT="${FILESTORE_ROOT:-/var/lib/odoo/filestore}"
RETENTION_DAYS="${RETENTION_DAYS:-14}"
POSTGRES_CONTAINER="${POSTGRES_CONTAINER:-odoo-postgres}"

TIMESTAMP="$(date -u +%Y%m%dT%H%M%SZ)"
DEST="${BACKUP_ROOT}/${TIMESTAMP}"
mkdir -p "${DEST}"

echo "[backup] listing databases"
DBS=$(docker exec "${POSTGRES_CONTAINER}" psql -U odoo -tAc \
    "SELECT datname FROM pg_database WHERE datistemplate = false AND datname NOT IN ('postgres','odoo');")

for db in ${DBS}; do
    echo "[backup] dumping ${db}"
    docker exec "${POSTGRES_CONTAINER}" pg_dump -U odoo -Fc "${db}" \
        | gzip -c > "${DEST}/${db}.dump.gz"

    if [ -d "${FILESTORE_ROOT}/${db}" ]; then
        echo "[backup] archiving filestore for ${db}"
        tar -C "${FILESTORE_ROOT}" -czf "${DEST}/${db}.filestore.tar.gz" "${db}"
    fi
done

echo "[backup] pruning snapshots older than ${RETENTION_DAYS} days"
find "${BACKUP_ROOT}" -maxdepth 1 -type d -mtime "+${RETENTION_DAYS}" -exec rm -rf {} +

echo "[backup] done -> ${DEST}"

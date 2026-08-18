#!/usr/bin/env bash
# Restore an Odoo backup snapshot: recreate database + drop filestore in place.
# Usage:
#   ./scripts/restore.sh /var/backups/odoo/20260818T020000Z mycompany

set -euo pipefail

SNAPSHOT_DIR="${1:?snapshot dir required}"
DB_NAME="${2:?db name required}"

FILESTORE_ROOT="${FILESTORE_ROOT:-/var/lib/odoo/filestore}"
POSTGRES_CONTAINER="${POSTGRES_CONTAINER:-odoo-postgres}"

DUMP="${SNAPSHOT_DIR}/${DB_NAME}.dump.gz"
FILESTORE_TAR="${SNAPSHOT_DIR}/${DB_NAME}.filestore.tar.gz"

test -f "${DUMP}" || { echo "missing ${DUMP}"; exit 1; }

echo "[restore] dropping existing ${DB_NAME} (if any)"
docker exec "${POSTGRES_CONTAINER}" psql -U odoo -d postgres -c "DROP DATABASE IF EXISTS \"${DB_NAME}\";"
docker exec "${POSTGRES_CONTAINER}" psql -U odoo -d postgres -c "CREATE DATABASE \"${DB_NAME}\" OWNER odoo;"

echo "[restore] loading dump"
gunzip -c "${DUMP}" | docker exec -i "${POSTGRES_CONTAINER}" pg_restore -U odoo -d "${DB_NAME}" --no-owner

if [ -f "${FILESTORE_TAR}" ]; then
    echo "[restore] extracting filestore"
    rm -rf "${FILESTORE_ROOT:?}/${DB_NAME}"
    tar -C "${FILESTORE_ROOT}" -xzf "${FILESTORE_TAR}"
fi

echo "[restore] done — remember to run odoo-bin -d ${DB_NAME} -u base --stop-after-init once"

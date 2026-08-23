#!/usr/bin/env bash
# Install Oracle APEX 26.1 into the FREEPDB1 pluggable database and wire ORDS to
# serve its static files. Run once, after `docker compose up -d` reports the DB
# healthy. Idempotent-ish: re-running upgrades an existing APEX in place.
#
#   ./scripts/install-apex.sh
#
# Requires: docker, curl, unzip, and ORACLE_PWD exported (or present in .env).
set -euo pipefail

APEX_VERSION="26.1"
APEX_ZIP="apex_${APEX_VERSION}.zip"
APEX_URL="https://download.oracle.com/otn_software/apex/${APEX_ZIP}"
DB_CONTAINER="ora26ai-db"
ORDS_CONTAINER="ora26ai-ords"

# Load ORACLE_PWD from .env if not already in the environment.
if [[ -z "${ORACLE_PWD:-}" && -f .env ]]; then
  # shellcheck disable=SC1091
  set -a; source .env; set +a
fi
: "${ORACLE_PWD:?ORACLE_PWD not set (export it or put it in .env)}"

mkdir -p apex
if [[ ! -f "apex/${APEX_ZIP}" ]]; then
  echo "→ Downloading APEX ${APEX_VERSION}…"
  curl -fL -o "apex/${APEX_ZIP}" "${APEX_URL}"
fi
if [[ ! -d "apex/apex" ]]; then
  echo "→ Unzipping…"
  unzip -q "apex/${APEX_ZIP}" -d apex
fi

echo "→ Copying APEX into the database container…"
docker cp apex/apex "${DB_CONTAINER}:/tmp/apex"

echo "→ Installing APEX into FREEPDB1 (this takes a few minutes)…"
docker exec -i "${DB_CONTAINER}" bash -lc "cd /tmp/apex && sqlplus -s sys/${ORACLE_PWD}@localhost:1521/FREEPDB1 as sysdba" <<'SQL'
@apexins.sql SYSAUX SYSAUX TEMP /i/
-- Unlock the internal admin and set a password (change ADMIN_PW below):
@apxchpwd.sql
BEGIN
  APEX_UTIL.set_security_group_id( 10 );
  APEX_INSTANCE_ADMIN.set_parameter('APEX_INSTANCE_ADMIN_USER','ADMIN');
END;
/
exit
SQL

echo "→ Copying APEX static images into the ORDS container…"
docker cp apex/apex/images "${ORDS_CONTAINER}:/opt/oracle/ords/config/ords/apex-images" || true

echo "✓ APEX ${APEX_VERSION} installed. Open http://localhost:8080/ords/apex"
echo "  Sign in to the INTERNAL workspace as ADMIN with the password you set above."

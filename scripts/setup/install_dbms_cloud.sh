#!/usr/bin/env bash
# One-time DBA setup for the AI demo on a LOCAL Oracle AI Database 26ai container.
#   scripts/setup/install_dbms_cloud.sh [container] [pdb] [app schema]
#   defaults:                           local-26ai  FREEPDB1  DEMO
# Installs Oracle's DBMS_CLOUD packages if missing, creates a certificate wallet, and lets the app schema
# call Gemini. Safe to run again. Uses OS authentication inside the container, so it needs no password.
# Never point this at a shared database: on those, a DBA does it (docs/clinic-ai/02-setup.md).
set -euo pipefail

container="${1:-local-26ai}"
pdb="${2:-FREEPDB1}"
schema="${3:-DEMO}"
for value in "$pdb" "$schema"; do
  [[ "$value" =~ ^[A-Za-z][A-Za-z0-9_]*$ ]] || { echo "Not a plain name: $value" >&2; exit 2; }
done

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export MSYS_NO_PATHCONV=1   # Git Bash: leave container paths alone

in_db() { docker exec -i "$container" bash -s -- "$@"; }

echo "== 1/3 DBMS_CLOUD packages =="
in_db <<'IN'
set -euo pipefail
found=$(sqlplus -s / as sysdba <<'SQL'
set heading off feedback off pages 0
select count(*) from cdb_objects where object_name = 'DBMS_CLOUD_AI' and object_type = 'PACKAGE BODY' and status = 'VALID';
SQL
)
if [[ $(echo $found) -ge 2 ]]; then echo "already installed"; exit 0; fi
log_dir=$(mktemp -d /tmp/dbms_cloud.XXXX); cd "$log_dir"
for script in catclouduser.sql dbms_cloud_install.sql; do
  "$ORACLE_HOME/perl/bin/perl" "$ORACLE_HOME/rdbms/admin/catcon.pl" -force_pdb_mode 'READ WRITE' \
    -b "${script%.sql}" -d "$ORACLE_HOME/rdbms/admin" -l "$log_dir" "$script" | tail -1
done
if grep -hE '^(ORA|PLS|SP2)-' "$log_dir"/*.log; then echo "Errors above, logs in $log_dir" >&2; exit 1; fi
IN

echo "== 2/3 certificate wallet =="
in_db <<'IN'
set -euo pipefail
wallet=/opt/oracle/oradata/dbc_wallet/ssl     # on the data volume, so it survives a new container
if [[ -f $wallet/cwallet.sso ]]; then echo "already there"; exit 0; fi
mkdir -p "$wallet"; work=$(mktemp -d); cd "$work"
awk '/BEGIN CERTIFICATE/{n++} n{print > ("ca" n ".pem")}' /etc/pki/tls/certs/ca-bundle.crt
pw="Wl1$(head -c 18 /dev/urandom | base64 | tr -dc 'A-Za-z0-9')"   # only certificates inside; auto-login opens it
orapki wallet create -wallet "$wallet" -pwd "$pw" -auto_login >/dev/null
# Roots used by Google (Gemini) and Oracle Object Storage. Not the whole bundle.
for pem in ca*.pem; do
  subject=$(openssl x509 -noout -subject -in "$pem" 2>/dev/null || true)
  if [[ "$subject" =~ (GTS\ Root|GlobalSign|DigiCert\ Global\ Root) ]]; then
    orapki wallet add -wallet "$wallet" -trusted_cert -cert "$pem" -pwd "$pw" >/dev/null && echo "added ${subject#subject=}"
  fi
done
rm -rf "$work"
IN

echo "== 3/3 network access and grants for $schema in $pdb =="
docker exec -i "$container" sqlplus -s / as sysdba <<SQL
whenever sqlerror exit failure rollback
set verify off feedback off
define schema=$schema
alter database property set ssl_wallet = '/opt/oracle/oradata/dbc_wallet/ssl';
$(cat "$here/clinic_ai_hosts.sql")
alter session set container = $pdb;
$(cat "$here/clinic_ai_grants.sql" "$here/clinic_ai_hosts.sql")
exit
SQL
echo "== done =="

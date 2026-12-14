#!/usr/bin/env bash
# Write the database SQL a deployment would run on one environment, as a file to review or hand to a DBA.
# Changes nothing: it only asks Liquibase which changesets that database has not run yet.
#   scripts/build/release_sql.sh <env> [name]
#   env:  dev | test | demo | prod   (reads environments/<env>.env)
#   name: label for the file, default = the git tag on HEAD, else the short commit id
# Output: dist/release_<name>_<env>.sql (dist/ is git-ignored). APEX apps are not in it: deploy.sh imports them.
set -euo pipefail

env_name="${1:-}"
[[ "$env_name" =~ ^(dev|test|demo|prod)$ ]] || { echo "Usage: $0 <dev|test|demo|prod> [name]" >&2; exit 2; }

source "$(dirname "${BASH_SOURCE[0]}")/../lib/sqlcl.sh"
load_env "$env_name"

name="${2:-$(git -C "$repo_root" describe --tags --exact-match 2>/dev/null || git -C "$repo_root" rev-parse --short HEAD)}"
[[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Bad name '$name' (letters, digits, . _ - only)" >&2; exit 2; }

mkdir -p "$repo_root/dist"
out="dist/release_${name}_${env_name}.sql"

echo "== $env_name ($(target_label)): writing $out =="
run_sqlcl <<SQL
cd $repo_root_for_sqlcl/database/changelog
lb update-sql -changelog-file master.xml -output-file $repo_root_for_sqlcl/$out -overwrite-output-file
SQL

[[ -s "$repo_root/$out" ]] || { echo "No file written. See the SQLcl output above." >&2; exit 1; }
echo "== Wrote $out ($(grep -c '^-- Changeset ' "$repo_root/$out" || true) changesets) =="

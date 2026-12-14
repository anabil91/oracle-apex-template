#!/usr/bin/env bash
# Build a release for one environment from what Liquibase says that database has not run yet. Changes nothing.
#   scripts/build/release_sql.sh <env> [name]
#   env:  dev | test | demo | prod   (reads environments/<env>.env)
#   name: label for the release, default = the git tag on HEAD, else the short commit id
#
# Output (dist/ is git-ignored):
#   dist/release_<name>_<env>.sql     the whole release in one file, for review. Liquibase writes it and drops
#                                     the "/" after PL/SQL units, so it is not meant to be run by hand.
#   dist/release_<name>_<env>/        the same release as files a DBA can review and run:
#     install.sql                     main script: runs each change in order, then records it as run
#     changes/<type>/<file>           the source files from the repo, unchanged (tables/, packages/, ...)
#     tracking/NNN_<changeset>.sql    fails if a PL/SQL object did not compile, then records the changeset in
#                                     DATABASECHANGELOG exactly as `lb update` would, so deploy.sh skips it later
# APEX apps are not in it: deploy.sh imports them.
set -euo pipefail

# build_release_folder <preview.sql> <changelog dir> <out dir> <expected user> <title>
# Splits Liquibase update-sql output into one entry per changeset and writes the install folder.
build_release_folder() {
  local preview="$1" changelog_dir="$2" out="$3" db_user="$4" title="$5"
  local work; work="$(mktemp -d)"
  rm -rf "$out"
  mkdir -p "$out/changes" "$out/tracking"

  # One set of files per changeset: NN.head (changelog|id|author|comment), NN.track (DATABASECHANGELOG
  # statements), NN.sql (the change itself). pre.sql holds anything before the first changeset.
  awk -v dir="$work" '
    { sub(/\r$/, "") }
    /^-- Changeset / {
      n++; f = sprintf("%s/%03d", dir, n)
      split(substr($0, 14), p, "::")
      head = p[1] "|" p[2] "|" p[3]; want_comment = 1; next
    }
    /^-- Release Database Lock/ { n_done = 1 }
    n_done { next }
    n == 0 {
      # Never take the Liquibase lock: install.sql has no matching release, and a held lock blocks deploy.sh.
      if ($0 ~ /^UPDATE [^ ]+ SET LOCKED = / || $0 ~ /^-- Lock Database/) next
      print > (dir "/pre.sql"); next
    }
    want_comment {
      want_comment = 0
      if ($0 ~ /^-- / && $0 !~ /^-- Changeset /) { print head "|" substr($0, 4) > (f ".head"); next }
      print head "|" > (f ".head")
    }
    # Tracking rows, matched by shape so a custom changelog table name works too:
    # INSERT for a first run, UPDATE (EXECTYPE RERAN) when a runOnChange file changed.
    /^INSERT INTO [^ ]+ \(ID, AUTHOR, FILENAME, DATEEXECUTED, / { print > (f ".track"); next }
    /^UPDATE [^ ]+ SET .* WHERE ID = .* AND AUTHOR = .* AND FILENAME = / { print > (f ".track"); next }
    { print > (f ".sql") }
  ' "$preview"

  if ! compgen -G "$work/*.head" >/dev/null; then
    rm -rf "$work" "$out"   # nothing pending: no folder
    return 0
  fi
  local total; total="$(ls "$work"/*.head | wc -l)"
  local install="$out/install.sql"
  {
    echo "-- $title"
    echo "-- Run in SQLcl or SQL*Plus, connected as $db_user:  @install.sql"
    echo "-- Each file under changes/ is the source file from the repo, unchanged."
    echo "whenever sqlerror exit failure rollback"
    echo "set define off"
    echo "spool install.log"
    echo "begin"
    echo "   if user <> upper('$db_user') then"
    echo "      raise_application_error(-20000, 'Connected as ' || user || ', expected $db_user');"
    echo "   end if;"
    echo "end;"
    echo "/"
  } > "$install"

  # Liquibase creates its tracking tables on first use; keep that SQL if the preview has it.
  if [[ -f "$work/pre.sql" ]] && grep -qi "create table" "$work/pre.sql"; then
    { echo "-- Liquibase tracking tables, first release only."; cat "$work/pre.sql"; } > "$out/tracking/000_liquibase_tables.sql"
    { echo; echo "prompt == Liquibase tracking tables"; echo "@@tracking/000_liquibase_tables.sql"; } >> "$install"
  fi

  local i=0 head changelog id author comment safe track
  for head in "$work"/*.head; do
    i=$((i + 1))
    local nn; nn="$(basename "$head" .head)"
    IFS='|' read -r changelog id author comment < "$head"
    safe="${id//[^A-Za-z0-9._-]/_}"
    track="tracking/${nn}_${safe}.sql"
    { echo; echo "prompt == [$i/$total] $id by $author${comment:+: $comment}"; } >> "$install"
    echo "-- Records changeset $changelog::$id::$author as run." > "$out/$track"

    # The files this changeset runs, from <sqlFile> in its changelog (comments stripped first).
    local files
    files="$(perl -0777 -ne '
      BEGIN { $id = shift }
      s/<!--.*?-->//gs;
      if (/<changeSet\b[^>]*\bid="\Q$id\E"[^>]*>(.*?)<\/changeSet>/s) {
        my $body = $1;
        while ($body =~ /<sqlFile\b([^>]*)>/g) {
          my $a = $1; my ($p) = $a =~ /\bpath="([^"]*)"/;
          print((($a =~ /relativeToChangelogFile="true"/) ? "rel" : "root"), " $p\n");
        }
      }' "$id" "$changelog_dir/$changelog")"

    if [[ -z "$files" ]]; then
      # No file to copy (inline <sql> or another change type): use the SQL Liquibase generated.
      mkdir -p "$out/changes/inline"
      { echo "-- Generated by Liquibase from $changelog::$id. Check PL/SQL units end with a '/'."
        cat "$work/$nn.sql" 2>/dev/null; } > "$out/changes/inline/${nn}_${safe}.sql"
      echo "@@changes/inline/${nn}_${safe}.sql" >> "$install"
      echo "  note  $id has no source file: changes/inline/${nn}_${safe}.sql is Liquibase's SQL" >&2
    fi

    local base path src type dest file ext obj objtype
    while read -r base path; do
      [[ -n "$path" ]] || continue
      if [[ "$base" == "rel" ]]; then src="$(dirname "$changelog_dir/$changelog")/$path"; else src="$changelog_dir/$path"; fi
      src="$(realpath -m "$src")"
      [[ -f "$src" ]] || { echo "Missing source file for $id: $src" >&2; rm -rf "$work"; return 1; }
      type="$(basename "$(dirname "$src")")"
      file="$(basename "$src")"
      dest="changes/$type/$file"
      mkdir -p "$out/changes/$type"
      cp "$src" "$out/$dest"
      echo "@@$dest" >> "$install"

      # PL/SQL created with errors is only a warning in SQL*Plus, so check user_errors explicitly.
      ext="${file##*.}"; obj="${file%.*}"; obj="${obj^^}"; objtype=""
      case "$ext" in
        pks) objtype="PACKAGE" ;; pkb) objtype="PACKAGE BODY" ;;
        tps) objtype="TYPE" ;;    tpb) objtype="TYPE BODY" ;;
        *) case "$type" in
             procedures) objtype="PROCEDURE" ;; functions) objtype="FUNCTION" ;;
             triggers) objtype="TRIGGER" ;;     views) objtype="VIEW" ;;
           esac ;;
      esac
      if [[ -n "$objtype" ]]; then
        cat >> "$out/$track" <<SQL
declare
   l_errors pls_integer;
begin
   select count(*) into l_errors from user_errors where name = '$obj' and type = '$objtype';
   if l_errors > 0 then
      raise_application_error(-20000, '$obj ($objtype) did not compile. See user_errors.');
   end if;
end;
/
SQL
      fi
    done <<< "$files"

    cat "$work/$nn.track" >> "$out/$track" 2>/dev/null || true
    echo "commit;" >> "$out/$track"
    echo "@@$track" >> "$install"
  done

  { echo; echo "prompt == Done: $total change(s) installed and recorded"; echo "spool off"; } >> "$install"
  rm -rf "$work"
}

main() {
  local env_name="${1:-}"
  [[ "$env_name" =~ ^(dev|test|demo|prod)$ ]] || { echo "Usage: $0 <dev|test|demo|prod> [name]" >&2; exit 2; }

  source "$(dirname "${BASH_SOURCE[0]}")/../lib/sqlcl.sh"
  load_env "$env_name"

  local name="${2:-$(git -C "$repo_root" describe --tags --exact-match 2>/dev/null || git -C "$repo_root" rev-parse --short HEAD)}"
  [[ "$name" =~ ^[A-Za-z0-9._-]+$ ]] || { echo "Bad name '$name' (letters, digits, . _ - only)" >&2; exit 2; }

  mkdir -p "$repo_root/dist"
  local out="dist/release_${name}_${env_name}.sql" folder="dist/release_${name}_${env_name}"

  echo "== $env_name ($(target_label)): writing $out =="
  run_sqlcl <<SQL
cd $repo_root_for_sqlcl/database/changelog
lb update-sql -changelog-file master.xml -output-file $repo_root_for_sqlcl/$out -overwrite-output-file
SQL

  [[ -s "$repo_root/$out" ]] || { echo "No file written. See the SQLcl output above." >&2; exit 1; }
  local count; count="$(grep -c '^-- Changeset ' "$repo_root/$out" || true)"
  echo "== Wrote $out ($count changesets) =="

  if [[ "$count" -eq 0 ]]; then
    rm -rf "$repo_root/$folder"
    echo "== Nothing pending, so no install folder =="
    return 0
  fi
  build_release_folder "$repo_root/$out" "$repo_root/database/changelog" "$repo_root/$folder" "${cfg[DB_USER]}" \
    "Release $name for $env_name ($(target_label)), generated $(date '+%Y-%m-%d %H:%M') from commit $(git -C "$repo_root" rev-parse --short HEAD)."
  echo "== Wrote $folder/install.sql and $count change(s) under $folder/ =="
}

# Run main only when executed, so a test can source this file and call build_release_folder.
if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi

# Database source

## Layout & file naming

```
database/schemas/<schema>/<object_type>/<object_name>.<ext>
```

| Object type | Folder | Extension | Deployed as |
|---|---|---|---|
| Table | `tables/` | `.sql` | **Versioned** changeset. The file is reference only (see below) |
| Sequence / Index / Constraint | `sequences/`, `indexes/`, `constraints/` | `.sql` | Versioned. The file is reference only |
| View / MView | `views/`, `materialized_views/` | `.sql` | Repeatable (`CREATE OR REPLACE`) |
| Package spec / body | `packages/` | `.pks` / `.pkb` | Repeatable |
| Type spec / body | `types/` | `.tps` / `.tpb` | Repeatable* |
| Procedure / Function | `procedures/`, `functions/` | `.prc` / `.fnc` | Repeatable |
| Trigger | `triggers/` | `.trg` | Repeatable |
| Synonym / Grant | `synonyms/`, `grants/` | `.sql` | Repeatable (idempotent) |
| Scheduler job | `jobs/` | `.sql` | **Versioned**: create once, change with `set_attribute`. The file is reference only (see below) |

\* Type specs that tables depend on cannot be `CREATE OR REPLACE`d. Treat those as versioned.

- File name = object name in **lower case**: `customer_api.pks`.
- One object per file. Spec and body are separate files.
- Files must be re-runnable in SQLcl (`/` after each PL/SQL unit).

## Versioned objects: reference file plus change

For tables, indexes, sequences and constraints, the file in `schemas/<schema>/<type>/` always shows the
**current** definition, and **no changeset runs it**. What runs is the change, in the release changelog:

| Change | Edit the reference file | Add to `changelog/releases/<version>/` |
|---|---|---|
| New table | `tables/<table>.sql` | a frozen copy at `releases/<version>/tables/<table>.sql`, and a changeset whose `sqlFile` points at that copy |
| New column, constraint, ... | `tables/<table>.sql`, so it shows the change | a changeset with the `ALTER` inline (`<sql>`) |
| New index | `indexes/<index>.sql` | a frozen copy at `releases/<version>/indexes/<index>.sql`, or the `CREATE INDEX` inline |

Every changeset has a `<rollback>` where one is possible.

**Never point a versioned changeset at a file under `schemas/`, and never edit a frozen copy.** Liquibase
stores a checksum of each changeset's SQL, comments included. When that SQL changes after a database
has run it, every later deployment stops with `Validation Failed: ... check sum`. The reference files
change with every table change, so they must not be what a changeset reads.

Repeatable objects (packages, views, triggers, ...) are different: `repeatable.xml` points at the files
under `schemas/` on purpose, so they re-run whenever the file changes.

## Scheduler jobs, one-off scripts and other additions

**Anything that should reach a server is a file in the repo plus a changeset.** Then `deploy.sh` runs it,
`release_sql.sh` lists it, the DBA's `install.sql` includes it, and every environment runs it exactly once.
Nothing is added to a release by hand.

Put PL/SQL (`begin ... end;`) in a file ending with `/`, and point a changeset at it with `endDelimiter="/"`.
Do not write PL/SQL inline in `<sql>`: Liquibase drops the `/` when it writes the release script, so the
DBA's install folder could not run it.

### Scheduler jobs

Do not drop and recreate a job on every change: that loses its run history and can stop a run that is in
progress. Create it once, then change it with `dbms_scheduler.set_attribute`.

| Change | Reference file | Add to `changelog/releases/<version>/` |
|---|---|---|
| New job | `schemas/<schema>/jobs/<job>.sql`, the current `create_job` call | a frozen copy at `jobs/<job>.sql`, and a changeset with a `drop_job` rollback |
| Change a job (schedule, action, enabled, ...) | update `jobs/<job>.sql` so it shows the current definition | a script `jobs/<ticket>_<job>_<what>.sql` that calls `set_attribute`, and a changeset |

The frozen copy, `releases/1.2.0/jobs/purge_audit_job.sql`:

```sql
begin
   dbms_scheduler.create_job(
      job_name        => 'PURGE_AUDIT_JOB',
      job_type        => 'STORED_PROCEDURE',
      job_action      => 'audit_api.purge_old_rows',
      repeat_interval => 'FREQ=DAILY;BYHOUR=2',
      enabled         => true);
end;
/
```

Its changeset, in `releases/1.2.0/changelog.xml`:

```xml
<changeSet id="APP-50-1" author="<git user>" labels="1.2.0">
  <comment>Nightly purge of old audit rows</comment>
  <sqlFile path="jobs/purge_audit_job.sql" relativeToChangelogFile="true"
           endDelimiter="/" splitStatements="true" stripComments="false"/>
  <rollback>
    <sql splitStatements="false">begin dbms_scheduler.drop_job('PURGE_AUDIT_JOB'); end;</sql>
  </rollback>
</changeSet>
```

Wrap PL/SQL in a rollback in `<sql splitStatements="false">`. Without it, Liquibase treats the last `;` as
the end of a statement and cuts it off, so Oracle receives `begin ... end` and the rollback fails with
`ORA-06550`.

A later change, `releases/1.3.0/jobs/APP-61_purge_audit_job_hourly.sql`, with its own changeset pointing at it:

```sql
begin
   dbms_scheduler.set_attribute('PURGE_AUDIT_JOB', 'repeat_interval', 'FREQ=HOURLY');
end;
/
```

Its `<rollback>` puts the previous value back: `set_attribute(..., 'repeat_interval', 'FREQ=DAILY;BYHOUR=2')`.

### One-off scripts: data fixes and migrations

A script that must run once in every environment, such as correcting rows or moving data to a new column:

1. Save it as `releases/<version>/scripts/<ticket>_<what>.sql`, for example `APP-72_fill_employee_email.sql`.
2. Add a changeset in that release's `changelog.xml` with `sqlFile` pointing at it, and a `<rollback>` where
   one is possible. If there is none, write `<rollback/>` and explain why in the pull request.
3. **No `COMMIT` in the script.** Liquibase commits after each changeset, and so does the DBA's
   `install.sql`. A failed script is then rolled back instead of half applied (DDL excepted: Oracle commits
   DDL itself).
4. Make its `WHERE` clauses touch only the rows it means to fix. It runs once per environment, and the data
   in test and production differs.

Like every changeset, a merged script is never edited. To correct it, add a new script and changeset.

### Only for some environments

Liquibase can run a changeset only in some environments (`context="prod"` on the changeset). `deploy.sh`
and `release_sql.sh` do not pass contexts yet, so every changeset runs everywhere. Until they do, avoid
environment-specific changesets, or ask for that support to be added.

### Outside the database

Settings that are not SQL in the schema, such as ORDS settings, web credentials or network and OS changes,
are not deployed by Liquibase. Describe them under **Deployment notes** in the pull request. Secrets never
go in the repo.

## Deployment

`changelog/master.xml` is the single entry point:

```
master.xml
 ├── releases/release_index.xml   -> releases/1.0.0/*.xml  (run once, in order)
 └── repeatable.xml               -> code objects (runOnChange)
```

```bash
sql user/pass@db
SQL> cd database/changelog
SQL> lb update -changelog-file master.xml
```

To add a release, create `releases/<version>/changelog.xml` and include it from `releases/release_index.xml`.

## Multiple schemas
Add `schemas/<other_schema>/` with the same subfolders, plus its own section in the changelogs. Cross-schema grants live in the **grantor's** `grants/` folder.

The scripts do not support this yet: `scripts/deploy/deploy.sh` and `release_sql.sh` connect as one user
(`DB_USER`), so every changeset runs in that one schema. Deploying several schemas needs one changelog and
one connection per schema, run in dependency order (grants first).

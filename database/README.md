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
| Scheduler job | `jobs/` | `.sql` | Repeatable (drop-if-exists + create) |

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

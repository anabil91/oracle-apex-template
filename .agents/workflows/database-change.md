---
description: Make a database change: object file, Liquibase changeset with rollback, tests
---

# Workflow: make a database change

Follow `CONTRIBUTING.md` section 3.

| Change | Do |
|---|---|
| Table, column, index, constraint, sequence | Update the reference DDL in `database/schemas/<schema>/<type>/` and add a changeset in `database/changelog/releases/<version>/` with a `<rollback>`. New object: copy its DDL to `releases/<version>/<type>/` and point `sqlFile` at that copy. Change: put the `ALTER` inline in `<sql>`. Never point a versioned changeset at a file under `database/schemas/` (its checksum would break). Changeset id `<ticket>-<n>`. |
| Package, view, function, procedure, trigger | Edit the file in `database/schemas/<schema>/<type>/` and register new objects in `database/changelog/repeatable.xml`. |
| Reference data | `database/data/reference/` plus a changeset. |

1. Never edit a changeset already on `main`.
2. Destructive DDL (`DROP TABLE`, `DROP COLUMN`, `TRUNCATE`) needs a rollback strategy in the PR description. Ask the user first.
3. Need to try SQL against a database? Write it to `ai_generate/YYYY-MM-DD/` and follow `.agents/rules/agent-safety.md`.
4. Add or update utPLSQL tests (`write-and-run-unit-tests.md`).

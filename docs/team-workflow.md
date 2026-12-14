# Team workflow (no CI yet)

For every developer. Read [CONTRIBUTING.md](../CONTRIBUTING.md) for the details of each step.

## The idea in one minute

- **One shared line of code: `main`.** It always holds everything that is ready.
- **Servers are not branches.** Dev, Test, Demo and Prod each run some version of `main`. Which version is tracked by Liquibase in each database, not by a branch.
- **You never write a release script.** Every database change is a small changeset file in the repo. `deploy.sh` applies the ones an environment has not seen yet.

```
your branch ──PR──► main ──► deploy dev ──► deploy test ──► (tag vX.Y.Z) ──► deploy demo ──► deploy prod
```

## Coming from "a branch per task, the lead merges it into the release"

Most of that stays. You still create one branch per task, commit, and push. What changes is the step between pushing and releasing:

| Before | Now |
|---|---|
| Push the branch and tell the lead | Push the branch and open a **pull request** for it |
| The lead merges branches into a release branch | A reviewer reads the change on the pull request page, comments or approves, then it is merged into `main` |
| Problems show up when branches meet in the release | Each change is reviewed, tested and validated on its own, before it reaches `main` |
| The release branch is the release | `main` is always releasable. A release is a tag on `main` (`v1.2.0`), and `deploy.sh` brings each server up to date |
| Someone assembles the release script | It is generated: `scripts/build/release_sql.sh <env> <version>` |

A **pull request** is a page on GitHub for one branch. It shows the description (from `.github/pull_request_template.md`), every changed line under **Files changed**, the review comments, and the approval. Nobody pushes to `main` directly, the lead included. Everything arrives through a pull request.

The lead still decides what goes in and when to release. They review or assign the pull requests, tag the releases and deploy test, demo and prod.

## Daily flow

1. `git checkout main && git pull`, then `git checkout -b feature/<ticket>-short-name`.
2. Do the work. For the database, follow [database/README.md](../database/README.md): packages and views are edited in place; a table change updates the reference file under `database/schemas/` and adds a changeset with a rollback. For APEX, lock your pages and export (`.agents/workflows/apex-export-and-edit.md`).
3. Add or update utPLSQL tests for any changed package routine.
4. Commit only files related to your ticket, then push: `git push -u origin HEAD`.
5. Open the pull request: Ctrl+click the link `git push` prints (or click **Compare & pull request** on GitHub), fill in the template, **Create pull request**.
6. A reviewer approves. Merge with **squash merge**. Delete the branch.
7. Deploy (below).

## Deploying without CI

Run from Git Bash in the repo root. Put the connection in `environments/<env>.env` (copy the `.example`; the real file is git-ignored). Leave the password empty to be prompted.

```bash
scripts/deploy/deploy.sh test --preview   # what is pending, plus the SQL, changes nothing
scripts/deploy/deploy.sh test             # asks you to type the environment name, then deploys
```

### Releasing through a DBA

Need the release as files, for a DBA or a change ticket? Generate it against the target environment:

```bash
scripts/build/release_sql.sh test v1.2.0
```

It changes nothing and writes two things to `dist/`:

| Output | Use it for |
|---|---|
| `release_v1.2.0_test.sql` | Review: every pending change in one file. Liquibase drops the `/` after PL/SQL units here, so do not run it. |
| `release_v1.2.0_test/install.sql` | Running: the main script calls each source file under `changes/` in order, then a file under `tracking/` that records it in `DATABASECHANGELOG`. |

The DBA runs it in SQLcl or SQL*Plus, connected as the schema owner:

```
SQL> @dist/release_v1.2.0_test/install.sql
```

- Each change is recorded right after it runs, exactly as `lb update` would, so `deploy.sh` and the next generated release skip it.
- A PL/SQL unit that does not compile stops the install before it is recorded. Fix the file and generate a new release: only what is still missing is in it.
- If you fix it by putting back the version that was installed before, Liquibase sees nothing to do, because that version is already recorded. Recompile that file by hand (`@` it), or change it.
- The release is generated for one environment. Generate it again for the next one.

It is generated from the changesets, so you still never write a release script by hand.

| Env | Who deploys | When |
|---|---|---|
| dev | any developer | after the PR is merged |
| test | team lead | after dev looks fine |
| demo | team lead | from a tagged release |
| prod | architecture team | from the same tagged release, after approval |

Always `git checkout main && git pull` first, so you deploy what was reviewed. Deploying a tag instead: `git checkout vX.Y.Z`.

`deploy.sh` deploys the database first, then imports every app in `APEX_APPS`. Export from DEV with `scripts/export/export_apex.sh dev` (see `apex/README.md`).

## Why changes stop getting missed

- `deploy.sh <env> --preview` lists exactly which changesets that database has not run yet. Compare it to the PRs merged since the last deployment.
- Everything merged to `main` is deployed. You do not pick changes one by one.
- Never edit a changeset that was already merged. Add a new one. Liquibase would refuse the changed checksum anyway.

## Releases

1. Make sure `main` is deployed and checked on test.
2. Add the release folder `database/changelog/releases/<version>/` and list it in `release_index.xml` if it is new.
3. Tag it: `git tag vX.Y.Z && git push origin vX.Y.Z`.
4. Deploy that tag to demo, then prod.
5. Hotfix: branch `hotfix/<ticket>` from the prod tag, PR to `main`, tag a patch version.

## Using AI tools

Claude, Gemini and Antigravity all read `AGENTS.md`. Agents may not deploy to test, demo or prod. They prepare SQL under `ai_generate/` for you to review. See `.agents/rules/agent-safety.md`.

## Not automated yet

PR checks (lint, unit tests, AI review) and deployments need a CI system. See `ci/README.md` for the plan. Until then: run the utPLSQL tests yourself (`.agents/workflows/write-and-run-unit-tests.md`) and ask for a human review.

# Demo guide: an APEX feature built by an AI agent, from new app to release

A script to follow while presenting, with the setup you do before it. The demo takes about 40 minutes.
Commands are for Git Bash, run from the repo root. Slides that follow the same order: `docs/demo-slides.pptx`.

**What the audience sees:** the AI agent (Antigravity) creates a new APEX app, then adds two HR pages to it.
The database part (two tables, two packages, 29 unit tests) was prepared earlier and is already on
`main` (pull request #7). The demo then runs the unit tests, a code review, generates the release
script and releases.

Rehearsing? Run [Reset before each rehearsal](#reset-before-each-rehearsal) first, then start at part 1.

| Part | What happens | Time |
|---|---|---|
| [0. Move the repo to the work machine](#0-move-the-repo-to-the-work-machine-the-day-before) | Setup, the day before | — |
| [1. The rules the agent follows](#1-the-rules-the-agent-follows-4-min) | Show `AGENTS.md` and `.agents/` | 4 min |
| [2. Create the app with the agent](#2-create-the-app-with-the-agent-6-min) | New app "HR Portal" from files | 6 min |
| [3. Update the app with the agent](#3-update-the-app-with-the-agent-8-min) | Add the master-detail and tree pages | 8 min |
| [3b. Add a rule and its tests](#3b-add-a-business-rule-and-its-tests-optional-5-min) (optional) | The agent changes a package and writes the utPLSQL tests | 5 min |
| [4. Validate, preview, deploy to dev](#4-validate-preview-deploy-to-dev-5-min) | Check it, then install it on dev | 5 min |
| [5. Unit tests](#5-unit-tests-4-min) | Run the utPLSQL suites | 4 min |
| [6. Code review and pull request](#6-code-review-and-pull-request-5-min) | Agent review, then the PR | 5 min |
| [7. Generate the release script](#7-generate-the-release-script-3-min) | The SQL for the test database, as a file | 3 min |
| [8. Release](#8-release-5-min) | Merge, deploy test, tag, deploy onward | 5 min |

## 0. Move the repo to the work machine (the day before)

Everything the demo needs is on `main`. Do this once on the machine you present from.

### Install the tools

| Tool | Why | Check |
|---|---|---|
| Git for Windows (includes Git Bash) | version control, runs the scripts | `git --version` |
| Java 17 or newer | needed by SQLcl | `java -version` |
| SQLcl 26.1 or newer | deploy, Liquibase, APEX import and validation | `sql -V` |
| `uc-apx` CLI ([United-Codes/uc-apx](https://github.com/United-Codes/uc-apx)) | creates and edits APEX pages as files | `uc-apx version` |
| Antigravity | the AI agent | opens the repo folder |

The work database needs **APEX 26.1 or newer** (APEXlang import) and **utPLSQL v3** (ask the DBA:
`select ut.version() from dual;`). Without utPLSQL, part 5 cannot run.

### Get the repo and connect

```bash
git clone <repo-url> oracle-apex-template && cd oracle-apex-template    # or: git checkout main && git pull
cp environments/dev.env.example environments/dev.env
```

Edit `environments/dev.env` (it is git-ignored and never committed):

| Key | Value at work |
|---|---|
| `SQLCL_CONNECTION` | the saved connection name, for example `work-dev` |
| `DB_USER` | the schema that owns the tables, for example `HR_OWNER` |
| `APEX_WORKSPACE` | your APEX workspace |
| `APEX_SCHEMA` | the parsing schema, usually the same as `DB_USER` |
| `APEX_APPS` | leave empty for now. Part 2 adds the new app |

Save the connection once in SQLcl, so the password never sits in a file:

```bash
sql /nolog
#   SQL> conn -save work-dev -savepwd <user>@<host>:<port>/<service>
#   SQL> exit
```

### Install the prepared database part

```bash
scripts/check_setup.sh                    # every line should say OK
uc-apx skills sync --agent universal      # refresh the agent skills for this uc-apx version
scripts/deploy/deploy.sh dev --preview    # lists the changesets dev has not run yet
scripts/deploy/deploy.sh dev              # creates the tables and compiles the packages
sql -name work-dev
#   SQL> @database/data/test/hr_sample_data.sql
#   SQL> commit;
#   SQL> exit
```

Open the folder in Antigravity and ask it "Which rules do you follow in this repo?". It should answer
from `AGENTS.md`, which `GEMINI.md` imports.

Set up the stand-in test schema too (part 7): `DEMO_TEST`, a saved connection and `environments/test.env`.

On the day, keep three windows open: Antigravity, Git Bash in the repo, and the browser on APEX.

## Reset before each rehearsal

Do this before every dry run and once more the evening before the demo. It removes what the last run
created. The tables, packages, sample data and test packages in dev stay: they are the "prepared earlier" part.

1. **Git:** back to an up-to-date `main`, without the last run's branch and files.
   ```bash
   git checkout main && git pull
   git branch -D feature/APP-3-hr-portal                 # if it exists
   git push origin --delete feature/APP-3-hr-portal      # if you pushed it; close its pull request first
   rm -rf apex/apps/hr-portal dist                       # deployments/ is git-ignored, so it would stay behind
   git status --short                                    # should print nothing
   ```
   If you ran part 3b, dev still has the changed `employee_api` and test package. Put `main`'s versions back:
   ```bash
   scripts/deploy/deploy.sh dev          # sees employee_api changed back and re-runs it
   sql -name work-dev
   #   SQL> @tests/utplsql/install_tests.sql
   #   SQL> exit
   ```
2. **APEX:** App Builder → **HR Portal (200)** → **Delete this Application**.
3. **`environments/dev.env`:** set `APEX_APPS=` to empty. Part 2 adds it back. `check_setup.sh` reports it as empty until then; that is expected.
4. **Test schema**, as SYSTEM, typing the same password as your saved test connection:
   ```bash
   sql system@localhost:1521/FREEPDB1 @scripts/dev/reset_test_schema.sql DEMO_TEST
   ```
5. **Dev data**, only if you changed rows in the browser. As the dev user:
   ```sql
   delete from employees;
   delete from departments;
   @database/data/test/hr_sample_data.sql
   commit;
   ```
6. **Antigravity:** start a new conversation, so it does not remember the last run.

Check the reset, then start at part 1:

```bash
ls apex/apps                                  # only ux-pattern-catalog
scripts/deploy/deploy.sh dev --preview        # "up to date", no app 200
scripts/build/release_sql.sh test check       # 10 changesets
rm -rf dist
```

## 1. The rules the agent follows (4 min)

| Show | What to say |
|---|---|
| `AGENTS.md` | One rule book for every AI tool and for the reviewer. Eight blocking rules: SQL injection, XSS, secrets, missing tests and more. |
| `.agents/rules/agent-safety.md` | The agent may change dev only. Test and production are read-only for it. No secrets, no work on `main`. |
| `.agents/workflows/` | Step-by-step procedures the agent follows: database change, unit tests, APEX edit, review. |
| `.agents/skills/` | The `uc-apx` skills the agent uses to create and edit APEX pages as text files. |

Key message: the agent works under the same written rules as a developer, and a person approves every release.

## 2. Create the app with the agent (6 min)

Start from `main`, which already has the tables, packages and tests:

```bash
git checkout main && git pull
git checkout -b feature/APP-3-hr-portal
```

Prompt for Antigravity:

> Read AGENTS.md and the getting-started skill in .agents/skills. Create a new APEX app with
> `uc-apx create app --app-dir apex/apps --id 200 --name "HR Portal"`, then run
> `uc-apx validate --app-dir apex/apps/hr-portal --official` and show me the result.
> Do not commit the `deployments/` folder.

What to point at:

- `apex/apps/hr-portal/` now holds the app as readable files: a home page, a login page, the theme and navigation.
- `deployments/` holds the app's checksum salt. It is git-ignored, so it never reaches the repo.

Register the app for this environment by adding it to `APEX_APPS` in `environments/dev.env`.
If your work app id differs from 200, use it in both places:

```
APEX_APPS=200:hr-portal
```

## 3. Update the app with the agent (8 min)

Prompt for Antigravity:

> In apex/apps/hr-portal, using the uc-apx skills:
> 1. Add page 10 "Departments and Employees": an editable interactive grid on DEPARTMENTS and,
>    below it, an editable interactive grid on EMPLOYEES that shows the selected department's employees.
>    Each grid saves through one call: `department_api.apply_row_change` and `employee_api.apply_row_change`.
> 2. Add page 20 "Employee Tree": a tree of EMPLOYEES by MANAGER_ID.
> 3. Add both pages to the navigation menu and the breadcrumb.
>
> Use pages 600 and 610 in apex/apps/ux-pattern-catalog as the reference for structure and property
> names. Keep the PL/SQL in the pages to the single package call. Run `uc-apx validate --official`
> after each page and fix anything it reports.

What to point at while it works:

- It scaffolds with `uc-apx create ...` commands instead of writing files from scratch.
- When validation fails, it reads the error and fixes it. That loop is the point: the check is automatic.
- The page files read like a description: open `pages/p00010-*.apx` and find the save process, one line calling the package.

Show the size of the change:

```bash
git status --short
git diff --stat
```

## 3b. Add a business rule and its tests (optional, 5 min)

The agent changes a package and writes its unit tests, following the same written instructions a developer
follows. Rehearse it at least once: it is the step where the agent's output varies most.

First show the instructions it will follow: `.agents/workflows/write-and-run-unit-tests.md` (where the test
package goes, the annotations, what to cover, no reliance on existing rows) and blocking rule 5 in `AGENTS.md`.

Prompt for Antigravity:

> Add a rule to employee_api: the hire date cannot be in the future. Declare a new named exception
> `e_invalid_hire_date` (-20024) in the spec and raise it in create_employee and update_employee.
> Add the utPLSQL tests for it in test_employee_api. Follow .agents/workflows/database-change.md and
> .agents/workflows/write-and-run-unit-tests.md. Do not install or run anything; I will do that in part 5.

What to point at:

- It changes the package files in place under `database/schemas/app_owner/packages/`. They are
  repeatable, so no new changeset is needed: Liquibase re-runs a package whenever its file changes.
- The new tests follow the existing style: a `--%test(...)` line in plain English, `--%throws(...)`
  for the exception, data created inside the test.
- `git diff --stat` now shows the package and test files next to the pages.

Effect on the next parts: the preview in part 4 lists `employee_api.pks` and `employee_api.pkb` as pending,
part 5 reports more than 38 tests, and the review in part 6 has PL/SQL to check, including rule 5.

## 4. Validate, preview, deploy to dev (5 min)

```bash
uc-apx validate --app-dir apex/apps/hr-portal --official
scripts/deploy/deploy.sh dev --preview
scripts/deploy/deploy.sh dev
```

What to say:

1. **Validate** checks the files against Oracle's own APEXlang schema, without a database.
2. **Preview** lists the changesets dev has not run and validates every app. It changes nothing.
   Without part 3b it says "up to date": the tables and packages went in earlier. With 3b it lists
   `employee_api.pks` and `employee_api.pkb`.
3. **Deploy** runs the database changes first, then imports the apps, because pages depend on tables and packages.

In the browser, open app 200 and log in:

1. **Departments and Employees**: select a department and its employees appear below.
2. Add an employee, pick a manager, save.
3. Break a rule: enter a negative salary, or delete a department that still has employees.
   The error message comes from the package, not from the page. With part 3b, also try a hire date next year.
4. **Employee Tree**: the new employee appears under their manager.

## 5. Unit tests (4 min)

```bash
sql -name work-dev
#   SQL> @tests/utplsql/install_tests.sql
#   SQL> @tests/utplsql/run_tests.sql
```

Expected end of the report: `38 tests, 0 failed, 0 errored`. 29 of them cover the two new packages.
With part 3b there are more, and the new ones appear under `employee_api` in the report.
If one of the new tests fails, show it, then ask the agent to fix the cause. A failed run closes the SQLcl
session: run `scripts/deploy/deploy.sh dev` if the fix changed the package, reconnect, and run
`install_tests.sql` and `run_tests.sql` again.

What to point at:

- `tests/utplsql/app_owner/test_employee_api.pks`: one test per behaviour, named in plain English.
- Tests create their own data and leave nothing behind (utPLSQL rolls back after each test).
- A failing test makes `run_tests.sql` exit with an error, so a script or a pipeline can stop on it.
- `AGENTS.md` blocking rule 5: a changed package without a matching test change fails review.

## 6. Code review and pull request (5 min)

Prompt for Antigravity:

> Review this branch against main following .agents/workflows/review-changes.md.
> Group findings by file with [BLOCKING] or [WARNING], cite file:line, and end with a one-line verdict.

Then commit and push:

```bash
git add apex/apps/hr-portal
git commit -m "APP-3: HR Portal app with department and employee pages"
git push -u origin HEAD
```

Open the pull request in the browser: `git push` prints a link
(`https://github.com/<owner>/<repo>/pull/new/<branch>`). Ctrl+click it, or open the repo on GitHub
and click **Compare & pull request**. Fill in the title and description, then **Create pull request**.
Show the audience the **Files changed** tab.

What to say: the agent's review uses the same rules as the human reviewer. CODEOWNERS requests the
reviewers, a person approves, and the change is merged with a squash merge.

**Merge now or not?** Steps 7 and 8 normally run on `main`, after the merge. A merge needs an approval
from someone else, so decide before the demo:

- **A colleague approves live:** merge, then follow steps 7 and 8 as written.
- **No approval during the demo:** leave the PR open and run steps 7 and 8 on the feature branch.
  Say "in real life this runs on `main` after the merge", and skip the tag.

## 7. Generate the release script (3 min)

The release script is generated, not written. It is the exact SQL the test database has not run yet.
It needs `environments/test.env`, set up the same way as `dev.env` with a saved test connection.

With only one local database, a second schema (for example `DEMO_TEST`) can stand in for test.
In that case leave `APEX_APPS=` empty in `test.env`: APEX app ids are unique across the whole database,
so importing app 200 for "test" would replace your dev app 200. Recreate the schema empty after each
rehearsal, or step 7 shows nothing pending. As SYSTEM, the first time and before every rehearsal:

```bash
sql system@localhost:1521/FREEPDB1 @scripts/dev/reset_test_schema.sql DEMO_TEST
```

It only accepts names ending in `_TEST`, shows where you are connected, and asks you to type the name again
before it drops anything. Use the same password each time, so your saved connection keeps working.

```bash
git checkout main && git pull             # after the merge; otherwise stay on the feature branch
scripts/build/release_sql.sh test v1.1.0
```

This writes `dist/release_v1.1.0_test.sql`. Open it and point at:

- each changeset with its id and author (`APP-2-1`, `APP-2-2`, ...);
- the table DDL and the package code, in the order they will run;
- the `DATABASECHANGELOG` inserts, which make each database remember what it has run, so nothing runs twice.

It changes nothing on test. Attach it to the change ticket for review.

Next to it is the folder a DBA can run, `dist/release_v1.1.0_test/`. Open `install.sql` and point at:

- one `@@changes/...` line per source file: the reviewed files from the repo, unchanged;
- one `@@tracking/...` line after each, which records that change so nothing runs twice.

The APEX apps are not in either: `deploy.sh` imports them from `apex/apps/`.
See "Releasing through a DBA" in [team-workflow.md](team-workflow.md).

## 8. Release (5 min)

Done by a person, not the agent. The script asks you to type the environment name before it changes anything.

```bash
git checkout main && git pull             # after the merge; otherwise stay on the feature branch
scripts/deploy/deploy.sh test --preview
scripts/deploy/deploy.sh test
git tag v1.1.0 && git push origin v1.1.0  # on main only; skip it if the PR is not merged
```

Then, from the tag, deploy demo and production:

```bash
git checkout v1.1.0
scripts/deploy/deploy.sh demo
scripts/deploy/deploy.sh prod             # architecture team, after approval
```

| Env | Who deploys | When |
|---|---|---|
| dev | any developer, or the agent | while building, and after merge |
| test | team lead | after dev looks fine |
| demo | team lead | from a tag |
| prod | architecture team | from the same tag, after approval |

## Questions you are likely to get

| Question | Answer |
|---|---|
| Can the agent touch production? | No. The safety rules make test and production read-only for agents, and `deploy.sh` asks a person to type the environment name. |
| What stops bad code from being merged? | The blocking rules in `AGENTS.md`, the unit tests, the validation, and a required human approval. |
| Do we still use Page Designer? | Yes. Change the page in the Builder, run `scripts/export/export_apex.sh dev <app id>`, and commit only your pages. Don't mix both ways on the same page at the same time. |
| What if two developers change the same app? | Each page is its own file, so conflicts are rare and small. Short-lived branches keep them that way. |
| Who writes the release script? | Nobody. `release_sql.sh` generates it from the changesets, and Liquibase records what each database has run. |
| Does this only work with Antigravity? | No. The rules live in `AGENTS.md` and `.agents/`, which Claude Code, Gemini and Antigravity all read. |
| Is there a CI pipeline? | Not yet. The plan is in `.github/workflows/README.md`. Today the same scripts are run by hand. |

## If something goes wrong

| Problem | What to do |
|---|---|
| `deploy.sh` stops with "Connected as ..., expected ..." | `DB_USER` in `dev.env` does not match the saved connection's user. |
| `Bad APEX_APPS entry` | Use `<id>:<folder>`, for example `200:hr-portal`. The folder must exist under `apex/apps/`. |
| Validate reports `INVALID_PROPERTY` or `PLUGIN_NOT_FOUND` | Ask the agent to compare with pages 600 and 610 and fix it. This is the check doing its job. |
| `PLS-00201: identifier 'UT' must be declared` | utPLSQL is not installed or not granted to the schema. Ask the DBA. |
| A unit test fails | Show it. A failing test caught before merge is part of the story. |
| The agent writes `.apx` by hand instead of using the skills | Run `uc-apx skills sync --agent universal`, reopen the folder and point it at `.agents/skills/getting-started`. |
| The agent gets stuck on page 10 | Fall back: `git stash -u && git checkout rehearsal/APP-3-hr-portal` (a finished app 200 from a rehearsal) and continue at part 4. Or show pages 600 and 610 of app 100. |
| `gh: command not found` | Not needed. Open the pull request from the link `git push` prints (part 6). |
| `release_sql.sh: No such file or directory` | Your clone is older than pull request #7. Run `git checkout main && git pull`. |
| `apex import` asks for a deployment file | `deployments/` is git-ignored, so a fresh clone does not have it for existing apps. Apps created with `uc-apx create app` write their own. |

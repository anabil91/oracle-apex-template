# Demo script: what to say and do

Read the **Say** lines aloud and run the **Do** steps. About 40 minutes, plus questions.
Commands, prompts and setup details are in [demo-guide.md](demo-guide.md); the slides are `docs/demo-slides.pptx`.

Before you start: you ran "Reset before each rehearsal" in the guide, you are on an up-to-date `main`,
Antigravity has a **new conversation** open, Git Bash is in the repo, and the browser is logged in to APEX.

---

## Opening (slides 1 to 3, 3 min)

**Do:** show slide 1.

**Say:**
> Today I want to show you how an AI agent can build an APEX feature for us, from the first prompt to a release,
> and why we can trust what it produces.
>
> The short version is on this slide: the agent builds, the rules check, and people release.

**Do:** slide 2.

**Say:**
> Four ideas before we start.
> One: everything lives in the repo. Tables, packages, tests, and the APEX pages themselves are files in git.
> Two: the agent follows written rules, the same rules a reviewer uses.
> Three: every change takes one path. Branch, build, test, review, pull request, deploy.
> And four: people release. The agent can only change our dev database. Test and production are deployed by a person.

**Do:** slide 3.

**Say:**
> Here's the plan: eight steps. In steps two to six the agent builds and checks, on dev only.
> In steps seven and eight, I take over and release it.
>
> To keep this short, I prepared the database part yesterday: two tables, departments and employees,
> two PL/SQL packages with the business rules, and 29 unit tests. Today the agent builds the application on top of them.

---

## Step 1: the rules (slide 4, 4 min)

**Do:** open `AGENTS.md` in Antigravity.

**Say:**
> This file is the rule book. Every AI tool we use reads it, and so does the reviewer.
> These are the eight blocking rules: SQL injection, cross-site scripting, secrets in files, missing unit tests, and so on.
> If a change breaks one of them, it doesn't get merged, whoever wrote it, a person or the agent.

**Do:** open `.agents/rules/agent-safety.md`.

**Say:**
> This one says what the agent may not do. It may change dev, nothing else.
> Test and production are read-only for it. No passwords in files, and no work directly on main.

**Do:** expand `.agents/workflows/` and `.agents/skills/` in the file tree.

**Say:**
> The workflows are step-by-step procedures: how to make a database change, how to write tests, how to review.
> The skills teach the agent to edit APEX pages as text files with a tool called uc-apx, instead of guessing.

---

## Step 2: create the app (slide 5, 6 min)

**Do:**

```bash
git checkout -b feature/APP-3-hr-portal
```

**Say:**
> Every piece of work starts on its own branch. Now I'll ask the agent for a new application.

**Do:** paste the prompt from part 2 of the guide into Antigravity:

> Read AGENTS.md and the getting-started skill in .agents/skills. Create a new APEX app with
> `uc-apx create app --app-dir apex/apps --id 200 --name "HR Portal"`, then run
> `uc-apx validate --app-dir apex/apps/hr-portal --official` and show me the result.
> Do not commit the `deployments/` folder.

**Say, while it runs:**
> Notice that the app is created as plain files. No clicking in the Builder.
> And the last thing it does is validate those files against Oracle's own APEX schema, without even touching a database.

**Do:** when it finishes, open `apex/apps/hr-portal/pages/p00001-home.apx`.

**Say:**
> This is a page. It reads almost like a description. That's what goes into git, and what a reviewer reads.
> There's a deployments folder too. It holds a secret key for the app, so git ignores it. It never leaves this laptop.

**Do:** in `environments/dev.env`, set `APEX_APPS=200:hr-portal` and save.

**Say:**
> This one line tells our deploy script that app 200 belongs to this environment.

---

## Step 3: update the app (slide 6, 8 min)

**Do:** paste the prompt from part 3 of the guide:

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

**Say, while it works** (this takes a few minutes; use these as needed):
> I asked for two pages: a master-detail page with departments and their employees, and a tree of who reports to whom.
>
> Look at what it's running: uc-apx create commands. It's scaffolding with a tool, not writing pages from memory.
>
> One rule I gave it: the page may only call the package. No business logic in APEX.
> The rules live in PL/SQL, where they're tested and reviewed.

**If validation fails and the agent fixes it, say:**
> And there it is: validation caught a mistake, and the agent read the error and fixed it.
> That loop is the point. The check doesn't depend on anyone remembering to do it.

**Do:** when it finishes, open `pages/p00010-*.apx` and find the save process.

**Say:**
> Here is the save for the grid: one line calling the package. That's all the PL/SQL on this page.

**Do:**

```bash
git status --short
git diff --stat
```

**Say:**
> And this is the whole change: a few readable files. Small enough to review.

**If the agent gets stuck, say:**
> Let's not wait for it. I ran this yesterday, and here's the result.

**Do (fallback only):** set the agent's unfinished files aside, switch to yesterday's result, and continue at step 4:

```bash
git stash -u
git checkout rehearsal/APP-3-hr-portal
```

---

## Step 3b, optional: a new rule and its tests (5 min)

Skip this step if you are short of time. The rest of the script works either way.

**Do:** open `.agents/workflows/write-and-run-unit-tests.md`.

**Say:**
> I don't tell the agent how to write tests. It follows this file: where the test package goes,
> what every test must cover, and that tests create their own data. It's the same file you'd follow.
> And our rule book says a package change without a test doesn't get merged.

**Do:** paste into Antigravity:

> Add a rule to employee_api: the hire date cannot be in the future. Declare a new named exception
> `e_invalid_hire_date` (-20024) in the spec and raise it in create_employee and update_employee.
> Add the utPLSQL tests for it in test_employee_api. Follow .agents/workflows/database-change.md and
> .agents/workflows/write-and-run-unit-tests.md. Do not install or run anything; I will do that in part 5.

**Say, while it works:**
> A new business rule: no hire dates in the future. It goes in the package, where every rule lives,
> and the tests come with it, in the same change.

**Do:** when it finishes, open `tests/utplsql/app_owner/test_employee_api.pks` and find the new tests.

**Say:**
> Here are the new tests, in the same style as the others: plain-English names,
> and the exception each one expects. We'll run them in a few minutes.

---

## Step 4: validate, preview, deploy (slides 7 and 8, 5 min)

**Do:**

```bash
uc-apx validate --app-dir apex/apps/hr-portal --official
```

**Say:**
> First, the same check again, on everything: "Validation successful".

**Do:**

```bash
scripts/deploy/deploy.sh dev --preview
```

**Say:**
> Preview shows what a deployment would do, and changes nothing.
> The database says "up to date", because the tables and packages went in yesterday. This change is only APEX.
> At the end it validates app 200 once more.

**If you did step 3b, say instead:**
> Preview shows what a deployment would do, and changes nothing.
> It found two changes: the employee_api package, spec and body, because the agent changed those files.
> Nobody wrote a script for that. The package file changed, so it gets deployed.

**Do:**

```bash
scripts/deploy/deploy.sh dev
```

**Say:**
> Now for real. It always does the database first, then the apps, because pages depend on tables and packages.

**Do:** in the browser, open app 200 and log in. Go to **Departments and Employees**.

**Say and do, one by one:**
> I select Engineering, and its employees appear below.
>
> I add a new employee in Engineering, pick Nour Said as the manager, and save.
>
> Now let me break a rule. I give someone a negative salary and save.

**Do:** wait for the error, then point at it.

**Say:**
> "Salary cannot be negative." That message comes from the package, not the page.
> So the same rule protects us whatever calls it: this page, another app, or a script.
>
> One more: I try to delete the Sales department, which still has people in it.

**Do:** delete Sales and save. The error says the department still has employees.

**Say:**
> Blocked again, by the package.

**If you did step 3b, do:** give an employee a hire date next year and save.

**Say:**
> And the rule the agent added ten minutes ago is already protecting us.

**Do:** open **Employee Tree**.

**Say:**
> And here's the reporting structure. Our new employee sits under Nour Said.

---

## Step 5: unit tests (slide 9, 4 min)

**Do:**

```bash
sql -name local-26ai-demo
```

```sql
@tests/utplsql/install_tests.sql
@tests/utplsql/run_tests.sql
```

**Say, while it runs:**
> These are utPLSQL tests. One test per rule, named in plain English.

**Do:** scroll to the end: `38 tests, 0 failed, 0 errored`.

**Say:**
> 38 tests, none failed. 29 of them cover the two new packages.

**If you did step 3b, say instead:**
> All passing, and there are more than 38 now: these new ones under employee_api are the tests
> the agent wrote for the hire-date rule.

**If one of the new tests fails, say:**
> One failed. That's exactly what tests are for: it was caught here, not in production.

**Do (only if a test failed):** ask Antigravity to fix the cause. A failed run closes the SQLcl session, so:

```bash
scripts/deploy/deploy.sh dev          # only if the fix changed the package
sql -name local-26ai-demo
```

```sql
@tests/utplsql/install_tests.sql
@tests/utplsql/run_tests.sql
```

**Say, either way:**
> Each test creates its own data and rolls it back, so nothing is left behind.
> And if a test fails, the script exits with an error, so a pipeline can stop on it.
> Our rule book says a package change without a test change doesn't get merged.

**Do:** type `exit`.

---

## Step 6: review and pull request (slide 10, 5 min)

**Do:** paste into Antigravity:

> Review this branch against main following .agents/workflows/review-changes.md.
> Group findings by file with [BLOCKING] or [WARNING], cite file:line, and end with a one-line verdict.

**Say, while it runs:**
> Now I ask the agent to review the work, against the same eight rules a human reviewer uses.

**Do:** read the verdict and one finding aloud, if there is one.

**Say:**
> The agent's review doesn't replace a person. It means the person starts with a clean change.

**Do:**

```bash
git add apex/apps/hr-portal
git commit -m "APP-3: HR Portal app with department and employee pages"
git push -u origin HEAD
```

**Do:** Ctrl+click the link that `git push` prints. Click **Create pull request**, then open **Files changed**.

**Say:**
> This is the pull request. GitHub asks the right reviewers, and someone has to approve before it reaches main.
>
> For us, very little changes. We still work on one branch per task, and we still push it.
> What's new is this page. Before, the branch went to the team lead, who merged it into the release
> and found any problems at that point. Now every branch gets its own page:
> the changes, the checklist, the review comments, and the approval, all in one place, before it reaches main.
> The lead still decides what goes in and when we release. They just see each change clearly first.
>
> For today I'll leave it open, and run the release steps from this branch.
> In real life they run from main, after the merge.

---

## Step 7: the release script (slide 11, 3 min)

**Do:**

```bash
scripts/build/release_sql.sh test v1.1.0
```

**Say:**
> Who writes the release script? Nobody. It's generated.
> It asks the test database what it hasn't run yet, and writes exactly that SQL to a file. It changes nothing.

**Do:**

```bash
grep -n "^-- Changeset" dist/release_v1.1.0_test.sql
```

**Say:**
> This is the table of contents: ten changes, in the order they'll run.
> Each line is a reviewed file in the repo, with its ticket number and author.

**Do:** open `dist/release_v1.1.0_test.sql` from the file tree. Ctrl+F `APP-2-2`.

**Say:**
> Here's the employees table, and right after it, an insert into DATABASECHANGELOG.
> That's how each database remembers what it has run, so nothing ever runs twice.
>
> This file goes on the change ticket, so everyone can see exactly what will happen.

**Do:** open `dist/release_v1.1.0_test/install.sql`.

**Say:**
> And this folder is the same release, ready for a DBA to run. One main script.
> Each line calls one file: the table, the index, the package, exactly as reviewed in the repo.
> After each one it records the change, so our deploy script won't run it again.
> A DBA can run this by hand, or we run the deploy script. Same changes either way.

---

## Step 8: release (slide 12, 5 min)

**Do:**

```bash
scripts/deploy/deploy.sh test
```

**Say, at the prompt:**
> For test and production, the script stops and asks me to type the environment name.
> It's a deliberate pause, and the agent never gets this far: test is read-only for it.

**Do:** type `test` and press Enter. Let it finish.

**Say:**
> Done. Now watch what happens if I generate the release script again.

**Do:**

```bash
scripts/build/release_sql.sh test after-deploy
```

**Say:**
> Zero changesets. Test remembers what it has run.
> From here, a tag on main marks the release, and demo and production are deployed from that same tag, by the people who own them.

---

## Close (slide 14, 1 min)

**Say:**
> So, to sum up: the agent builds, in files, on dev only.
> The rules check: validation, unit tests and review, on every change.
> And people release.
>
> Everything I showed is in the repo. The step-by-step guide is docs/demo-guide.md, if you want to try it yourself.
>
> Questions?

---

## Answers to likely questions (slide 13)

| If they ask | Say |
|---|---|
| Can the agent touch production? | No. It's read-only on test and production, and the deploy script asks a person to type the environment name. |
| What stops bad code from getting in? | The blocking rules, validation, unit tests, and a required human approval on every pull request. |
| Do we stop using Page Designer? | No. You can still build in the Builder, export with export_apex.sh, and commit only your pages. Just don't mix both ways on the same page at the same time. |
| What if two of us change the same app? | Each page is its own file, so conflicts are rare and small. Short-lived branches keep them that way. |
| Can the DBA run the release directly? | Yes. Next to the review file there is a folder with install.sql, which runs the real source files in order and records each change, so deploy.sh skips them later. |
| Does this only work with Antigravity? | No. The rules are plain files that Claude, Gemini and Antigravity all read. |
| Is there a pipeline that does this automatically? | Not yet. It's planned. Today we run the same scripts by hand. |
| What happens if the agent makes a mistake? | The same as when we do: validation, tests or review catch it before it's merged. You saw validation do exactly that. |

# Setup on another machine

For the local Docker database `local-26ai`, the same one the HR Portal demo used. Run everything in
**Git Bash** from the repo root. Allow 20 minutes the first time.

**This does not touch the company 19c database**, and it cannot be installed there: two tables use `VECTOR` columns.

## Before you start

- Docker is running, with the containers `local-26ai` and `local-26ai-ords`.
- `environments/dev.env` works, as in the last demo. The commands below assume the SQLcl connection `local-26ai-demo`.
- A **Gemini API key**. A Gemini subscription (the chat app) does not necessarily include one. Create it at
  <https://aistudio.google.com/apikey>, or ask whoever manages the company's Google account.
- Ask whether the company network allows the database container to reach `generativelanguage.googleapis.com`.

> On Google's unpaid API tier, Google may use what you send to improve its products. Use a project with billing for
> anything real. The demo contains invented data only.

## 1. Get the code

```bash
git fetch && git checkout feature/APP-4-clinic-ai-assistant     # or main, once it is merged
```

## 2. Install the Oracle AI packages (DBA step)

```bash
scripts/setup/install_dbms_cloud.sh          # container local-26ai, database FREEPDB1, schema DEMO
```

It installs `DBMS_CLOUD` if missing, creates a certificate wallet, and lets the `DEMO` schema call two hosts:
Gemini and Oracle's download site. It asks for no password and is safe to run twice.
Other names: `scripts/setup/install_dbms_cloud.sh <container> <pdb> <schema>`.

Check it:

```bash
sql -name local-26ai-demo
#   SQL> select object_name, status from all_objects where object_name like 'DBMS_CLOUD_AI' and object_type = 'PACKAGE';
```

One row with `VALID` means it worked.

## 3. Load the embedding model (80 MB download)

```bash
sql -name local-26ai-demo @scripts/setup/load_embedding_model.sql
```

Expect `CLINIC_EMBED loaded, 117 MB` and `DIMENSIONS 384`.

## 4. Deploy the tables, packages and app

Add the app to `APEX_APPS` in `environments/dev.env`, next to what is already there:

```
APEX_APPS=200:hr-portal,300:clinic-assistant
```

`deploy.sh` imports **every** app in that list over the copy in your database. Leave out any app you changed in
the APEX Builder and have not exported.

```bash
scripts/deploy/deploy.sh dev --preview       # shows release 1.2.0 and the new packages
scripts/deploy/deploy.sh dev
```

## 5. Load the invented data

```bash
sql -name local-26ai-demo
#   SQL> @database/data/test/clinic_sample_data.sql
#   SQL> commit;
#   SQL> exit
```

Expect 40 patients, 28 visits with a vector and 6 guides with a vector. Dates are relative to the day you load it.
To refresh them, empty the tables first (see [Start over](#start-over)).

## 6. Connect Gemini

```bash
sql -name local-26ai-demo @scripts/setup/create_ai_profiles.sql
```

It asks for the key (hidden) and the model, stores the key encrypted in the database, and asks Gemini to say hello.
Expect `Gemini answered: ready`. Run it again any time to change the key or the model.
If the model name is no longer offered, pick a current one from <https://ai.google.dev/gemini-api/docs/models>.

## 7. Check everything

```bash
sql -name local-26ai-demo @tests/utplsql/install_tests.sql       # then type: exit
sql -name local-26ai-demo @tests/utplsql/run_tests.sql           # 89 tests, 0 failed
```

The tests never call Gemini. Check that part by hand in the app, <http://localhost:8181/ords/r/demo/clinic-assistant/home>
(sign in with your APEX workspace user), with the first four questions of the [demo script](04-demo-script.md).

## When something goes wrong

The assistant shows users a friendly message only. The real error is in the log:

```sql
select created_on, question, intent, error_message, generated_sql
  from ai_request_log
 order by log_id desc
 fetch first 5 rows only;
```

| Error | Meaning | Fix |
|---|---|---|
| `ORA-20046 Profile CLINIC_CHAT does not exist` | Gemini is not connected yet | Step 6 |
| `ORA-20400 ... API key not valid` | The key is wrong | Step 6 again |
| `ORA-20401 Authorization failed` | Usually a missing network rule, not a password | Step 2 again |
| `ORA-20404` | The model name does not exist | Step 6 with another model |
| `ORA-20429` | Too many requests for the key's quota | Wait a minute, or use a key with billing |
| `ORA-29024`, or "certificate validation failure" | The company network replaces certificates with its own | Ask IT for the company root certificate and add it to the wallet with `orapki wallet add` |
| `ORA-24247` | Network access denied by the database | Step 2 with the right schema name |
| `ORA-40284 model does not exist` | The embedding model is not loaded | Step 3 |

**No internet, or Gemini is blocked?** The "Search by Meaning" page still works. It runs entirely in the database.

## Start over

Deletes all clinic data, including appointments booked during a rehearsal. Then do step 5 again.

```sql
delete from ai_pending_actions;
delete from ai_request_log;
delete from appointments;
delete from visits;
delete from care_guides;
delete from procedures;
delete from doctors;
delete from patients;
commit;
```

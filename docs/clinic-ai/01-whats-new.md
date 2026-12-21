# What the newer database gives us

Facts checked against Oracle documentation in December 2026. Links are at the end.

## The honest summary

Our database is **19.32**. Oracle supports `DBMS_CLOUD` from 19.30, so a basic assistant (chat, and questions
turned into SQL) is possible on 19c today after a DBA installs the packages.

What 19c does not have is the **`VECTOR` data type**, which arrived with 26ai. That is what search by meaning
and answers from our own documents are built on. Without it we would need a second, separate vector database,
copy our data there, keep it in sync, and secure it again.

> The case for upgrading is not "19c cannot do AI". It is "26ai can search our data by meaning, inside the
> database, under the security rules we already have".

| Capability | 19.32 | 26ai | Used in the app |
|---|---|---|---|
| Chat with a model from PL/SQL (`DBMS_CLOUD_AI`) | Yes, after installing `DBMS_CLOUD` | Yes, after installing `DBMS_CLOUD` | Planning each question |
| Question to SQL (`showsql`) | Yes, same condition | Yes | "How many appointments...?" |
| `VECTOR` column type | **No** | **Yes** | `visits.note_embedding`, `care_guides.guide_embedding` |
| Run an embedding model inside the database (ONNX) | **No** | **Yes** | `CLINIC_EMBED` |
| Search by meaning in plain SQL (`VECTOR_DISTANCE`) | **No** | **Yes** | Search by Meaning page |
| Answers from our documents, all in the database (RAG) | **No** | **Yes** | "Can a patient eat before an MRI?" |

Both releases need the DBA step. Upgrading alone does not install `DBMS_CLOUD`.

## The APIs, one at a time

### 1. `DBMS_CLOUD_AI.CREATE_PROFILE`: which model, and what it may know

```sql
begin
   dbms_cloud_ai.create_profile('CLINIC_DATA', '{
      "provider": "google",
      "credential_name": "CLINIC_GEMINI_CRED",
      "model": "gemini-3.5-flash-lite",
      "object_list": [{"owner": "DEMO", "name": "AI_APPOINTMENTS_V"}],
      "enforce_object_list": true,
      "comments": true
   }');
end;
```

Changing the provider (OpenAI, Azure, OCI, Anthropic, Cohere, AWS and others) is a change to the profile, not to the
app. `"comments": true` sends the column comments, so good comments give better SQL.

### 2. `DBMS_CLOUD_AI.GENERATE`: ask

| `action` | What it does | Sends table rows to the provider? |
|---|---|---|
| `chat` | Plain conversation | Only what you put in the prompt |
| `showsql` | Returns the SQL for a question | **No**, only the question and the view definitions |
| `runsql` | Returns the result of that SQL | No, but you cannot check the SQL before it runs |
| `narrate` | Runs the SQL and describes the result in words | **Yes**, the result goes to the provider |

This app uses `chat` and `showsql`. For a clinic, `narrate` would send patient rows to Google.

### 3. `VECTOR`: a column that stores meaning (26ai)

```sql
create table visits (
   ...
   clinical_note   varchar2(2000 char),
   note_embedding  vector(384, float32)
);
```

An embedding model turns text into 384 numbers. Texts with similar meaning get similar numbers.

### 4. `DBMS_VECTOR.LOAD_ONNX_MODEL`: the model runs in the database (26ai)

```sql
select vector_embedding(clinic_embed using 'query: heart racing' as data);
```

No API key, no internet and no cost per call. The app uses Oracle's ready-made multilingual model.

### 5. `VECTOR_DISTANCE`: search by meaning in SQL (26ai)

```sql
select reason, clinical_note
  from visits
 order by vector_distance(note_embedding, clinic_search.embed('sugar disease'), cosine)
 fetch first 5 rows only;
```

It is ordinary SQL, so joins, `where` clauses, grants and backups work as always. This query finds
"Polyuria and polydipsia ... Type 2 diabetes". A `LIKE` search for the same words finds nothing.

For large tables, 26ai also has vector indexes (`create vector index`). The demo has 28 notes and needs none.

## In the package too, not used here

- `DBMS_CLOUD_AI.CREATE_CONVERSATION`: Oracle keeps the chat history. The app keeps its own one-line summary instead.
- `DBMS_CLOUD_AI_AGENT`: agents, tasks and tools defined in the database.
- `DBMS_CLOUD_AI.SUMMARIZE` and `TRANSLATE`.
- APEX 26.1 and later have their own AI agents and tools as shared components, with no `DBMS_CLOUD` needed.
  APEX 26.1 runs on 19.18 and later, so this part does not depend on the database upgrade.

## Questions the team will ask

**Can we get 26ai on our own servers?** Enterprise Edition for Linux x86-64 has been generally available since January
2026 (23.26.1). Check our operating system before planning: other platforms were not announced at that time.

**Is 19c about to lose support?** No. Press reports put Premier Support for 19c at the end of 2029. Confirm on
My Oracle Support before quoting it.

## Sources

- [19c Select AI PL/SQL packages](https://docs.oracle.com/en/database/oracle/oracle-database/19/selai/select-ai-pl-sql-package.html): installing `DBMS_CLOUD` on 19.30 and later
- [26ai AI Vector Search overview](https://docs.oracle.com/en/database/oracle/oracle-database/26/vecse/overview-ai-vector-search.html): "The VECTOR data type is introduced with the release of Oracle AI Database 26ai"
- [26ai new features, general](https://docs.oracle.com/en/database/oracle/oracle-database/26/nfcoa/co_general.html): `DBMS_CLOUD_AI` outside Autonomous Database
- [Installing DBMS_CLOUD](https://docs.oracle.com/en/database/oracle/oracle-database/26/sutil/installing-dbms_cloud.html)
- [26ai on Linux x86-64](https://blogs.oracle.com/database/ga-of-oracle-ai-database-26ai-for-linux-x86-64-on-premises-platforms) and [The Register on 19c support dates](https://www.theregister.com/2026/02/02/oracles_on_prem_ai_database/): read as search summaries only

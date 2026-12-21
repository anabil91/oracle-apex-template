# How it works

## One question, step by step

```
Browser ──question──► clinic_assistant.ask
                        │ 1. plan: Gemini gets the question and answers with JSON
                        │    {"intent": "BOOK_APPOINTMENT", "patient": "Salma Hassan", ...}
                        ▼
                      route_plan (PL/SQL, in our database)
                        ├─ DATA_QUESTION      Gemini writes SQL ► ai_sql_guard checks it ► we run it
                        ├─ SIMILAR_VISITS     vector search, nothing leaves the database
                        ├─ GUIDE_QUESTION     vector search finds 3 guides ► Gemini answers from them
                        ├─ BOOK / CANCEL      saves a pending action and shows a card with buttons
                        └─ CLARIFY            asks the user one question
Browser ──click on Confirm──► clinic_assistant.confirm_action ► appointment_api   (no AI involved)
```

The AI decides *what the user means*. PL/SQL decides *what happens*.

## What leaves the database

| Sent to Gemini | Never sent |
|---|---|
| The question as typed, **including any name in it** | Query results |
| A one-line summary of the conversation | Patient records |
| Names and comments of the five `AI_..._V` views | Clinical notes |
| The text of the three closest care guides (guide questions only) | Phone numbers, record numbers, birth dates |

## Decisions worth copying

1. **The AI sees views, not tables.** `AI_PATIENTS_V` has no phone number and no record number. Names are already
   joined into `AI_APPOINTMENTS_V`, so the SQL stays simple and is right more often.

2. **SQL written by an AI is treated like user input.** `ai_sql_guard` accepts one `SELECT` on those five views and
   refuses everything else. The tests in `test_ai_sql_guard` show the tricks it stops.

3. **Only a click confirms.** The pending action is a row with an owner, a status and a ten-minute limit. In many
   examples the AI also decides whether the user said yes. A misunderstanding then books something for real.

4. **Business rules stay in the API package.** `appointment_api` checks opening hours and double bookings. The
   assistant calls it like any page would, so it cannot skip a rule.

5. **Errors go to a log, not to the user.** Oracle's error text for Gemini contains the full URL **with the API key
   in it**. `clinic_assistant.redact` removes it before the text is stored.

6. **The answer is added to the page as text, never as HTML.**

7. **The routing can be tested without an AI.** `route_plan` takes the plan as a parameter, so the tests hand it one.

## Before using this for real

- **Run the AI's SQL as a separate database user** that can read only the `AI_..._V` views. The guard is a good first
  line, but a grant is a guarantee.
- **Limit rows per user.** Every signed-in user can see all patients here. Add row-level rules to the views.
- **Add authorization schemes** to the pages, and decide how long to keep `AI_REQUEST_LOG`: it contains questions.
- **Get the provider approved** by whoever is responsible for data protection.
- **Recalculate vectors when notes change**, for example with a scheduler job that calls `clinic_search.refresh_embeddings`.
  It only fills missing vectors, so clear the vector of a changed note first.

## Known limits

- The keyword and meaning searches were compared on 20 everyday phrases. In 18, the right note was among the first three
  (8 of 10 in Arabic). "Severe headache" and "dizziness" in Arabic were the two misses.
- Search by meaning always returns the closest notes, even when none is a good match.
- The AI can write SQL that runs but answers a slightly different question. That is why the app shows the SQL.

## Add an assistant to your own app

1. Create two to five views with clear names, joined names instead of ids, and a comment on every unclear column.
2. Create a profile that lists only those views (`scripts/setup/create_ai_profiles.sql`).
3. Copy `ai_sql_guard` and change its list of allowed views.
4. Copy `clinic_assistant`. Keep `ask`, `route_plan` and `confirm_action`, and replace the intents.
5. Copy page 10 with its JavaScript and CSS file. The page has three processes, each one package call.
6. Write tests that hand plans to `route_plan`.

Steps 1 to 6 also work on 19.32 if you leave out `SIMILAR_VISITS`, `GUIDE_QUESTION` and the package `clinic_search`.
This has not been tried on 19c here.

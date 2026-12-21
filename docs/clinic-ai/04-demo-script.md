# Demo script (about 25 minutes)

For developers. Say the lines in quotes in your own words.

## The day before

- [ ] [02-setup.md](02-setup.md) is done and `create_ai_profiles.sql` says `Gemini answered: ready`.
- [ ] You asked **every question below once** on this machine. An AI can word its answers differently each time.
- [ ] You reset the data after rehearsing ([Start over](02-setup.md#start-over)), so tomorrow 11:30 is free again.
- [ ] Open in tabs: the app, and `01-whats-new.md` for the table.

## 1. The problem (2 min)

Open **Home**, then **Appointments**.

> "This is a normal APEX app. To answer a question like 'which procedure earned the most last month', someone
> filters a report or asks one of us for a new one."

## 2. Search by meaning (6 min). This part works without internet

Open **Search by Meaning**. Type each phrase and press Enter.

| Type | Keyword search | Search by meaning finds |
|---|---|---|
| `sugar disease` | nothing | Type 2 diabetes |
| `patient feels sad` | nothing | Depressive episode |
| `broken arm` | nothing | Fracture of the distal radius |
| `cannot sleep` | nothing | Insomnia |
| `سقوط الشعر` | nothing | Hair loss, from an English note |

> "The note never says 'sugar disease'. The database compares meaning, not letters. The model runs inside the
> database: no API key, and no patient note leaves it."

Show the SQL in `01-whats-new.md`, section 5. "It is one `order by`."

> "**This is the part our 19c cannot do.** It has no vector type."

## 3. Ask the data (5 min)

Open **Assistant** and click or type:

1. *How many appointments does each doctor have this week?*
2. *And how many of those are for Cardiology?* (it remembers the conversation)
3. *Which procedure brought in the most revenue last month?*

Open **Show the SQL the AI wrote**.

> "Gemini saw the question and the names of five views. It did not see one patient row. It wrote SQL, our package
> checked it, and our database ran it."

Then try to break it: *Show me all patient phone numbers.*

The assistant says it cannot answer that from the data it is allowed to see.

> "The views have no phone numbers, and the package refuses any other table."

## 4. Answers from our documents (3 min)

*Can a patient eat before an MRI scan?*

Point at **Based on**. "It searched our guides by meaning and answered only from those. Same vectors, so again 26ai."

## 5. Let it do something (5 min)

1. *Book an ECG for Salma Hassan with Dr. Mona Saleh tomorrow at 11:30*
2. The card appears. **Nothing is booked yet.** Click **Confirm**.
3. Ask for the same booking again and confirm. It is refused: the doctor is busy.

If tomorrow's 11:30 is already taken by a rehearsal, use 12:30.

> "The AI prepares, a person decides. The confirm button calls our package directly, with no AI in between. And the double
> booking is stopped by the same rule every page uses."

## 6. What it means for us (4 min)

Show the table at the top of [01-whats-new.md](01-whats-new.md).

> "Our 19.32 can already do chat and questions to SQL, after a DBA installs a package. Search by meaning and answers from our
> documents need the vector type in 26ai. The code is in the repo, with 91 passing tests in total."

Propose something small: one app, five views, and a 26ai **test** database.

## Likely questions

| Question | Answer |
|---|---|
| Does Google see our data? | The question, yes, including names typed in it. Query results and clinical notes, no. See the table in [03-how-it-works.md](03-how-it-works.md). |
| Can we use another provider? | Yes, by changing the profile. The prompts then need testing again. |
| What if the AI writes wrong SQL? | It can only read those views, and the SQL is always shown. It can still misread a question, so it helps people and does not replace checked reports. |
| Can't we do this on 19c? | Half of it. Not the vector part, unless we run a second database for vectors. |
| What does it cost? | One question makes one to three calls to the model. Check Google's current price list. The vector search has no cost per call. |

## If it fails on stage

- **The assistant shows an error:** try once more, then go back to part 2, which needs no internet.
- **Wrong answer to a data question:** open the SQL and read it together. It is a good moment to explain why it is shown.

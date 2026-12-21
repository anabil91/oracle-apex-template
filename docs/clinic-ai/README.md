# Clinic Assistant: an APEX app with an AI assistant

A small clinic app (patients, doctors, procedures, appointments) with an assistant that answers questions
about the data, finds past visits by meaning, explains preparation guides, and books appointments after
the user confirms. All data is invented.

| Read | For |
|---|---|
| [01-whats-new.md](01-whats-new.md) | The database APIs behind it, and what 19c can and cannot do |
| [02-setup.md](02-setup.md) | Installing it on another machine, step by step |
| [03-how-it-works.md](03-how-it-works.md) | The code, the security decisions, and how to add this to your own app |
| [04-demo-script.md](04-demo-script.md) | What to click and say, about 25 minutes |

| Part | Where |
|---|---|
| APEX app 300 | `apex/apps/clinic-assistant/` |
| Packages | `clinic_assistant`, `ai_sql_guard`, `clinic_search`, `appointment_api` in `database/schemas/app_owner/packages/` |
| Views the AI may query | `database/schemas/app_owner/views/ai_*_v.sql` |
| Setup scripts | `scripts/setup/` |
| Sample data | `database/data/test/clinic_sample_data.sql` |

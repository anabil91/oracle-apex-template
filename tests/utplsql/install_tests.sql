-- Installs all utPLSQL test packages into the current schema (non-prod only).
-- Add new test packages here: spec first, then body.
whenever sqlerror exit failure rollback
set define off

prompt Installing test packages...

@@app_owner/test_customer_api.pks
@@app_owner/test_customer_api.pkb
@@app_owner/test_department_api.pks
@@app_owner/test_department_api.pkb
@@app_owner/test_employee_api.pks
@@app_owner/test_employee_api.pkb
@@app_owner/test_appointment_api.pks
@@app_owner/test_appointment_api.pkb
@@app_owner/test_clinic_search.pks
@@app_owner/test_clinic_search.pkb
@@app_owner/test_ai_sql_guard.pks
@@app_owner/test_ai_sql_guard.pkb
@@app_owner/test_clinic_assistant.pks
@@app_owner/test_clinic_assistant.pkb

prompt Done.

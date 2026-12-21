create or replace package body test_ai_sql_guard
is

   procedure expect_ok(pi_sql in varchar2)
   is
   begin
      ut.expect(ai_sql_guard.refusal_reason(pi_sql), pi_sql).to_be_null();
   end expect_ok;


   procedure expect_refused(pi_sql in varchar2)
   is
   begin
      ut.expect(ai_sql_guard.refusal_reason(pi_sql), pi_sql).to_be_not_null();
   end expect_refused;


   procedure accepts_normal_queries
   is
   begin
      expect_ok('select count(*) from ai_patients_v');
      expect_ok('SELECT "a"."DOCTOR_NAME" AS "Doctor", SUM("a"."PRICE") AS "Total Revenue" FROM "'
                || sys_context('userenv', 'current_schema')
                || '"."AI_APPOINTMENTS_V" "a" WHERE "a"."STATUS" = ''COMPLETED'' GROUP BY "a"."DOCTOR_NAME" ORDER BY 2 DESC;');
      expect_ok('select count(*) as appointments, trunc(starts_at, ''MM'') as month from ai_appointments_v '
                || 'where starts_at >= date ''2026-01-01'' and starts_at < sysdate - interval ''7'' day group by trunc(starts_at, ''MM'')');
      expect_ok('with t as (select patient_name, row_number() over (order by age_years desc) rn from ai_patients_v) select patient_name from t where rn <= 5');
      expect_ok('select reason from ai_visits_v where reason like ''%patients; delete%''');
   end accepts_normal_queries;


   procedure refuses_empty_and_long
   is
   begin
      ut.expect(ai_sql_guard.refusal_reason(null)).to_be_not_null();
      ut.expect(ai_sql_guard.refusal_reason(rpad(to_clob('select 1 from dual '), 9000, 'x'))).to_be_not_null();
   end refuses_empty_and_long;


   procedure refuses_changes
   is
   begin
      expect_refused('delete from ai_patients_v');
      expect_refused('begin null; end;');
      expect_refused('drop table patients');
      expect_refused('select patient_id from ai_patients_v for update');
      expect_refused('with function f return number is begin return 1; end; select f from dual');
      expect_refused('Sorry, I cannot generate SQL for that.');
   end refuses_changes;


   procedure refuses_other_objects
   is
   begin
      expect_refused('select phone from patients');
      expect_refused('select phone from "PATIENTS"');
      expect_refused('select * from ai_doctors_v union all select 1, phone, mrn from patients');
      expect_refused('select * from ai_doctors_v, patients');
      expect_refused('select (select max(phone) from patients) as x from dual');
      expect_refused('select username from all_users');
      expect_refused('select text from user_source');
      expect_refused('select dbms_random.value from dual');
      expect_refused('select utl_http.request(''http://example.com'') from dual');
      expect_refused('select sys.dbms_random.value from dual');
      expect_refused('select clinic_assistant.redact(patient_name) from ai_patients_v');
   end refuses_other_objects;


   procedure refuses_hidden_objects
   is
   begin
      -- A quote inside a quoted name must not make the check skip the text between the two names.
      expect_refused('select 1 as "x''", phone from patients "y''"');
      expect_refused('select phone from/**/patients');
      expect_refused('select q''[it''s]'', phone from patients p where ''a'' = ''a''');
      expect_refused('select 1 from dual -- comment');
   end refuses_hidden_objects;


   procedure refuses_extra_syntax
   is
   begin
      expect_refused('select 1 from dual; select 2 from dual');
      expect_refused('select * from ai_patients_v@other_db');
      expect_refused('select * from ai_patients_v where patient_id = :id');
   end refuses_extra_syntax;


   procedure run_returns_rows
   is
      l_rows json_array_t;
   begin
      insert into doctors (full_name, specialty) values ('UT Alpha', 'Ut Testing');
      insert into doctors (full_name, specialty) values ('UT Beta', 'Ut Testing');

      l_rows := json_array_t.parse(ai_sql_guard.run_query(
                   'select doctor_name from ai_doctors_v where specialty = ''Ut Testing'' order by doctor_name desc'));

      ut.expect(l_rows.get_size()).to_equal(2);
      ut.expect(treat(l_rows.get(0) as json_object_t).get_string('DOCTOR_NAME')).to_equal('UT Beta');
      ut.expect(treat(l_rows.get(1) as json_object_t).get_string('DOCTOR_NAME')).to_equal('UT Alpha');
   end run_returns_rows;


   procedure run_returns_empty_array
   is
   begin
      ut.expect(json_array_t.parse(ai_sql_guard.run_query('select doctor_name from ai_doctors_v where 1 = 0')).get_size()).to_equal(0);
   end run_returns_empty_array;


   procedure run_refuses_unsafe
   is
      l_rows clob;
   begin
      l_rows := ai_sql_guard.run_query('select phone from patients');
   end run_refuses_unsafe;

end test_ai_sql_guard;
/

create or replace package body test_clinic_assistant
is

   c_start constant varchar2(16) := to_char(trunc(sysdate) + 30, 'YYYY-MM-DD') || ' 10:00';

   g_patient_id patients.patient_id%type;


   procedure create_people
   is
   begin
      insert into patients (mrn, full_name, birth_date, gender)
      values ('UT-1', 'Utmona Alpha', date '1990-01-01', 'F')
      returning patient_id into g_patient_id;

      insert into patients (mrn, full_name, birth_date, gender)
      values ('UT-2', 'Utmona Beta', date '1991-01-01', 'F');

      insert into doctors (full_name, specialty) values ('Utdoctor One', 'Testing');
      insert into procedures (procedure_name, duration_minutes, price) values ('Utscan', 30, 100);
   end create_people;


   function booking_plan(
      pi_patient   in varchar2 default 'Utmona Alpha',
      pi_starts_at in varchar2 default c_start
   ) return clob
   is
      l_plan json_object_t := json_object_t();
   begin
      l_plan.put('intent', 'BOOK_APPOINTMENT');
      l_plan.put('patient', pi_patient);
      l_plan.put('doctor', 'Dr. utdoctor one');
      l_plan.put('procedure', 'UTSCAN');
      l_plan.put('starts_at', pi_starts_at);
      return l_plan.to_clob();
   end booking_plan;


   function route(pi_plan in clob) return json_object_t
   is
   begin
      return json_object_t.parse(clinic_assistant.route_plan(pi_plan, 'question'));
   end route;


   function confirm(pi_action_id in number) return json_object_t
   is
   begin
      return json_object_t.parse(clinic_assistant.confirm_action(pi_action_id));
   end confirm;


   function appointment_count(pi_status in varchar2) return number
   is
      l_count pls_integer;
   begin
      select count(*) into l_count from appointments where patient_id = g_patient_id and status = pi_status;
      return l_count;
   end appointment_count;


   procedure ask_empty
   is
      l_context varchar2(1000);
   begin
      ut.expect(clinic_assistant.ask('  ', l_context)).to_be_like('%Please type a question%');
   end ask_empty;


   procedure ask_too_long
   is
      l_context varchar2(1000);
   begin
      ut.expect(clinic_assistant.ask(rpad('x', 1001, 'x'), l_context)).to_be_like('%under 1000 characters%');
   end ask_too_long;


   procedure route_clarify
   is
   begin
      ut.expect(route('{"intent":"CLARIFY","question":"Which month?"}').get_string('text')).to_equal('Which month?');
   end route_clarify;


   procedure route_out_of_scope
   is
   begin
      ut.expect(route('{"intent":"OUT_OF_SCOPE"}').get_string('text')).to_be_like('%cannot give medical advice%');
      ut.expect(route('{"intent":"DROP_EVERYTHING"}').get_string('text')).to_be_like('%cannot give medical advice%');
      ut.expect(route('{}').get_string('text')).to_be_like('%cannot give medical advice%');
   end route_out_of_scope;


   procedure route_similar_visits
   is
      l_doctor_id doctors.doctor_id%type;
      l_result    json_object_t;
   begin
      select doctor_id into l_doctor_id from doctors where full_name = 'Utdoctor One';
      insert into visits (patient_id, doctor_id, visit_date, reason, clinical_note)
      values (g_patient_id, l_doctor_id, trunc(sysdate), 'Ut parrot bite', 'Parrot bite on the left ear while feeding the bird.');
      clinic_search.refresh_embeddings;

      l_result := route('{"intent":"SIMILAR_VISITS","search_text":"a bird bit the patient on the ear"}');

      ut.expect(l_result.get_string('type')).to_equal('table');
      ut.expect(treat(l_result.get_array('rows').get(0) as json_object_t).get_string('REASON')).to_equal('Ut parrot bite');
   end route_similar_visits;


   procedure route_booking_proposes
   is
      l_result json_object_t := route(booking_plan());
   begin
      ut.expect(l_result.get_string('type')).to_equal('confirm');
      ut.expect(l_result.get_number('actionId')).to_be_not_null();
      ut.expect(l_result.get_object('details').get_string('Doctor')).to_equal('Utdoctor One');
      ut.expect(appointment_count('BOOKED')).to_equal(0);
   end route_booking_proposes;


   procedure route_booking_ambiguous
   is
      l_result json_object_t := route(booking_plan(pi_patient => 'utmona'));
   begin
      ut.expect(l_result.get_string('type')).to_equal('text');
      ut.expect(l_result.get_string('text')).to_be_like('%Utmona Alpha, Utmona Beta%');
   end route_booking_ambiguous;


   procedure route_booking_unknown
   is
   begin
      ut.expect(route(booking_plan(pi_patient => 'Nobody Utxyz')).get_string('text')).to_be_like('I could not find a patient%');
      ut.expect(route(booking_plan(pi_patient => null)).get_string('text')).to_equal('Which patient do you mean?');
   end route_booking_unknown;


   procedure route_booking_no_date
   is
   begin
      ut.expect(route(booking_plan(pi_starts_at => null)).get_string('text')).to_be_like('Which date and time%');
      ut.expect(route(booking_plan(pi_starts_at => 'next week')).get_string('text')).to_be_like('Which date and time%');
   end route_booking_no_date;


   function booked_appointment return number
   is
      l_id        appointments.appointment_id%type;
      l_doctor    doctors.doctor_id%type;
      l_procedure procedures.procedure_id%type;
   begin
      select doctor_id into l_doctor from doctors where full_name = 'Utdoctor One';
      select procedure_id into l_procedure from procedures where procedure_name = 'Utscan';
      l_id := appointment_api.book_appointment(g_patient_id, l_doctor, l_procedure, to_date(c_start, 'YYYY-MM-DD HH24:MI'));
      return l_id;
   end booked_appointment;


   procedure route_cancellation
   is
      l_id number := booked_appointment();
   begin
      ut.expect(route('{"intent":"CANCEL_APPOINTMENT","appointment_id":' || l_id || '}').get_string('type')).to_equal('confirm');
      ut.expect(route('{"intent":"CANCEL_APPOINTMENT","appointment_id":-1}').get_string('type')).to_equal('text');
      ut.expect(route('{"intent":"CANCEL_APPOINTMENT","appointment_id":null}').get_string('text')).to_be_like('Which appointment%');
      ut.expect(appointment_count('BOOKED')).to_equal(1);
   end route_cancellation;


   procedure confirm_books
   is
      l_result json_object_t := confirm(route(booking_plan()).get_number('actionId'));
   begin
      ut.expect(l_result.get_string('text')).to_be_like('Booked.%');
      ut.expect(appointment_count('BOOKED')).to_equal(1);
   end confirm_books;


   procedure confirm_cancels
   is
      l_id     number := booked_appointment();
      l_result json_object_t;
   begin
      l_result := confirm(route('{"intent":"CANCEL_APPOINTMENT","appointment_id":' || l_id || '}').get_number('actionId'));
      ut.expect(l_result.get_string('type')).to_equal('text');
      ut.expect(appointment_count('CANCELLED')).to_equal(1);
   end confirm_cancels;


   procedure confirm_twice
   is
      l_action_id number := route(booking_plan()).get_number('actionId');
      l_result    json_object_t;
   begin
      l_result := confirm(l_action_id);
      l_result := confirm(l_action_id);
      ut.expect(l_result.get_string('type')).to_equal('error');
      ut.expect(appointment_count('BOOKED')).to_equal(1);
   end confirm_twice;


   procedure confirm_expired
   is
      l_action_id number := route(booking_plan()).get_number('actionId');
   begin
      update ai_pending_actions set expires_on = systimestamp - interval '1' minute where action_id = l_action_id;
      ut.expect(confirm(l_action_id).get_string('type')).to_equal('error');
      ut.expect(appointment_count('BOOKED')).to_equal(0);
   end confirm_expired;


   procedure confirm_other_user
   is
      l_action_id number := route(booking_plan()).get_number('actionId');
   begin
      update ai_pending_actions set app_user = 'UT_SOMEBODY_ELSE' where action_id = l_action_id;
      ut.expect(confirm(l_action_id).get_string('type')).to_equal('error');
      ut.expect(appointment_count('BOOKED')).to_equal(0);
   end confirm_other_user;


   procedure confirm_rule_broken
   is
      l_plan   clob := booking_plan(pi_starts_at => to_char(trunc(sysdate) + 30, 'YYYY-MM-DD') || ' 22:00');
      l_result json_object_t := confirm(route(l_plan).get_number('actionId'));
   begin
      ut.expect(l_result.get_string('type')).to_equal('error');
      ut.expect(l_result.get_string('text')).to_equal('The clinic is open from 9:00 to 17:00.');
   end confirm_rule_broken;


   procedure cancel_closes_request
   is
      l_action_id number := route(booking_plan()).get_number('actionId');
   begin
      ut.expect(clinic_assistant.cancel_action(l_action_id)).to_be_like('%Nothing was changed%');
      ut.expect(confirm(l_action_id).get_string('type')).to_equal('error');
      ut.expect(appointment_count('BOOKED')).to_equal(0);
   end cancel_closes_request;


   procedure cancel_unknown
   is
   begin
      ut.expect(json_object_t.parse(clinic_assistant.cancel_action(-1)).get_string('type')).to_equal('error');
   end cancel_unknown;


   procedure redact_key
   is
   begin
      ut.expect(clinic_assistant.redact('failed for https://x.test/generate?key=SECRET-123&alt=json'))
         .to_equal('failed for https://x.test/generate?key=***&alt=json');
      ut.expect(clinic_assistant.redact('https://x.test/generate?key=SECRET-123')).to_equal('https://x.test/generate?key=***');
      ut.expect(clinic_assistant.redact(null)).to_be_null();
   end redact_key;


   procedure failure_no_profile
   is
   begin
      ut.expect(clinic_assistant.failure_message(-20046)).to_be_like('Gemini is not connected%');
   end failure_no_profile;


   procedure failure_other
   is
   begin
      ut.expect(clinic_assistant.failure_message(-20400)).to_be_like('The assistant could not answer that%');
   end failure_other;


   procedure apology_is_recognised
   is
   begin
      ut.expect(clinic_assistant.is_apology('Sorry, unfortunately a valid SELECT statement could not be generated')).to_be_true();
   end apology_is_recognised;


   procedure query_is_no_apology
   is
   begin
      ut.expect(clinic_assistant.is_apology('select ''Sorry, no'' as answer from ai_doctors_v')).to_be_false();
   end query_is_no_apology;

end test_clinic_assistant;
/

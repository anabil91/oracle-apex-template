create or replace package body test_appointment_api
is

   g_patient_id   patients.patient_id%type;
   g_doctor_id    doctors.doctor_id%type;
   g_procedure_id procedures.procedure_id%type;   -- 60 minutes
   g_ten_o_clock  constant date := trunc(sysdate) + 30 + 10 / 24;


   procedure create_people
   is
   begin
      insert into patients (mrn, full_name, birth_date, gender)
      values ('UT-1', 'Ut Patient', date '1990-01-01', 'F')
      returning patient_id into g_patient_id;

      insert into doctors (full_name, specialty)
      values ('Ut Doctor', 'Testing')
      returning doctor_id into g_doctor_id;

      insert into procedures (procedure_name, duration_minutes, price)
      values ('Ut Procedure', 60, 100)
      returning procedure_id into g_procedure_id;
   end create_people;


   function book(pi_starts_at in date) return number
   is
   begin
      return appointment_api.book_appointment(g_patient_id, g_doctor_id, g_procedure_id, pi_starts_at);
   end book;


   function status_of(pi_id in number) return varchar2
   is
      l_status appointments.status%type;
   begin
      select status into l_status from appointments where appointment_id = pi_id;
      return l_status;
   end status_of;


   procedure book_creates_row
   is
   begin
      ut.expect(status_of(book(g_ten_o_clock))).to_equal('BOOKED');
   end book_creates_row;


   procedure expect_error(pi_starts_at in date, pi_code in number)
   is
      l_id   number;
      l_code number := 0;
   begin
      begin
         l_id := book(pi_starts_at);
      exception
         when appointment_api.e_in_past or appointment_api.e_outside_hours then
            l_code := sqlcode;
      end;
      ut.expect(l_code).to_equal(pi_code);
   end expect_error;


   procedure book_in_past
   is
   begin
      expect_error(sysdate - 1, -20030);
      expect_error(null, -20030);
   end book_in_past;


   procedure book_outside_hours
   is
   begin
      expect_error(trunc(g_ten_o_clock) + numtodsinterval(9 * 60 - 1, 'minute'), -20031);
      expect_error(trunc(g_ten_o_clock) + numtodsinterval(16 * 60 + 1, 'minute'), -20031);
      ut.expect(book(trunc(g_ten_o_clock) + interval '9' hour)).to_be_not_null();
      ut.expect(book(trunc(g_ten_o_clock) + interval '16' hour)).to_be_not_null();
   end book_outside_hours;


   procedure book_overlapping
   is
      l_id number;
   begin
      l_id := book(g_ten_o_clock);
      l_id := book(g_ten_o_clock + interval '59' minute);
   end book_overlapping;


   procedure book_back_to_back
   is
      l_id number;
   begin
      l_id := book(g_ten_o_clock);
      ut.expect(book(g_ten_o_clock + interval '1' hour)).to_be_not_null();
   end book_back_to_back;


   procedure book_cancelled_slot
   is
   begin
      appointment_api.cancel_appointment(book(g_ten_o_clock));
      ut.expect(book(g_ten_o_clock)).to_be_not_null();
   end book_cancelled_slot;


   procedure book_unknown_procedure
   is
      l_id number;
   begin
      l_id := appointment_api.book_appointment(g_patient_id, g_doctor_id, -1, g_ten_o_clock);
   end book_unknown_procedure;


   procedure book_unknown_doctor
   is
      l_id number;
   begin
      l_id := appointment_api.book_appointment(g_patient_id, -1, g_procedure_id, g_ten_o_clock);
   end book_unknown_doctor;


   procedure cancel_changes_status
   is
      l_id number := book(g_ten_o_clock);
   begin
      appointment_api.cancel_appointment(l_id);
      ut.expect(status_of(l_id)).to_equal('CANCELLED');
   end cancel_changes_status;


   procedure cancel_twice
   is
      l_id number := book(g_ten_o_clock);
   begin
      appointment_api.cancel_appointment(l_id);
      appointment_api.cancel_appointment(l_id);
   end cancel_twice;


   procedure cancel_unknown
   is
   begin
      appointment_api.cancel_appointment(-1);
   end cancel_unknown;

end test_appointment_api;
/

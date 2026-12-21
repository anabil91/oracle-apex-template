create or replace package appointment_api
   authid definer
is
   /**
    * Business API for APPOINTMENTS. Everything that books or cancels goes through it,
    * so the AI assistant cannot skip a rule.
    */

   e_in_past exception;
   pragma exception_init(e_in_past, -20030);

   e_outside_hours exception;
   pragma exception_init(e_outside_hours, -20031);

   e_doctor_busy exception;
   pragma exception_init(e_doctor_busy, -20032);

   e_not_booked exception;
   pragma exception_init(e_not_booked, -20033);

   c_opens_at  constant pls_integer := 9;   -- hour of the day
   c_closes_at constant pls_integer := 17;

   function book_appointment(
      pi_patient_id   in appointments.patient_id%type,
      pi_doctor_id    in appointments.doctor_id%type,
      pi_procedure_id in appointments.procedure_id%type,
      pi_starts_at    in appointments.starts_at%type
   ) return appointments.appointment_id%type;

   procedure cancel_appointment(
      pi_appointment_id in appointments.appointment_id%type
   );

end appointment_api;
/

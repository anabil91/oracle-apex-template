create or replace package body appointment_api
is

   function book_appointment(
      pi_patient_id   in appointments.patient_id%type,
      pi_doctor_id    in appointments.doctor_id%type,
      pi_procedure_id in appointments.procedure_id%type,
      pi_starts_at    in appointments.starts_at%type
   ) return appointments.appointment_id%type
   is
      l_doctor_id      doctors.doctor_id%type;
      l_minutes        procedures.duration_minutes%type;
      l_ends_at        date;
      l_clashes        pls_integer;
      l_appointment_id appointments.appointment_id%type;
   begin
      if pi_starts_at is null or pi_starts_at < sysdate then
         raise_application_error(-20030, 'The appointment must be in the future.');
      end if;

      select duration_minutes
        into l_minutes
        from procedures
       where procedure_id = pi_procedure_id;
      l_ends_at := pi_starts_at + numtodsinterval(l_minutes, 'minute');

      if pi_starts_at < trunc(pi_starts_at) + numtodsinterval(c_opens_at, 'hour')
         or l_ends_at > trunc(pi_starts_at) + numtodsinterval(c_closes_at, 'hour')
      then
         raise_application_error(-20031, 'The clinic is open from ' || c_opens_at || ':00 to ' || c_closes_at || ':00.');
      end if;

      -- Lock the doctor, so two bookings at the same moment cannot both pass the check below.
      select doctor_id
        into l_doctor_id
        from doctors
       where doctor_id = pi_doctor_id
         for update;

      select count(*)
        into l_clashes
        from appointments a
        join procedures p on p.procedure_id = a.procedure_id
       where a.doctor_id = pi_doctor_id
         and a.status = 'BOOKED'
         and a.starts_at < l_ends_at
         and a.starts_at + numtodsinterval(p.duration_minutes, 'minute') > pi_starts_at;

      if l_clashes > 0 then
         raise_application_error(-20032, 'The doctor already has an appointment at that time.');
      end if;

      insert into appointments (patient_id, doctor_id, procedure_id, starts_at)
      values (pi_patient_id, pi_doctor_id, pi_procedure_id, pi_starts_at)
      returning appointment_id into l_appointment_id;

      return l_appointment_id;
   end book_appointment;


   procedure cancel_appointment(
      pi_appointment_id in appointments.appointment_id%type
   )
   is
   begin
      update appointments
         set status = 'CANCELLED'
       where appointment_id = pi_appointment_id
         and status = 'BOOKED';

      if sql%rowcount = 0 then
         raise_application_error(-20033, 'Only a booked appointment can be cancelled.');
      end if;
   end cancel_appointment;

end appointment_api;
/

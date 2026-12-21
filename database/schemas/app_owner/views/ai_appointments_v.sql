-- Names are already joined in, so the SQL the AI has to write stays short.
create or replace view ai_appointments_v as
select a.appointment_id,
       p.full_name        as patient_name,
       d.full_name        as doctor_name,
       d.specialty,
       pr.procedure_name,
       pr.duration_minutes,
       pr.price,
       a.starts_at,
       a.status
  from appointments a
  join patients p    on p.patient_id = a.patient_id
  join doctors d     on d.doctor_id = a.doctor_id
  join procedures pr on pr.procedure_id = a.procedure_id;

comment on table ai_appointments_v is 'Appointments, past and future, one row each, with patient, doctor and procedure names';
comment on column ai_appointments_v.starts_at is 'Start date and time of the appointment';
comment on column ai_appointments_v.status is 'BOOKED (upcoming), COMPLETED, CANCELLED or NO_SHOW (patient did not come)';
comment on column ai_appointments_v.price is 'Price in EGP. Revenue is the sum of price where status is COMPLETED';

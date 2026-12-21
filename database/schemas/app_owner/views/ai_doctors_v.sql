create or replace view ai_doctors_v as
select doctor_id,
       full_name as doctor_name,
       specialty
  from doctors;

comment on table ai_doctors_v is 'Doctors who work at the clinic, one row per doctor';
comment on column ai_doctors_v.doctor_name is 'Full name of the doctor, without the title Dr. Compare with UPPER and LIKE';
comment on column ai_doctors_v.specialty is 'Medical specialty, for example Cardiology';

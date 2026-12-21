-- The clinical note itself is left out on purpose.
create or replace view ai_visits_v as
select v.visit_id,
       p.full_name as patient_name,
       d.full_name as doctor_name,
       d.specialty,
       v.visit_date,
       v.reason
  from visits v
  join patients p on p.patient_id = v.patient_id
  join doctors d  on d.doctor_id = v.doctor_id;

comment on table ai_visits_v is 'Past visits with the short reason for the visit';
comment on column ai_visits_v.reason is 'Short reason for the visit, free text';

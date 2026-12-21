-- What the AI may see about patients. No phone, no MRN, no birth date.
create or replace view ai_patients_v as
select patient_id,
       full_name                                            as patient_name,
       case gender when 'F' then 'Female' else 'Male' end   as gender,
       trunc(months_between(sysdate, birth_date) / 12)      as age_years
  from patients;

comment on table ai_patients_v is 'Clinic patients, one row per patient';
comment on column ai_patients_v.patient_name is 'Full name of the patient. Compare with UPPER and LIKE';
comment on column ai_patients_v.gender is 'Female or Male';
comment on column ai_patients_v.age_years is 'Current age in whole years';

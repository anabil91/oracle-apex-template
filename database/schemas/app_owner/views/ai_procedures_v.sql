create or replace view ai_procedures_v as
select procedure_id,
       procedure_name,
       description,
       duration_minutes,
       price
  from procedures;

comment on table ai_procedures_v is 'Price list: procedures the clinic offers';
comment on column ai_procedures_v.procedure_name is 'Name of the procedure, for example ECG';
comment on column ai_procedures_v.price is 'Price in EGP';

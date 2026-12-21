-- Invented clinic data for DEV demos (never PROD). Every name, note and phone number is made up.
-- Dates are relative to today, so the demo always has recent history and upcoming appointments.
-- Run once in the app schema, then COMMIT yourself:
--   sql -name <dev connection> @database/data/test/clinic_sample_data.sql
whenever sqlerror exit failure rollback
set define off
declare
   type t_text is table of varchar2(2000);
   l_first  t_text := t_text('Salma', 'Omar', 'Layla', 'Karim', 'Nour', 'Youssef', 'Hana', 'Tarek', 'Dina', 'Ali');
   l_last   t_text := t_text('Hassan', 'Farouk', 'Mansour', 'Adel');
   l_count  pls_integer;
   l_start  date;

   procedure add_visit(
      pi_patient  in pls_integer,
      pi_doctor   in varchar2,
      pi_days_ago in pls_integer,
      pi_reason   in varchar2,
      pi_note     in varchar2
   )
   is
   begin
      insert into visits (patient_id, doctor_id, visit_date, reason, clinical_note)
      select p.patient_id, d.doctor_id, trunc(sysdate) - pi_days_ago, pi_reason, pi_note
        from patients p
       cross join doctors d
       where p.mrn = 'MRN-' || to_char(1000 + pi_patient)
         and d.full_name = pi_doctor;
   end add_visit;
begin
   select count(*) into l_count from patients;
   if l_count > 0 then
      raise_application_error(-20000, 'PATIENTS already has rows. Nothing was loaded.');
   end if;

   insert into doctors (full_name, specialty) values ('Mona Saleh', 'Cardiology');
   insert into doctors (full_name, specialty) values ('Hisham Zaki', 'Neurology');
   insert into doctors (full_name, specialty) values ('Rania Fouad', 'Dermatology');
   insert into doctors (full_name, specialty) values ('Amr Shawky', 'Orthopedics');
   insert into doctors (full_name, specialty) values ('Yasmin Helmy', 'Internal Medicine');

   insert into procedures (procedure_name, description, duration_minutes, price) values ('General Consultation', 'First visit or follow-up with a doctor', 30, 400);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('ECG', 'Records the electrical activity of the heart', 20, 350);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('Echocardiogram', 'Ultrasound of the heart', 45, 1200);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('MRI Scan', 'Detailed images using a strong magnet', 60, 3500);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('X-Ray', 'Images of bones and chest', 15, 300);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('Blood Panel', 'Full blood count, sugar and cholesterol', 15, 450);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('Skin Biopsy', 'Small skin sample for the laboratory', 30, 900);
   insert into procedures (procedure_name, description, duration_minutes, price) values ('Colonoscopy', 'Camera examination of the large bowel', 60, 4200);

   for i in 1 .. 40 loop
      insert into patients (mrn, full_name, birth_date, gender, phone)
      values ('MRN-' || to_char(1000 + i),
              l_first(mod(i - 1, 10) + 1) || ' ' || l_last(ceil(i / 10)),
              add_months(trunc(sysdate), -12 * (18 + mod(i * 17, 62))) - mod(i * 31, 360),
              case when mod(i - 1, 10) + 1 in (1, 3, 5, 7, 9) then 'F' else 'M' end,
              '555-0' || to_char(100 + i));
   end loop;

   -- Five doctors, two slots a day each, from 90 days ago to 14 days ahead. Fridays are off.
   for l_day in -90 .. 14 loop
      l_start := trunc(sysdate) + l_day;
      continue when to_char(l_start, 'DY', 'nls_date_language=english') = 'FRI';
      insert into appointments (patient_id, doctor_id, procedure_id, starts_at, status)
      select p.patient_id,
             d.doctor_id,
             pr.procedure_id,
             l_start + numtodsinterval(case s.slot when 1 then 10 else 14 end, 'hour'),
             case
                when l_start + numtodsinterval(case s.slot when 1 then 10 else 14 end, 'hour') > sysdate then 'BOOKED'
                when mod(d.n * 7 + s.slot * 3 + l_day + 90, 11) = 0 then 'NO_SHOW'
                when mod(d.n * 5 + s.slot + l_day + 90, 13) = 0 then 'CANCELLED'
                else 'COMPLETED'
             end
        from (select doctor_id, row_number() over (order by doctor_id) as n from doctors) d
       cross join (select level as slot from dual connect by level <= 2) s
        join (select patient_id, row_number() over (order by patient_id) as n from patients) p
          on p.n = mod((l_day + 90) * 7 + d.n * 11 + s.slot * 5, 40) + 1
        join (select d2.doctor_id,
                     pr2.procedure_id,
                     row_number() over (partition by d2.doctor_id order by pr2.procedure_id) as n,
                     count(*) over (partition by d2.doctor_id)                               as total
                from doctors d2
                join procedures pr2
                  on pr2.procedure_name = 'General Consultation'
                  or (d2.specialty = 'Cardiology' and pr2.procedure_name in ('ECG', 'Echocardiogram'))
                  or (d2.specialty = 'Neurology' and pr2.procedure_name = 'MRI Scan')
                  or (d2.specialty = 'Dermatology' and pr2.procedure_name = 'Skin Biopsy')
                  or (d2.specialty = 'Orthopedics' and pr2.procedure_name in ('X-Ray', 'MRI Scan'))
                  or (d2.specialty = 'Internal Medicine' and pr2.procedure_name in ('Blood Panel', 'Colonoscopy'))) pr
          on pr.doctor_id = d.doctor_id
         and pr.n = mod((l_day + 90) * 3 + trunc((l_day + 90) / 5) + s.slot, pr.total) + 1
       where mod((l_day + 90) * 3 + d.n * 5 + s.slot * 7, 11) < 3 + mod(d.n * 3, 7);
   end loop;

   -- Notes use clinical words on purpose. The demo searches with everyday words, and in Arabic.
   add_visit(1,  'Mona Saleh',   80, 'Chest discomfort',      'Retrosternal pressure on exertion, relieved by rest. Radiates to the left arm. Suspected stable angina, ECG and stress test ordered.');
   add_visit(4,  'Mona Saleh',   72, 'Palpitations',          'Episodes of rapid irregular pulse lasting minutes. Suspected paroxysmal atrial fibrillation. Holter monitor for 24 hours.');
   add_visit(8,  'Mona Saleh',   65, 'Blood pressure check',  'Hypertension, home readings around 160/95. Started amlodipine, advised low-salt diet.');
   add_visit(12, 'Mona Saleh',   51, 'Shortness of breath',   'Dyspnea climbing stairs with ankle edema. Echocardiogram shows reduced ejection fraction.');
   add_visit(22, 'Mona Saleh',   30, 'Fainting',              'Syncope after standing up quickly. Orthostatic hypotension confirmed. Advised fluids and slow position changes.');
   add_visit(2,  'Hisham Zaki',  78, 'Recurrent headache',    'Unilateral throbbing cephalalgia with photophobia and nausea, twice a week. Migraine without aura. Triptan prescribed.');
   add_visit(5,  'Hisham Zaki',  66, 'Dizziness',             'Brief spinning vertigo when turning in bed. Dix-Hallpike positive. Benign positional vertigo, Epley maneuver performed.');
   add_visit(9,  'Hisham Zaki',  54, 'Numb hand',             'Nocturnal paresthesia of thumb and index finger. Tinel sign positive. Carpal tunnel syndrome, wrist splint advised.');
   add_visit(15, 'Hisham Zaki',  40, 'Trouble sleeping',      'Insomnia for three months, lies awake until 3 am. Sleep hygiene discussed, caffeine reduced.');
   add_visit(27, 'Hisham Zaki',  19, 'Shaking hands',         'Resting tremor of the right hand with slowed movement. Referred for assessment of early parkinsonism.');
   add_visit(3,  'Rania Fouad',  75, 'Itchy rash',            'Pruritic erythematous plaques in both elbow folds. Atopic dermatitis. Emollients and topical steroid.');
   add_visit(7,  'Rania Fouad',  60, 'Changing mole',         'Asymmetric pigmented lesion on the back, 8 mm, irregular border. Excisional biopsy to exclude melanoma.');
   add_visit(11, 'Rania Fouad',  47, 'Facial spots',          'Inflammatory papules and comedones on cheeks. Moderate acne vulgaris. Topical retinoid started.');
   add_visit(17, 'Rania Fouad',  33, 'Scaly elbows',          'Silvery scaling plaques on elbows and knees. Psoriasis vulgaris. Vitamin D analogue ointment.');
   add_visit(25, 'Rania Fouad',  12, 'Hair loss',             'Diffuse alopecia four months after childbirth. Telogen effluvium, ferritin requested.');
   add_visit(6,  'Amr Shawky',   77, 'Lower back pain',       'Lumbago radiating down the left leg below the knee. Sciatica suspected, MRI of the lumbar spine ordered.');
   add_visit(10, 'Amr Shawky',   63, 'Knee pain',             'Medial knee pain and stiffness after sitting. Crepitus on movement. Osteoarthritis, physiotherapy advised.');
   add_visit(14, 'Amr Shawky',   49, 'Twisted ankle',         'Inversion injury during football. Lateral swelling, able to bear weight. Grade 1 ligament sprain, ice and support.');
   add_visit(18, 'Amr Shawky',   28, 'Shoulder stiffness',    'Limited external rotation, pain at night. Adhesive capsulitis. Stretching program.');
   add_visit(30, 'Amr Shawky',    9, 'Wrist injury',          'Fell on outstretched hand. Tender distal radius. X-ray shows undisplaced fracture, cast applied.');
   add_visit(13, 'Yasmin Helmy', 74, 'Always thirsty',        'Polyuria and polydipsia with 5 kg weight loss. Fasting glucose 212. Type 2 diabetes, metformin started.');
   add_visit(16, 'Yasmin Helmy', 58, 'Heartburn',             'Burning epigastric discomfort after meals, worse when lying down. Gastroesophageal reflux. Proton pump inhibitor.');
   add_visit(19, 'Yasmin Helmy', 44, 'Tiredness',             'Fatigue and pallor for two months. Hemoglobin 9.1, low ferritin. Iron deficiency anemia, oral iron.');
   add_visit(20, 'Yasmin Helmy', 31, 'Persistent cough',      'Dry cough for six weeks, wheeze at night. Reversible obstruction on spirometry. Asthma, inhaler technique taught.');
   add_visit(23, 'Yasmin Helmy', 22, 'Burning urination',     'Dysuria and frequency without fever. Dipstick positive for nitrites. Lower urinary tract infection, antibiotic course.');
   add_visit(28, 'Yasmin Helmy', 15, 'Stomach cramps',        'Cramping and loose stools after a restaurant meal, no blood. Acute gastroenteritis, oral rehydration.');
   add_visit(33, 'Yasmin Helmy',  8, 'Low mood',              'Loss of interest, early waking and poor appetite for two months. Depressive episode, referred for counselling.');
   add_visit(36, 'Yasmin Helmy',  4, 'Fever and sore throat', 'Temperature 38.9 with tonsillar exudate and tender neck nodes. Streptococcal pharyngitis, penicillin.');

   insert into care_guides (title, content) values ('Preparing for an MRI scan',
      'Remove all metal: jewellery, watches, hearing aids and hairpins. Tell the staff before the day about a pacemaker, metal implant or pregnancy. Patients may eat and drink normally unless contrast is planned, then nothing for 4 hours. The scan takes about 60 minutes and is noisy. Ear protection is provided. Patients who fear closed spaces should call two days ahead.');
   insert into care_guides (title, content) values ('Preparing for a colonoscopy',
      'Eat low-fibre food for three days before. The day before, take only clear liquids. Drink the bowel preparation in two halves: the evening before and five hours before the procedure. Drink nothing in the last two hours. Sedation is used, so the patient needs an adult to take them home and must not drive for 24 hours. Patients on blood thinners must speak to the doctor a week ahead.');
   insert into care_guides (title, content) values ('Preparing for blood tests',
      'Fast for 10 to 12 hours before a sugar or cholesterol test. Water is allowed and helps. Take regular medicines unless the doctor said otherwise. Come before 10:00. Press on the spot for five minutes afterwards.');
   insert into care_guides (title, content) values ('Care after a skin biopsy',
      'Keep the dressing dry for 24 hours. Then wash gently once a day and put on petroleum jelly and a clean plaster. No swimming or heavy exercise for one week. Call the clinic for spreading redness, pus or bleeding that does not stop after 15 minutes of pressure. Results take 7 working days.');
   insert into care_guides (title, content) values ('Heart tests: ECG and echocardiogram',
      'No fasting is needed. Wear a two-piece outfit, because the chest must be uncovered. Do not use body lotion on the day, the stickers will not hold. An ECG takes 20 minutes and an echocardiogram 45 minutes. Neither is painful.');
   insert into care_guides (title, content) values ('Cancellation and late arrival policy',
      'Appointments can be cancelled free of charge until 24 hours before. Later cancellations and missed appointments cost 100 EGP. Patients more than 15 minutes late are seen when there is a gap or get a new appointment. Three missed appointments in a year mean that the next booking must be paid in advance.');

   clinic_search.refresh_embeddings;
end;
/
prompt Loaded. Check the counts, then type COMMIT.
select (select count(*) from patients) as patients,
       (select count(*) from appointments) as appointments,
       (select count(*) from visits where note_embedding is not null) as visits_with_vector,
       (select count(*) from care_guides where guide_embedding is not null) as guides_with_vector
  from dual;

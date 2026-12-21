-- Stores the Gemini API key in the database and creates the two AI profiles the assistant uses.
-- Run as the app schema, in a terminal (it asks for the key and does not show it). Run again to change key or model:
--   sql -name <dev connection> @scripts/setup/create_ai_profiles.sql
-- The key comes from https://aistudio.google.com/apikey. Never put it in a file or a commit.
whenever sqlerror exit failure rollback
set verify off feedback off serveroutput on
accept api_key char prompt 'Gemini API key: ' hide
accept ai_model char default 'gemini-3.5-flash-lite' prompt 'Model [gemini-3.5-flash-lite]: '

declare
   l_attributes json_object_t := json_object_t();
   l_objects    json_array_t := json_array_t();

   procedure add_view(pi_name in varchar2)
   is
      l_object json_object_t := json_object_t();
   begin
      l_object.put('owner', user);
      l_object.put('name', pi_name);
      l_objects.append(l_object);
   end add_view;
begin
   for r in (select credential_name from user_credentials where credential_name = 'CLINIC_GEMINI_CRED') loop
      dbms_cloud.drop_credential(r.credential_name);
   end loop;
   dbms_cloud.create_credential('CLINIC_GEMINI_CRED', 'GOOGLE', '&api_key');

   dbms_cloud_ai.drop_profile('CLINIC_CHAT', force => true);
   dbms_cloud_ai.drop_profile('CLINIC_DATA', force => true);

   l_attributes.put('provider', 'google');
   l_attributes.put('credential_name', 'CLINIC_GEMINI_CRED');
   l_attributes.put('model', '&ai_model');
   l_attributes.put('temperature', 0);
   l_attributes.put('max_tokens', 4096);
   dbms_cloud_ai.create_profile('CLINIC_CHAT', l_attributes.to_clob());

   -- The data profile also knows the five AI views, with their comments, and nothing else.
   add_view('AI_PATIENTS_V');
   add_view('AI_DOCTORS_V');
   add_view('AI_PROCEDURES_V');
   add_view('AI_APPOINTMENTS_V');
   add_view('AI_VISITS_V');
   l_attributes.put('object_list', l_objects);
   l_attributes.put('object_list_mode', 'all');
   l_attributes.put('enforce_object_list', true);
   l_attributes.put('comments', true);
   dbms_cloud_ai.create_profile('CLINIC_DATA', l_attributes.to_clob());
end;
/
undefine api_key

prompt Asking Gemini to say hello ...
declare
   l_answer varchar2(4000);
begin
   l_answer := dbms_cloud_ai.generate(prompt => 'Reply with the single word: ready', profile_name => 'CLINIC_CHAT', action => 'chat');
   dbms_output.put_line('Gemini answered: ' || l_answer);
exception
   when others then
      -- Oracle reports the URL including the key, so clean it first.
      raise_application_error(-20000, 'Gemini did not answer: ' || clinic_assistant.redact(sqlerrm));
end;
/
exit

create or replace package body clinic_search
is

   function embed(
      pi_text in varchar2,
      pi_kind in varchar2 default 'query'
   ) return vector
   is
   begin
      if trim(pi_text) is null then
         return null;
      end if;

      return dbms_vector.utl_to_embedding(
                to_clob(pi_kind || ': ' || pi_text),
                json('{"provider":"database","model":"CLINIC_EMBED"}'));
   end embed;


   procedure refresh_embeddings(
      pi_all in boolean default false
   )
   is
      l_all pls_integer := case when pi_all then 1 else 0 end;
   begin
      update visits
         set note_embedding = clinic_search.embed(reason || '. ' || clinical_note, 'passage')
       where note_embedding is null
          or l_all = 1;

      update care_guides
         set guide_embedding = clinic_search.embed(title || '. ' || content, 'passage')
       where guide_embedding is null
          or l_all = 1;
   end refresh_embeddings;

end clinic_search;
/

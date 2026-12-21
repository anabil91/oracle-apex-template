create or replace package body test_clinic_search
is

   function distance(pi_question in varchar2, pi_note in varchar2) return number
   is
   begin
      return vector_distance(clinic_search.embed(pi_question), clinic_search.embed(pi_note, 'passage'), cosine);
   end distance;


   procedure embed_dimensions
   is
   begin
      ut.expect(vector_dimension_count(clinic_search.embed('headache'))).to_equal(384);
   end embed_dimensions;


   procedure embed_empty
   is
   begin
      ut.expect(case when clinic_search.embed('  ') is null then 1 else 0 end).to_equal(1);
   end embed_empty;


   procedure embed_by_meaning
   is
   begin
      ut.expect(distance('heart racing', 'Rapid irregular pulse, suspected atrial fibrillation'))
         .to_be_less_than(distance('heart racing', 'Scaling plaques on elbows, psoriasis'));
   end embed_by_meaning;


   procedure embed_arabic
   is
   begin
      -- "severe headache"
      ut.expect(distance(unistr('\0635\062F\0627\0639 \0634\062F\064A\062F'), 'Recurrent headache, migraine'))
         .to_be_less_than(distance(unistr('\0635\062F\0627\0639 \0634\062F\064A\062F'), 'Twisted ankle, ligament sprain'));
   end embed_arabic;


   function add_guide(pi_title in varchar2) return number
   is
      l_id care_guides.guide_id%type;
   begin
      insert into care_guides (title, content) values (pi_title, 'Drink water.') returning guide_id into l_id;
      return l_id;
   end add_guide;


   /** Distance between the stored vector and a fresh one: about 0 when the vector is up to date. */
   function staleness(pi_id in number) return number
   is
      l_distance number;
   begin
      select vector_distance(guide_embedding, clinic_search.embed(title || '. ' || content, 'passage'), cosine)
        into l_distance
        from care_guides
       where guide_id = pi_id;
      return l_distance;
   end staleness;


   procedure refresh_fills_missing
   is
      l_id number := add_guide('Ut guide');
   begin
      clinic_search.refresh_embeddings;
      ut.expect(staleness(l_id)).to_be_less_than(0.001);

      update care_guides set content = 'Broken bones and plaster casts.' where guide_id = l_id;
      clinic_search.refresh_embeddings;
      ut.expect(staleness(l_id)).to_be_greater_than(0.001);
   end refresh_fills_missing;


   procedure refresh_all
   is
      l_id number := add_guide('Ut guide');
   begin
      clinic_search.refresh_embeddings;
      update care_guides set content = 'Broken bones and plaster casts.' where guide_id = l_id;
      clinic_search.refresh_embeddings(pi_all => true);
      ut.expect(staleness(l_id)).to_be_less_than(0.001);
   end refresh_all;

end test_clinic_search;
/

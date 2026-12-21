create or replace package clinic_search
   authid definer
is
   /**
    * Search by meaning, inside the database. Needs Oracle AI Database 26ai (VECTOR type) and the
    * CLINIC_EMBED model (scripts/setup/load_embedding_model.sql). Calls no outside service.
    */

   /**
    * Turns text into a vector. pi_kind tells the model whether the text is a question ('query')
    * or something that gets searched ('passage').
    */
   function embed(
      pi_text in varchar2,
      pi_kind in varchar2 default 'query'
   ) return vector;

   /** Fills the missing vectors, or all of them with pi_all => true. Run it after loading notes or guides. */
   procedure refresh_embeddings(
      pi_all in boolean default false
   );

end clinic_search;
/

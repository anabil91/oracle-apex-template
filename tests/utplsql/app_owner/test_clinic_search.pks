create or replace package test_clinic_search
is
   --%suite(clinic_search)
   --%suitepath(app_owner.clinic)

   --%context(embed)

      --%test(returns a vector with 384 numbers)
      procedure embed_dimensions;

      --%test(returns null for empty text)
      procedure embed_empty;

      --%test(puts everyday words closest to the matching medical words)
      procedure embed_by_meaning;

      --%test(matches an Arabic question to an English note)
      procedure embed_arabic;

   --%endcontext

   --%context(refresh_embeddings)

      --%test(fills only the missing vectors)
      procedure refresh_fills_missing;

      --%test(recalculates every vector when asked)
      procedure refresh_all;

   --%endcontext

end test_clinic_search;
/

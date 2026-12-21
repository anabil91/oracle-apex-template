create or replace package test_ai_sql_guard
is
   --%suite(ai_sql_guard)
   --%suitepath(app_owner.clinic)

   --%context(refusal_reason)

      --%test(accepts normal queries on the AI views)
      procedure accepts_normal_queries;

      --%test(refuses empty and oversized SQL)
      procedure refuses_empty_and_long;

      --%test(refuses anything that is not a SELECT)
      procedure refuses_changes;

      --%test(refuses tables, packages and dictionary views)
      procedure refuses_other_objects;

      --%test(refuses a table hidden by quotes, comments or alternative quoting)
      procedure refuses_hidden_objects;

      --%test(refuses several statements, links and binds)
      procedure refuses_extra_syntax;

   --%endcontext

   --%context(run_query)

      --%test(returns the rows as JSON in the order of the query)
      procedure run_returns_rows;

      --%test(returns an empty array when nothing matches)
      procedure run_returns_empty_array;

      --%test(raises e_unsafe_sql for SQL that is refused)
      --%throws(ai_sql_guard.e_unsafe_sql)
      procedure run_refuses_unsafe;

   --%endcontext

end test_ai_sql_guard;
/

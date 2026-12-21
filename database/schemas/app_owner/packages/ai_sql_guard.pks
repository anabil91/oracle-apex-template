create or replace package ai_sql_guard
   authid definer
is
   /**
    * Runs SQL that an AI wrote. Treat that SQL like user input: it must be one SELECT that touches
    * nothing except the AI_..._V views.
    * In production also run it as a separate user that can only read those views (docs/clinic-ai/03-how-it-works.md).
    */

   e_unsafe_sql exception;
   pragma exception_init(e_unsafe_sql, -20100);

   c_max_rows constant pls_integer := 100;

   /** Null when the SQL is acceptable, otherwise the reason it was refused. */
   function refusal_reason(
      pi_sql in clob
   ) return varchar2;

   /** Checks the SQL, runs it and returns the rows as a JSON array of objects. */
   function run_query(
      pi_sql in clob
   ) return clob;

end ai_sql_guard;
/

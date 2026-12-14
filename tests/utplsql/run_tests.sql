-- Runs all utPLSQL suites with console output (local use).
-- Usage: sql app_owner/***@db @tests/utplsql/run_tests.sql
-- Exits non-zero when any test fails.
-- CI uses utPLSQL-cli instead (scripts/test/) to produce JUnit + Cobertura in a single run.
whenever sqlerror exit failure rollback
set serveroutput on size unlimited
set feedback off

-- ':app_owner' is a suitepath (--%suitepath), so it works whatever the schema is called.
declare
   -- utPLSQL raises -20213 (ut_utils.gc_some_tests_failed) when a_fail_on_errors is true.
   e_some_tests_failed exception;
   pragma exception_init(e_some_tests_failed, -20213);

   l_reporter ut_output_reporter_base := ut_documentation_reporter();
   l_failed   boolean := false;
begin
   begin
      ut_runner.run(
         a_paths          => ut_varchar2_list(':app_owner'),
         a_reporters      => ut_reporters(l_reporter),
         a_color_console  => false,
         a_fail_on_errors => true
      );
   exception
      when e_some_tests_failed then
         l_failed := true;
   end;

   l_reporter.lines_to_dbms_output();

   if l_failed then
      raise_application_error(-20000, 'Some unit tests failed. See the report above.');
   end if;
end;
/

exit success

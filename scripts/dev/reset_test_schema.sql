-- Drop and recreate an empty schema that stands in for an environment on a local database, such as DEMO_TEST.
-- For people, not AI agents: it needs a DBA connection (SYSTEM) and drops a user with everything it owns.
--
--   sql system@localhost:1521/FREEPDB1 @scripts/dev/reset_test_schema.sql DEMO_TEST
--
-- Safeguards: the name must end in _TEST, Oracle-maintained users are refused, it refuses while anyone is
-- connected as that user, and it shows where you are connected and only continues when you type the name again.
-- Use a password without quotes, and the same one each time, so your saved SQLcl connection keeps working.
whenever sqlerror exit failure rollback
set define on
set verify off
set feedback off
set serveroutput on

define schema_name = "&1"

begin
   if not regexp_like(upper(trim('&schema_name')), '^[A-Z][A-Z0-9_]{0,120}_TEST$') then
      raise_application_error(-20000,
         'Refusing "&schema_name": the schema name must end in _TEST, for example DEMO_TEST.');
   end if;
end;
/

prompt
prompt == Connected to
select sys_context('userenv', 'db_name')      as database_name,
       sys_context('userenv', 'service_name') as service,
       sys_context('userenv', 'con_name')     as container,
       user                                   as connected_as
  from dual;

prompt == The schema today (no row: it does not exist yet)
select u.username,
       u.created,
       (select count(*) from dba_objects o where o.owner = u.username) as objects
  from dba_users u
 where u.username = upper(trim('&schema_name'));

prompt
prompt This drops &schema_name with everything it owns, if it exists, and creates it again, empty.
accept confirm_name char prompt 'Type the schema name to continue: '
accept new_password char prompt 'Password for the schema: ' hide

declare
   l_name       varchar2(128) := upper(trim('&schema_name'));
   l_confirm    varchar2(128) := upper(trim('&confirm_name'));
   l_password   varchar2(128) := '&new_password';
   l_maintained dba_users.oracle_maintained%type;
   l_sessions   pls_integer;
   l_has_role   pls_integer;
   l_tablespace database_properties.property_value%type;
begin
   if l_confirm is null or l_confirm <> l_name then
      raise_application_error(-20000, 'Cancelled: the name you typed does not match. Nothing was changed.');
   end if;
   if l_password is null or instr(l_password, '"') > 0 then
      raise_application_error(-20000, 'Cancelled: give a password without double quotes. Nothing was changed.');
   end if;
   l_name := dbms_assert.simple_sql_name(l_name);

   select max(oracle_maintained) into l_maintained from dba_users where username = l_name;
   if l_maintained = 'Y' then
      raise_application_error(-20000, 'Refusing: ' || l_name || ' is maintained by Oracle.');
   end if;

   if l_maintained is not null then
      select count(*) into l_sessions from v$session where username = l_name;
      if l_sessions > 0 then
         raise_application_error(-20000, l_sessions || ' session(s) are connected as ' || l_name
            || '. Close them (SQLcl, SQL Developer, APEX SQL Workshop) and run this again. Nothing was changed.');
      end if;
      execute immediate 'drop user ' || l_name || ' cascade';
      dbms_output.put_line('Dropped ' || l_name || ' and everything it owned.');
   end if;

   select property_value
     into l_tablespace
     from database_properties
    where property_name = 'DEFAULT_PERMANENT_TABLESPACE';
   l_tablespace := dbms_assert.simple_sql_name(l_tablespace);

   execute immediate 'create user ' || l_name || ' identified by "' || l_password || '"'
                  || ' default tablespace ' || l_tablespace || ' quota unlimited on ' || l_tablespace;

   -- 23ai and later have one role for this; 19c gets the privileges one by one.
   select count(*) into l_has_role from dba_roles where role = 'DB_DEVELOPER_ROLE';
   if l_has_role > 0 then
      execute immediate 'grant db_developer_role to ' || l_name;
   else
      execute immediate 'grant create session, create table, create view, create sequence, create procedure,'
                     || ' create trigger, create type, create synonym to ' || l_name;
   end if;

   dbms_output.put_line('Created ' || l_name || ', empty, on tablespace ' || l_tablespace || '.');
end;
/

prompt
prompt == Done. First time only: save a connection and point environments/test.env at it
prompt    SQL> conn -save local-26ai-test -savepwd &schema_name@<host>:<port>/<service>
prompt    test.env: SQLCL_CONNECTION=local-26ai-test, DB_USER=&schema_name, APEX_APPS= (empty)
undefine 1 schema_name confirm_name new_password

create or replace package body ai_sql_guard
is

   function without_semicolon(
      pi_sql in clob
   ) return varchar2
   is
   begin
      return rtrim(dbms_lob.substr(pi_sql, 8000, 1), '; ' || chr(9) || chr(10) || chr(13));
   end without_semicolon;


   function refusal_reason(
      pi_sql in clob
   ) return varchar2
   is
      c_identifier constant varchar2(100) := '"[^"]+"|[A-Za-z][A-Za-z0-9_$#]*';
      l_schema     constant varchar2(128) := sys_context('userenv', 'current_schema');
      l_code       varchar2(32767);
      l_token      varchar2(32767);
      l_position   pls_integer := 1;
      l_count      pls_integer;
   begin
      if pi_sql is null or dbms_lob.getlength(pi_sql) > 8000 then
         return 'The SQL is empty or too long.';
      end if;

      l_code := without_semicolon(pi_sql);

      if regexp_like(l_code, '(^|[^A-Za-z0-9_])n?q''', 'i') then
         return 'Alternative quoting is not allowed.';
      end if;

      -- Blank out text literals, keep quoted names. Both are matched in one pass, so a quote inside
      -- a name cannot hide code: it stays in l_code and the next check refuses it.
      l_code := regexp_replace(l_code, '("[^"]*")|''([^'']|'''')*''', '\1 ');

      if not regexp_like(l_code, '^\s*(select|with)\s', 'i') then
         return 'Only SELECT is allowed.';
      end if;

      if regexp_like(l_code, ';|--|/\*|@|:|''') then
         return 'Comments, several statements, links and bind variables are not allowed.';
      end if;

      -- A name after AS is a column label, not an object.
      l_code := regexp_replace(l_code, '\sas\s+(' || c_identifier || ')', ' ', 1, 0, 'i');

      loop
         l_token := regexp_substr(l_code, c_identifier, l_position);
         exit when l_token is null;
         l_position := regexp_instr(l_code, c_identifier, l_position, 1, 1);

         l_token := case
                       when l_token like '"%' then trim(both '"' from l_token)
                       else upper(l_token)
                    end;

         if l_token in ('UPDATE', 'FUNCTION', 'PROCEDURE') then
            return l_token || ' is not allowed.';
         end if;

         if l_token not in (l_schema, 'DUAL')
            and not regexp_like(l_token, '^AI_(PATIENTS|DOCTORS|PROCEDURES|APPOINTMENTS|VISITS)_V$')
         then
            select count(*)
              into l_count
              from dual
             where exists (select null from all_users where username = l_token)
                or exists (select null
                             from all_objects
                            where object_name = l_token
                              and owner in (l_schema, 'SYS', 'PUBLIC')
                              and object_type in ('TABLE', 'VIEW', 'MATERIALIZED VIEW', 'SYNONYM', 'SEQUENCE',
                                                  'PACKAGE', 'FUNCTION', 'PROCEDURE', 'TYPE', 'OPERATOR'));

            if l_count > 0 then
               return l_token || ' is not one of the views the assistant may read.';
            end if;
         end if;
      end loop;

      return null;
   end refusal_reason;


   function run_query(
      pi_sql in clob
   ) return clob
   is
      l_reason varchar2(4000) := refusal_reason(pi_sql);
      l_cursor sys_refcursor;
      l_row    clob;
      l_rows   json_array_t := json_array_t();
   begin
      if l_reason is not null then
         raise_application_error(-20100, l_reason);
      end if;

      -- A whole statement cannot be a bind variable. refusal_reason above is what makes this safe.
      open l_cursor for
         'select json_object(* returning clob) from (select * from ('
         || without_semicolon(pi_sql)
         || chr(10) || ') fetch first ' || c_max_rows || ' rows only)';
      loop
         fetch l_cursor into l_row;
         exit when l_cursor%notfound;
         l_rows.append(json_object_t.parse(l_row));
      end loop;
      close l_cursor;

      return l_rows.to_clob();
   end run_query;

end ai_sql_guard;
/

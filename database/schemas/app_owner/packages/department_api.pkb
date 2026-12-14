create or replace package body department_api
is

   function create_department(
      pi_department_name in departments.department_name%type,
      pi_location        in departments.location%type default null
   ) return departments.department_id%type
   is
      l_department_id departments.department_id%type;
   begin
      insert into departments (department_name, location)
      values (trim(pi_department_name), trim(pi_location))
      returning department_id into l_department_id;

      return l_department_id;
   end create_department;


   procedure update_department(
      pi_department_id   in departments.department_id%type,
      pi_department_name in departments.department_name%type,
      pi_location        in departments.location%type
   )
   is
   begin
      update departments
         set department_name = trim(pi_department_name),
             location        = trim(pi_location)
       where department_id = pi_department_id;

      if sql%rowcount = 0 then
         raise no_data_found;
      end if;
   end update_department;


   procedure delete_department(
      pi_department_id in departments.department_id%type
   )
   is
      l_employee_count pls_integer;
   begin
      select count(*)
        into l_employee_count
        from employees
       where department_id = pi_department_id;

      if l_employee_count > 0 then
         raise_application_error(-20010, 'Department still has ' || l_employee_count || ' employee(s). Move or remove them first.');
      end if;

      delete from departments
       where department_id = pi_department_id;

      if sql%rowcount = 0 then
         raise no_data_found;
      end if;
   end delete_department;


   procedure apply_row_change(
      pi_row_status      in     varchar2,
      pio_department_id  in out departments.department_id%type,
      pi_department_name in     departments.department_name%type,
      pi_location        in     departments.location%type
   )
   is
   begin
      case pi_row_status
         when 'C' then
            pio_department_id := create_department(pi_department_name, pi_location);
         when 'U' then
            update_department(pio_department_id, pi_department_name, pi_location);
         when 'D' then
            delete_department(pio_department_id);
         else
            raise_application_error(-20011, 'Unknown row status: ' || pi_row_status);
      end case;
   end apply_row_change;

end department_api;
/

create or replace package body employee_api
is

   procedure assert_valid_salary(
      pi_salary in employees.salary%type
   )
   is
   begin
      if pi_salary < 0 then
         raise_application_error(-20020, 'Salary cannot be negative.');
      end if;
   end assert_valid_salary;


   procedure assert_valid_hire_date(
      pi_hire_date in employees.hire_date%type
   )
   is
   begin
      if pi_hire_date is not null and trunc(pi_hire_date) > trunc(sysdate) then
         raise_application_error(-20024, 'Hire date cannot be in the future.');
      end if;
   end assert_valid_hire_date;


   -- A manager must not be the employee or anyone who reports to the employee.
   procedure assert_valid_manager(
      pi_employee_id in employees.employee_id%type,
      pi_manager_id  in employees.manager_id%type
   )
   is
      l_count pls_integer;
   begin
      if pi_manager_id is null then
         return;
      end if;

      if pi_manager_id = pi_employee_id then
         raise_application_error(-20021, 'An employee cannot be their own manager.');
      end if;

      select count(*)
        into l_count
        from (
                select employee_id
                  from employees
                 start with manager_id = pi_employee_id
               connect by prior employee_id = manager_id
             )
       where employee_id = pi_manager_id;

      if l_count > 0 then
         raise_application_error(-20021, 'The manager cannot be someone who reports to this employee.');
      end if;
   end assert_valid_manager;


   function create_employee(
      pi_full_name     in employees.full_name%type,
      pi_department_id in employees.department_id%type,
      pi_job_title     in employees.job_title%type     default null,
      pi_hire_date     in employees.hire_date%type     default null,
      pi_salary        in employees.salary%type        default null,
      pi_manager_id    in employees.manager_id%type    default null
   ) return employees.employee_id%type
   is
      l_employee_id employees.employee_id%type;
   begin
      assert_valid_salary(pi_salary);
      assert_valid_hire_date(pi_hire_date);

      insert into employees (full_name, department_id, job_title, hire_date, salary, manager_id)
      values (
         trim(pi_full_name),
         pi_department_id,
         trim(pi_job_title),
         coalesce(trunc(pi_hire_date), trunc(sysdate)),
         pi_salary,
         pi_manager_id
      )
      returning employee_id into l_employee_id;

      return l_employee_id;
   end create_employee;


   procedure update_employee(
      pi_employee_id   in employees.employee_id%type,
      pi_full_name     in employees.full_name%type,
      pi_department_id in employees.department_id%type,
      pi_job_title     in employees.job_title%type,
      pi_hire_date     in employees.hire_date%type,
      pi_salary        in employees.salary%type,
      pi_manager_id    in employees.manager_id%type
   )
   is
   begin
      assert_valid_salary(pi_salary);
      assert_valid_hire_date(pi_hire_date);
      assert_valid_manager(pi_employee_id, pi_manager_id);

      update employees
         set full_name     = trim(pi_full_name),
             department_id = pi_department_id,
             job_title     = trim(pi_job_title),
             hire_date     = coalesce(trunc(pi_hire_date), hire_date),
             salary        = pi_salary,
             manager_id    = pi_manager_id
       where employee_id = pi_employee_id;

      if sql%rowcount = 0 then
         raise no_data_found;
      end if;
   end update_employee;


   procedure delete_employee(
      pi_employee_id in employees.employee_id%type
   )
   is
      l_report_count pls_integer;
   begin
      select count(*)
        into l_report_count
        from employees
       where manager_id = pi_employee_id;

      if l_report_count > 0 then
         raise_application_error(-20022, 'Employee still manages ' || l_report_count || ' employee(s). Reassign them first.');
      end if;

      delete from employees
       where employee_id = pi_employee_id;

      if sql%rowcount = 0 then
         raise no_data_found;
      end if;
   end delete_employee;


   procedure apply_row_change(
      pi_row_status    in     varchar2,
      pio_employee_id  in out employees.employee_id%type,
      pi_full_name     in     employees.full_name%type,
      pi_department_id in     employees.department_id%type,
      pi_job_title     in     employees.job_title%type,
      pi_hire_date     in     employees.hire_date%type,
      pi_salary        in     employees.salary%type,
      pi_manager_id    in     employees.manager_id%type
   )
   is
   begin
      case pi_row_status
         when 'C' then
            pio_employee_id := create_employee(
               pi_full_name     => pi_full_name,
               pi_department_id => pi_department_id,
               pi_job_title     => pi_job_title,
               pi_hire_date     => pi_hire_date,
               pi_salary        => pi_salary,
               pi_manager_id    => pi_manager_id
            );
         when 'U' then
            update_employee(
               pi_employee_id   => pio_employee_id,
               pi_full_name     => pi_full_name,
               pi_department_id => pi_department_id,
               pi_job_title     => pi_job_title,
               pi_hire_date     => pi_hire_date,
               pi_salary        => pi_salary,
               pi_manager_id    => pi_manager_id
            );
         when 'D' then
            delete_employee(pio_employee_id);
         else
            raise_application_error(-20023, 'Unknown row status: ' || pi_row_status);
      end case;
   end apply_row_change;

end employee_api;
/

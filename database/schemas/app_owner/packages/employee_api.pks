create or replace package employee_api
   authid definer
is
   /**
    * Business API for EMPLOYEES. APEX pages call this package only;
    * no direct DML on the table from page processes.
    */

   e_invalid_salary exception;
   pragma exception_init(e_invalid_salary, -20020);

   e_invalid_manager exception;
   pragma exception_init(e_invalid_manager, -20021);

   e_has_direct_reports exception;
   pragma exception_init(e_has_direct_reports, -20022);

   e_invalid_row_status exception;
   pragma exception_init(e_invalid_row_status, -20023);

   e_invalid_hire_date exception;
   pragma exception_init(e_invalid_hire_date, -20024);

   function create_employee(
      pi_full_name     in employees.full_name%type,
      pi_department_id in employees.department_id%type,
      pi_job_title     in employees.job_title%type     default null,
      pi_hire_date     in employees.hire_date%type     default null,
      pi_salary        in employees.salary%type        default null,
      pi_manager_id    in employees.manager_id%type    default null
   ) return employees.employee_id%type;

   procedure update_employee(
      pi_employee_id   in employees.employee_id%type,
      pi_full_name     in employees.full_name%type,
      pi_department_id in employees.department_id%type,
      pi_job_title     in employees.job_title%type,
      pi_hire_date     in employees.hire_date%type,
      pi_salary        in employees.salary%type,
      pi_manager_id    in employees.manager_id%type
   );

   procedure delete_employee(
      pi_employee_id in employees.employee_id%type
   );

   /**
    * Single entry point for an editable grid row.
    * pi_row_status: C = create, U = update, D = delete (APEX$ROW_STATUS).
    * pio_employee_id returns the new id after a create.
    */
   procedure apply_row_change(
      pi_row_status    in     varchar2,
      pio_employee_id  in out employees.employee_id%type,
      pi_full_name     in     employees.full_name%type,
      pi_department_id in     employees.department_id%type,
      pi_job_title     in     employees.job_title%type,
      pi_hire_date     in     employees.hire_date%type,
      pi_salary        in     employees.salary%type,
      pi_manager_id    in     employees.manager_id%type
   );

end employee_api;
/

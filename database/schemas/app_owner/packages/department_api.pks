create or replace package department_api
   authid definer
is
   /**
    * Business API for DEPARTMENTS. APEX pages call this package only;
    * no direct DML on the table from page processes.
    */

   e_department_has_employees exception;
   pragma exception_init(e_department_has_employees, -20010);

   e_invalid_row_status exception;
   pragma exception_init(e_invalid_row_status, -20011);

   function create_department(
      pi_department_name in departments.department_name%type,
      pi_location        in departments.location%type default null
   ) return departments.department_id%type;

   procedure update_department(
      pi_department_id   in departments.department_id%type,
      pi_department_name in departments.department_name%type,
      pi_location        in departments.location%type
   );

   procedure delete_department(
      pi_department_id in departments.department_id%type
   );

   /**
    * Single entry point for an editable grid row.
    * pi_row_status: C = create, U = update, D = delete (APEX$ROW_STATUS).
    * pio_department_id returns the new id after a create.
    */
   procedure apply_row_change(
      pi_row_status      in     varchar2,
      pio_department_id  in out departments.department_id%type,
      pi_department_name in     departments.department_name%type,
      pi_location        in     departments.location%type
   );

end department_api;
/

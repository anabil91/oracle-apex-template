create or replace package test_employee_api
is
   --%suite(employee_api)
   --%suitepath(app_owner.hr)

   --%beforeeach
   procedure create_department;

   --%context(create_employee)

      --%test(inserts the employee, trims input and returns the new id)
      procedure create_returns_id;

      --%test(defaults the hire date to today)
      procedure create_defaults_hire_date;

      --%test(accepts a zero salary)
      procedure create_zero_salary;

      --%test(raises e_invalid_salary for a negative salary)
      --%throws(employee_api.e_invalid_salary)
      procedure create_negative_salary;

      --%test(raises e_invalid_hire_date for a future hire date)
      --%throws(employee_api.e_invalid_hire_date)
      procedure create_future_hire_date;

      --%test(accepts a hire date of today)
      procedure create_today_hire_date;

      --%test(raises ORA-02291 for an unknown department)
      --%throws(-2291)
      procedure create_unknown_department;

   --%endcontext

   --%context(update_employee)

      --%test(changes the employee and assigns a manager)
      procedure update_changes_values;

      --%test(raises e_invalid_salary for a negative salary)
      --%throws(employee_api.e_invalid_salary)
      procedure update_negative_salary;

      --%test(raises e_invalid_hire_date for a future hire date)
      --%throws(employee_api.e_invalid_hire_date)
      procedure update_future_hire_date;

      --%test(accepts a hire date of today)
      procedure update_today_hire_date;

      --%test(raises e_invalid_manager when the employee is their own manager)
      --%throws(employee_api.e_invalid_manager)
      procedure update_self_manager;

      --%test(raises e_invalid_manager when the manager reports to the employee)
      --%throws(employee_api.e_invalid_manager)
      procedure update_manager_cycle;

      --%test(raises no_data_found for an unknown id)
      --%throws(no_data_found)
      procedure update_unknown;

   --%endcontext

   --%context(delete_employee)

      --%test(removes an employee without direct reports)
      procedure delete_removes_row;

      --%test(raises e_has_direct_reports when the employee manages others)
      --%throws(employee_api.e_has_direct_reports)
      procedure delete_with_reports;

      --%test(raises no_data_found for an unknown id)
      --%throws(no_data_found)
      procedure delete_unknown;

   --%endcontext

   --%context(apply_row_change)

      --%test(status C creates the row and returns the new id)
      procedure apply_create;

      --%test(status U updates the row)
      procedure apply_update;

      --%test(status D deletes the row)
      procedure apply_delete;

      --%test(raises e_invalid_row_status for an unknown status)
      --%throws(employee_api.e_invalid_row_status)
      procedure apply_invalid_status;

   --%endcontext

end test_employee_api;
/

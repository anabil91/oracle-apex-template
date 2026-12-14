create or replace package test_department_api
is
   --%suite(department_api)
   --%suitepath(app_owner.hr)

   --%context(create_department)

      --%test(inserts the department, trims input and returns the new id)
      procedure create_returns_id;

      --%test(raises dup_val_on_index for a duplicate name)
      --%throws(dup_val_on_index)
      procedure create_duplicate_name;

   --%endcontext

   --%context(update_department)

      --%test(changes name and location)
      procedure update_changes_values;

      --%test(raises no_data_found for an unknown id)
      --%throws(no_data_found)
      procedure update_unknown;

   --%endcontext

   --%context(delete_department)

      --%test(removes an empty department)
      procedure delete_removes_row;

      --%test(raises e_department_has_employees when employees exist)
      --%throws(department_api.e_department_has_employees)
      procedure delete_with_employees;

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
      --%throws(department_api.e_invalid_row_status)
      procedure apply_invalid_status;

      --%test(raises e_invalid_row_status for a null status)
      --%throws(department_api.e_invalid_row_status)
      procedure apply_null_status;

   --%endcontext

end test_department_api;
/

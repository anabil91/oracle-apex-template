create or replace package body test_department_api
is

   procedure create_returns_id
   is
      l_id  departments.department_id%type;
      l_row departments%rowtype;
   begin
      l_id := department_api.create_department('  UT Research  ', '  Cairo ');

      select * into l_row from departments where department_id = l_id;

      ut.expect(l_id).not_to_be_null();
      ut.expect(l_row.department_name).to_equal('UT Research');
      ut.expect(l_row.location).to_equal('Cairo');
   end create_returns_id;


   procedure create_duplicate_name
   is
      l_id departments.department_id%type;
   begin
      l_id := department_api.create_department('UT Duplicate');
      l_id := department_api.create_department('UT Duplicate');
   end create_duplicate_name;


   procedure update_changes_values
   is
      l_id  departments.department_id%type;
      l_row departments%rowtype;
   begin
      l_id := department_api.create_department('UT Before', 'Cairo');

      department_api.update_department(l_id, 'UT After', null);

      select * into l_row from departments where department_id = l_id;

      ut.expect(l_row.department_name).to_equal('UT After');
      ut.expect(l_row.location).to_be_null();
   end update_changes_values;


   procedure update_unknown
   is
   begin
      department_api.update_department(-1, 'UT Unknown', null);
   end update_unknown;


   procedure delete_removes_row
   is
      l_id    departments.department_id%type;
      l_count pls_integer;
   begin
      l_id := department_api.create_department('UT Delete');

      department_api.delete_department(l_id);

      select count(*) into l_count from departments where department_id = l_id;
      ut.expect(l_count).to_equal(0);
   end delete_removes_row;


   procedure delete_with_employees
   is
      l_department_id departments.department_id%type;
      l_employee_id   employees.employee_id%type;
   begin
      l_department_id := department_api.create_department('UT Staffed');
      l_employee_id   := employee_api.create_employee('UT Employee', l_department_id);

      department_api.delete_department(l_department_id);
   end delete_with_employees;


   procedure delete_unknown
   is
   begin
      department_api.delete_department(-1);
   end delete_unknown;


   procedure apply_create
   is
      l_id    departments.department_id%type;
      l_count pls_integer;
   begin
      department_api.apply_row_change('C', l_id, 'UT Grid Create', 'Giza');

      select count(*) into l_count from departments where department_id = l_id and department_name = 'UT Grid Create';

      ut.expect(l_id).not_to_be_null();
      ut.expect(l_count).to_equal(1);
   end apply_create;


   procedure apply_update
   is
      l_id   departments.department_id%type;
      l_name departments.department_name%type;
   begin
      l_id := department_api.create_department('UT Grid Before');

      department_api.apply_row_change('U', l_id, 'UT Grid After', null);

      select department_name into l_name from departments where department_id = l_id;
      ut.expect(l_name).to_equal('UT Grid After');
   end apply_update;


   procedure apply_delete
   is
      l_id    departments.department_id%type;
      l_count pls_integer;
   begin
      l_id := department_api.create_department('UT Grid Delete');

      department_api.apply_row_change('D', l_id, null, null);

      select count(*) into l_count from departments where department_id = l_id;
      ut.expect(l_count).to_equal(0);
   end apply_delete;


   procedure apply_invalid_status
   is
      l_id departments.department_id%type;
   begin
      department_api.apply_row_change('X', l_id, 'UT Invalid', null);
   end apply_invalid_status;


   procedure apply_null_status
   is
      l_id departments.department_id%type;
   begin
      department_api.apply_row_change(null, l_id, 'UT Invalid', null);
   end apply_null_status;

end test_department_api;
/

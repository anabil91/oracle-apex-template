create or replace package body test_employee_api
is

   g_department_id departments.department_id%type;


   procedure create_department
   is
   begin
      g_department_id := department_api.create_department('UT Employees');
   end create_department;


   procedure create_returns_id
   is
      l_id  employees.employee_id%type;
      l_row employees%rowtype;
   begin
      l_id := employee_api.create_employee(
         pi_full_name     => '  Jane Doe  ',
         pi_department_id => g_department_id,
         pi_job_title     => ' Analyst ',
         pi_hire_date     => date '2024-03-15',
         pi_salary        => 1500.5
      );

      select * into l_row from employees where employee_id = l_id;

      ut.expect(l_id).not_to_be_null();
      ut.expect(l_row.full_name).to_equal('Jane Doe');
      ut.expect(l_row.job_title).to_equal('Analyst');
      ut.expect(l_row.hire_date).to_equal(date '2024-03-15');
      ut.expect(l_row.salary).to_equal(1500.5);
      ut.expect(l_row.department_id).to_equal(g_department_id);
      ut.expect(l_row.manager_id).to_be_null();
   end create_returns_id;


   procedure create_defaults_hire_date
   is
      l_id        employees.employee_id%type;
      l_hire_date employees.hire_date%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      select hire_date into l_hire_date from employees where employee_id = l_id;
      ut.expect(l_hire_date).to_equal(trunc(sysdate));
   end create_defaults_hire_date;


   procedure create_zero_salary
   is
      l_id     employees.employee_id%type;
      l_salary employees.salary%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id, pi_salary => 0);

      select salary into l_salary from employees where employee_id = l_id;
      ut.expect(l_salary).to_equal(0);
   end create_zero_salary;


   procedure create_negative_salary
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id, pi_salary => -1);
   end create_negative_salary;


   procedure create_future_hire_date
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee(
         pi_full_name     => 'Jane Doe',
         pi_department_id => g_department_id,
         pi_hire_date     => trunc(sysdate) + 1
      );
   end create_future_hire_date;


   procedure create_today_hire_date
   is
      l_id        employees.employee_id%type;
      l_hire_date employees.hire_date%type;
   begin
      l_id := employee_api.create_employee(
         pi_full_name     => 'Jane Doe',
         pi_department_id => g_department_id,
         pi_hire_date     => trunc(sysdate)
      );

      select hire_date into l_hire_date from employees where employee_id = l_id;
      ut.expect(l_hire_date).to_equal(trunc(sysdate));
   end create_today_hire_date;


   procedure create_unknown_department
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', -1);
   end create_unknown_department;


   procedure update_changes_values
   is
      l_manager_id employees.employee_id%type;
      l_id         employees.employee_id%type;
      l_row        employees%rowtype;
   begin
      l_manager_id := employee_api.create_employee('Mona Manager', g_department_id);
      l_id         := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.update_employee(
         pi_employee_id   => l_id,
         pi_full_name     => 'Jane Smith',
         pi_department_id => g_department_id,
         pi_job_title     => 'Senior Analyst',
         pi_hire_date     => date '2023-01-10',
         pi_salary        => 2000,
         pi_manager_id    => l_manager_id
      );

      select * into l_row from employees where employee_id = l_id;

      ut.expect(l_row.full_name).to_equal('Jane Smith');
      ut.expect(l_row.job_title).to_equal('Senior Analyst');
      ut.expect(l_row.hire_date).to_equal(date '2023-01-10');
      ut.expect(l_row.salary).to_equal(2000);
      ut.expect(l_row.manager_id).to_equal(l_manager_id);
   end update_changes_values;


   procedure update_negative_salary
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.update_employee(l_id, 'Jane Doe', g_department_id, null, null, -0.01, null);
   end update_negative_salary;


   procedure update_future_hire_date
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.update_employee(
         pi_employee_id   => l_id,
         pi_full_name     => 'Jane Doe',
         pi_department_id => g_department_id,
         pi_job_title     => null,
         pi_hire_date     => trunc(sysdate) + 1,
         pi_salary        => null,
         pi_manager_id    => null
      );
   end update_future_hire_date;


   procedure update_today_hire_date
   is
      l_id        employees.employee_id%type;
      l_hire_date employees.hire_date%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.update_employee(
         pi_employee_id   => l_id,
         pi_full_name     => 'Jane Doe',
         pi_department_id => g_department_id,
         pi_job_title     => null,
         pi_hire_date     => trunc(sysdate),
         pi_salary        => null,
         pi_manager_id    => null
      );

      select hire_date into l_hire_date from employees where employee_id = l_id;
      ut.expect(l_hire_date).to_equal(trunc(sysdate));
   end update_today_hire_date;


   procedure update_self_manager
   is
      l_id employees.employee_id%type;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.update_employee(l_id, 'Jane Doe', g_department_id, null, null, null, l_id);
   end update_self_manager;


   procedure update_manager_cycle
   is
      l_top_id    employees.employee_id%type;
      l_middle_id employees.employee_id%type;
      l_bottom_id employees.employee_id%type;
   begin
      l_top_id    := employee_api.create_employee('Top', g_department_id);
      l_middle_id := employee_api.create_employee('Middle', g_department_id, pi_manager_id => l_top_id);
      l_bottom_id := employee_api.create_employee('Bottom', g_department_id, pi_manager_id => l_middle_id);

      employee_api.update_employee(l_top_id, 'Top', g_department_id, null, null, null, l_bottom_id);
   end update_manager_cycle;


   procedure update_unknown
   is
   begin
      employee_api.update_employee(-1, 'Nobody', g_department_id, null, null, null, null);
   end update_unknown;


   procedure delete_removes_row
   is
      l_id    employees.employee_id%type;
      l_count pls_integer;
   begin
      l_id := employee_api.create_employee('Jane Doe', g_department_id);

      employee_api.delete_employee(l_id);

      select count(*) into l_count from employees where employee_id = l_id;
      ut.expect(l_count).to_equal(0);
   end delete_removes_row;


   procedure delete_with_reports
   is
      l_manager_id employees.employee_id%type;
      l_id         employees.employee_id%type;
   begin
      l_manager_id := employee_api.create_employee('Mona Manager', g_department_id);
      l_id         := employee_api.create_employee('Jane Doe', g_department_id, pi_manager_id => l_manager_id);

      employee_api.delete_employee(l_manager_id);
   end delete_with_reports;


   procedure delete_unknown
   is
   begin
      employee_api.delete_employee(-1);
   end delete_unknown;


   procedure apply_create
   is
      l_id    employees.employee_id%type;
      l_count pls_integer;
   begin
      employee_api.apply_row_change('C', l_id, 'Grid Create', g_department_id, 'Clerk', null, 900, null);

      select count(*) into l_count from employees where employee_id = l_id and full_name = 'Grid Create';

      ut.expect(l_id).not_to_be_null();
      ut.expect(l_count).to_equal(1);
   end apply_create;


   procedure apply_update
   is
      l_id   employees.employee_id%type;
      l_name employees.full_name%type;
   begin
      l_id := employee_api.create_employee('Grid Before', g_department_id);

      employee_api.apply_row_change('U', l_id, 'Grid After', g_department_id, null, null, null, null);

      select full_name into l_name from employees where employee_id = l_id;
      ut.expect(l_name).to_equal('Grid After');
   end apply_update;


   procedure apply_delete
   is
      l_id    employees.employee_id%type;
      l_count pls_integer;
   begin
      l_id := employee_api.create_employee('Grid Delete', g_department_id);

      employee_api.apply_row_change('D', l_id, null, null, null, null, null, null);

      select count(*) into l_count from employees where employee_id = l_id;
      ut.expect(l_count).to_equal(0);
   end apply_delete;


   procedure apply_invalid_status
   is
      l_id employees.employee_id%type;
   begin
      employee_api.apply_row_change('X', l_id, 'Grid Invalid', g_department_id, null, null, null, null);
   end apply_invalid_status;

end test_employee_api;
/

-- Sample departments and employees for DEV/TEST demos (never PROD). Not part of the changelog.
-- Run once in the app schema, then COMMIT yourself:
--   sql -name <dev connection> @database/data/test/hr_sample_data.sql
declare
   l_engineering departments.department_id%type;
   l_sales       departments.department_id%type;
   l_finance     departments.department_id%type;
   l_ceo         employees.employee_id%type;
   l_cto         employees.employee_id%type;
   l_sales_head  employees.employee_id%type;
   l_cfo         employees.employee_id%type;
   l_lead        employees.employee_id%type;
   l_id          employees.employee_id%type;
begin
   l_engineering := department_api.create_department('Engineering', 'Cairo');
   l_sales       := department_api.create_department('Sales', 'Dubai');
   l_finance     := department_api.create_department('Finance', 'Riyadh');

   l_ceo        := employee_api.create_employee('Salma Hassan', l_finance, 'Chief Executive Officer', date '2018-01-07', 30000);
   l_cto        := employee_api.create_employee('Omar Farouk', l_engineering, 'Chief Technology Officer', date '2018-03-01', 24000, l_ceo);
   l_sales_head := employee_api.create_employee('Layla Mansour', l_sales, 'Head of Sales', date '2019-06-16', 21000, l_ceo);
   l_cfo        := employee_api.create_employee('Karim Adel', l_finance, 'Chief Financial Officer', date '2019-09-01', 23000, l_ceo);

   l_lead := employee_api.create_employee('Nour Said', l_engineering, 'Engineering Lead', date '2020-02-09', 16000, l_cto);
   l_id   := employee_api.create_employee('Youssef Nabil', l_engineering, 'APEX Developer', date '2021-05-23', 11000, l_lead);
   l_id   := employee_api.create_employee('Hana Mostafa', l_engineering, 'PL/SQL Developer', date '2022-08-14', 10500, l_lead);
   l_id   := employee_api.create_employee('Tarek Samir', l_engineering, 'Database Administrator', date '2020-11-01', 14000, l_cto);

   l_id := employee_api.create_employee('Dina Fawzy', l_sales, 'Account Manager', date '2021-01-17', 9000, l_sales_head);
   l_id := employee_api.create_employee('Ali Ramadan', l_sales, 'Sales Representative', date '2023-04-02', 7000, l_sales_head);

   l_id := employee_api.create_employee('Mariam Khaled', l_finance, 'Accountant', date '2022-02-20', 8500, l_cfo);
end;
/

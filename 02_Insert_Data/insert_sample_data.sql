-- 4.Populate 50 employees

INSERT INTO employees (empleado, nombre, cocode, centro_costo, salario_referencia, antiguedad_anos)
SELECT
  n + 1 AS empleado,
  CONCAT('Empleado_', LPAD(n+1,2,'0')) AS nombre,
  LPAD(FLOOR(1000 + RAND() * 9000), 4, '0') AS cocode,
  CONCAT('CC_', LPAD(FLOOR(1 + RAND()*99),2,'0')) AS centro_costo,
  ROUND(350000 + (RAND() * 1650000), 2) AS salario_referencia,
  FLOOR(RAND()*15) AS antiguedad_anos
FROM numbers
WHERE n < 50;

-- 5. Create one payroll run (e.g., current month) and populate payroll_lines with simulated contributions

-- create payroll run for October 2025
INSERT INTO payroll_runs (run_year, run_month, run_date)
VALUES (2025, 10, '2025-10-15');

SET @run_id = LAST_INSERT_ID();

-- Insert payroll_lines computing contributions (example rates used; adjust to your rules)
INSERT INTO payroll_lines (
  payroll_run_id, empleado, salario_referencia,
  aporte_patronal_ccss, aporte_patronal_asociacion,
  provision_aguinaldo, provision_vacaciones, poliza_ins,
  total_aportes, bonos, reembolsos, total_deducciones, neto
)
SELECT
  @run_id,
  e.empleado,
  e.salario_referencia,
  ROUND(e.salario_referencia * 0.262, 2) AS aporte_patronal_ccss, 
  ROUND(e.salario_referencia * 0.03, 2) AS aporte_patronal_asociacion,
  ROUND(e.salario_referencia / 12, 2) AS provision_aguinaldo,
  ROUND(e.salario_referencia / 24, 2) AS provision_vacaciones,
  ROUND(e.salario_referencia * 0.01, 2) AS poliza_ins,
  ROUND((e.salario_referencia * 0.262) + (e.salario_referencia * 0.03) + (e.salario_referencia * 0.01), 2) AS total_aportes,
  ROUND(RAND() * 150000, 2) AS bonos,
  ROUND(RAND() * 20000, 2) AS reembolsos,
  0 AS total_deducciones,
  ROUND(e.salario_referencia - (e.salario_referencia * 0.105) - (e.salario_referencia * 0.15), 2) AS neto  -- illustrative taxes 10.5% + 15%
FROM employees e;


-- 6. Populate commissions (sample: random set of deferred commissions across employees)

INSERT INTO commissions (empleado, gross_amount, commission_date, deferred_flag, amortization_months, amortization_start_date)
SELECT
  e.empleado,
  ROUND(20000 + RAND()*400000, 2) AS gross_amount,
  DATE_ADD('2025-09-01', INTERVAL FLOOR(RAND()*30) DAY) AS commission_date, -- Sept random day
  1 AS deferred_flag,
  ELT(FLOOR(RAND()*6)+1, 3,4,6,12,24,36) AS amortization_months,
  -- amortization starts next month on 1st
  DATE_FORMAT(DATE_ADD(DATE_ADD('2025-09-01', INTERVAL FLOOR(RAND()*30) DAY), INTERVAL 1 MONTH), '%Y-%m-01') AS amortization_start_date
FROM employees e
WHERE RAND() < 0.6  -- roughly 60% of employees get a commission row
LIMIT 30;

-- 7. Build the amortization schedule (explode each commission into monthly recognitions)
-- Insert amortization rows
INSERT INTO commission_amortization (commission_id, empleado, period_year, period_month, recognized_amount, remaining_amount)
SELECT
  c.commission_id,
  c.empleado,
  YEAR(DATE_ADD(c.amortization_start_date, INTERVAL n.n MONTH)) AS period_year,
  MONTH(DATE_ADD(c.amortization_start_date, INTERVAL n.n MONTH)) AS period_month,
  -- base amount
  ROUND(FLOOR((c.gross_amount / c.amortization_months) * 100) / 100 + 0.00, 2) AS recognized_amount,
  -- remaining amount after this recognition
  ROUND(GREATEST(c.gross_amount - ( (FLOOR((c.gross_amount / c.amortization_months) * 100) / 100) * (n.n+1) ), 0), 2) AS remaining_amount
FROM commissions c
JOIN numbers n ON n.n < c.amortization_months
ORDER BY c.commission_id, n.n;
-- 1. Create database and set session
CREATE DATABASE IF NOT EXISTS payroll_project
  CHARACTER SET = 'utf8mb4' COLLATE = 'utf8mb4_unicode_ci';
USE payroll_project;

-- 2. Helper: a numbers table (used to generate rows / amortization schedule). Create a reusable numbers table 0..59 (enough for up to 60 months amortization).

CREATE TABLE IF NOT EXISTS numbers (n INT PRIMARY KEY);
INSERT INTO numbers (n)
WITH RECURSIVE seq AS (
    SELECT 0 AS n
    UNION ALL
    SELECT n + 1 FROM seq WHERE n + 1 < 61
)
SELECT n FROM seq;

-- Creation of Core tables: employees, payroll (one row per employee per run), commissions, commission_amortization

-- Employees

CREATE TABLE employees (
  empleado INT PRIMARY KEY,
  nombre VARCHAR(120) NOT NULL,
  cocode VARCHAR(10),
  centro_costo VARCHAR(50),
  salario_referencia DECIMAL(12,2),
  antiguedad_anos INT,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Payroll master: one record per payroll run (monthly)

CREATE TABLE payroll_runs (
  payroll_run_id INT AUTO_INCREMENT PRIMARY KEY,
  run_year INT NOT NULL,
  run_month INT NOT NULL,
  run_date DATE NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY ux_run_year_month (run_year, run_month)
);

-- Payroll data lines (gross-to-net simplified set to start)

CREATE TABLE payroll_lines (
  payroll_line_id INT AUTO_INCREMENT PRIMARY KEY,
  payroll_run_id INT NOT NULL,
  empleado INT NOT NULL,
  salario_referencia DECIMAL(12,2),
  aporte_patronal_ccss DECIMAL(12,2),
  aporte_patronal_asociacion DECIMAL(12,2),
  provision_aguinaldo DECIMAL(12,2),
  provision_vacaciones DECIMAL(12,2),
  poliza_ins DECIMAL(12,2),
  total_aportes DECIMAL(12,2),
  bonos DECIMAL(12,2) DEFAULT 0,
  reembolsos DECIMAL(12,2) DEFAULT 0,
  total_beneficios DECIMAL(12,2) GENERATED ALWAYS AS (bonos + reembolsos) VIRTUAL,
  total_deducciones DECIMAL(12,2) DEFAULT 0,
  neto DECIMAL(12,2),
  FOREIGN KEY (payroll_run_id) REFERENCES payroll_runs(payroll_run_id) ON DELETE CASCADE,
  FOREIGN KEY (empleado) REFERENCES employees(empleado) ON DELETE CASCADE,
  INDEX idx_emp_run (empleado, payroll_run_id)
);

-- Commission master: gross commission that may be deferred

CREATE TABLE commissions (
  commission_id INT AUTO_INCREMENT PRIMARY KEY,
  empleado INT NOT NULL,
  gross_amount DECIMAL(12,2) NOT NULL,
  commission_date DATE NOT NULL,         -- date commission was earned/issued
  deferred_flag TINYINT(1) DEFAULT 1,    -- 1 = deferred, 0 = immediate
  amortization_months INT DEFAULT 6,     -- # months to amortize (if deferred)
  amortization_start_date DATE,          -- first month recognized (e.g., 1st of next month)
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (empleado) REFERENCES employees(empleado) ON DELETE CASCADE,
  INDEX idx_emp_comm_date (empleado, commission_date)
);

-- Commission amortization schedule: one row per month per commission

CREATE TABLE commission_amortization (
  amort_id INT AUTO_INCREMENT PRIMARY KEY,
  commission_id INT NOT NULL,
  empleado INT NOT NULL,
  period_year INT NOT NULL,
  period_month INT NOT NULL,
  recognized_amount DECIMAL(12,2) NOT NULL,
  remaining_amount DECIMAL(12,2) NOT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (commission_id) REFERENCES commissions(commission_id) ON DELETE CASCADE,
  INDEX idx_emp_period (empleado, period_year, period_month),
  INDEX idx_comm_period (commission_id, period_year, period_month)
);
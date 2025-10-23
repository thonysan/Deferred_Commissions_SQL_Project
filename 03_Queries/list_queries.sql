-- 8. View: recognized commission per payroll run: Create a view that aggregates recognized commissions for a payroll period (year+month) and adds to payroll_lines totals.

CREATE OR REPLACE VIEW v_commission_recognized AS
SELECT
  ca.empleado,
  ca.period_year,
  ca.period_month,
  SUM(ca.recognized_amount) AS total_commission_recognized
FROM commission_amortization ca
GROUP BY ca.empleado, ca.period_year, ca.period_month;

-- 10. Validation & audit queries

-- For each commission, compare gross_amount vs sum of amortized recognized_amount
SELECT
  c.commission_id,
  c.empleado,
  c.gross_amount,
  COALESCE(SUM(ca.recognized_amount),0) AS sum_recognized,
  ROUND(c.gross_amount - COALESCE(SUM(ca.recognized_amount),0),2) AS diff
FROM commissions c
LEFT JOIN commission_amortization ca ON ca.commission_id = c.commission_id
GROUP BY c.commission_id
HAVING ABS(diff) > 0.01;  -- expect zero; rounding can leave up to 0.01


-- Total commission recognized vs outstanding:
SELECT
  SUM(gross_amount) AS total_commissions,
  (SELECT SUM(recognized_amount) FROM commission_amortization) AS total_recognized,
  ROUND(SUM(gross_amount) - (SELECT SUM(recognized_amount) FROM commission_amortization),2) AS outstanding
FROM commissions;


-- 12. Automation: stored procedure to create amortization for a single commission 

DELIMITER //

CREATE PROCEDURE sp_create_amortization_for_commission(IN in_commission_id INT)
BEGIN
  DECLARE v_gross DECIMAL(12,2);
  DECLARE v_months INT;
  DECLARE v_start DATE;
  SELECT gross_amount, amortization_months, amortization_start_date
  INTO v_gross, v_months, v_start
  FROM commissions WHERE commission_id = in_commission_id;

  -- delete any existing rows for safety
  DELETE FROM commission_amortization WHERE commission_id = in_commission_id;

  -- insert base rows (use numbers helper)
  INSERT INTO commission_amortization (commission_id, empleado, period_year, period_month, recognized_amount, remaining_amount)
  SELECT
    in_commission_id,
    c.empleado,
    YEAR(DATE_ADD(v_start, INTERVAL n.n MONTH)) AS period_year,
    MONTH(DATE_ADD(v_start, INTERVAL n.n MONTH)) AS period_month,
    FLOOR((v_gross / v_months) * 100) / 100,
    0
  FROM numbers n
  JOIN commissions c ON c.commission_id = in_commission_id
  WHERE n.n < v_months;

  -- correction on last row to set remainder
  UPDATE commission_amortization ca
  JOIN (
    SELECT commission_id, SUM(recognized_amount) AS subtotal
    FROM commission_amortization
    WHERE commission_id = in_commission_id
    GROUP BY commission_id
  ) s ON s.commission_id = ca.commission_id
  JOIN (
    SELECT MAX(amort_id) AS last_amort_id
    FROM commission_amortization
    WHERE commission_id = in_commission_id
  ) last_id ON 1=1
  SET ca.recognized_amount = ca.recognized_amount + ROUND(v_gross - s.subtotal,2)
  WHERE ca.amort_id = last_id.last_amort_id;
END;
//
DELIMITER ;


CALL sp_create_amortization_for_commission(1);
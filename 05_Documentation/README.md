💼 Deferred Commissions SQL Project (IFRS 15)

📊 Overview



This project implements a deferred commission recognition system in MySQL, aligned with IFRS 15 – Revenue from Contracts with Customers.

It automates the deferral and monthly amortization of commission expenses, providing a transparent and auditable trail from raw payroll data to financial reporting outputs.



The project demonstrates how complex accounting processes can be automated entirely within SQL — without external scripts — using advanced querying, stored procedures, and data validation techniques.







🎯 Objectives



Simulate a real-world accounting process: automate recognition of deferred commissions over time.



Demonstrate advanced SQL proficiency, including:



Relational schema design for financial data.



Joins, CTEs, aggregation, and subqueries.



Stored procedures and control-flow logic.



Data validation and reconciliation.



Apply IFRS 15 compliance logic to ensure proper matching of expenses to earning periods.











🧱 Database Architecture



Core tables:



| Table                     | Description                                                                             |

| ------------------------- | --------------------------------------------------------------------------------------- |

| `employees`               | Basic employee master data.                                                             |

| `commissions`             | Source table recording commission payments, gross amounts, and amortization parameters. |

| `commission\_amortization` | Generated table containing monthly amortization schedule per commission.                |

| `payroll\_runs`            | Tracks payroll periods (month/year).                                                    |

| `payroll\_lines`           | Individual payroll records per employee per run.                                        |

| `v\_commission\_recognized` | View summarizing recognized commissions by period.                                      |

| `numbers`                 | Helper table (0–N integers) used to explode amortization months dynamically.            |



Key stored procedures:



sp\_create\_amortization\_for\_commission → Builds amortization schedule for one commission.

sp\_create\_amortization\_all → (optional) Batch procedure to process all commissions.

sp\_reconcile\_commissions → Validates total amortization equals gross commission (accuracy control).







⚙️ How It Works



1. Commissions are recorded in the commissions table with:



Gross amount



Amortization start date



Amortization months



2\. Stored procedure sp\_create\_amortization\_for\_commission:



Reads parameters from commissions.



Deletes any previous amortization records for that commission.



Inserts monthly amortization rows (using the numbers helper table).



Adjusts the final month for rounding differences.



3\. Amortization data is joined with payroll to calculate period-level expense recognition.

4\. Validation queries confirm each commission’s amortization totals match its gross amount (to the cent).

5\. Outputs can be exported to CSV for reporting or linked to BI tools for visualization.





📂 Folder Structure



01\_Create\_Tables/         → Schema definitions (DDL)

02\_Insert\_Data/           → Sample data scripts

03\_Queries/               → Analytical \& validation queries

04\_Outputs/               → Exports, reports, and screenshots

05\_Documentation/         → README.md and supporting notes

06\_Extras/                → Extra notes of the overall process







🧠 Key Skills Demonstrated



* SQL Design \& Architecture



Normalized schema for accounting processes

Referential integrity between payroll, commissions, and amortization tables



* ETL \& Data Automation



Dynamic record generation via helper table

Stored procedure logic with variables, loops, and dynamic inserts



* Accounting Intelligence



IFRS 15-compliant matching of expense recognition

Amortization and residual adjustment logic



* Data Quality Control



Validation queries using aggregation and HAVING filters

Rounding and reconciliation logic



* Reporting \& Export

Creation of CSV/BI-ready datasets for financial analysis









🧪 Validation Example



SELECT

&nbsp; c.commission\_id,

&nbsp; c.gross\_amount,

&nbsp; COALESCE(SUM(ca.recognized\_amount),0) AS total\_recognized,

&nbsp; ROUND(c.gross\_amount - COALESCE(SUM(ca.recognized\_amount),0),2) AS diff

FROM commissions c

LEFT JOIN commission\_amortization ca 

&nbsp; ON ca.commission\_id = c.commission\_id

GROUP BY c.commission\_id

HAVING ABS(diff) > 0.01;



✅ Expected Result: No rows returned (ensures every commission amortizes fully).





🚀 Future Enhancements



Python layer for automated monthly amortization runs and CSV generation.

Integration with Power BI or Tableau for visual dashboards.

Accounting journal export to simulate posting entries to ERP systems.

Web interface for user-triggered amortization runs (via Flask or Node.js).





🧾 License



This project is provided for educational and professional demonstration purposes.

All sample data is fictional. Redistribution permitted with attribution.




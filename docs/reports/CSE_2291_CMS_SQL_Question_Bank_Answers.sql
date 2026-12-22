-- CSE 2291 Database Lab Practical: Construction Management System
-- MySQL 8 compatible query answers

-- ============================================================
-- Participant 01: Md Mohon Sarker
-- ============================================================

-- Q1. Project name, location, budget, and recorded expenses; at least one expense; highest expense first.
SELECT p.project_name, p.location, p.budget,
       SUM(e.amount) AS total_expenses
FROM projects p
JOIN expenses e ON e.project_id = p.id
GROUP BY p.id, p.project_name, p.location, p.budget
ORDER BY total_expenses DESC;

-- Q2. Managers with more than one project and average budget > 5,000,000.
SELECT u.full_name AS manager_name,
       COUNT(*) AS project_count,
       AVG(p.budget) AS average_budget
FROM users u
JOIN projects p ON p.manager_user_id = u.id
GROUP BY u.id, u.full_name
HAVING COUNT(*) > 1 AND AVG(p.budget) > 5000000;

-- Q3. First calculate each project's expenses (projects without expenses get zero),
-- then compare each total with the average of all project totals.
WITH project_expenses AS (
    SELECT p.id, p.project_name, p.budget,
           COALESCE(SUM(e.amount), 0) AS total_expenses
    FROM projects p
    LEFT JOIN expenses e ON e.project_id = p.id
    GROUP BY p.id, p.project_name, p.budget
)
SELECT project_name, budget, total_expenses,
       budget - total_expenses AS remaining_budget
FROM project_expenses
WHERE total_expenses > (
    SELECT AVG(total_expenses)
    FROM project_expenses
);

-- ============================================================
-- Participant 02: Rabby Hassan Saref
-- ============================================================

-- Q4. Requests waiting for Accountant review.
SELECT c.client_name, p.project_name, br.unit_label,
       br.agreed_amount, br.request_no, br.status
FROM booking_requests AS br
JOIN clients AS c ON c.id = br.client_id
JOIN projects AS p ON p.id = br.project_id
WHERE br.status = 'pending_accountant';

-- Q5. Projects with at least 3 flats and average flat price > 2,000,000.
SELECT p.project_name,
       COUNT(f.id) AS total_flats,
       AVG(f.price) AS average_flat_price,
       MAX(f.price) AS maximum_flat_price
FROM projects AS p
JOIN flats AS f ON f.project_id = p.id
GROUP BY p.id, p.project_name
HAVING COUNT(f.id) >= 3
   AND AVG(f.price) > 2000000;

-- Q6. Projects with flats but no confirmed bookings.
SELECT p.id AS project_id, p.project_name,
       COUNT(DISTINCT f.id) AS number_of_flats
FROM projects AS p
JOIN flats AS f ON f.project_id = p.id
LEFT JOIN bookings AS b
       ON b.project_id = p.id AND b.status = 'booked'
WHERE b.id IS NULL
GROUP BY p.id, p.project_name;

-- ============================================================
-- Participant 03: Md Shihab Uddin
-- ============================================================

-- Q7. Expense totals by explicit category code.
SELECT p.project_name,
       SUM(CASE WHEN e.category = 1 THEN e.amount ELSE 0 END) AS materials,
       SUM(CASE WHEN e.category = 2 THEN e.amount ELSE 0 END) AS labor,
       SUM(CASE WHEN e.category = 3 THEN e.amount ELSE 0 END) AS overhead,
       SUM(CASE WHEN e.category = 4 THEN e.amount ELSE 0 END) AS other
FROM projects AS p
LEFT JOIN expenses AS e ON e.project_id = p.id
GROUP BY p.id, p.project_name;

-- Q8. Clients with more than one confirmed booking; aggregate payments separately to avoid duplicate totals.
SELECT c.client_name,
       COUNT(b.id) AS confirmed_bookings,
       SUM(b.agreed_amount) AS total_booked_amount,
       COALESCE(payments.total_approved_payments, 0) AS total_approved_payment_amount
FROM clients AS c
JOIN bookings AS b ON b.client_id = c.id AND b.status = 'booked'
LEFT JOIN (
    SELECT b2.client_id, SUM(cp.amount) AS total_approved_payments
    FROM bookings AS b2
    JOIN client_payments AS cp ON cp.booking_id = b2.id
    WHERE b2.status = 'booked' AND cp.status = 'approved'
    GROUP BY b2.client_id
) AS payments ON payments.client_id = c.id
GROUP BY c.id, c.client_name, payments.total_approved_payments
HAVING COUNT(b.id) > 1;

-- Q9. All requests and optional confirmed booking ID/result.
SELECT br.request_no, c.client_name, p.project_name, br.status AS request_status,
       b.id AS booking_id,
       CASE WHEN b.id IS NULL THEN 'Not Confirmed' ELSE 'Confirmed' END AS booking_result
FROM booking_requests AS br
JOIN clients AS c ON c.id = br.client_id
JOIN projects AS p ON p.id = br.project_id
LEFT JOIN bookings AS b ON b.booking_request_id = br.id AND b.status = 'booked';

-- ============================================================
-- Participant 04: Md Shazid Hasan
-- ============================================================

-- Q10. Include projects even when manager/designer assignments are missing.
SELECT p.project_name,
       manager.full_name AS manager_name,
       designer.full_name AS designer_name,
       p.budget, p.actual_end_date AS actual_completion_date
FROM projects AS p
LEFT JOIN users AS manager ON manager.id = p.manager_user_id
LEFT JOIN users AS designer ON designer.id = p.designer_user_id;

-- Q11. Clients whose approved payments total more than 5,000,000.
SELECT c.client_name,
       SUM(cp.amount) AS total_approved_payments,
       AVG(cp.amount) AS average_approved_payment,
       COUNT(cp.id) AS approved_payment_transactions
FROM clients AS c
JOIN client_payments AS cp ON cp.status = 'approved'
JOIN bookings AS b ON b.id = cp.booking_id AND b.client_id = c.id
GROUP BY c.id, c.client_name
HAVING SUM(cp.amount) > 5000000;

-- Q12. Projects whose budget is above the average project budget.
SELECT p.project_name, p.project_type, p.location, p.budget,
       manager.full_name AS manager_name,
       designer.full_name AS designer_name
FROM projects AS p
LEFT JOIN users AS manager ON manager.id = p.manager_user_id
LEFT JOIN users AS designer ON designer.id = p.designer_user_id
WHERE p.budget > (SELECT AVG(budget) FROM projects);

-- ============================================================
-- Participant 05: Md Hosanur
-- ============================================================

-- Q13. User counts for each role, including roles without users.
SELECT r.role_name,
       COUNT(u.id) AS registered_users,
       SUM(CASE WHEN u.status = 1 THEN 1 ELSE 0 END) AS active_users,
       SUM(CASE WHEN u.status = 0 THEN 1 ELSE 0 END) AS inactive_users
FROM roles AS r
LEFT JOIN users AS u ON u.role_id = r.id
GROUP BY r.id, r.role_name;

-- Q14. Users who recorded expenses for at least two different projects.
SELECT u.full_name,
       COUNT(DISTINCT e.project_id) AS projects_handled,
       SUM(e.amount) AS total_recorded_expense
FROM users AS u
JOIN expenses AS e ON e.recorded_by = u.id
GROUP BY u.id, u.full_name
HAVING COUNT(DISTINCT e.project_id) >= 2;

-- Q15. Project financial summary; include only projects where approved income exceeds expenses.
SELECT p.project_name,
       COALESCE(flats.total_flat_inventory_value, 0) AS total_flat_inventory_value,
       COALESCE(expenses.total_expenses, 0) AS total_recorded_expenses,
       COALESCE(payments.approved_income, 0) AS total_approved_payment_income,
       COALESCE(payments.approved_income, 0) - COALESCE(expenses.total_expenses, 0)
           AS income_minus_expenses
FROM projects AS p
LEFT JOIN (
    SELECT project_id, SUM(price) AS total_flat_inventory_value
    FROM flats GROUP BY project_id
) AS flats ON flats.project_id = p.id
LEFT JOIN (
    SELECT project_id, SUM(amount) AS total_expenses
    FROM expenses GROUP BY project_id
) AS expenses ON expenses.project_id = p.id
LEFT JOIN (
    SELECT b.project_id, SUM(cp.amount) AS approved_income
    FROM bookings AS b
    JOIN client_payments AS cp ON cp.booking_id = b.id
    WHERE b.status = 'booked' AND cp.status = 'approved'
    GROUP BY b.project_id
) AS payments ON payments.project_id = p.id
WHERE COALESCE(payments.approved_income, 0) > COALESCE(expenses.total_expenses, 0);

-- ============================================================
-- Participant 06: Md Sakibur
-- ============================================================

-- Q16. Project/status combinations with more than one request.
SELECT p.project_name, br.status AS request_status,
       COUNT(br.id) AS number_of_requests
FROM booking_requests AS br
JOIN projects AS p ON p.id = br.project_id
GROUP BY p.id, p.project_name, br.status
HAVING COUNT(br.id) > 1;

-- Q17. Confirmed bookings, approved payments, and outstanding amount.
SELECT p.project_name, c.client_name, b.unit_label, b.agreed_amount,
       COALESCE(SUM(CASE WHEN cp.status = 'approved' THEN cp.amount ELSE 0 END), 0)
           AS total_approved_payments,
       b.agreed_amount - COALESCE(SUM(CASE WHEN cp.status = 'approved' THEN cp.amount ELSE 0 END), 0)
           AS outstanding_amount
FROM bookings AS b
JOIN projects AS p ON p.id = b.project_id
JOIN clients AS c ON c.id = b.client_id
LEFT JOIN client_payments AS cp ON cp.booking_id = b.id
WHERE b.status = 'booked'
GROUP BY b.id, p.project_name, c.client_name, b.unit_label, b.agreed_amount;

-- Q18. Combined request and confirmed booking report.
SELECT p.project_name, c.client_name, br.unit_label,
       br.agreed_amount AS amount, br.created_at AS record_date,
       'Request' AS record_type
FROM booking_requests AS br
JOIN projects AS p ON p.id = br.project_id
JOIN clients AS c ON c.id = br.client_id
UNION
SELECT p.project_name, c.client_name, b.unit_label,
       b.agreed_amount AS amount, b.booking_date AS record_date,
       'Booking' AS record_type
FROM bookings AS b
JOIN projects AS p ON p.id = b.project_id
JOIN clients AS c ON c.id = b.client_id;

-- ============================================================
-- Participant 07: Junaky
-- ============================================================

-- Q19. All clients, including clients without a linked user account.
SELECT c.client_name,
       COALESCE(u.full_name, 'Not Linked') AS account_name,
       COALESCE(u.email, 'Not Linked') AS account_email,
       CASE WHEN u.id IS NULL THEN 'Not Linked'
            WHEN u.status = 1 THEN 'Active'
            WHEN u.status = 0 THEN 'Inactive'
            ELSE CAST(u.status AS CHAR)
       END AS account_status
FROM clients AS c
LEFT JOIN users AS u ON u.id = c.user_id;

-- Q20. Project types with at least two projects and average expense > 1,000,000.
SELECT project_summary.project_type,
       COUNT(*) AS number_of_projects,
       AVG(project_summary.budget) AS average_budget,
       AVG(project_summary.total_expenses) AS average_total_expenses
FROM (
    SELECT p.id, p.project_type, p.budget,
           COALESCE(SUM(e.amount), 0) AS total_expenses
    FROM projects AS p
    LEFT JOIN expenses AS e ON e.project_id = p.id
    GROUP BY p.id, p.project_type, p.budget
) AS project_summary
GROUP BY project_summary.project_type
HAVING COUNT(*) >= 2
   AND AVG(project_summary.total_expenses) > 1000000;

-- Q21. Clients with requests but no confirmed booking.
SELECT c.client_name, c.phone,
       COUNT(DISTINCT br.id) AS total_submitted_requests
FROM clients AS c
JOIN booking_requests AS br ON br.client_id = c.id
LEFT JOIN bookings AS b ON b.client_id = c.id AND b.status = 'booked'
GROUP BY c.id, c.client_name, c.phone
HAVING COUNT(DISTINCT b.id) = 0;

-- ============================================================
-- Participant 08: Brishty
-- ============================================================

-- Q22. Project dates, assigned manager, and elapsed duration.
-- For unfinished projects, duration is measured through today.
SELECT p.project_name, p.start_date, p.estimated_end_date, p.actual_end_date,
       u.full_name AS manager_name,
       DATEDIFF(COALESCE(p.actual_end_date, CURDATE()), p.start_date) AS project_duration_days,
       CASE WHEN p.actual_end_date IS NOT NULL THEN 'Completed'
            ELSE 'Not Completed'
       END AS completion_status
FROM projects AS p
LEFT JOIN users AS u ON u.id = p.manager_user_id;

-- Q23. Users who recorded and approved payments; more than one approved payment.
SELECT u.full_name,
       SUM(CASE WHEN cp.recorded_by = u.id THEN 1 ELSE 0 END) AS payments_recorded,
       SUM(CASE WHEN cp.approved_by = u.id AND cp.status = 'approved' THEN 1 ELSE 0 END)
           AS payments_approved,
       SUM(CASE WHEN cp.approved_by = u.id AND cp.status = 'approved' THEN cp.amount ELSE 0 END)
           AS total_approved_payment_amount
FROM users AS u
JOIN client_payments AS cp
  ON cp.recorded_by = u.id OR cp.approved_by = u.id
GROUP BY u.id, u.full_name
HAVING SUM(CASE WHEN cp.recorded_by = u.id THEN 1 ELSE 0 END) >= 1
   AND SUM(CASE WHEN cp.approved_by = u.id AND cp.status = 'approved' THEN 1 ELSE 0 END) > 1;

-- Q24. Approved payment and rejected request activity, newest first.
SELECT c.client_name, p.project_name, cp.amount,
       cp.payment_date AS activity_date,
       'Approved Payment' AS activity_type
FROM client_payments AS cp
JOIN bookings AS b ON b.id = cp.booking_id
JOIN clients AS c ON c.id = b.client_id
JOIN projects AS p ON p.id = b.project_id
WHERE cp.status = 'approved'
UNION ALL
SELECT c.client_name, p.project_name, br.agreed_amount AS amount,
       DATE(br.created_at) AS activity_date,
       'Rejected Request' AS activity_type
FROM booking_requests AS br
JOIN clients AS c ON c.id = br.client_id
JOIN projects AS p ON p.id = br.project_id
WHERE br.status = 'rejected'
ORDER BY activity_date DESC;

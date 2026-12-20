-- Set 2 – Insurance Policy Reporting
CREATE DATABASE insurance_management;

USE insurance_management;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(100) NOT NULL,
    dob DATE NOT NULL,
    city VARCHAR(50),
    email VARCHAR(100) UNIQUE
);
CREATE TABLE products (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(50) NOT NULL UNIQUE
);
CREATE TABLE agents (
    agent_id INT PRIMARY KEY AUTO_INCREMENT,
    agent_name VARCHAR(100) NOT NULL
);
CREATE TABLE policies (
    policy_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_number VARCHAR(20) UNIQUE NOT NULL,
    customer_id INT NOT NULL,
    product_id INT NOT NULL,
    agent_id INT NOT NULL,
    start_date DATE NOT NULL,
    expiry_date DATE NOT NULL,
    status VARCHAR(20) DEFAULT 'Active',
    CHECK (status IN ('Active', 'Expired', 'Cancelled')),
    CHECK (expiry_date > start_date),
    FOREIGN KEY (customer_id)REFERENCES customers(customer_id),
    FOREIGN KEY (product_id)REFERENCES products(product_id),
    FOREIGN KEY (agent_id)REFERENCES agents(agent_id)
);
CREATE TABLE premiums (
    premium_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    premium_amount DECIMAL(12,2) NOT NULL,
    payment_date DATE NOT NULL,
    CHECK (premium_amount > 0),
    FOREIGN KEY (policy_id)REFERENCES policies(policy_id)
);
CREATE TABLE claims (
    claim_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    claim_amount DECIMAL(12,2) NOT NULL,
    claim_date DATE NOT NULL,
    claim_status VARCHAR(20) NOT NULL,
    CHECK (claim_amount > 0),
    CHECK (claim_status IN('Approved', 'Pending', 'Rejected')),
    FOREIGN KEY (policy_id)REFERENCES policies(policy_id)
);
INSERT INTO customers(customer_name, dob, city, email)
VALUES('Pooja', '2001-05-10', 'Chennai', 'pooja@example.com'),
('Arun', '1991-03-15', 'Madurai', 'arun@example.com'),
('Priya', '1981-07-20', 'Chennai', 'priya@example.com'),
('Kumar', '1971-02-12', 'Coimbatore', 'kumar@example.com'),
('Divya', '1998-08-25', 'Salem', 'divya@example.com'),
('Ramesh', '1961-06-18', 'Trichy', 'ramesh@example.com');
INSERT INTO products (product_name)
VALUES('Health Insurance'),
('Life Insurance'),('Vehicle Insurance');
INSERT INTO agents (agent_name)
VALUES('Ravi'),('Meena'),('Suresh'),('Lakshmi'),
('Karthik');
INSERT INTO policies
(policy_number, customer_id, product_id, agent_id,
 start_date, expiry_date, status)
VALUES
('POL100001', 1, 1, 1, '2026-01-05', '2027-01-05', 'Active'),
('POL100002', 1, 2, 2, '2026-02-10', '2027-02-10', 'Active'),
('POL100003', 2, 3, 3, '2026-01-10', '2027-01-10', 'Active'),
('POL100004', 3, 1, 1, '2026-03-15', '2027-03-15', 'Active'),
('POL100005', 4, 2, 4, '2026-03-20', '2027-03-20', 'Active'),
('POL100006', 5, 3, 5, '2026-04-05', '2027-04-05', 'Active'),
('POL100007', 2, 1, 3, '2026-04-15', '2027-04-15', 'Active'),
('POL100008', 6, 2, 2, '2025-12-01', '2026-12-01', 'Expired');
INSERT INTO premiums(policy_id, premium_amount, payment_date)
VALUES(1, 10000, '2026-01-05'),
(2, 20000, '2026-02-10'),
(3, 8000, '2026-01-10'),
(4, 15000, '2026-03-15'),
(5, 25000, '2026-03-20'),
(6, 12000, '2026-04-05'),
(7, 5000, '2026-04-15'),
(8, 15000, '2025-12-01');
INSERT INTO claims(policy_id, claim_amount, claim_date, claim_status)
VALUES(1, 8000, '2026-06-10', 'Approved'),
(3, 5000, '2026-07-15', 'Approved'),
(4, 12000, '2026-08-20', 'Approved'),
(5, 10000, '2026-09-05', 'Approved'),
(6, 3000, '2026-10-12', 'Pending');

-- TASK :1. Write eight queries: policies expiring in the next 30 days, premium per product, customers with more
-- than one active policy, claim ratio per product, policies without claims, average premium by age
-- band, monthly new policies and the top-5 agents by premium.

-- Query 1: Policies Expiring in the Next 30 Days
SELECT p.policy_number,c.customer_name,p.expiry_date,DATEDIFF(p.expiry_date, '2026-12-20')
AS days_remaining
FROM policies p
INNER JOIN customers c
ON p.customer_id = c.customer_id
WHERE p.expiry_date BETWEEN '2026-12-20'
AND DATE_ADD('2026-12-20', INTERVAL 30 DAY)
AND p.status = 'Active'
ORDER BY p.expiry_date;

-- Query 2: Total Premium per Product
 SELECT pr.product_name,SUM(pm.premium_amount) AS total_premium
FROM products pr
INNER JOIN policies p
ON pr.product_id = p.product_id
INNER JOIN premiums pm
ON p.policy_id = pm.policy_id
GROUP BY pr.product_id, pr.product_name
ORDER BY total_premium DESC;

-- Query 3: Customers with More Than One Active Policy
SELECT c.customer_id,c.customer_name,COUNT(p.policy_id) AS active_policies
FROM customers c
INNER JOIN policies p
ON c.customer_id = p.customer_id
WHERE p.status = 'Active'
GROUP BY c.customer_id, c.customer_name
HAVING COUNT(p.policy_id) > 1
ORDER BY c.customer_id;

-- Query 4: Claim Ratio per Product
SELECT pr.product_name,SUM(COALESCE(pm.total_premium, 0))AS total_premium,
SUM(COALESCE(cl.total_claim, 0))AS total_claim,
ROUND(SUM(COALESCE(cl.total_claim, 0)) * 100.0 /NULLIF(SUM(COALESCE(pm.total_premium, 0)), 0),
           2) AS claim_ratio
FROM products pr
INNER JOIN policies p
ON pr.product_id = p.product_id
LEFT JOIN (
    SELECT policy_id,SUM(premium_amount) AS total_premium
    FROM premiums
    GROUP BY policy_id
) as pm
ON p.policy_id = pm.policy_id
LEFT JOIN (
    SELECT policy_id,SUM(claim_amount) AS total_claim
    FROM claims
    WHERE claim_status = 'Approved'
    GROUP BY policy_id
) as cl
ON p.policy_id = cl.policy_id
GROUP BY pr.product_id, pr.product_name
ORDER BY claim_ratio DESC;

-- Query 5: Policies Without Claims
SELECT p.policy_number,c.customer_name,pr.product_name
FROM policies p
INNER JOIN customers c
ON p.customer_id = c.customer_id
INNER JOIN products pr
ON p.product_id = pr.product_id
LEFT JOIN claims cl
ON p.policy_id = cl.policy_id
WHERE cl.claim_id IS NULL
ORDER BY p.policy_number; 

-- Query 6: Average Premium by Age Band
SELECT CASE
        WHEN TIMESTAMPDIFF(YEAR, c.dob, '2026-12-20') < 30
            THEN 'Below 30'
        WHEN TIMESTAMPDIFF(YEAR, c.dob, '2026-12-20') < 45
            THEN '30-44'
        WHEN TIMESTAMPDIFF(YEAR, c.dob, '2026-12-20') < 60
            THEN '45-59'
        ELSE '60 and Above'
    END AS age_band,
    ROUND(AVG(pm.premium_amount), 2)
        AS average_premium
FROM customers c
INNER JOIN policies p
ON c.customer_id = p.customer_id
INNER JOIN premiums pm
ON p.policy_id = pm.policy_id
GROUP BY age_band;

-- Query 7: Monthly New Policies
SELECT DATE_FORMAT(start_date, '%Y-%m')
AS policy_month,COUNT(policy_id) AS new_policies
FROM policies
GROUP BY DATE_FORMAT(start_date, '%Y-%m')
ORDER BY policy_month;

-- Query 8: Top Five Agents by Premium
SELECT a.agent_id,a.agent_name,SUM(pm.premium_amount) AS total_premium
FROM agents a
INNER JOIN policies p
ON a.agent_id = p.agent_id
INNER JOIN premiums pm
ON p.policy_id = pm.policy_id
GROUP BY a.agent_id, a.agent_name
ORDER BY total_premium DESC, a.agent_id
LIMIT 5;

-- task 2. Use DATE_ADD, DATEDIFF, CASE, CONCAT and SUBSTRING to build age bands and masked
-- policy numbers.
SELECT '2026-12-20' AS reporting_date,DATE_ADD('2026-12-20', INTERVAL 30 DAY)
AS next_30_days;
           
SELECT policy_number,
       expiry_date,
       DATEDIFF(expiry_date, '2026-12-20')
           AS remaining_days
FROM policies
WHERE status = 'Active'
ORDER BY policy_id;

SELECT customer_name,
       TIMESTAMPDIFF(YEAR, dob, '2026-12-20') AS age,
CASE(
           WHEN TIMESTAMPDIFF(YEAR, dob, '2026-12-20') < 30
               THEN 'Young'
           WHEN TIMESTAMPDIFF(YEAR, dob, '2026-12-20') < 45
               THEN 'Adult'
           WHEN TIMESTAMPDIFF(YEAR, dob, '2026-12-20') < 60
               THEN 'Middle Aged'
           ELSE 'Senior Citizen'
       END AS age_band
)
FROM customers
ORDER BY customer_id;

SELECT customer_id,
       CONCAT(customer_name, ' - ', city)
           AS customer_details
FROM customers
ORDER BY customer_id;

SELECT policy_number,CONCAT(
           SUBSTRING(policy_number, 1, 3),
           '****',
           SUBSTRING(policy_number, -2)
       ) AS masked_policy_number
FROM policies
ORDER BY policy_id;

-- TAsk 3. Use GROUP BY with HAVING to 
-- find products whose claim ratio is above 60 percent.
SELECT pr.product_name,
       SUM(COALESCE(pm.total_premium, 0))
           AS total_premium,
       SUM(COALESCE(cl.total_claim, 0))
           AS total_claim,
       ROUND(
           SUM(COALESCE(cl.total_claim, 0)) * 100.0 /
           NULLIF(SUM(COALESCE(pm.total_premium, 0)), 0),2
       ) AS claim_ratio
FROM products pr
INNER JOIN policies p
ON pr.product_id = p.product_id
LEFT JOIN (
    SELECT policy_id,
           SUM(premium_amount) AS total_premium
    FROM premiums
    GROUP BY policy_id
) pm
ON p.policy_id = pm.policy_id
LEFT JOIN (
    SELECT policy_id,
           SUM(claim_amount) AS total_claim
    FROM claims
    WHERE claim_status = 'Approved'
    GROUP BY policy_id
) cl
ON p.policy_id = cl.policy_id
GROUP BY pr.product_id, pr.product_name
HAVING SUM(COALESCE(cl.total_claim, 0)) * 100.0 /
       NULLIF(SUM(COALESCE(pm.total_premium, 0)), 0) > 60;

-- task 4. Use INNER, LEFT and 
-- CROSS joins appropriately and explain the choice for each query.
-- INNER JOIN
SELECT p.policy_number,c.customer_name
FROM policies p
INNER JOIN customers c
ON p.customer_id = c.customer_id
ORDER BY p.policy_id;

-- LEFT JOIN
SELECT p.policy_number,cl.claim_amount,cl.claim_status
FROM policies p
LEFT JOIN claims cl
ON p.policy_id = cl.policy_id
ORDER BY p.policy_id;

-- CROSS JOIN
SELECT a.agent_name,pr.product_name
FROM agents a
CROSS JOIN products pr
ORDER BY a.agent_id, pr.product_id;
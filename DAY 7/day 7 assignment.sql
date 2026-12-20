CREATE DATABASE logistics_management;

USE logistics_management;
CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(50) NOT NULL,
    city VARCHAR(50)
);
CREATE TABLE hubs (
    hub_id INT PRIMARY KEY AUTO_INCREMENT,
    hub_name VARCHAR(50) NOT NULL,
    location VARCHAR(50)
);
CREATE TABLE carriers (
    carrier_id INT PRIMARY KEY AUTO_INCREMENT,
    carrier_name VARCHAR(50) NOT NULL
);
CREATE TABLE employees (
    employee_id INT PRIMARY KEY AUTO_INCREMENT,
    employee_name VARCHAR(50) NOT NULL,
    supervisor_id INT,
    FOREIGN KEY (supervisor_id)REFERENCES employees(employee_id)
);
CREATE TABLE shipments (
    shipment_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_id INT NOT NULL,
    carrier_id INT NOT NULL,
    source_hub INT NOT NULL,
    destination_hub INT NOT NULL,
    shipping_cost DECIMAL(10,2),
    shipment_date DATE,
    expected_date DATE,
    delivered_date DATE,
    FOREIGN KEY (customer_id)REFERENCES customers(customer_id),
    FOREIGN KEY (carrier_id)REFERENCES carriers(carrier_id),
    FOREIGN KEY (source_hub)REFERENCES hubs(hub_id),
    FOREIGN KEY (destination_hub)REFERENCES hubs(hub_id)
);
CREATE TABLE delivery_events (
    event_id INT PRIMARY KEY AUTO_INCREMENT,
    shipment_id INT NOT NULL,
    event_status VARCHAR(50),
    event_date DATE,
    FOREIGN KEY (shipment_id)REFERENCES shipments(shipment_id)
);
INSERT INTO customers (customer_name, city)
VALUES('Pooja', 'Chennai'),
('Arun', 'Madurai'),
('Priya', 'Coimbatore'),
('Kumar', 'Salem'),
('Divya', 'Trichy');
INSERT INTO hubs (hub_name, location)
VALUES('Chennai Hub', 'Chennai'),
('Madurai Hub', 'Madurai'),
('Coimbatore Hub', 'Coimbatore'),
('Salem Hub', 'Salem');
INSERT INTO carriers (carrier_name)
VALUES('Blue Dart'),('DTDC'),('Delhivery'),('FedEx');
INSERT INTO employees (employee_name, supervisor_id)
VALUES('Ravi', NULL),('Meena', 1),('Suresh', 1),('Karthik', 2),
('Lakshmi', 2);
INSERT INTO shipments
(customer_id, carrier_id, source_hub,
 destination_hub, shipping_cost,
 shipment_date, expected_date, delivered_date)
VALUES(1, 1, 1, 2, 500, '2026-12-01', '2026-12-03', '2026-12-06'),
(1, 2, 2, 1, 800, '2026-12-01', '2026-12-04', '2026-12-05'),
(1, 1, 1, 3, 1200, '2026-12-02', '2026-12-05', '2026-12-09'),
(1, 3, 3, 4, 700, '2026-12-03', '2026-12-06', '2026-12-06'),
(2, 2, 1, 2, 900, '2026-12-04', '2026-12-07', '2026-12-08'),
(2, 3, 2, 3, 1500, '2026-12-05', '2026-12-08', '2026-12-13'),
(3, 1, 3, 1, 1000, '2026-12-06', '2026-12-09', '2026-12-11'),
(4, 2, 1, 4, 600, '2026-12-07', '2026-12-10', NULL);
INSERT INTO delivery_events
(shipment_id, event_status, event_date)
VALUES
(1, 'Delivered', '2026-12-06'),
(2, 'Delivered', '2026-12-05'),
(3, 'Delivered', '2026-12-09'),
(4, 'Delivered', '2026-12-06'),
(5, 'Delivered', '2026-12-08'),
(6, 'Delivered', '2026-12-13'),
(7, 'Delivered', '2026-12-11');

-- Task 1: Ten Business Questions Using Joins
-- Query 1: Display Shipments Delayed by More Than Two Days with Carrier Names
SELECT s.shipment_id, c.carrier_name,
       DATEDIFF(s.delivered_date, s.expected_date)
       AS delay_days
FROM shipments s
INNER JOIN carriers c
ON s.carrier_id = c.carrier_id
WHERE DATEDIFF(s.delivered_date, s.expected_date) > 2;

-- Query 2: Display Hubs with No Outbound Shipments
SELECT h.hub_id, h.hub_name
FROM hubs h
LEFT JOIN shipments s
ON h.hub_id = s.source_hub
WHERE s.shipment_id IS NULL;

-- Query 3: Display Employees with Their Supervisors
SELECT e.employee_name,
       s.employee_name AS supervisor_name
FROM employees e
LEFT JOIN employees s
ON e.supervisor_id = s.employee_id;

-- Query 4: Display Shipments with Customer Names
SELECT s.shipment_id, c.customer_name,
       s.shipping_cost
FROM shipments s
INNER JOIN customers c
ON s.customer_id = c.customer_id;

-- Query 5: Display Customers Who Have Not Made Any Shipments
SELECT c.customer_id, c.customer_name
FROM customers c
LEFT JOIN shipments s
ON c.customer_id = s.customer_id
WHERE s.shipment_id IS NULL;

-- Query 6: Display All Carriers with Their Shipment Count
SELECT c.carrier_name,
       COUNT(s.shipment_id) AS total_shipments
FROM shipments s
RIGHT JOIN carriers c
ON s.carrier_id = c.carrier_id
GROUP BY c.carrier_id, c.carrier_name;

-- Query 7: Display Shipment Source and Destination Hub Names
SELECT s.shipment_id,
       h1.hub_name AS source,
       h2.hub_name AS destination
FROM shipments s
INNER JOIN hubs h1
ON s.source_hub = h1.hub_id
INNER JOIN hubs h2
ON s.destination_hub = h2.hub_id;

-- Query 8: Display Shipments Without Delivery Events
SELECT s.shipment_id, s.shipment_date
FROM shipments s
LEFT JOIN delivery_events d
ON s.shipment_id = d.shipment_id
WHERE d.event_id IS NULL;

-- Query 9: Display Total Shipping Cost per Customer
SELECT c.customer_name,
       COALESCE(SUM(s.shipping_cost), 0)
       AS total_cost
FROM customers c
LEFT JOIN shipments s
ON c.customer_id = s.customer_id
GROUP BY c.customer_id, c.customer_name;

-- Query 10: Display Employees Working Under the Same Supervisor
SELECT e1.employee_name AS employee1,
       e2.employee_name AS employee2
FROM employees e1
INNER JOIN employees e2
ON e1.supervisor_id = e2.supervisor_id
AND e1.employee_id < e2.employee_id;

-- Task 2: Subqueries Using IN, EXISTS, ANY and ALL
-- in operator 
SELECT customer_id, customer_name
FROM customers
WHERE customer_id IN (
    SELECT customer_id
    FROM shipments
    WHERE destination_hub = 1
);
-- exists operator
SELECT c.customer_id, c.customer_name
FROM customers c
WHERE NOT EXISTS (
    SELECT 1
    FROM hubs h
    WHERE NOT EXISTS (
        SELECT 1
        FROM shipments s
        WHERE s.customer_id = c.customer_id
        AND s.destination_hub = h.hub_id
    )
);
-- ANY Operator 
SELECT c.carrier_name,
       ROUND(AVG(DATEDIFF(
           s.delivered_date, s.expected_date
       )), 2) AS average_delay
FROM carriers c
INNER JOIN shipments s
ON c.carrier_id = s.carrier_id
WHERE s.delivered_date IS NOT NULL
GROUP BY c.carrier_id, c.carrier_name
HAVING AVG(DATEDIFF(
    s.delivered_date, s.expected_date
)) > ANY (
    SELECT AVG(DATEDIFF(delivered_date, expected_date))
    FROM shipments
    WHERE delivered_date IS NOT NULL
);
-- Overall Average Delay
SELECT ROUND(
    AVG(DATEDIFF(delivered_date, expected_date)), 2
) AS overall_average
FROM shipments;
-- ALL Operator
 SELECT shipment_id, shipping_cost
FROM shipments
WHERE shipping_cost > ALL (
    SELECT shipping_cost
    FROM shipments
    WHERE source_hub = 3
);

-- Task 3: Rewrite Subqueries as Joins
-- Example 1: Customers Who Have Made Shipments
 SELECT customer_id, customer_name
FROM customers
WHERE customer_id IN (
    SELECT customer_id
    FROM shipments
);
SELECT DISTINCT c.customer_id, c.customer_name
FROM customers c
INNER JOIN shipments s
ON c.customer_id = s.customer_id;

-- Example 2: Hubs Without Outbound Shipments
SELECT h.hub_id, h.hub_name
FROM hubs h
WHERE NOT EXISTS (
    SELECT 1
    FROM shipments s
    WHERE s.source_hub = h.hub_id
);
SELECT h.hub_id, h.hub_name
FROM hubs h
LEFT JOIN shipments s
ON h.hub_id = s.source_hub
WHERE s.shipment_id IS NULL;

-- Task 4:Write a nested subquery that finds branches whose 
-- highest loan is greater than the average of all
-- branch maximums.
SELECT h.hub_name,
       (
           SELECT MAX(s.shipping_cost)
           FROM shipments s
           WHERE s.source_hub = h.hub_id
           AND s.shipping_cost < (
               SELECT MAX(s2.shipping_cost)
               FROM shipments s2
               WHERE s2.source_hub = h.hub_id
           )
       ) AS second_highest_cost
FROM hubs h;
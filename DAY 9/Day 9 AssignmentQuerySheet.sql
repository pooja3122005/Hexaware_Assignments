CREATE DATABASE insurance_processing;

USE insurance_processing;

CREATE TABLE customers (
    customer_id INT PRIMARY KEY AUTO_INCREMENT,
    customer_name VARCHAR(50) NOT NULL,
    city VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15)
);
CREATE TABLE policies (
    policy_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_number VARCHAR(20) UNIQUE NOT NULL,
    customer_id INT NOT NULL,
    policy_type VARCHAR(30),
    premium_amount DECIMAL(10,2) NOT NULL,
    due_date DATE NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'ACTIVE',
    payment_status VARCHAR(20) NOT NULL,
    CHECK (premium_amount > 0),
    CHECK (status IN ('ACTIVE', 'LAPSED', 'EXPIRED')),
    CHECK (payment_status IN ('PAID', 'UNPAID')),
    FOREIGN KEY (customer_id)REFERENCES customers(customer_id)
) ENGINE = InnoDB;
CREATE TABLE claims (
    claim_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    claim_amount DECIMAL(10,2),
    claim_status VARCHAR(20) NOT NULL,
    CHECK (claim_status IN('APPROVED', 'PENDING', 'REJECTED')),
    FOREIGN KEY (policy_id)REFERENCES policies(policy_id)
) ENGINE = InnoDB;
CREATE TABLE policy_audit (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    policy_id INT NOT NULL,
    action_type VARCHAR(30),
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    old_premium DECIMAL(10,2),
    new_premium DECIMAL(10,2),
    action_date DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (policy_id)REFERENCES policies(policy_id)
) ENGINE = InnoDB;
INSERT INTO customers
(customer_name, city, email, phone)
VALUES
('Pooja', 'Chennai', 'pooja@example.com', '9876500001'),
('Arun', 'Madurai', 'arun@example.com', '9876500002'),
('Priya', 'Coimbatore', 'priya@example.com', '9876500003'),
('Kumar', 'Salem', 'kumar@example.com', '9876500004'),
('Divya', 'Trichy', 'divya@example.com', '9876500005');
INSERT INTO policies
(policy_number, customer_id, policy_type,
 premium_amount, due_date, status, payment_status)
VALUES
('POL001', 1, 'Health', 10000,
 DATE_ADD(CURDATE(), INTERVAL 10 DAY), 'ACTIVE', 'UNPAID'),
('POL002', 2, 'Life', 20000,
 DATE_ADD(CURDATE(), INTERVAL 20 DAY), 'ACTIVE', 'UNPAID'),
('POL003', 3, 'Vehicle', 15000,
 DATE_SUB(CURDATE(), INTERVAL 10 DAY), 'ACTIVE', 'UNPAID'),
('POL004', 4, 'Health', 12000,
 DATE_SUB(CURDATE(), INTERVAL 5 DAY), 'ACTIVE', 'UNPAID'),
('POL005', 5, 'Life', 25000,
 DATE_ADD(CURDATE(), INTERVAL 45 DAY), 'ACTIVE', 'PAID'),
('POL006', 1, 'Vehicle', 8000,
 DATE_ADD(CURDATE(), INTERVAL 15 DAY), 'ACTIVE', 'UNPAID');
 INSERT INTO claims
(policy_id, claim_amount, claim_status)
VALUES
(2, 5000, 'PENDING'),
(5, 8000, 'APPROVED'),
(6, 3000, 'APPROVED');
SELECT * FROM policies;
-- Task 1: Create a View for Policies Due in 30 Days
CREATE VIEW vw_policy_due AS
SELECT p.policy_id,
       p.policy_number,
       c.customer_name,
       c.city,
       p.policy_type,
       p.premium_amount,
       p.due_date,
       DATEDIFF(p.due_date, CURDATE()) AS days_remaining
FROM policies p
INNER JOIN customers c
ON p.customer_id = c.customer_id
WHERE p.due_date BETWEEN CURDATE()
AND DATE_ADD(CURDATE(), INTERVAL 30 DAY)
AND p.status = 'ACTIVE';

SELECT * FROM vw_policy_due;

-- 2. Write sp_renew_policy with validation (active policy, no pending claim), premium recalculation and
-- an audit row inside a transaction with an exit handler.
DELIMITER //

CREATE PROCEDURE sp_renew_policy(
    IN p_policy_id INT
)
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE v_old_premium DECIMAL(10,2);
    DECLARE v_new_premium DECIMAL(10,2);
    DECLARE v_pending_claims INT;
    DECLARE v_exists INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    SELECT COUNT(*) INTO v_exists
    FROM policies
    WHERE policy_id = p_policy_id;

    IF v_exists = 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy does not exist';
    END IF;

    SELECT status, premium_amount
    INTO v_status, v_old_premium
    FROM policies
    WHERE policy_id = p_policy_id
    FOR UPDATE;

    IF v_status <> 'ACTIVE' THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy is not active';
    END IF;

    SELECT COUNT(*) INTO v_pending_claims
    FROM claims
    WHERE policy_id = p_policy_id
    AND claim_status = 'PENDING';

    IF v_pending_claims > 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Policy has pending claims';
    END IF;

    SET v_new_premium = v_old_premium * 1.05;

    UPDATE policies
    SET premium_amount = v_new_premium,
        due_date = DATE_ADD(due_date, INTERVAL 1 MONTH),
        payment_status = 'UNPAID'
    WHERE policy_id = p_policy_id;

    INSERT INTO policy_audit
    (policy_id, action_type, old_status, new_status,
     old_premium, new_premium)
    VALUES
    (p_policy_id, 'RENEWAL', v_status, 'ACTIVE',
	v_old_premium, v_new_premium);
    COMMIT;
    SELECT 'Policy Renewed Successfully' AS message;
END //
DELIMITER ;
CALL sp_renew_policy(1);
SELECT policy_id, policy_number,
       premium_amount, status
FROM policies
WHERE policy_id = 1;
CALL sp_renew_policy(2);

SELECT policy_id, action_type,
       old_status, new_status,
       old_premium, new_premium
FROM policy_audit;

-- task 3. Create fn_premium_with_no_claim_discount and use it in a report.

DELIMITER //

CREATE FUNCTION fn_premium_with_no_claim_discount(
    p_premium DECIMAL(10,2),
    p_claim_count INT
)
RETURNS DECIMAL(10,2)
DETERMINISTIC
NO SQL
BEGIN
    IF p_claim_count = 0 THEN
        RETURN p_premium * 0.90;
    ELSE
        RETURN p_premium;
    END IF;
END //

DELIMITER ;
 SELECT fn_premium_with_no_claim_discount(10000, 0)
AS discounted_premium; 

SELECT fn_premium_with_no_claim_discount(10000, 1)
AS discounted_premium;

SELECT p.policy_number,
       c.customer_name,
       p.premium_amount,
       COUNT(cl.claim_id) AS claim_count,

       fn_premium_with_no_claim_discount(
           p.premium_amount,
           COUNT(cl.claim_id)
       ) AS discounted_premium

FROM policies p
INNER JOIN customers c
ON p.customer_id = c.customer_id

LEFT JOIN claims cl
ON p.policy_id = cl.policy_id
AND cl.claim_status IN ('APPROVED', 'PENDING')

GROUP BY p.policy_id, p.policy_number,
         c.customer_name, p.premium_amount

ORDER BY p.policy_id;

-- Task 4. Write a cursor with a NOT FOUND handler that loops over policies with a lapsed premium, sets the
-- status to LAPSED and logs each update; then rewrite set-based.
SELECT policy_id, policy_number,
       premium_amount, status, payment_status
FROM policies
WHERE due_date < CURDATE()
AND payment_status = 'UNPAID'
AND status = 'ACTIVE';
-- Create Cursor Procedure
DELIMITER //

CREATE PROCEDURE sp_lapse_policies(
    INOUT p_count INT
)
BEGIN
    DECLARE v_policy_id INT;
    DECLARE v_premium DECIMAL(10,2);
    DECLARE done INT DEFAULT 0;
    DECLARE v_processed INT DEFAULT 0;

    DECLARE policy_cursor CURSOR FOR
        SELECT policy_id, premium_amount
        FROM policies
        WHERE due_date < CURDATE()
        AND payment_status = 'UNPAID'
        AND status = 'ACTIVE'
        FOR UPDATE;

    DECLARE CONTINUE HANDLER FOR NOT FOUND
        SET done = 1;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    START TRANSACTION;
    OPEN policy_cursor;
    policy_loop: LOOP
        FETCH policy_cursor
        INTO v_policy_id, v_premium;
        IF done = 1 THEN
            LEAVE policy_loop;
        END IF;
        
        UPDATE policies
        SET status = 'LAPSED'
        WHERE policy_id = v_policy_id;

        INSERT INTO policy_audit
        (policy_id, action_type, old_status, new_status,
         old_premium, new_premium)
        VALUES
        (v_policy_id, 'LAPSE', 'ACTIVE', 'LAPSED',
         v_premium, v_premium);

        SET v_processed = v_processed + 1;
    END LOOP;
    CLOSE policy_cursor;
    COMMIT;
    SET p_count = p_count + v_processed;
END //
DELIMITER ;

SET @processed_count = 0;

CALL sp_lapse_policies(@processed_count);

SELECT @processed_count AS processed_policies;

SELECT policy_id, action_type,
       old_status, new_status
FROM policy_audit;
-- Reset Sample Data for Comparison
DELETE FROM policy_audit
WHERE action_type = 'LAPSE'
AND policy_id IN (3, 4);

UPDATE policies
SET status = 'ACTIVE'
WHERE policy_id IN (3, 4);
-- Set-Based Query
START TRANSACTION;


SELECT policy_id
FROM policies
WHERE due_date < CURDATE()
AND payment_status = 'UNPAID'
AND status = 'ACTIVE'
FOR UPDATE;

INSERT INTO policy_audit
(policy_id, action_type, old_status, new_status,
 old_premium, new_premium)

SELECT policy_id, 'LAPSE', status, 'LAPSED',
       premium_amount, premium_amount
FROM policies
WHERE due_date < CURDATE()
AND payment_status = 'UNPAID'
AND status = 'ACTIVE';
 set sql_safe_updates=0;
UPDATE policies
SET status = 'LAPSED'
WHERE due_date < CURDATE()
AND payment_status = 'UNPAID'
AND status = 'ACTIVE';

SELECT ROW_COUNT() AS processed_policies;

COMMIT;

SELECT policy_id, policy_number, status
FROM policies
WHERE status = 'LAPSED';

-- Task 5. Use an INOUT parameter to pass a running count of processed policies back to the caller.
DELETE FROM policy_audit
WHERE action_type = 'LAPSE'
AND policy_id IN (3, 4);

UPDATE policies
SET status = 'ACTIVE'
WHERE policy_id IN (3, 4);

SET @processed_count = 5;

CALL sp_lapse_policies(@processed_count);

SELECT @processed_count AS total_processed;
-- Running count
DELETE FROM policy_audit
WHERE action_type = 'LAPSE'
AND policy_id IN (3, 4);

UPDATE policies
SET status = 'ACTIVE'
WHERE policy_id IN (3, 4);
SET @processed_count = 0;


CALL sp_lapse_policies(@processed_count);

SELECT @processed_count AS total_processed;
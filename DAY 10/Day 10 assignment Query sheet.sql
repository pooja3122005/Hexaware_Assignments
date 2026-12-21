CREATE DATABASE retail_price_management;

USE retail_price_management;
CREATE TABLE product_price (
    product_id INT PRIMARY KEY AUTO_INCREMENT,
    product_name VARCHAR(50) NOT NULL,
    cost_price DECIMAL(10,2) NOT NULL,
    selling_price DECIMAL(10,2) NOT NULL,

    CHECK (cost_price > 0),
    CHECK (selling_price >= cost_price)
) ENGINE = InnoDB;
CREATE TABLE price_audit (
    audit_id INT PRIMARY KEY AUTO_INCREMENT,
    product_id INT NOT NULL,
    old_price DECIMAL(10,2),
    new_price DECIMAL(10,2),
    changed_by VARCHAR(255),
    changed_at DATETIME DEFAULT CURRENT_TIMESTAMP,

    FOREIGN KEY (product_id)
        REFERENCES product_price(product_id)
) ENGINE = InnoDB;
INSERT INTO product_price
(product_name, cost_price, selling_price)
VALUES
('Laptop', 35000, 40000),
('Mobile', 12000, 15000),
('Headphones', 1000, 1500),
('Keyboard', 500, 800),
('Mouse', 300, 500);
SELECT * FROM product_price;

-- Task 1 . Create an AFTER UPDATE trigger on product_price that records the old price, the new price, the
-- user and the time into price_audit using OLD and NEW.
-- Task 1: Create an AFTER UPDATE trigger
-- to record price changes in price_audit

-- Step 1: Remove existing trigger
DROP TRIGGER IF EXISTS trg_price_audit;

-- Step 2: Create trigger
DELIMITER //

CREATE TRIGGER trg_price_audit
AFTER UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF OLD.selling_price <> NEW.selling_price THEN

        INSERT INTO price_audit
        (
            product_id,
            old_price,
            new_price,
            changed_by,
            changed_at
        )
        VALUES
        (
            NEW.product_id,
            OLD.selling_price,
            NEW.selling_price,
            USER(),
            NOW()
        );

    END IF;
END //

DELIMITER ;

-- Step 3: Check available products
SELECT * FROM product_price;

-- Step 4: Check constraints
SELECT constraint_name, check_clause
FROM information_schema.check_constraints
WHERE constraint_schema = DATABASE()
AND constraint_name LIKE 'product_price_chk_%';

-- Step 5: Update product price
UPDATE product_price
SET selling_price = cost_price + 100
WHERE product_id = 1;

-- Step 6: Verify updated price
SELECT * FROM product_price
WHERE product_id = 1;

-- Step 7: Check audit records
SELECT * FROM price_audit;

-- Step 8: Verify trigger
SHOW TRIGGERS;
-- Task 2. Create a BEFORE UPDATE trigger that rejects any price below cost using SIGNAL SQLSTATE
-- '45000' with a clear message. 


-- Create trigger
DELIMITER //

CREATE TRIGGER trg_validate_price
BEFORE UPDATE ON product_price
FOR EACH ROW
BEGIN
    IF NEW.selling_price < NEW.cost_price THEN

        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT =
        'Selling price cannot be below cost price';

    END IF;
END //

DELIMITER ;

-- Check existing records
SELECT * FROM product_price;

-- Valid update
UPDATE product_price
SET selling_price = cost_price + 500
WHERE product_id = 1;

--  Verify update
SELECT * FROM product_price
WHERE product_id = 1;

--  Verify trigger
SHOW TRIGGERS;
select * from price_audit;
UPDATE product_price
SET selling_price = cost_price - 100
WHERE product_id = 1;

-- task 3 . Test with single-row and multi-row updates and record the evidence; explain that MySQL triggers are
-- row-level.
-- Test Case 1: Valid Single-Row Update
UPDATE product_price
SET selling_price = 42000
WHERE product_id = 1;
SELECT * FROM product_price
WHERE product_id = 1;
SELECT * FROM price_audit;
-- Test Case 2: Invalid Multi-Row Update
UPDATE product_price
SET selling_price = selling_price * 0.80
WHERE product_id IN (1, 2, 3, 4, 5);
SELECT COUNT(*) AS audit_count
FROM price_audit;
-- Test Case 3: Update Without Changing the Price
UPDATE product_price
SET selling_price = 42000
WHERE product_id = 1;
-- Verify Audit Count
SELECT COUNT(*) AS audit_count
FROM price_audit;
-- Test Case 4: Invalid Single-Row Update

UPDATE product_price
SET selling_price = 10000
WHERE product_id = 2;

-- Verify Product Price
SELECT * FROM product_price
WHERE product_id = 2;

-- Verify Audit Count
SELECT COUNT(*) AS audit_count
FROM price_audit;


-- Test Case 5: Valid Multi-Row Update

UPDATE product_price
SET selling_price = selling_price * 1.10
WHERE product_id IN (3, 4, 5);
-- Verify Product Prices
SELECT * FROM product_price;
-- Verify Audit Records
SELECT * FROM price_audit
ORDER BY audit_id;

-- Task 5 .Show how to list the triggers in the schema from information_schema.
SELECT
    TRIGGER_NAME,
    EVENT_MANIPULATION,
    EVENT_OBJECT_TABLE,
    ACTION_TIMING
FROM information_schema.TRIGGERS
WHERE TRIGGER_SCHEMA = 'retail_price_management';

SHOW CREATE TRIGGER trg_price_audit;

SHOW TRIGGERS FROM retail_price_management;
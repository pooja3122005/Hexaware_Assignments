CREATE DATABASE bank_transfer;
USE bank_transfer;
CREATE TABLE accounts (
    account_id INT PRIMARY KEY AUTO_INCREMENT,
    account_holder VARCHAR(50) NOT NULL,
    balance DECIMAL(12,2) NOT NULL,
    status VARCHAR(20) DEFAULT 'Active',

    CHECK (balance >= 0),
    CHECK (status IN ('Active', 'Inactive', 'Blocked'))
) ENGINE = InnoDB;
CREATE TABLE transactions (
    transaction_id INT PRIMARY KEY AUTO_INCREMENT,
    account_id INT NOT NULL,
    transaction_type VARCHAR(20),
    amount DECIMAL(12,2),
    balance_after DECIMAL(12,2),
    transaction_date DATETIME DEFAULT CURRENT_TIMESTAMP,

    CHECK (transaction_type IN ('Debit', 'Credit', 'Fee')),

    FOREIGN KEY (account_id)
        REFERENCES accounts(account_id)
) ENGINE = InnoDB;
INSERT INTO accounts
(account_holder, balance, status)
VALUES
('Pooja', 10000, 'Active'),
('Arun', 5000, 'Active'),
('Priya', 8000, 'Blocked'),
('Kumar', 3000, 'Inactive');
SELECT * FROM accounts;

-- Task 1: Funds Transfer Using START TRANSACTION, COMMIT and ROLLBACK
-- Validate Account Balance and Status
SELECT account_id, account_holder, balance, status
FROM accounts
WHERE account_id IN (1, 2);
-- Create Funds Transfer Procedure
DELIMITER //

CREATE PROCEDURE transfer_funds(IN sender INT,
IN receiver INT,IN transfer_amount DECIMAL(12,2))
BEGIN
    DECLARE valid_accounts INT;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SELECT 'Transfer Failed' AS message;
    END;
    START TRANSACTION;
    SELECT COUNT(*) INTO valid_accounts
    FROM accounts
    WHERE account_id IN (sender, receiver)
    AND status = 'Active'
    FOR UPDATE;
    IF valid_accounts = 2
       AND sender <> receiver AND transfer_amount > 0 THEN
        UPDATE accounts
        SET balance = balance - transfer_amount
        WHERE account_id = sender
        AND balance >= transfer_amount
        AND status = 'Active';
        IF ROW_COUNT() = 1 THEN
            UPDATE accounts
            SET balance = balance + transfer_amount
            WHERE account_id = receiver
            AND status = 'Active';
            IF ROW_COUNT() = 1 THEN
                INSERT INTO transactions
                (account_id, transaction_type, amount, balance_after)
                SELECT account_id, 'Debit', transfer_amount, balance
                FROM accounts
                WHERE account_id = sender;
                INSERT INTO transactions
                (account_id, transaction_type, amount, balance_after)
                SELECT account_id, 'Credit', transfer_amount, balance
                FROM accounts
                WHERE account_id = receiver;
                COMMIT;
                SELECT 'Transfer Successful' AS message;
            ELSE
                ROLLBACK;
                SELECT 'Credit Failed' AS message;
            END IF;
        ELSE
            ROLLBACK;
            SELECT 'Insufficient Balance' AS message;
        END IF;
    ELSE
        ROLLBACK;
        SELECT 'Invalid Account or Amount' AS message;
    END IF;
END //
DELIMITER ;
CALL transfer_funds(1, 2, 2000);
SELECT * FROM accounts;
-- Test Insufficient Balance
CALL transfer_funds(1, 2, 50000);
-- Test Blocked Account
CALL transfer_funds(1, 3, 1000);

-- Task 2: Deliberate Failure After Debit and Rollback
-- Display Initial Balance
SELECT account_id, account_holder, balance
FROM accounts
WHERE account_id IN (1, 2);

-- Start Transaction and Debit Amount
START TRANSACTION;
UPDATE accounts
SET balance = balance - 1000
WHERE account_id = 1;

SELECT * FROM accounts
WHERE account_id = 1;
-- Deliberately Fail the Credit Operation
UPDATE accounts
SET balance = balance + 1000
WHERE account_id = 999;

SELECT ROW_COUNT() AS affected_rows;
-- Rollback the Transaction
ROLLBACK;

SELECT account_id, account_holder, balance
FROM accounts
WHERE account_id IN (1, 2);

-- task 3. Use a SAVEPOINT and ROLLBACK TO SAVEPOINT to undo only the fee-posting step and retain
-- the transfer.
START TRANSACTION;
-- Step 2: Transfer Amount
UPDATE accounts
SET balance = balance - 1000
WHERE account_id = 1;

UPDATE accounts
SET balance = balance + 1000
WHERE account_id = 2;
-- Step 3: Record Transaction History
INSERT INTO transactions
(account_id, transaction_type, amount, balance_after)
SELECT account_id, 'Debit', 1000, balance
FROM accounts
WHERE account_id = 1;

INSERT INTO transactions
(account_id, transaction_type, amount, balance_after)
SELECT account_id, 'Credit', 1000, balance
FROM accounts
WHERE account_id = 2;
-- Step 4: Create SAVEPOINT
SAVEPOINT before_fee;
-- Step 5: Deduct Transaction Fee
UPDATE accounts
SET balance = balance - 100
WHERE account_id = 1;
INSERT INTO transactions
(account_id, transaction_type, amount, balance_after)
SELECT account_id, 'Fee', 100, balance
FROM accounts
WHERE account_id = 1;
SELECT * FROM accounts
WHERE account_id IN (1, 2);
-- Step 6: Cancel Only the Fee
ROLLBACK TO SAVEPOINT before_fee;
-- Step 7: Commit the Funds Transfer
COMMIT;

SELECT * FROM accounts
WHERE account_id IN (1, 2);

-- task 4. Rewrite the monthly statement with a CTE and use ROW_NUMBER and LAG to show every
-- transaction with the previous balance.
SELECT * FROM transactions;
WITH monthly_statement AS (
    SELECT
        t.transaction_id,
        t.account_id,
        a.account_holder,
        t.transaction_type,
        t.amount,
        t.balance_after,
        t.transaction_date,
        ROW_NUMBER() OVER (
            PARTITION BY t.account_id
            ORDER BY t.transaction_date, t.transaction_id
        ) AS row_num,
        LAG(t.balance_after) OVER (
            PARTITION BY t.account_id
            ORDER BY t.transaction_date, t.transaction_id
        ) AS previous_balance
    FROM transactions t
    INNER JOIN accounts a
        ON (t.account_id = a.account_id)
)
SELECT
    row_num,
    account_holder,
    transaction_type,
    amount,
COALESCE(previous_balance,(
            CASE
                WHEN (transaction_type = 'Credit')
                    THEN (balance_after - amount)
                ELSE
                    (balance_after + amount)
            END)
    ) AS previous_balance,
    balance_after AS current_balance,
    transaction_date
FROM monthly_statement
WHERE (
    (transaction_date >= '2026-12-01')AND(transaction_date < '2027-01-01')
)
ORDER BY account_id, row_num;

-- task 5. Show the effect of autocommit and compare READ COMMITTED and REPEATABLE READ with a
-- two-session experiment on InnoDB.
SELECT @@autocommit;

-- exp: autocommit enabled
SET autocommit = 1;

UPDATE accounts
SET balance = balance + 500
WHERE account_id = 4;

ROLLBACK;

SELECT account_holder, balance
FROM accounts
WHERE account_id = 4; 
-- Autocommit Disabled 
SET autocommit = 0;

UPDATE accounts
SET balance = balance + 500
WHERE account_id = 4;

SELECT account_holder, balance
FROM accounts
WHERE account_id = 4;
ROLLBACK;

SELECT account_holder, balance
FROM accounts
WHERE account_id = 4;

COMMIT;

SET autocommit = 1;

SELECT @@transaction_isolation;

--  1: READ COMMITTED'
-- session -a 
USE bank_transfer;

SET SESSION TRANSACTION ISOLATION LEVEL
READ COMMITTED;

START TRANSACTION;

SELECT balance
FROM accounts
WHERE account_id = 4;
--  session -b
USE bank_transfer;

START TRANSACTION;

UPDATE accounts
SET balance = balance + 1000
WHERE account_id = 4;

COMMIT;

SELECT balance
FROM accounts
WHERE account_id = 4;

COMMIT;
-- 2: REPEATABLE READ
-- Session A 
SET SESSION TRANSACTION ISOLATION LEVEL
REPEATABLE READ;

START TRANSACTION;

SELECT balance
FROM accounts
WHERE account_id = 4;
START TRANSACTION;

UPDATE accounts
SET balance = balance + 1000
WHERE account_id = 4;

COMMIT;
SELECT balance
FROM accounts
WHERE account_id = 4;
COMMIT;

SELECT balance
FROM accounts
WHERE account_id = 4;

CREATE DATABASE IF NOT EXISTS smart_expense_tracker;
USE smart_expense_tracker;

-- 1. Users table
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    full_name VARCHAR(100) NOT NULL,
    email VARCHAR(100) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- 2. Categories table
CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    category_name VARCHAR(100) NOT NULL,
    category_type ENUM('Income', 'Expense') NOT NULL
);

-- 3. Payment Methods table
CREATE TABLE Payment_Methods (
    payment_method_id INT AUTO_INCREMENT PRIMARY KEY,
    method_name VARCHAR(50) NOT NULL UNIQUE
);

-- 4. Transactions table
CREATE TABLE Transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    category_id INT NOT NULL,
    amount DECIMAL(10,2) NOT NULL,
    description VARCHAR(255),
    transaction_date DATE NOT NULL,
    payment_method_id INT,
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (category_id) REFERENCES Categories(category_id),
    FOREIGN KEY (payment_method_id)
        REFERENCES Payment_Methods(payment_method_id)
);

-- 5. Budgets table
CREATE TABLE Budgets (
    budget_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    category_id INT NOT NULL,
    budget_amount DECIMAL(10,2) NOT NULL,
    budget_month DATE NOT NULL,
    FOREIGN KEY (user_id) REFERENCES Users(user_id),
    FOREIGN KEY (category_id) REFERENCES Categories(category_id)
);

-- Insert sample user
INSERT INTO Users (full_name, email, password)
VALUES ('Demo User', 'demo@example.com', 'demo_hash_placeholder');

-- Insert categories
INSERT INTO Categories (category_name, category_type)
VALUES
('Salary', 'Income'),
('Freelancing', 'Income'),
('Food', 'Expense'),
('Travel', 'Expense'),
('Shopping', 'Expense'),
('Education', 'Expense'),
('Entertainment', 'Expense');

-- Insert payment methods
INSERT INTO Payment_Methods (method_name)
VALUES
('Cash'),
('UPI'),
('Debit Card'),
('Credit Card'),
('Net Banking');

-- Insert transactions
INSERT INTO Transactions
(user_id, category_id, amount, description, transaction_date, payment_method_id)
VALUES
(1, 1, 25000, 'Monthly Salary', '2027-01-01', 2),
(1, 3, 500, 'Lunch and Dinner', '2027-01-01', 2),
(1, 4, 300, 'Bus and Auto', '2027-01-01', 1),
(1, 5, 1000, 'Shopping', '2027-01-01', 3),
(1, 2, 5000, 'Freelance Project', '2027-01-01', 2),
(1, 3, 250, 'Evening Snacks', '2027-01-01', 1);

-- Insert monthly budgets
INSERT INTO Budgets
(user_id, category_id, budget_amount, budget_month)
VALUES
(1, 3, 3000, '2027-01-01'),
(1, 4, 2000, '2027-01-01'),
(1, 5, 5000, '2027-01-01');

-- Create transaction details view
CREATE VIEW Transaction_Details AS
SELECT
    t.transaction_id,
    u.full_name,
    c.category_name,
    c.category_type,
    t.amount,
    t.description,
    t.transaction_date,
    p.method_name
FROM Transactions t
JOIN Users u ON t.user_id = u.user_id
JOIN Categories c ON t.category_id = c.category_id
LEFT JOIN Payment_Methods p
ON t.payment_method_id = p.payment_method_id;

-- Create stored procedure
DELIMITER //

CREATE PROCEDURE GetUserTransactions(IN input_user_id INT)
BEGIN
    SELECT
        transaction_id,
        description,
        amount,
        transaction_date
    FROM Transactions
    WHERE user_id = input_user_id;
END //

-- Create trigger to validate transaction amount
CREATE TRIGGER Validate_Transaction_Amount
BEFORE INSERT ON Transactions
FOR EACH ROW
BEGIN
    IF NEW.amount <= 0 THEN
        SIGNAL SQLSTATE '45000'
        SET MESSAGE_TEXT = 'Transaction amount must be greater than zero';
    END IF;
END //

DELIMITER ;

-- Display all transaction details
SELECT * FROM Transaction_Details;

-- Calculate total income
SELECT SUM(t.amount) AS Total_Income
FROM Transactions t
JOIN Categories c ON t.category_id = c.category_id
WHERE c.category_type = 'Income';

-- Calculate total expenses
SELECT SUM(t.amount) AS Total_Expenses
FROM Transactions t
JOIN Categories c ON t.category_id = c.category_id
WHERE c.category_type = 'Expense';

-- Count transactions
SELECT COUNT(*) AS Total_Transactions
FROM Transactions;

-- Expense by category
SELECT c.category_name, SUM(t.amount) AS Total_Expense
FROM Transactions t
JOIN Categories c ON t.category_id = c.category_id
WHERE c.category_type = 'Expense'
GROUP BY c.category_name
ORDER BY Total_Expense DESC;

-- Budget versus actual expense
SELECT
    c.category_name,
    b.budget_amount,
    COALESCE(SUM(t.amount), 0) AS Actual_Expense
FROM Budgets b
JOIN Categories c ON b.category_id = c.category_id
LEFT JOIN Transactions t
    ON t.category_id = b.category_id
    AND t.user_id = b.user_id
    AND t.transaction_date >= b.budget_month
    AND t.transaction_date < DATE_ADD(b.budget_month, INTERVAL 1 MONTH)
GROUP BY c.category_name, b.budget_amount;


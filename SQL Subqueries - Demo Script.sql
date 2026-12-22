-- STEP 0: Practice database
IF DB_ID('SubqueryDemo') IS NULL CREATE DATABASE SubqueryDemo;
GO
USE SubqueryDemo;
GO

IF DB_NAME() = 'SubqueryDemo' AND OBJECT_ID('dbo.Employees') IS NOT NULL DROP TABLE dbo.Employees;
IF DB_NAME() = 'SubqueryDemo' AND OBJECT_ID('dbo.Departments') IS NOT NULL DROP TABLE dbo.Departments;
GO

-- STEP 1: Two tables
CREATE TABLE Departments (
    DeptID   INT PRIMARY KEY,
    DeptName VARCHAR(50)
);

CREATE TABLE Employees (
    EmpID     INT PRIMARY KEY,
    EmpName   VARCHAR(50),
    DeptID    INT NULL,
    ManagerID INT NULL,      -- the manager's EmpID
    Salary    INT
);

INSERT INTO Departments VALUES
(1, 'HR'), (2, 'IT'), (3, 'Sales'), (4, 'Finance');   -- Finance has no employees

INSERT INTO Employees VALUES
(1, 'Amit',  2,    NULL, 90000),    -- no manager
(2, 'Priya', 2,    1,    70000),
(3, 'Rahul', 3,    1,    40000),
(4, 'Sneha', 1,    2,    45000),
(5, 'Vikas', NULL, 3,    35000),    -- no department
(6, 'Neha',  3,    3,    50000);

SELECT * FROM Employees;    -- 6 rows
SELECT * FROM Departments;  -- 4 rows

-- STEP 2: Subquery that returns ONE value: who earns more than the company average?
SELECT AVG(Salary) FROM Employees;                      -- 55000

SELECT EmpName, Salary
FROM Employees
WHERE Salary > (SELECT AVG(Salary)
                FROM Employees);                        -- Amit, Priya

-- STEP 3: Interview question: the second highest salary
SELECT MAX(Salary) AS SecondHighest
FROM Employees
WHERE Salary < (SELECT MAX(Salary)
                FROM Employees);                        -- 70000

-- STEP 4: Subquery that returns a LIST: which employees are managers?
-- This one FAILS on purpose: Msg 512, the subquery returns more than 1 value
SELECT EmpName
FROM Employees
WHERE EmpID = (SELECT ManagerID
               FROM Employees);
GO

SELECT EmpName
FROM Employees
WHERE EmpID IN (SELECT ManagerID
                FROM Employees);                        -- Amit, Priya, Rahul

-- STEP 5: Correlated subquery: who earns more than their OWN department's average?
SELECT e.EmpName, e.Salary
FROM Employees e
WHERE e.Salary > (SELECT AVG(x.Salary)
                  FROM Employees x
                  WHERE x.DeptID = e.DeptID);           -- Amit, Neha

-- STEP 6: Subquery in FROM (derived table): same answer, and it shows the average
SELECT e.EmpName, e.Salary, a.AvgSalary
FROM Employees e
INNER JOIN (SELECT DeptID, AVG(Salary) AS AvgSalary
            FROM Employees
            GROUP BY DeptID) a
    ON a.DeptID = e.DeptID
WHERE e.Salary > a.AvgSalary;                           -- Amit 80000, Neha 45000

-- STEP 7: EXISTS / NOT EXISTS
SELECT d.DeptName
FROM Departments d
WHERE EXISTS (SELECT 1
              FROM Employees e
              WHERE e.DeptID = d.DeptID);               -- HR, IT, Sales

SELECT d.DeptName
FROM Departments d
WHERE NOT EXISTS (SELECT 1
                  FROM Employees e
                  WHERE e.DeptID = d.DeptID);           -- Finance

-- STEP 8: The NOT IN trap: which employees are NOT managers?
SELECT EmpName
FROM Employees
WHERE EmpID NOT IN (SELECT ManagerID
                    FROM Employees);                    -- 0 rows! (the list contains a NULL)

-- Fix 1: remove the NULLs
SELECT EmpName
FROM Employees
WHERE EmpID NOT IN (SELECT ManagerID
                    FROM Employees
                    WHERE ManagerID IS NOT NULL);       -- Sneha, Vikas, Neha

-- Fix 2: NOT EXISTS
SELECT e.EmpName
FROM Employees e
WHERE NOT EXISTS (SELECT 1
                  FROM Employees m
                  WHERE m.ManagerID = e.EmpID);         -- Sneha, Vikas, Neha

-- PRACTICE (try it first): STEP 5 again, with a window function instead of a subquery in WHERE
SELECT EmpName, Salary, DeptAvg
FROM (SELECT EmpName, DeptID, Salary,
             AVG(Salary) OVER (PARTITION BY DeptID) AS DeptAvg
      FROM Employees) t
WHERE DeptID IS NOT NULL AND Salary > DeptAvg;          -- Amit, Neha

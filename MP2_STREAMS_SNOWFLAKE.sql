--Micro-Project 2 Streams in Snowflake 

--1. Create a schema in your firstnamelastname database named streamdemo.
Create or Replace Schema streamdemo
--2. Create an Employees_raw table. This is where the raw data is staged. We will eventually add this data to our target Employees table. The fields of the employees raw table should be id (number), name (varchar(50), and salary (number). 
CREATE OR REPLACE table employee_raw (
id NUMBER,
name varchar(50),
salary NUMBER
);

--3. Let's insert three records into this raw table. First, an employee with an ID of 101, named Tony, who earns 25000 a year. Next, an employee with an ID of 102, named Christina, who earns 55000 a year. Finally, an employee with an ID of 103, named Bruce, who earns 40000 a year. 
INSERT INTO Employee_Raw (id, name, salary) VALUES (101, 'Tony', 25000);
INSERT INTO Employee_Raw (id, name, salary) VALUES (102, 'Christina', 55000);
INSERT INTO Employee_Raw (id, name, salary) VALUES (103, 'Bruce', 40000);


--4. Now, let's create an Employees table for our target table. The Employees table should have the same fields as the Employees_raw table. 
CREATE OR REPLACE table employee (
id NUMBER,
name varchar(50),
salary NUMBER
);
--5. Let's ensure we have the same data in the employee table as the employees raw table. 

INSERT INTO Employee SELECT * FROM Employee_Raw;


--6. Now, let's make a few changes in the data of the raw table and track the changes through a stream. Consider this as HR processes - salaries change, people leave the organization, etc. Perhaps the raw table is data from a transactional database, and the target table is like a data warehouse table. Let's create a stream named employee_stream on the Employees_raw table. 

CREATE OR REPLACE Stream Employee_Stream on table employee_raw;

--7. Now, let's insert two new employees into the Employees_raw table. One new employee is Clark (ID = 104), and Clark makes 35000 a year. Then, let's insert another record for a new employee named Sarah, who has an id of 105, and a salary of 30000. 
INSERT INTO Employee_Raw (id, name, salary) VALUES (104, 'Clark', 35000);
INSERT INTO Employee_Raw (id, name, salary) VALUES (105, 'Sarah', 30000);
--8. Employees 102 and 103 have received a salary change of 50,000 and 45,000, respectively.

UPDATE Employee_Raw SET Salary = 50000 WHERE ID = 102;
UPDATE Employee_Raw SET Salary = 45000 WHERE ID = 103;


--9. Show the current data in employee_stream.
SELECT * FROM Employee_Stream;
--10. What can we observe in the stream?
--11. Now, let's delete one record. Employee #102 has left the organization. 

DELETE FROM Employee_raw WHERE ID = 102;
--12. Now, show the current data in employee_stream
SELECT * FROM Employee_Stream;
--13. What can we observe in the stream?

--Only the delta stream will be shown.

--14. Now, let's write a select statement to see which records need to be updated in the Employee table based on changes made in the employees_raw table. 
SELECT * FROM Employee_Stream
WHERE MetaData$isupdate = 'TRUE'
AND Metadata$action = 'INSERT';

--15. Let's write a select statement to see which records need to be inserted into the Employee table based on changes made in the employees_raw table.

SELECT * FROM Employee_Stream
WHERE MetaData$isupdate = 'FALSE'
AND Metadata$action = 'DELETE';

--16. Let's write a select statement to see which records need to be deleted from the Employees table based on changes made in the employees_raw table. 

SELECT es.id, es.name, es.salary, es.METADATA$ACTION
FROM employee_stream es
WHERE es.METADATA$ACTION = 'DELETE';

-- 17. Now, let's write a merge statement with the stream using the above filters to perform the insert, update, and delete operations on the target table. 
MERGE INTO EMPLOYEE a 
USING employee_stream b 
ON a.ID = b.ID
WHEN MATCHED AND b.METADATA$isupdate = 'FALSE' AND b.METADATA$action = 'DELETE'
THEN DELETE
WHEN MATCHED AND b.METADATA$isupdate = 'TRUE' AND b.METADATA$action = 'INSERT'
THEN UPDATE SET a.name = b.name, a.salary = b.salary
WHEN NOT MATCHED AND b.METADATA$isupdate = 'FALSE' AND b.METADATA$action = 'INSERT'
THEN INSERT (ID, NAME, SALARY) VALUES (b.ID, b.NAME, b.SALARY);

-- 18. Show all of the data in the Employee target table. 
Select * From Employee_Stream
-- 19. Now, we can delete the schema.
DROP Schema streamdemo;

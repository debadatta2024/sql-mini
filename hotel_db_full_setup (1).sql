-- hotel_db_full_setup.sql : runs 01 and 02 in order (MySQL 8.x). Run once with the first lightning-bolt button.
SET SQL_SAFE_UPDATES = 0;

-- 01_schema_and_data.sql : Hotel Reservation Management System
-- DDL (CREATE, ALTER, DROP) and DML (INSERT, UPDATE, DELETE)

DROP DATABASE IF EXISTS hotel_db;
CREATE DATABASE hotel_db;
USE hotel_db;

CREATE TABLE RoomType (
  type_id         INT AUTO_INCREMENT PRIMARY KEY,
  type_name       VARCHAR(50) NOT NULL UNIQUE,
  price_per_night DECIMAL(10,2) NOT NULL CHECK (price_per_night > 0)
);

CREATE TABLE Room (
  room_no INT PRIMARY KEY,
  type_id INT NOT NULL,
  floor   INT NOT NULL,
  status  VARCHAR(20) NOT NULL DEFAULT 'Available',
  CONSTRAINT chk_room_status CHECK (status IN ('Available','Occupied','Maintenance')),
  FOREIGN KEY (type_id) REFERENCES RoomType(type_id)
);

CREATE TABLE Customer (
  customer_id INT AUTO_INCREMENT PRIMARY KEY,
  name  VARCHAR(100) NOT NULL,
  phone VARCHAR(20),
  email VARCHAR(100)
);

CREATE TABLE Reservation (
  res_id      INT AUTO_INCREMENT PRIMARY KEY,
  customer_id INT NOT NULL,
  room_no     INT NOT NULL,
  check_in    DATE NOT NULL,
  check_out   DATE NOT NULL,
  status      VARCHAR(20) NOT NULL DEFAULT 'Booked',
  CONSTRAINT chk_dates      CHECK (check_out > check_in),
  CONSTRAINT chk_res_status CHECK (status IN ('Booked','Checked-in','Checked-out','Cancelled')),
  FOREIGN KEY (customer_id) REFERENCES Customer(customer_id),
  FOREIGN KEY (room_no)     REFERENCES Room(room_no)
);

-- ALTER: add a column, then remove it again
ALTER TABLE Customer ADD COLUMN city VARCHAR(50);
ALTER TABLE Customer DROP COLUMN city;
-- DROP: create a scratch table, then drop it
CREATE TABLE Temp_Table (id INT);
DROP TABLE Temp_Table;

-- DML
INSERT INTO RoomType (type_name, price_per_night) VALUES
 ('Standard', 2500.00), ('Deluxe', 4000.00), ('Suite', 6000.00);

INSERT INTO Room (room_no, type_id, floor, status) VALUES
 (101,1,1,'Available'), (102,1,1,'Available'), (103,1,1,'Available'),
 (201,2,2,'Available'), (202,2,2,'Available'), (203,2,2,'Available'),
 (301,3,3,'Available'), (302,3,3,'Available');

INSERT INTO Customer (name, phone, email) VALUES
 ('Rohan Mehta',  '9876543210', 'rohan.mehta@example.com'),
 ('Sneha Iyer',   '9123456780', 'sneha.iyer@example.com'),
 ('Vikram Rao',   '9988776655', 'vikram.rao@example.com'),
 ('Ananya Gupta', '9090909090', 'ananya.gupta@example.com'),
 ('Imran Khan',   '9811122233', 'imran.khan@example.com');

UPDATE RoomType SET price_per_night = price_per_night * 1.25 WHERE type_name = 'Suite';
UPDATE Room     SET status = 'Maintenance' WHERE room_no = 103;
UPDATE Customer SET phone = '9876500000' WHERE customer_id = 1;

INSERT INTO Customer (name, phone, email) VALUES ('Dummy Guest', '0000000000', 'dummy@example.com');
DELETE FROM Customer WHERE name = 'Dummy Guest';

-- Reservations (plain INSERTs with the final status of each stay)
INSERT INTO Reservation (customer_id, room_no, check_in, check_out, status) VALUES
 (1, 101, '2026-11-03', '2026-11-06', 'Checked-out'),
 (2, 201, '2026-11-10', '2026-11-14', 'Checked-out'),
 (3, 301, '2026-11-20', '2026-11-23', 'Checked-out'),
 (1, 202, '2026-12-02', '2026-12-05', 'Checked-out'),
 (4, 102, '2026-12-05', '2026-12-08', 'Checked-out'),
 (2, 301, '2026-12-10', '2026-12-14', 'Checked-in'),
 (5, 201, '2026-12-12', '2026-12-15', 'Booked'),
 (4, 203, '2026-12-18', '2026-12-20', 'Booked'),
 (3, 101, '2026-12-20', '2026-12-25', 'Booked'),
 (3, 102, '2026-12-22', '2026-12-24', 'Cancelled');

-- Room 301 has a guest checked in (reservation 6)
UPDATE Room SET status = 'Occupied' WHERE room_no = 301;


USE hotel_db;
-- 02_queries_and_reports.sql : the ten queries, the bonus query and the reports
USE hotel_db;

-- 1. Available rooms of a given type, sorted by room number
SELECT r.room_no, rt.type_name, r.floor, r.status
  FROM Room r JOIN RoomType rt ON rt.type_id = r.type_id
 WHERE rt.type_name = 'Standard' AND r.status = 'Available'
 ORDER BY r.room_no;

-- 2. Bill for each reservation = nights x price per night (cancelled ones left out)
SELECT rs.res_id, c.name, rs.room_no, rs.check_in, rs.check_out,
       DATEDIFF(rs.check_out, rs.check_in) AS nights,
       DATEDIFF(rs.check_out, rs.check_in) * rt.price_per_night AS bill
  FROM Reservation rs
  JOIN Customer c  ON c.customer_id = rs.customer_id
  JOIN Room r      ON r.room_no = rs.room_no
  JOIN RoomType rt ON rt.type_id = r.type_id
 WHERE rs.status <> 'Cancelled'
 ORDER BY rs.res_id;

-- 3. Number of reservations per room type (GROUP BY)
SELECT rt.type_name, COUNT(*) AS reservations
  FROM Reservation rs
  JOIN Room r      ON r.room_no = rs.room_no
  JOIN RoomType rt ON rt.type_id = r.type_id
 GROUP BY rt.type_name
 ORDER BY reservations DESC;

-- 4. Customers with more than one reservation (HAVING)
SELECT c.name, COUNT(*) AS reservations
  FROM Customer c JOIN Reservation rs ON rs.customer_id = c.customer_id
 GROUP BY c.customer_id, c.name
HAVING COUNT(*) > 1;

-- 5. Reservation details: customer + room + room type (JOIN)
SELECT rs.res_id, c.name, rs.room_no, rt.type_name, rs.check_in, rs.check_out, rs.status
  FROM Reservation rs
  JOIN Customer c  ON c.customer_id = rs.customer_id
  JOIN Room r      ON r.room_no = rs.room_no
  JOIN RoomType rt ON rt.type_id = r.type_id
 ORDER BY rs.res_id;

-- 6. Rooms never booked (LEFT JOIN ... IS NULL)
SELECT r.room_no, rt.type_name, r.status
  FROM Room r
  JOIN RoomType rt ON rt.type_id = r.type_id
  LEFT JOIN Reservation rs ON rs.room_no = r.room_no
 WHERE rs.res_id IS NULL;

-- 7. Customer with the highest bill (subquery)
SELECT c.name, SUM(DATEDIFF(rs.check_out, rs.check_in) * rt.price_per_night) AS total_bill
  FROM Customer c
  JOIN Reservation rs ON rs.customer_id = c.customer_id AND rs.status <> 'Cancelled'
  JOIN Room r      ON r.room_no = rs.room_no
  JOIN RoomType rt ON rt.type_id = r.type_id
 GROUP BY c.customer_id, c.name
HAVING total_bill = (SELECT MAX(t.total)
                       FROM (SELECT SUM(DATEDIFF(r2.check_out, r2.check_in) * rt2.price_per_night) AS total
                               FROM Reservation r2
                               JOIN Room ro ON ro.room_no = r2.room_no
                               JOIN RoomType rt2 ON rt2.type_id = ro.type_id
                              WHERE r2.status <> 'Cancelled'
                              GROUP BY r2.customer_id) t);

-- 8. Reservations whose stay starts in the current month (December 2026)
SELECT res_id, customer_id, room_no, check_in, check_out, status
  FROM Reservation
 WHERE check_in >= '2026-12-01' AND check_in < '2027-01-01'
 ORDER BY check_in;
-- Same filter driven by today's date:
--   WHERE YEAR(check_in) = YEAR(CURDATE()) AND MONTH(check_in) = MONTH(CURDATE())

-- 9. Rooms whose price is above the average room price (subquery)
SELECT r.room_no, rt.type_name, rt.price_per_night
  FROM Room r JOIN RoomType rt ON rt.type_id = r.type_id
 WHERE rt.price_per_night > (SELECT AVG(rt2.price_per_night)
                               FROM Room r2 JOIN RoomType rt2 ON rt2.type_id = r2.type_id)
 ORDER BY r.room_no;

-- 10. View: total bill of every customer
CREATE OR REPLACE VIEW vw_customer_bill AS
SELECT c.customer_id, c.name,
       COUNT(rs.res_id) AS reservations,
       COALESCE(SUM(DATEDIFF(rs.check_out, rs.check_in) * rt.price_per_night), 0) AS total_bill
  FROM Customer c
  LEFT JOIN Reservation rs ON rs.customer_id = c.customer_id AND rs.status <> 'Cancelled'
  LEFT JOIN Room r      ON r.room_no = rs.room_no
  LEFT JOIN RoomType rt ON rt.type_id = r.type_id
 GROUP BY c.customer_id, c.name;
SELECT * FROM vw_customer_bill ORDER BY customer_id;

-- Bonus: rooms free between two given dates (date-overlap query)
SELECT r.room_no, rt.type_name, rt.price_per_night
  FROM Room r JOIN RoomType rt ON rt.type_id = r.type_id
 WHERE r.status <> 'Maintenance'
   AND NOT EXISTS (SELECT 1 FROM Reservation rs
                    WHERE rs.room_no = r.room_no
                      AND rs.status IN ('Booked','Checked-in')
                      AND '2026-12-13' < rs.check_out AND '2026-12-16' > rs.check_in)
 ORDER BY r.room_no;

-- Reports
SELECT room_no, status FROM Room ORDER BY room_no;
SELECT status, COUNT(*) AS reservations FROM Reservation GROUP BY status;
-- Occupancy report: rooms, reservations, nights and revenue per room type
SELECT rt.type_name,
       COUNT(DISTINCT r.room_no)                            AS rooms,
       COUNT(rs.res_id)                                     AS reservations,
       COALESCE(SUM(DATEDIFF(rs.check_out, rs.check_in)),0) AS nights_booked,
       COALESCE(SUM(DATEDIFF(rs.check_out, rs.check_in) * rt.price_per_night),0) AS revenue
  FROM RoomType rt
  JOIN Room r ON r.type_id = rt.type_id
  LEFT JOIN Reservation rs ON rs.room_no = r.room_no AND rs.status <> 'Cancelled'
 GROUP BY rt.type_name, rt.price_per_night
 ORDER BY revenue DESC;
SELECT DATE_FORMAT(check_in,'%Y-%m') AS month,
       SUM(DATEDIFF(rs.check_out, rs.check_in) * rt.price_per_night) AS revenue
  FROM Reservation rs
  JOIN Room r ON r.room_no = rs.room_no JOIN RoomType rt ON rt.type_id = r.type_id
 WHERE rs.status <> 'Cancelled'
 GROUP BY DATE_FORMAT(check_in,'%Y-%m') ORDER BY month;

-- 03_checks_and_transactions.sql : run AFTER 01 and 02. Run one statement at a time (Ctrl+Enter).
USE hotel_db;

-- A. Constraints that must REJECT bad data
INSERT INTO Reservation (customer_id, room_no, check_in, check_out) VALUES (1, 102, '2026-12-10', '2026-12-10');  -- ERROR 3819 chk_dates
INSERT INTO Room VALUES (999, 1, 4, 'Broken');                                                                  -- ERROR 3819 chk_room_status
INSERT INTO Reservation (customer_id, room_no, check_in, check_out) VALUES (99, 101, '2027-02-01', '2027-02-03'); -- ERROR 1452 foreign key
INSERT INTO RoomType (type_name, price_per_night) VALUES ('Suite', 9000);                                       -- ERROR 1062 duplicate
DELETE FROM Room WHERE room_no = 101;                                                                           -- ERROR 1451 foreign key

-- B. Preventing a double booking with plain SQL: insert only if the room is free and not in maintenance
-- Room 201, 13-16 Dec clashes with reservation 7  ->  0 row(s) affected
INSERT INTO Reservation (customer_id, room_no, check_in, check_out)
SELECT 5, r.room_no, '2026-12-13', '2026-12-16' FROM Room r
 WHERE r.room_no = 201 AND r.status <> 'Maintenance'
   AND NOT EXISTS (SELECT 1 FROM Reservation rs WHERE rs.room_no = r.room_no
                      AND rs.status IN ('Booked','Checked-in')
                      AND '2026-12-13' < rs.check_out AND '2026-12-16' > rs.check_in);
-- Room 103 is under maintenance  ->  0 row(s) affected
INSERT INTO Reservation (customer_id, room_no, check_in, check_out)
SELECT 1, r.room_no, '2026-12-01', '2026-12-03' FROM Room r
 WHERE r.room_no = 103 AND r.status <> 'Maintenance'
   AND NOT EXISTS (SELECT 1 FROM Reservation rs WHERE rs.room_no = r.room_no
                      AND rs.status IN ('Booked','Checked-in')
                      AND '2026-12-01' < rs.check_out AND '2026-12-03' > rs.check_in);
-- Room 302 is free  ->  1 row(s) affected (undone again by the ROLLBACK in part C)

-- C. Transactions (select the whole block and run it)
START TRANSACTION;
INSERT INTO Reservation (customer_id, room_no, check_in, check_out)
SELECT 5, r.room_no, '2026-12-28', '2027-01-02' FROM Room r
 WHERE r.room_no = 302 AND r.status <> 'Maintenance'
   AND NOT EXISTS (SELECT 1 FROM Reservation rs WHERE rs.room_no = r.room_no
                      AND rs.status IN ('Booked','Checked-in')
                      AND '2026-12-28' < rs.check_out AND '2027-01-02' > rs.check_in);
SELECT ROW_COUNT() AS rows_inserted;                                          -- 1
SELECT COUNT(*) AS inside_transaction FROM Reservation WHERE room_no = 302;   -- 1
ROLLBACK;
SELECT COUNT(*) AS after_rollback FROM Reservation WHERE room_no = 302;       -- 0

-- D. Check-in = two updates that must succeed together (COMMIT), shown on reservation 7 and room 201
START TRANSACTION;
UPDATE Reservation SET status = 'Checked-in' WHERE res_id = 7;
UPDATE Room SET status = 'Occupied' WHERE room_no = 201;
SELECT res_id, status FROM Reservation WHERE res_id = 7;                      -- Checked-in
SELECT room_no, status FROM Room WHERE room_no = 201;                         -- Occupied
ROLLBACK;                                                                     -- use COMMIT to keep the check-in
SELECT res_id, status FROM Reservation WHERE res_id = 7;                      -- Booked again

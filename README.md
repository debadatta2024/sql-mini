# Hotel Reservation Management System

DBMS Lab Project, V Semester, Department of CSE, Siddaganga Institute of Technology, Tumakuru (2026-27).

A SQL database in MySQL that manages room types, rooms, customers and reservations, prevents double bookings,
calculates bills from the dates of stay (DATEDIFF) and generates occupancy and billing reports.

## Team
| Name | USN |
|---|---|
| Darshan Somanagouda Konnur | 1SI24CS044 |
| Debadatta Ray | 1SI24CS045 |
| Deepak Purohit | 1SI24CS046 |
| Deepankar Raj | 1SI24CS047 |

Guide: Mr. Anirudh Kumaran

## Database design
`RoomType(type_id, type_name, price_per_night)` · `Room(room_no, type_id, floor, status)` ·
`Customer(customer_id, name, phone, email)` · `Reservation(res_id, customer_id, room_no, check_in, check_out, status)`

CHECK constraints include `check_out > check_in`. A booking is inserted only if the room is not under maintenance
and its dates do not overlap a Booked or Checked-in reservation of the same room.

## Files
| File | Contents |
|---|---|
| `hotel_db_full_setup.sql` | Runs files 01 and 02 in one go (easiest way to create everything) |
| `01_schema_and_data.sql` | Database, 4 tables (CREATE, ALTER, DROP), sample data (INSERT, UPDATE, DELETE) |
| `02_queries_and_reports.sql` | The ten queries, the bonus date-overlap query, the view `vw_customer_bill`, occupancy and billing reports |
| `03_checks_and_transactions.sql` | Constraint errors, refused double bookings, COMMIT / ROLLBACK demos |
| `report/` | Project report |

## How to run (MySQL Workbench, MySQL 8.x)
1. Open a connection to your local MySQL server.
2. File → Open SQL Script → `hotel_db_full_setup.sql`, then click the first lightning-bolt button.
3. Refresh the Schemas panel to see `hotel_db`.
4. Open `03_checks_and_transactions.sql` and run one statement at a time (Ctrl+Enter).

Command line: `mysql -u root -p < hotel_db_full_setup.sql`
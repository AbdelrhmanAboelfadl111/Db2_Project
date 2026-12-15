# Library Management System – Oracle SQL & PL/SQL

A database project that demonstrates how to design and implement a Library Management System using **Oracle Database, SQL, and PL/SQL**. The project covers database objects, user and role management, access control, stored program units, auditing, and transaction-concurrency scenarios.

## Project Overview

The system models the core operations of a library:

- Store and manage book information.
- Store library member information.
- Record book loans and returns.
- Track fines associated with loans.
- Generate useful reports and summaries.
- Control database access through separate Oracle users and privileges.
- Demonstrate transaction behavior, including blocking and deadlocks.

The project is organized into six SQL scripts. Each script has a specific responsibility and should be executed in the order described below.

## Technologies Used

- **Oracle Database** – Relational database platform.
- **SQL** – Database definition, data manipulation, queries, constraints, and privileges.
- **PL/SQL** – Stored functions, procedures, triggers, cursors, and exception handling.
- **Oracle SQL Developer** – Recommended environment for executing and testing the scripts.

## Project Files

| File | Execution Account | Purpose |
|---|---|---|
| `01_ADMIN.sql` | Database administrator (`SYS` / `SYSTEM`, as appropriate) | Creates the manager role and manager account, assigns system privileges, and grants access to session diagnostics. |
| `02_MANAGER.sql` | `MANAGER_USER` | Creates `USER1` and `USER2`, assigns their privileges, demonstrates account alteration, and verifies the setup. |
| `03_USER1.sql` | `USER1` | Builds the main library schema, inserts initial data, creates PL/SQL objects and views, configures logging, and grants access to `USER2`. |
| `04_USER2.sql` | `USER2` | Verifies granted privileges, inserts loan records, tests data access and the `REGISTER_LOAN` procedure, and checks the audit log. |
| `05_BLOCKING.sql` | Multiple sessions (`USER1`, `USER2`, `MANAGER_USER`) | Demonstrates how one transaction can block another transaction when both attempt to update the same loan record. |
| `06_DEADLOCKING.sql` | Multiple sessions (`USER1`, `USER2`) | Demonstrates a deadlock scenario caused by two sessions acquiring locks on different records and then requesting each other's locked records. |

## Database Design

The main schema is owned by `USER1`.

### Tables

| Table | Description |
|---|---|
| `BOOKS` | Stores book titles, categories, prices, and the number of available copies. |
| `MEMBERS` | Stores library member names and phone numbers. |
| `LOANS` | Stores loan records, including the related book and member, loan date, return date, and fine. |
| `LOANS_LOG` | Records `INSERT` and `UPDATE` actions performed on loan records. |

### Relationships

- A loan references one book through `LOANS.BookID`.
- A loan references one member through `LOANS.MemberID`.
- The foreign keys in `LOANS` enforce these relationships.
- Primary keys uniquely identify records, while check and unique constraints enforce additional data rules.

## Main Features and Database Objects

### 1. Sequences

The schema defines sequences to generate identifiers for books, members, loans, and loan log entries.

### 2. PL/SQL Functions

- `FN_AVERAGE_FINE_BY_CATEGORY(p_category)` – Calculates the average fine for loans associated with a specified book category.
- `FN_TOTAL_FINES_BY_MEMBER(p_member_id)` – Returns the total fines recorded for a specific member.
- `FN_MOST_BORROWED_BOOK()` – Returns the title of the most frequently borrowed book.

### 3. Stored Procedure

`REGISTER_LOAN(p_book_id, p_member_id)` registers a new loan. It:

- Locks the selected book row using `SELECT ... FOR UPDATE`.
- Checks whether copies are available.
- Prevents a member from having another active loan for the same book.
- Inserts the loan and decreases the available-copy count.
- Raises application errors for the relevant validation failures.

The procedure does not issue a `COMMIT`; transaction control is left to the calling session.

### 4. Cursor Report

A PL/SQL cursor iterates through loan records and prints a report containing the book, member, loan date, return date, fine, and loan status.

### 5. Views

- `V_LOANS_DETAILS` – Presents loan details together with the related book and member information.
- `V_LOANS_SUMMARY` – Summarizes the number of loans and total fines by book category.

### 6. Logging Trigger

`TRG_LOANS_LOG` is an after-row trigger on `LOANS`. It inserts a record into `LOANS_LOG` whenever a loan row is inserted or updated.

### 7. Access Control

The scripts demonstrate Oracle roles, users, system privileges, object privileges, `WITH ADMIN OPTION`, and `WITH GRANT OPTION`.

## How to Run the Project

> **Important:** Run all scripts against the same Oracle Pluggable Database (PDB). Do not create the project users in `CDB$ROOT`. Use a PDB service connection and make sure the selected permanent tablespace exists.

### Prerequisites

- An Oracle Database instance with a PDB available.
- Oracle SQL Developer or another Oracle SQL client.
- An account with sufficient administrative privileges for the initial setup.
- A permanent tablespace available for the project users. The scripts use `USERS` by default; change it if your database uses a different tablespace.

### Execution Order

1. **Run `01_ADMIN.sql` as an administrator.**
   - Connect to the target PDB with an account that has the required administrative privileges.
   - Confirm that the `APP_TABLESPACE` value exists.
   - Review and change the example manager password before execution.
   - This script creates `MANAGER_ROLE` and `MANAGER_USER`.

2. **Run `02_MANAGER.sql` as `MANAGER_USER`.**
   - Connect to the same PDB.
   - Confirm that `APP_TABLESPACE` matches the value used in the first script.
   - This script creates `USER1` and `USER2` and grants their initial privileges.

3. **Run `03_USER1.sql` as `USER1`.**
   - This creates the library tables, constraints, sequences, initial data, functions, procedure, views, and trigger.
   - It also grants the required object privileges to `USER2`.

4. **Run `04_USER2.sql` as `USER2`.**
   - This verifies access, inserts five loan records, tests the loan procedure, and checks the resulting records and log entries.

5. **Run `05_BLOCKING.sql` using separate database sessions.**
   - Follow the session labels and execute each statement in the intended order, without committing immediately.
   - Use the manager session to inspect `V$SESSION` and identify the blocking session.
   - Commit the first session to release its lock and allow the waiting update to continue.

6. **Run `06_DEADLOCKING.sql` using two separate sessions.**
   - Execute the first `USER1` and `USER2` updates so each session holds a lock on a different row.
   - Then execute the second update in each session, creating a circular lock wait.
   - Oracle detects the deadlock and raises a deadlock error for one of the statements. Roll back or otherwise resolve the remaining transaction as appropriate.

### Running Scripts in SQL Developer

Open the required `.sql` file, connect using the correct database account, and use **Run Script (F5)**. For the blocking and deadlocking demonstrations, open two or more independent SQL Developer connections so the statements execute in separate sessions.

## Important Configuration Notes

- The example password `Oracle123` is included in the scripts for demonstration purposes. **Replace it before using the project outside a disposable practice environment.**
- `APP_TABLESPACE` is set to `USERS` in the scripts. Ensure that this tablespace exists and that the executing account has the necessary quota and privileges.
- The scripts create named users and roles. If you run them more than once, existing objects may cause errors. Use a clean test PDB or remove the previously created objects before rerunning the setup.
- `03_USER1.sql` uses `WHENEVER SQLERROR CONTINUE`, so an error does not automatically stop the entire script. Review the output and `USER_ERRORS` after execution.
- The blocking and deadlocking scripts are interactive, multi-session demonstrations. They are not intended to be executed as one uninterrupted script in a single session.
- `USER2`'s direct inserts into `USER1.LOANS` intentionally do not decrease `BOOKS.AvailableCopies`; the available-copy update is implemented in `REGISTER_LOAN`.

## Learning Outcomes

By completing this project, you can practice:

- Relational database design and integrity constraints.
- Oracle user, role, and privilege administration.
- SQL queries, joins, grouping, and reporting.
- PL/SQL functions, procedures, cursors, and exception handling.
- Triggers and audit logging.
- Sequences and views.
- Transaction control and row-level locking.
- Blocking and deadlock behavior in concurrent database sessions.

## Repository Structure

```text
Library_Management_SQL_Files_project/
├── 01_ADMIN.sql
├── 02_MANAGER.sql
├── 03_USER1.sql
├── 04_USER2.sql
├── 05_BLOCKING.sql
├── 06_DEADLOCKING.sql
└── README.md
```

---

**Project Type:** Database Management System  
**Database Platform:** Oracle Database  
**Languages:** SQL and PL/SQL

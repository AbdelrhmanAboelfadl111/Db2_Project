-- DEADLOCK DEMONSTRATION — use two separate SQL Developer connections.
-- Keep both connections on the same PDB. Run each phase in the stated order;
-- do not run this file as one script.

-- PHASE 1, SESSION 1 (USER1): acquire the LOANS row lock; do not commit.
UPDATE LOANS
SET Fine = Fine + 1
WHERE LoanID = 101;

-- PHASE 2, SESSION 2 (USER2): acquire the BOOKS row lock; do not commit.
UPDATE USER1.BOOKS
SET Price = Price + 1
WHERE BookID = 1;

-- PHASE 3, SESSION 1 (USER1): request the row held by SESSION 2.
-- This statement waits. Leave it waiting while moving to PHASE 4.
UPDATE BOOKS
SET Price = Price + 1
WHERE BookID = 1;

-- PHASE 4, SESSION 2 (USER2): request the row held by SESSION 1.

-- Oracle detects the cycle and one statement should fail with ORA-00060.
UPDATE USER1.LOANS
SET Fine = Fine + 1
WHERE LoanID = 101;

-- After ORA-00060, roll back SESSION 2 to release its remaining lock.
-- SESSION 1's waiting UPDATE can then finish; roll back SESSION 1 as well.
-- Both rollback commands are issued in their respective connections.

-- SESSION 2 (USER2):
ROLLBACK;
-- SESSION 1 (USER1), after its waiting UPDATE finishes:
ROLLBACK;

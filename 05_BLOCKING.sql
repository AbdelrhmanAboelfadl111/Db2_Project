-- BLOCKING DEMONSTRATION — use three separate SQL Developer connections.
-- Keep all connections on the same PDB. Do not run this file as one script.

-- SESSION 1: connect as USER1. Run this and leave the transaction open.
UPDATE LOANS
SET Fine = Fine + 1
WHERE LoanID = 101;

-- SESSION 2: connect as USER2. Run this; it waits for SESSION 1's row lock.
UPDATE USER1.LOANS
SET Fine = Fine + 2
WHERE LoanID = 101;

-- SESSION 3: connect as MANAGER_USER while SESSION 2 is waiting.
-- This shows each account's SID and SERIAL# and identifies the blocker.
SELECT s.USERNAME,
       s.SID,
       s.SERIAL#,
       s.STATUS,
       s.EVENT,
       s.BLOCKING_SESSION
FROM V$SESSION s
WHERE s.USERNAME IN ('USER1', 'USER2', 'MANAGER_USER')
ORDER BY s.USERNAME;

-- Back in SESSION 1, run COMMIT. SESSION 2's UPDATE should then finish.
-- Back in SESSION 2, run COMMIT after its UPDATE returns.

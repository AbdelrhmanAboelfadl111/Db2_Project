-- BLOCKING DEMONSTRATION - use three separate SQL Developer connections.
-- Keep all connections on the same PDB. Do not run this file as one script.

-- SESSION 1: connect as USER1. Run this and leave the transaction open.
SELECT USER AS USERNAME, SYS_CONTEXT('USERENV','SID') AS SID FROM DUAL;

UPDATE LOANS
SET Fine = Fine + 1
WHERE LoanID = 101;

-- SESSION 2: connect as USER2. Run this; it waits for SESSION 1's row lock.
SELECT USER AS USERNAME, SYS_CONTEXT('USERENV','SID') AS SID FROM DUAL;

UPDATE USER1.LOANS
SET Fine = Fine + 2
WHERE LoanID = 101;

-- SESSION 3: connect as MANAGER_USER while SESSION 2 is waiting.
-- (a) All project sessions with SID and SERIAL#.
SELECT s.USERNAME,
       s.SID,
       s.SERIAL#,
       s.STATUS,
       s.EVENT,
       s.BLOCKING_SESSION
FROM V$SESSION s
WHERE s.USERNAME IN ('USER1', 'USER2', 'MANAGER_USER')
ORDER BY s.USERNAME;

-- (b) Waiter vs. blocker side by side.
SELECT w.USERNAME AS WAITING_USER,
       w.SID      AS WAITING_SID,
       w.SERIAL#  AS WAITING_SERIAL#,
       b.USERNAME AS BLOCKING_USER,
       b.SID      AS BLOCKING_SID,
       b.SERIAL#  AS BLOCKING_SERIAL#
FROM V$SESSION w
JOIN V$SESSION b ON b.SID = w.BLOCKING_SESSION
WHERE w.BLOCKING_SESSION IS NOT NULL;

-- Back in SESSION 1, run COMMIT. SESSION 2's UPDATE should then finish.
COMMIT;
-- Back in SESSION 2, run COMMIT after its UPDATE returns.
COMMIT;
-- SESSION 3: run (a) again - the BLOCKING_SESSION column is now empty.

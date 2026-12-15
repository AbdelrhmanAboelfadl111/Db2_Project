--user_1
UPDATE LOANS
SET    Fine = Fine + 1
WHERE  LoanID = 101; 

--user_2
UPDATE USER1.LOANS
SET    Fine = Fine + 2
WHERE  LoanID = 101;

--manger
SELECT   s.USERNAME,
         s.SID,
         s.SERIAL#,
         s.STATUS,
         s.EVENT,
         s.BLOCKING_SESSION
FROM     V$SESSION AS s
WHERE    s.USERNAME IN ('USER1', 'USER2')
ORDER BY s.USERNAME;


--CommitIn User_1 ->User_2
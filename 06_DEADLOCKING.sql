--user1
UPDATE LOANS
SET    Fine = Fine + 1
WHERE  LoanID = 101;

--user2
UPDATE USER1.BOOKS
SET    Price = Price + 1
WHERE  BookID = 1;

--+++++++++++++++++++++++++++++++++++++


--user1
UPDATE BOOKS
SET    Price = Price + 1
WHERE  BookID = 1;

--user2
UPDATE USER1.LOANS
SET    Fine = Fine + 1
WHERE  LoanID = 101;
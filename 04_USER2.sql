-- LIBRARY MANAGEMENT SYSTEM
-- FILE: 04_USER2.sql
-- RUN AS: USER2.
-- Run with F5. USER1 must have completed 03_USER1.sql and granted privileges.

SET ECHO ON
SET SERVEROUTPUT ON
WHENEVER SQLERROR CONTINUE

PROMPT === 1. Verify identity and received privileges ===
SHOW USER
SELECT SYS_CONTEXT('USERENV','CON_NAME') AS CONTAINER_NAME FROM DUAL;

SELECT TABLE_NAME, PRIVILEGE, GRANTOR, GRANTABLE
FROM USER_TAB_PRIVS_RECD
ORDER BY TABLE_NAME, PRIVILEGE;

SELECT PRIVILEGE, ADMIN_OPTION
FROM USER_SYS_PRIVS
ORDER BY PRIVILEGE;

PROMPT === 2. Insert at least five valid loan records ===
-- IDs 1-8 are existing members; Book IDs 1-10 exist.
-- These are direct INSERTs: AvailableCopies is intentionally not decremented
-- because the project specification reserves that behavior for REGISTER_LOAN.
INSERT INTO USER1.LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine)
VALUES (USER1.SEQ_LOANS.NEXTVAL, 4, 1, SYSDATE-20, SYSDATE-12, 0);

INSERT INTO USER1.LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine)
VALUES (USER1.SEQ_LOANS.NEXTVAL, 7, 2, SYSDATE-18, SYSDATE-10, 5);

INSERT INTO USER1.LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine)
VALUES (USER1.SEQ_LOANS.NEXTVAL, 9, 3, SYSDATE-15, NULL, 0);

INSERT INTO USER1.LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine)
VALUES (USER1.SEQ_LOANS.NEXTVAL, 10, 4, SYSDATE-13, SYSDATE-4, 12);

INSERT INTO USER1.LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine)
VALUES (USER1.SEQ_LOANS.NEXTVAL, 8, 5, SYSDATE-9, NULL, 0);

COMMIT;

PROMPT === 3. Test SELECT access ===
SELECT * FROM USER1.BOOKS ORDER BY BookID;
SELECT * FROM USER1.MEMBERS ORDER BY MemberID;
SELECT * FROM USER1.LOANS ORDER BY LoanID;

PROMPT === 4. Test REGISTER_LOAN success ===
-- Book 6 has copies and member 7 has no active loan for book 6.
BEGIN
    USER1.REGISTER_LOAN(6, 7);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('REGISTER_LOAN success test: PASS');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Unexpected error: ' || SQLERRM);
END;
/

PROMPT === 5. Test -20001 (book with zero copies) ===
BEGIN
    USER1.REGISTER_LOAN(5, 8);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Expected no-copies test result: ' || SQLERRM);
END;
/

PROMPT === 6. Test -20002 (same member has an active loan) ===
-- Member 2 already has an active loan for Book 3 (LoanID 103).
BEGIN
    USER1.REGISTER_LOAN(3, 2);
    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('Expected active-loan test result: ' || SQLERRM);
END;
/

PROMPT === 7. Verify USER2 inserted records and trigger log ===
SELECT COUNT(*) AS User2Loans
FROM USER1.LOANS
WHERE LoanID >= 116;

SELECT l.LoanID, l.BookID, l.MemberID, g.ActionType, g.ActionTime
FROM USER1.LOANS l
JOIN USER1.LOANS_LOG g ON g.LoanID = l.LoanID
ORDER BY g.LogID;

PROMPT === 8. Demonstrate GRANT OPTION and ADMIN OPTION ===
-- USER2 received SELECT ON BOOKS WITH GRANT OPTION and CREATE SESSION
-- WITH ADMIN OPTION, so USER2 may pass them on to a third account.
GRANT SELECT ON USER1.BOOKS TO MANAGER_USER;
GRANT CREATE SESSION TO MANAGER_USER;

SELECT GRANTEE, TABLE_NAME, PRIVILEGE, GRANTABLE
FROM USER_TAB_PRIVS_MADE
ORDER BY GRANTEE, TABLE_NAME;

-- Clean up the object privilege (the grantor can revoke it).
REVOKE SELECT ON USER1.BOOKS FROM MANAGER_USER;

PROMPT === USER2 tests completed. ===

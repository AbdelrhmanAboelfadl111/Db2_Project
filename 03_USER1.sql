-- LIBRARY MANAGEMENT SYSTEM
-- FILE: 03_USER1.sql
-- RUN AS: USER1.
-- Run with F5 (Run Script). This file creates the schema, data, PL/SQL,
-- views, trigger, grants, and demonstration tests.

SET ECHO ON
SET SERVEROUTPUT ON
SET DEFINE OFF
WHENEVER SQLERROR CONTINUE

PROMPT =====================================================
PROMPT 1. SEQUENCES
PROMPT =====================================================

CREATE SEQUENCE SEQ_BOOKS START WITH 11 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_MEMBERS START WITH 9 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_LOANS START WITH 116 INCREMENT BY 1 NOCACHE;
CREATE SEQUENCE SEQ_LOANS_LOG START WITH 1 INCREMENT BY 1 NOCACHE;

PROMPT =====================================================
PROMPT 2. TABLES AND CONSTRAINTS
PROMPT =====================================================

CREATE TABLE BOOKS (
    BookID          NUMBER(10) CONSTRAINT PK_BOOKS PRIMARY KEY,
    Title           VARCHAR2(150) NOT NULL,
    Category        VARCHAR2(60) NOT NULL,
    Price           NUMBER(10,2) NOT NULL,
    AvailableCopies NUMBER(5) DEFAULT 0 NOT NULL,
    CONSTRAINT CK_BOOKS_PRICE CHECK (Price >= 0),
    CONSTRAINT CK_BOOKS_COPIES CHECK (AvailableCopies >= 0)
);

CREATE TABLE MEMBERS (
    MemberID NUMBER(10) CONSTRAINT PK_MEMBERS PRIMARY KEY,
    Name     VARCHAR2(120) NOT NULL,
    Phone    VARCHAR2(25) NOT NULL,
    CONSTRAINT UQ_MEMBERS_PHONE UNIQUE (Phone)
);

CREATE TABLE LOANS (
    LoanID     NUMBER(10) CONSTRAINT PK_LOANS PRIMARY KEY,
    BookID     NUMBER(10) NOT NULL,
    MemberID   NUMBER(10) NOT NULL,
    LoanDate   DATE DEFAULT SYSDATE NOT NULL,
    ReturnDate DATE,
    Fine       NUMBER(8,2) DEFAULT 0 NOT NULL,
    CONSTRAINT FK_LOANS_BOOK FOREIGN KEY (BookID) REFERENCES BOOKS(BookID),
    CONSTRAINT FK_LOANS_MEMBER FOREIGN KEY (MemberID) REFERENCES MEMBERS(MemberID),
    CONSTRAINT CK_LOANS_FINE CHECK (Fine >= 0),
    CONSTRAINT CK_LOANS_RETURN_DATE CHECK (ReturnDate IS NULL OR ReturnDate >= LoanDate)
);

CREATE TABLE LOANS_LOG (
    LogID      NUMBER(10) CONSTRAINT PK_LOANS_LOG PRIMARY KEY,
    LoanID     NUMBER(10) NOT NULL,
    ActionType VARCHAR2(10) NOT NULL,
    ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP NOT NULL,
    CONSTRAINT CK_LOANS_LOG_ACTION CHECK (ActionType IN ('INSERT','UPDATE'))
);

PROMPT =====================================================
PROMPT 3. REFERENCE DATA
PROMPT =====================================================

INSERT INTO BOOKS VALUES (1,'Database Systems','Technology',550,3);
INSERT INTO BOOKS VALUES (2,'Clean Code','Technology',420,2);
INSERT INTO BOOKS VALUES (3,'The Hobbit','Fantasy',300,1);
INSERT INTO BOOKS VALUES (4,'Pride and Prejudice','Classic',250,4);
INSERT INTO BOOKS VALUES (5,'Introduction to Algorithms','Education',700,0);
INSERT INTO BOOKS VALUES (6,'A Brief History of Time','Science',360,2);
INSERT INTO BOOKS VALUES (7,'The Alchemist','Fiction',280,3);
INSERT INTO BOOKS VALUES (8,'Atomic Habits','Self Help',390,1);
INSERT INTO BOOKS VALUES (9,'The Little Prince','Classic',190,2);
INSERT INTO BOOKS VALUES (10,'Computer Networks','Technology',480,2);

INSERT INTO MEMBERS VALUES (1,'Ahmed Hassan','01010000001');
INSERT INTO MEMBERS VALUES (2,'Mona Ali','01010000002');
INSERT INTO MEMBERS VALUES (3,'Omar Khaled','01010000003');
INSERT INTO MEMBERS VALUES (4,'Salma Adel','01010000004');
INSERT INTO MEMBERS VALUES (5,'Youssef Samir','01010000005');
INSERT INTO MEMBERS VALUES (6,'Nour Tarek','01010000006');
INSERT INTO MEMBERS VALUES (7,'Laila Mostafa','01010000007');
INSERT INTO MEMBERS VALUES (8,'Karim Amr','01010000008');

-- Loan IDs 101-115 are reserved for initial data. SEQ_LOANS starts at 116.
INSERT INTO LOANS (LoanID,BookID,MemberID,LoanDate,ReturnDate,Fine) VALUES (101,1,1,DATE '2026-10-01',DATE '2026-10-10',15);
INSERT INTO LOANS VALUES (102,2,1,DATE '2026-10-05',DATE '2026-10-15',0);
INSERT INTO LOANS VALUES (103,3,2,DATE '2026-10-08',NULL,0);
INSERT INTO LOANS VALUES (104,1,3,DATE '2026-10-12',DATE '2026-10-20',25);
INSERT INTO LOANS VALUES (105,4,4,DATE '2026-10-15',NULL,0);
INSERT INTO LOANS VALUES (106,5,5,DATE '2026-10-18',DATE '2026-10-30',40);
INSERT INTO LOANS VALUES (107,6,6,DATE '2026-10-20',DATE '2026-10-28',0);
INSERT INTO LOANS VALUES (108,7,7,DATE '2026-10-22',NULL,0);
INSERT INTO LOANS VALUES (109,8,8,DATE '2026-10-25',DATE '2026-11-02',10);
INSERT INTO LOANS VALUES (110,2,2,DATE '2026-11-01',DATE '2026-11-08',5);
INSERT INTO LOANS VALUES (111,1,4,DATE '2026-11-03',NULL,0);
INSERT INTO LOANS VALUES (112,9,5,DATE '2026-11-05',DATE '2026-11-12',0);
INSERT INTO LOANS VALUES (113,10,6,DATE '2026-11-08',DATE '2026-11-17',20);
INSERT INTO LOANS VALUES (114,3,3,DATE '2026-11-10',DATE '2026-11-19',0);
INSERT INTO LOANS VALUES (115,6,1,DATE '2026-11-12',NULL,0);

COMMIT;

PROMPT =====================================================
PROMPT 4. THREE REQUIRED FUNCTIONS
PROMPT =====================================================

CREATE OR REPLACE FUNCTION FN_AVERAGE_FINE_BY_CATEGORY(p_category IN VARCHAR2)
RETURN NUMBER
IS
    v_average NUMBER;
BEGIN
    SELECT NVL(AVG(l.Fine), 0)
    INTO v_average
    FROM BOOKS b
    LEFT JOIN LOANS l ON l.BookID = b.BookID
    WHERE UPPER(b.Category) = UPPER(p_category);

    RETURN v_average;
END;
/

CREATE OR REPLACE FUNCTION FN_TOTAL_FINES_BY_MEMBER(p_member_id IN NUMBER)
RETURN NUMBER
IS
    v_total NUMBER;
BEGIN
    SELECT NVL(SUM(Fine), 0)
    INTO v_total
    FROM LOANS
    WHERE MemberID = p_member_id;

    RETURN v_total;
END;
/

CREATE OR REPLACE FUNCTION FN_MOST_BORROWED_BOOK
RETURN VARCHAR2
IS
    v_title BOOKS.Title%TYPE;
BEGIN
    SELECT Title
    INTO v_title
    FROM (
        SELECT b.Title, b.BookID, COUNT(l.LoanID) AS LoanCount
        FROM BOOKS b
        LEFT JOIN LOANS l ON l.BookID = b.BookID
        GROUP BY b.BookID, b.Title
        ORDER BY LoanCount DESC, b.BookID ASC
    )
    WHERE ROWNUM = 1;

    RETURN v_title;
END;
/

PROMPT =====================================================
PROMPT 5. REGISTER_LOAN PROCEDURE
PROMPT =====================================================

CREATE OR REPLACE PROCEDURE REGISTER_LOAN(
    p_book_id   IN NUMBER,
    p_member_id IN NUMBER
)
IS
    v_available BOOKS.AvailableCopies%TYPE;
    v_active_count NUMBER;
BEGIN
    -- Lock the selected book row to serialize concurrent registrations.
    SELECT AvailableCopies
    INTO v_available
    FROM BOOKS
    WHERE BookID = p_book_id
    FOR UPDATE;

    IF v_available <= 0 THEN
        RAISE_APPLICATION_ERROR(-20001, 'No available copies.');
    END IF;

    SELECT COUNT(*)
    INTO v_active_count
    FROM LOANS
    WHERE BookID = p_book_id
      AND MemberID = p_member_id
      AND ReturnDate IS NULL;

    IF v_active_count > 0 THEN
        RAISE_APPLICATION_ERROR(-20002, 'Member already has an active loan for this book.');
    END IF;

    INSERT INTO LOANS (LoanID, BookID, MemberID, LoanDate, ReturnDate, Fine)
    VALUES (SEQ_LOANS.NEXTVAL, p_book_id, p_member_id, SYSDATE, NULL, 0);

    UPDATE BOOKS
    SET AvailableCopies = AvailableCopies - 1
    WHERE BookID = p_book_id;

    -- No COMMIT here. The caller controls the transaction.
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20003, 'Book ID does not exist.');
END;
/


PROMPT === TEST 1: SUCCESSFUL LOAN ===

BEGIN
    REGISTER_LOAN(4, 2);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('SUCCESS: Loan registered successfully.');
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        DBMS_OUTPUT.PUT_LINE('FAILED: ' || SQLERRM);
END;
/

PROMPT === TEST 2: BOOK DOES NOT EXIST ===

BEGIN
    REGISTER_LOAN(999, 1);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('EXPECTED ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/

PROMPT === TEST 3: NO AVAILABLE COPIES ===

BEGIN
    REGISTER_LOAN(5, 2);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('EXPECTED ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/

PROMPT === TEST 4: DUPLICATE ACTIVE LOAN ===

BEGIN
    REGISTER_LOAN(3, 2);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('EXPECTED ERROR: ' || SQLERRM);
        ROLLBACK;
END;
/


PROMPT =====================================================
PROMPT 6. CURSOR REPORT
PROMPT =====================================================

DECLARE
    CURSOR c_loan_report IS
        SELECT b.Title AS BookTitle,
               m.Name AS MemberName,
               l.LoanDate,
               l.ReturnDate,
               l.Fine
        FROM LOANS l
        JOIN BOOKS b ON b.BookID = l.BookID
        JOIN MEMBERS m ON m.MemberID = l.MemberID
        ORDER BY l.LoanID;

    v_status VARCHAR2(40);
BEGIN
    FOR rec IN c_loan_report LOOP
        IF rec.ReturnDate IS NULL THEN
            v_status := 'ACTIVE';
        ELSIF rec.ReturnDate IS NOT NULL AND rec.Fine > 0 THEN
            v_status := 'RETURNED (with fine)';
        ELSE
            v_status := 'RETURNED';
        END IF;

        DBMS_OUTPUT.PUT_LINE(
            'Book: ' || rec.BookTitle ||
            ' | Member: ' || rec.MemberName ||
            ' | Loan Date: ' || TO_CHAR(rec.LoanDate,'YYYY-MM-DD') ||
            ' | Return Date: ' || NVL(TO_CHAR(rec.ReturnDate,'YYYY-MM-DD'),'NULL') ||
            ' | Fine: ' || TO_CHAR(rec.Fine,'FM9999990.00') ||
            ' | Status: ' || v_status
        );
    END LOOP;
END;
/

PROMPT =====================================================
PROMPT 7. ADDITIONAL QUERY
PROMPT =====================================================

SELECT m.MemberID, m.Name,
       COUNT(l.LoanID) AS TotalLoans,
       SUM(l.Fine) AS TotalFines
FROM MEMBERS m
JOIN LOANS l ON l.MemberID = m.MemberID
GROUP BY m.MemberID, m.Name
HAVING SUM(l.Fine) > 0
ORDER BY TotalFines DESC;

PROMPT =====================================================
PROMPT 8. VIEWS
PROMPT =====================================================

CREATE OR REPLACE VIEW V_LOANS_DETAILS AS
SELECT l.LoanID,
       b.BookID,
       b.Title AS BookTitle,
       b.Category,
       m.MemberID,
       m.Name AS MemberName,
       m.Phone,
       l.LoanDate,
       l.ReturnDate,
       l.Fine
FROM LOANS l
JOIN BOOKS b ON b.BookID = l.BookID
JOIN MEMBERS m ON m.MemberID = l.MemberID;

CREATE OR REPLACE VIEW V_LOANS_SUMMARY AS
SELECT b.Category,
       COUNT(l.LoanID) AS NumberOfLoans,
       NVL(SUM(l.Fine),0) AS TotalFines
FROM BOOKS b
LEFT JOIN LOANS l ON l.BookID = b.BookID
GROUP BY b.Category;

SELECT * FROM V_LOANS_DETAILS ORDER BY LoanID;
SELECT * FROM V_LOANS_SUMMARY ORDER BY Category;

PROMPT =====================================================
PROMPT 9. LOGGING TRIGGER
PROMPT =====================================================

CREATE OR REPLACE TRIGGER TRG_LOANS_LOG
AFTER INSERT OR UPDATE ON LOANS
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO LOANS_LOG (LogID, LoanID, ActionType, ActionTime)
        VALUES (SEQ_LOANS_LOG.NEXTVAL, :NEW.LoanID, 'INSERT', SYSTIMESTAMP);
    ELSIF UPDATING THEN
        INSERT INTO LOANS_LOG (LogID, LoanID, ActionType, ActionTime)
        VALUES (SEQ_LOANS_LOG.NEXTVAL, :NEW.LoanID, 'UPDATE', SYSTIMESTAMP);
    END IF;
END;
/

PROMPT =====================================================
PROMPT 10. GRANT USER2 PRIVILEGES
PROMPT =====================================================

GRANT CREATE SESSION TO USER2 WITH ADMIN OPTION;
GRANT SELECT ON BOOKS TO USER2 WITH GRANT OPTION;
GRANT SELECT ON SEQ_LOANS TO USER2;
GRANT SELECT ON MEMBERS TO USER2;
GRANT SELECT ON LOANS TO USER2;
GRANT INSERT, UPDATE ON LOANS TO USER2;
GRANT UPDATE ON BOOKS TO USER2;
GRANT EXECUTE ON REGISTER_LOAN TO USER2;

PROMPT =====================================================
PROMPT 11. TEST FUNCTIONS AND OBJECTS
PROMPT =====================================================

SELECT FN_AVERAGE_FINE_BY_CATEGORY('Technology') AS AverageFine FROM DUAL;
SELECT FN_TOTAL_FINES_BY_MEMBER(1) AS MemberTotalFines FROM DUAL;
SELECT FN_MOST_BORROWED_BOOK() AS MostBorrowedBook FROM DUAL;


PROMPT === TEST TRIGGER: INSERT AND UPDATE ===


PROMPT === TEST TRIGGER: INSERT AND UPDATE ===

VARIABLE v_new_loan NUMBER

BEGIN
    :v_new_loan := SEQ_LOANS.NEXTVAL;
END;
/

PRINT v_new_loan;

-- Test INSERT
INSERT INTO LOANS (
    LoanID, BookID, MemberID, LoanDate, ReturnDate, Fine
)
VALUES (
    :v_new_loan, 10, 8, SYSDATE, NULL, 0
);

-- Test UPDATE
UPDATE LOANS
SET Fine = Fine + 1
WHERE LoanID = :v_new_loan;

COMMIT;

PROMPT === VERIFY INSERT AND UPDATE LOGS ===

SELECT LoanID, ActionType, ActionTime
FROM LOANS_LOG
WHERE LoanID = :v_new_loan
ORDER BY LogID;

PROMPT === ALL LOG RECORDS ===

SELECT * FROM LOANS_LOG ORDER BY LogID;

PROMPT === TRIGGER STATUS ===

SELECT TRIGGER_NAME, STATUS, TRIGGERING_EVENT
FROM USER_TRIGGERS
WHERE TRIGGER_NAME = 'TRG_LOANS_LOG';

PROMPT === TRIGGER ERRORS ===

SELECT NAME, TYPE, LINE, POSITION, TEXT
FROM USER_ERRORS
WHERE NAME = 'TRG_LOANS_LOG';


PROMPT =====================================================
PROMPT 12. VERIFY COMPILED OBJECTS AND CONSTRAINTS
PROMPT =====================================================

SELECT OBJECT_NAME, OBJECT_TYPE, STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE IN ('FUNCTION','PROCEDURE','TRIGGER','VIEW')
ORDER BY OBJECT_TYPE, OBJECT_NAME;

SELECT TABLE_NAME, CONSTRAINT_NAME, CONSTRAINT_TYPE, STATUS
FROM USER_CONSTRAINTS
WHERE TABLE_NAME IN ('BOOKS','MEMBERS','LOANS','LOANS_LOG')
ORDER BY TABLE_NAME, CONSTRAINT_TYPE;

SELECT * FROM USER_ERRORS ORDER BY NAME, SEQUENCE;

COMMIT;

PROMPT === USER1 schema build completed. Run 04_USER2.sql as USER2. ==

SELECT * FROM BOOKS;
-- ============================================================
-- LIBRARY MANAGEMENT SYSTEM
-- Run in: Oracle SQL*Plus / SQL Command Line
-- Command: @lms_oracle.sql  (or paste block by block)
-- ============================================================

SET SERVEROUTPUT ON;
SET ECHO ON;

-- ── 1. DROP TABLES (clean run) ─────────────────────────────
DROP TABLE BOOK_ISSUES_1202  CASCADE CONSTRAINTS;
DROP TABLE BOOKS_1202        CASCADE CONSTRAINTS;
DROP TABLE MEMBERS_1202      CASCADE CONSTRAINTS;
DROP TABLE LIBRARIANS_1202   CASCADE CONSTRAINTS;

-- ── 2. CREATE TABLES ──────────────────────────────────────

CREATE TABLE BOOKS_1202 (
  book_id     NUMBER(10)    PRIMARY KEY,
  title       VARCHAR2(200) NOT NULL,
  author      VARCHAR2(100),
  publisher   VARCHAR2(100),
  pub_year    NUMBER(4),
  copies      NUMBER(5)     DEFAULT 1
);

CREATE TABLE MEMBERS_1202 (
  member_id       NUMBER(10)    PRIMARY KEY,
  name            VARCHAR2(100) NOT NULL,
  email           VARCHAR2(100),
  phone           VARCHAR2(15),
  membership_date DATE          DEFAULT SYSDATE
);

CREATE TABLE LIBRARIANS_1202 (
  librarian_id NUMBER(10)    PRIMARY KEY,
  name         VARCHAR2(100) NOT NULL,
  contact      VARCHAR2(15)
);

CREATE TABLE BOOK_ISSUES_1202 (
  issue_id     NUMBER(10) PRIMARY KEY,
  book_id      NUMBER(10) NOT NULL,
  member_id    NUMBER(10) NOT NULL,
  librarian_id NUMBER(10) NOT NULL,
  issue_date   DATE       DEFAULT SYSDATE,
  due_date     DATE       NOT NULL,
  return_date  DATE,
  CONSTRAINT fk_bi_book
    FOREIGN KEY (book_id)      REFERENCES BOOKS_1202(book_id),
  CONSTRAINT fk_bi_member
    FOREIGN KEY (member_id)    REFERENCES MEMBERS_1202(member_id),
  CONSTRAINT fk_bi_librarian
    FOREIGN KEY (librarian_id) REFERENCES LIBRARIANS_1202(librarian_id)
);

-- ── 3. SEQUENCE for BOOK_ISSUES ───────────────────────────
CREATE SEQUENCE SEQ_ISSUE START WITH 1 INCREMENT BY 1;

-- ── 4. SAMPLE DATA ────────────────────────────────────────

INSERT INTO BOOKS_1202 VALUES (1,'Clean Code','Robert Martin','Prentice Hall',2008,5);
INSERT INTO BOOKS_1202 VALUES (2,'DBMS Concepts','Silberschatz','McGraw Hill',2019,3);
INSERT INTO BOOKS_1202 VALUES (3,'The Pragmatic Programmer','Hunt','Addison',1999,4);
INSERT INTO BOOKS_1202 VALUES (4,'Introduction to Algorithms','CLRS','MIT Press',2009,2);

INSERT INTO LIBRARIANS_1202 VALUES (1,'Mr. Sharma','9999900001');
INSERT INTO LIBRARIANS_1202 VALUES (2,'Ms. Verma','9999900002');

INSERT INTO MEMBERS_1202 VALUES (1,'Aarav Shah','aarav@mail.com','9876543210',TO_DATE('2023-01-10','YYYY-MM-DD'));
INSERT INTO MEMBERS_1202 VALUES (2,'Priya Nair','priya@mail.com','9123456780',TO_DATE('2022-06-15','YYYY-MM-DD'));
INSERT INTO MEMBERS_1202 VALUES (3,'Rohan Mehta','rohan@mail.com','9988776655',TO_DATE('2024-03-01','YYYY-MM-DD'));

-- Active issue
INSERT INTO BOOK_ISSUES_1202 VALUES (SEQ_ISSUE.NEXTVAL,1,1,1,SYSDATE,SYSDATE+14,NULL);
-- Overdue issue (due 8 days ago)
INSERT INTO BOOK_ISSUES_1202 VALUES (SEQ_ISSUE.NEXTVAL,2,2,1,SYSDATE-20,SYSDATE-8,NULL);
-- Returned issue
INSERT INTO BOOK_ISSUES_1202 VALUES (SEQ_ISSUE.NEXTVAL,3,1,2,SYSDATE-30,SYSDATE-16,SYSDATE-10);

COMMIT;

-- ============================================================
-- PART B: SQL QUERIES
-- ============================================================

-- Q2. All books
SELECT * FROM BOOKS_1202;

-- Q3. Members who joined after 01-Jan-2023
SELECT * FROM MEMBERS_1202
WHERE membership_date > TO_DATE('2023-01-01','YYYY-MM-DD');

-- Q4. Books by a particular author
SELECT * FROM BOOKS_1202
WHERE LOWER(author) = LOWER('Robert Martin');

-- Q5. Books currently issued and not returned
SELECT b.title, m.name, bi.issue_date, bi.due_date
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202   b ON bi.book_id   = b.book_id
JOIN MEMBERS_1202 m ON bi.member_id = m.member_id
WHERE bi.return_date IS NULL;

-- Q6. Overdue books (due date passed, not returned)
SELECT b.title, m.name, bi.due_date,
       TRUNC(SYSDATE - bi.due_date) AS days_overdue
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202   b ON bi.book_id   = b.book_id
JOIN MEMBERS_1202 m ON bi.member_id = m.member_id
WHERE bi.return_date IS NULL
  AND bi.due_date < SYSDATE;

-- Q7. Total copies in library
SELECT SUM(copies) AS total_copies FROM BOOKS_1202;

-- Q8. Books issued to member_id = 1
SELECT b.title, bi.issue_date, bi.due_date,
       NVL(TO_CHAR(bi.return_date,'YYYY-MM-DD'),'Not Returned') AS return_date
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202 b ON bi.book_id = b.book_id
WHERE bi.member_id = 1;

-- Q9. Number of books issued per member
SELECT m.name, COUNT(bi.issue_id) AS total_issued
FROM MEMBERS_1202 m
LEFT JOIN BOOK_ISSUES_1202 bi ON m.member_id = bi.member_id
GROUP BY m.name
ORDER BY total_issued DESC;

-- Q10. Most issued book
SELECT b.title, COUNT(bi.issue_id) AS times_issued
FROM BOOKS_1202 b
JOIN BOOK_ISSUES_1202 bi ON b.book_id = bi.book_id
GROUP BY b.title
ORDER BY times_issued DESC
FETCH FIRST 1 ROWS ONLY;

-- Q11. Fine for overdue books (Rs. 5/day)
SELECT b.title, m.name,
       TRUNC(SYSDATE - bi.due_date)       AS days_late,
       TRUNC(SYSDATE - bi.due_date) * 5   AS fine_rs
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202   b ON bi.book_id   = b.book_id
JOIN MEMBERS_1202 m ON bi.member_id = m.member_id
WHERE bi.return_date IS NULL
  AND bi.due_date < SYSDATE;

-- Q12. Book title, member name, issue date (JOIN)
SELECT b.title, m.name, bi.issue_date
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202   b ON bi.book_id   = b.book_id
JOIN MEMBERS_1202 m ON bi.member_id = m.member_id;

-- Q13. Members who never issued any book
SELECT name FROM MEMBERS_1202
WHERE member_id NOT IN (
  SELECT DISTINCT member_id FROM BOOK_ISSUES_1202
);

-- Q14. Update copies after issuing book_id=1
UPDATE BOOKS_1202
SET copies = copies - 1
WHERE book_id = 1 AND copies > 0;
COMMIT;

-- Q15. Delete members inactive for 2 years
DELETE FROM MEMBERS_1202
WHERE member_id NOT IN (
  SELECT DISTINCT member_id FROM BOOK_ISSUES_1202
  WHERE issue_date > ADD_MONTHS(SYSDATE, -24)
);
COMMIT;

-- ============================================================
-- PART C: PL/SQL
-- ============================================================

-- TRIGGER 1: Reduce copies when a book is issued
CREATE OR REPLACE TRIGGER trg_reduce_copies
AFTER INSERT ON BOOK_ISSUES_1202
FOR EACH ROW
BEGIN
  UPDATE BOOKS_1202 SET copies = copies - 1
  WHERE book_id = :NEW.book_id;
END;
/

-- TRIGGER 2: Restore copies when book is returned
CREATE OR REPLACE TRIGGER trg_restore_copies
AFTER UPDATE OF return_date ON BOOK_ISSUES_1202
FOR EACH ROW
WHEN (NEW.return_date IS NOT NULL AND OLD.return_date IS NULL)
BEGIN
  UPDATE BOOKS_1202 SET copies = copies + 1
  WHERE book_id = :NEW.book_id;
END;
/

-- PL/SQL INSERTION BLOCK
DECLARE
  v_book_id NUMBER := 4;
  v_copies  NUMBER;
BEGIN
  SELECT copies INTO v_copies
  FROM BOOKS_1202 WHERE book_id = v_book_id;

  IF v_copies > 0 THEN
    INSERT INTO BOOK_ISSUES_1202
      (issue_id, book_id, member_id, librarian_id,
       issue_date, due_date, return_date)
    VALUES
      (SEQ_ISSUE.NEXTVAL, v_book_id, 3, 1,
       SYSDATE, SYSDATE+14, NULL);
    COMMIT;
    DBMS_OUTPUT.PUT_LINE('Book issued successfully.');
  ELSE
    DBMS_OUTPUT.PUT_LINE('No copies available.');
  END IF;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

-- PL/SQL DELETION BLOCK
BEGIN
  DELETE FROM MEMBERS_1202
  WHERE member_id NOT IN (
    SELECT DISTINCT member_id FROM BOOK_ISSUES_1202
    WHERE issue_date > ADD_MONTHS(SYSDATE, -24)
  );
  DBMS_OUTPUT.PUT_LINE(SQL%ROWCOUNT || ' member(s) deleted.');
  COMMIT;
EXCEPTION
  WHEN OTHERS THEN
    ROLLBACK;
    DBMS_OUTPUT.PUT_LINE('Error: ' || SQLERRM);
END;
/

-- ============================================================
-- PART C: VIEWS
-- ============================================================

-- VIEW 1: Currently issued books with overdue status
CREATE OR REPLACE VIEW vw_issued_books AS
SELECT
  bi.issue_id,
  b.title          AS book_title,
  b.author,
  m.name           AS member_name,
  l.name           AS librarian_name,
  bi.issue_date,
  bi.due_date,
  CASE
    WHEN bi.due_date < SYSDATE THEN 'OVERDUE'
    ELSE 'ON TIME'
  END AS status
FROM BOOK_ISSUES_1202 bi
JOIN BOOKS_1202      b ON bi.book_id      = b.book_id
JOIN MEMBERS_1202    m ON bi.member_id    = m.member_id
JOIN LIBRARIANS_1202 l ON bi.librarian_id = l.librarian_id
WHERE bi.return_date IS NULL;

-- VIEW 2: Member issue summary with pending fines
CREATE OR REPLACE VIEW vw_member_summary AS
SELECT
  m.member_id,
  m.name,
  m.email,
  COUNT(bi.issue_id) AS total_issued,
  SUM(CASE
    WHEN bi.return_date IS NULL AND bi.due_date < SYSDATE
    THEN TRUNC(SYSDATE - bi.due_date) * 5
    ELSE 0
  END) AS pending_fine_rs
FROM MEMBERS_1202 m
LEFT JOIN BOOK_ISSUES_1202 bi ON m.member_id = bi.member_id
GROUP BY m.member_id, m.name, m.email;

-- Query the views
SELECT * FROM vw_issued_books;
SELECT * FROM vw_member_summary ORDER BY pending_fine_rs DESC;

-- Table: Students
CREATE TABLE Students (
    student_id INT PRIMARY KEY,
    name VARCHAR(100),
    email VARCHAR(100),
    class VARCHAR(50)
);

-- Table: Subjects
CREATE TABLE Subjects (
    subject_id INT PRIMARY KEY,
    subject_name VARCHAR(100),
    teacher_name VARCHAR(100)
);

-- Table: Attendance
CREATE TABLE Attendance (
    attendance_id INT PRIMARY KEY,
    student_id INT,
    subject_id INT,
    attendance_date DATE,
    status VARCHAR(10), -- Present, Absent, Late, Excused
    FOREIGN KEY (student_id) REFERENCES Students(student_id),
    FOREIGN KEY (subject_id) REFERENCES Subjects(subject_id)
);
-- Insert Students
INSERT INTO Students (student_id, name, email, class) VALUES
(1, 'Alice Johnson', 'alice@example.com', '10A'),
(2, 'Bob Smith', 'bob@example.com', '10A'),
(3, 'Charlie Lee', 'charlie@example.com', '10B');

-- Insert Subjects
INSERT INTO Subjects (subject_id, subject_name, teacher_name) VALUES
(101, 'Mathematics', 'Mr. Newton'),
(102, 'Science', 'Dr. Curie'),
(103, 'History', 'Ms. King');

-- Insert Attendance Records
INSERT INTO Attendance (attendance_id, student_id, subject_id, attendance_date, status) VALUES
(1, 1, 101, '2025-10-01', 'Present'),
(2, 2, 101, '2025-10-01', 'Absent'),
(3, 3, 101, '2025-10-01', 'Present'),
(4, 1, 102, '2025-10-01', 'Late'),
(5, 2, 102, '2025-10-01', 'Present'),
(6, 3, 102, '2025-10-01', 'Absent'),
(7, 1, 103, '2025-10-02', 'Present'),
(8, 2, 103, '2025-10-02', 'Excused'),
(9, 3, 103, '2025-10-02', 'Present');

SELECT 
  a.attendance_date,
  s.name AS student_name,
  sub.subject_name,
  a.status
FROM Attendance a
JOIN Students s ON a.student_id = s.student_id
JOIN Subjects sub ON a.subject_id = sub.subject_id
ORDER BY a.attendance_date;


SELECT 
  s.name AS student_name,
  COUNT(*) AS total_classes,
  SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) AS total_present
FROM Attendance a
JOIN Students s ON a.student_id = s.student_id
GROUP BY s.name;


SELECT 
  sub.subject_name,
  s.name AS student_name,
  COUNT(*) AS total_sessions,
  ROUND(
    100.0 * SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) / COUNT(*),
    2
  ) AS attendance_percentage
FROM Attendance a
JOIN Students s ON a.student_id = s.student_id
JOIN Subjects sub ON a.subject_id = sub.subject_id
GROUP BY sub.subject_name, s.name
ORDER BY sub.subject_name;

3 absntees

WITH monthly_absences AS (
  SELECT 
    student_id,
    DATE_TRUNC('month', attendance_date) AS month,
    COUNT(*) AS absences
  FROM Attendance
  WHERE status = 'Absent'
  GROUP BY student_id, month
)
SELECT s.name, ma.month, ma.absences
FROM monthly_absences ma
JOIN Students s ON ma.student_id = s.student_id
WHERE ma.absences > 3
ORDER BY ma.absences DESC;


//Calculate Consecutive Days of Absence per Student

WITH ranked_attendance AS (
  SELECT
    student_id,
    attendance_date,
    status,
    ROW_NUMBER() OVER (PARTITION BY student_id ORDER BY attendance_date) AS rn
  FROM Attendance
  WHERE status = 'Absent'
),
grouped_absences AS (
  SELECT
    student_id,
    attendance_date,
    DATE_SUB(attendance_date, INTERVAL rn DAY) AS grp
  FROM ranked_attendance
)
SELECT
  student_id,
  MIN(attendance_date) AS start_absence,
  MAX(attendance_date) AS end_absence,
  COUNT(*) AS consecutive_absent_days
FROM grouped_absences
GROUP BY student_id, grp
HAVING COUNT(*) > 1
ORDER BY consecutive_absent_days DESC;

//Percentage of Attendance by Class and Subject

WITH total_sessions AS (
  SELECT
    subject_id,
    COUNT(DISTINCT attendance_date) AS session_count
  FROM Attendance
  GROUP BY subject_id
)
SELECT
  st.class,
  sub.subject_name,
  ROUND(
    100.0 * SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) / (COUNT(*) * ts.session_count),
    2
  ) AS attendance_percentage
FROM Attendance a
JOIN Students st ON a.student_id = st.student_id
JOIN Subjects sub ON a.subject_id = sub.subject_id
JOIN total_sessions ts ON a.subject_id = ts.subject_id
GROUP BY st.class, sub.subject_name, ts.session_count
ORDER BY st.class, sub.subject_name;


//Rank Students by Attendance Percentage per Subject


WITH attendance_summary AS (
  SELECT
    a.student_id,
    a.subject_id,
    COUNT(*) AS total_sessions,
    SUM(CASE WHEN a.status = 'Present' THEN 1 ELSE 0 END) AS present_sessions
  FROM Attendance a
  GROUP BY a.student_id, a.subject_id
)
SELECT
  s.name AS student_name,
  sub.subject_name,
  ROUND(100.0 * present_sessions / total_sessions, 2) AS attendance_percentage,
  RANK() OVER (PARTITION BY a.subject_id ORDER BY ROUND(100.0 * present_sessions / total_sessions, 2) DESC) AS rank
FROM attendance_summary a
JOIN Students s ON a.student_id = s.student_id
JOIN Subjects sub ON a.subject_id = sub.subject_id
ORDER BY sub.subject_name, rank;


//Find Students with Perfect Attendance (No Absences) for a Subject

SELECT DISTINCT
  s.name,
  sub.subject_name
FROM Students s
JOIN Attendance a ON s.student_id = a.student_id
JOIN Subjects sub ON a.subject_id = sub.subject_id
GROUP BY s.student_id, s.name, sub.subject_name
HAVING SUM(CASE WHEN a.status = 'Absent' THEN 1 ELSE 0 END) = 0;


//Bonus: Attendance Heatmap Data

SELECT
  sub.subject_name,
  EXTRACT(DOW FROM attendance_date) AS day_of_week,
  COUNT(CASE WHEN status = 'Present' THEN 1 END) AS present_count,
  COUNT(*) AS total_count
FROM Attendance a
JOIN Subjects sub ON a.subject_id = sub.subject_id
GROUP BY sub.subject_name, day_of_week
ORDER BY sub.subject_name, day_of_week;

-- Hospital Management System: SQL Queries & Analysis

USE hospital_db;

-- 1. Basic SELECT with WHERE: Find all female patients born after 1990
SELECT * FROM Patients 
WHERE gender = 'Female' AND date_of_birth > '1990-01-01';

-- 2. GROUP BY & HAVING: Find departments with more than 1 doctor
SELECT d.department_name, COUNT(doc.doctor_id) AS doctor_count
FROM Departments d
JOIN Doctors doc ON d.department_id = doc.department_id
GROUP BY d.department_id
HAVING doctor_count > 1;

-- 3. INNER JOIN: List all appointments with patient and doctor names
SELECT 
    a.appointment_id, 
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    CONCAT(d.first_name, ' ', d.last_name) AS doctor_name,
    a.appointment_date,
    a.status
FROM Appointments a
INNER JOIN Patients p ON a.patient_id = p.patient_id
INNER JOIN Doctors d ON a.doctor_id = d.doctor_id;

-- 4. LEFT JOIN: List all patients and their bills (including those without bills)
SELECT 
    p.patient_id, 
    p.last_name, 
    b.bill_id, 
    b.total_amount
FROM Patients p
LEFT JOIN Bills b ON p.patient_id = b.patient_id;

-- 5. NESTED QUERY: Find patients who have had at least one appointment with a Cardiologist
SELECT first_name, last_name 
FROM Patients 
WHERE patient_id IN (
    SELECT patient_id 
    FROM Appointments 
    WHERE doctor_id IN (
        SELECT doctor_id 
        FROM Doctors 
        WHERE specialization = 'Cardiologist'
    )
);

-- 6. SUBQUERY in SELECT: Show patient name and their total billing amount
SELECT 
    CONCAT(first_name, ' ', last_name) AS patient_name,
    (SELECT SUM(total_amount) FROM Bills WHERE patient_id = Patients.patient_id) AS total_billed
FROM Patients;

-- 7. VIEW Usage: Get summary for a specific patient
SELECT * FROM PatientSummary WHERE patient_id = 1;

-- 8. VIEW Usage: Identify high-workload doctors
SELECT * FROM DoctorWorkload WHERE total_patients_seen > 2;

-- 9. AGGREGATE FUNCTION: Calculate average cost of services by department
SELECT 
    d.department_name, 
    AVG(s.cost) AS average_service_cost
FROM Departments d
JOIN Services s ON d.department_id = s.department_id
GROUP BY d.department_name;

-- 10. TRANSACTION: Using the stored procedure to schedule an appointment
-- This procedure internally uses a transaction and checks for doctor availability.
CALL ScheduleAppointment(1, 2, '2024-12-25', '14:30:00', 'Post-surgery follow-up');

-- 11. Complex JOIN: Get detailed medical record with patient, doctor, and prescribed medication
SELECT 
    mr.record_date,
    CONCAT(p.first_name, ' ', p.last_name) AS patient,
    CONCAT(doc.first_name, ' ', doc.last_name) AS doctor,
    mr.diagnosis,
    m.medication_name,
    pre.dosage_instructions
FROM Medical_Records mr
JOIN Patients p ON mr.patient_id = p.patient_id
JOIN Doctors doc ON mr.doctor_id = doc.doctor_id
JOIN Prescriptions pre ON mr.record_id = pre.medical_record_id
JOIN Medications m ON pre.medication_id = m.medication_id;

-- 12. Investigation Query: Find most frequently prescribed medications
SELECT 
    m.medication_name, 
    COUNT(p.prescription_id) AS prescription_count
FROM Medications m
JOIN Prescriptions p ON m.medication_id = p.medication_id
GROUP BY m.medication_id
ORDER BY prescription_count DESC;

-- 13. New Query: List all admitted patients with their room and admitting doctor
SELECT 
    adm.admission_id,
    CONCAT(pat.first_name, ' ', pat.last_name) AS patient_name,
    CONCAT(doc.first_name, ' ', doc.last_name) AS doctor_name,
    r.room_number,
    adm.admission_date,
    adm.status
FROM Admissions adm
JOIN Patients pat ON adm.patient_id = pat.patient_id
JOIN Doctors doc ON adm.doctor_id = doc.doctor_id
JOIN Rooms r ON adm.room_id = r.room_id;

-- 14. New Query: Find available rooms and their capacity
SELECT 
    room_number,
    room_type,
    department_name,
    (bed_capacity - beds_occupied) AS available_beds
FROM Rooms r
JOIN Departments d ON r.department_id = d.department_id
WHERE r.status = 'Available' AND r.beds_occupied < r.bed_capacity;

-- 15. New Query: List all users and their roles
SELECT 
    u.username,
    u.role AS user_role,
    CONCAT(s.first_name, ' ', s.last_name) AS staff_name,
    CONCAT(d.first_name, ' ', d.last_name) AS doctor_name
FROM Users u
LEFT JOIN Staff s ON u.staff_id = s.staff_id
LEFT JOIN Doctors d ON u.doctor_id = d.doctor_id;

-- Hospital Management System Database Schema (MariaDB)

-- Create Database
CREATE DATABASE IF NOT EXISTS hospital_db;
USE hospital_db;

-- 1. Departments Table
CREATE TABLE Departments (
    department_id INT AUTO_INCREMENT PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL,
    phone_number VARCHAR(20)
);

-- 2. Doctors Table
CREATE TABLE Doctors (
    doctor_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    specialization VARCHAR(100),
    phone_number VARCHAR(20),
    email VARCHAR(100) UNIQUE,
    license_number VARCHAR(50) UNIQUE,
    department_id INT,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id) ON DELETE SET NULL
);

-- Add head_of_department to Departments
ALTER TABLE Departments ADD COLUMN head_of_department INT;
ALTER TABLE Departments ADD FOREIGN KEY (head_of_department) REFERENCES Doctors(doctor_id) ON DELETE SET NULL;

-- 3. Patients Table
CREATE TABLE Patients (
    patient_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    date_of_birth DATE,
    gender ENUM('Male', 'Female', 'Other'),
    address VARCHAR(255),
    phone_number VARCHAR(20),
    email VARCHAR(100) UNIQUE,
    insurance_provider VARCHAR(100),
    policy_number VARCHAR(50)
);

-- 4. Appointments Table
CREATE TABLE Appointments (
    appointment_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_date DATE NOT NULL,
    appointment_time TIME NOT NULL,
status ENUM('Scheduled', 'Completed', 'Cancelled', 'No-show', 'Expired') DEFAULT 'Scheduled',

    reason VARCHAR(255),
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE CASCADE,
    CONSTRAINT chk_app_date CHECK (appointment_date >= '2020-01-01'),
    UNIQUE (doctor_id, appointment_date, appointment_time)
);

-- 5. Medical_Records Table
CREATE TABLE Medical_Records (
    record_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    appointment_id INT UNIQUE,
    diagnosis TEXT,
    treatment TEXT,
    notes TEXT,
    record_date DATE DEFAULT CURRENT_DATE,
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE CASCADE,
    FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id) ON DELETE SET NULL
);

-- 6. Staff Table
CREATE TABLE Staff (
    staff_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50) NOT NULL,
    last_name VARCHAR(50) NOT NULL,
    role VARCHAR(50),
    department_id INT,
    phone_number VARCHAR(20),
    email VARCHAR(100) UNIQUE,
    hire_date DATE DEFAULT CURRENT_DATE,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id) ON DELETE SET NULL
);

-- 7. Rooms Table
CREATE TABLE Rooms (
    room_id INT AUTO_INCREMENT PRIMARY KEY,
    room_number VARCHAR(20) NOT NULL UNIQUE,
    room_type ENUM('General', 'Private', 'ICU', 'Operation', 'Emergency'),
    department_id INT,
    status ENUM('Available', 'Occupied', 'Maintenance') DEFAULT 'Available',
    beds_occupied INT DEFAULT 0,
    bed_capacity INT DEFAULT 1,
    daily_rate DECIMAL(10, 2) DEFAULT 0.00,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id) ON DELETE SET NULL,
    CONSTRAINT chk_bed_capacity CHECK (beds_occupied <= bed_capacity AND beds_occupied >= 0)
);

-- 8. Services Table
CREATE TABLE Services (
    service_id INT AUTO_INCREMENT PRIMARY KEY,
    service_name VARCHAR(100) NOT NULL,
    description TEXT,
    cost DECIMAL(10, 2) NOT NULL,
    department_id INT,
    FOREIGN KEY (department_id) REFERENCES Departments(department_id) ON DELETE SET NULL,
    CONSTRAINT chk_cost CHECK (cost >= 0)
);

-- 9. Bills Table
CREATE TABLE Bills (
    bill_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    appointment_id INT,
    bill_date DATE DEFAULT CURRENT_DATE,
    total_amount DECIMAL(10, 2) DEFAULT 0.00,
    payment_status ENUM('Paid', 'Pending', 'Partially Paid') DEFAULT 'Pending',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (appointment_id) REFERENCES Appointments(appointment_id) ON DELETE SET NULL
);

-- 10. Bill_Details Table
CREATE TABLE Bill_Details (
    bill_detail_id INT AUTO_INCREMENT PRIMARY KEY,
    bill_id INT NOT NULL,
    service_id INT,
    description VARCHAR(255),
    quantity INT DEFAULT 1,
    unit_price DECIMAL(10, 2) NOT NULL,
    sub_total DECIMAL(10, 2) AS (quantity * unit_price) STORED,
    FOREIGN KEY (bill_id) REFERENCES Bills(bill_id) ON DELETE CASCADE,
    FOREIGN KEY (service_id) REFERENCES Services(service_id) ON DELETE SET NULL
);

-- 11. Medications Table
CREATE TABLE Medications (
    medication_id INT AUTO_INCREMENT PRIMARY KEY,
    medication_name VARCHAR(100) NOT NULL,
    description TEXT,
    dosage VARCHAR(100),
    stock_quantity INT DEFAULT 0,
    unit_price DECIMAL(10, 2) NOT NULL,
    CONSTRAINT chk_stock CHECK (stock_quantity >= 0)
);

-- 12. Prescriptions Table
CREATE TABLE Prescriptions (
    prescription_id INT AUTO_INCREMENT PRIMARY KEY,
    medical_record_id INT NOT NULL,
    medication_id INT NOT NULL,
    quantity INT DEFAULT 1,
    dosage_instructions VARCHAR(255),
    start_date DATE,
    end_date DATE,
    FOREIGN KEY (medical_record_id) REFERENCES Medical_Records(record_id) ON DELETE CASCADE,
    FOREIGN KEY (medication_id) REFERENCES Medications(medication_id) ON DELETE CASCADE
);

-- 13. Admissions Table
CREATE TABLE Admissions (
    admission_id INT AUTO_INCREMENT PRIMARY KEY,
    patient_id INT NOT NULL,
    doctor_id INT NOT NULL,
    room_id INT NOT NULL,
    admission_date DATETIME NOT NULL,
    discharge_date DATETIME,
    status VARCHAR(50) DEFAULT 'Admitted',
    FOREIGN KEY (patient_id) REFERENCES Patients(patient_id) ON DELETE CASCADE,
    FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE CASCADE,
    FOREIGN KEY (room_id) REFERENCES Rooms(room_id) ON DELETE RESTRICT,
    CONSTRAINT chk_discharge_date CHECK (discharge_date IS NULL OR discharge_date > admission_date)
);

-- 14. Users Table
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL,
    staff_id INT UNIQUE,
    doctor_id INT UNIQUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (staff_id) REFERENCES Staff(staff_id) ON DELETE SET NULL,
    FOREIGN KEY (doctor_id) REFERENCES Doctors(doctor_id) ON DELETE SET NULL
);

-- =====================================================================================
-- SQL Implementation: Views, Triggers, Stored Procedures
-- =====================================================================================

-- 1. VIEW: Patient Summary
CREATE VIEW PatientSummary AS
SELECT 
    p.patient_id, 
    CONCAT(p.first_name, ' ', p.last_name) AS patient_name,
    p.date_of_birth,
    p.gender,
    COUNT(a.appointment_id) AS total_appointments,
    MAX(a.appointment_date) AS last_visit
FROM Patients p
LEFT JOIN Appointments a ON p.patient_id = a.patient_id
GROUP BY p.patient_id;

-- 2. TRIGGERS: Update Bill Total on Insert, Update, and Delete
CREATE TRIGGER UpdateBillTotal_Insert AFTER INSERT ON Bill_Details
FOR EACH ROW
BEGIN
    UPDATE Bills 
    SET total_amount = (SELECT IFNULL(SUM(sub_total), 0) FROM Bill_Details WHERE bill_id = NEW.bill_id)
    WHERE bill_id = NEW.bill_id;
END;

CREATE TRIGGER UpdateBillTotal_Update AFTER UPDATE ON Bill_Details
FOR EACH ROW
BEGIN
    UPDATE Bills 
    SET total_amount = (SELECT IFNULL(SUM(sub_total), 0) FROM Bill_Details WHERE bill_id = NEW.bill_id)
    WHERE bill_id = NEW.bill_id;
END;

CREATE TRIGGER UpdateBillTotal_Delete AFTER DELETE ON Bill_Details
FOR EACH ROW
BEGIN
    UPDATE Bills 
    SET total_amount = (SELECT IFNULL(SUM(sub_total), 0) FROM Bill_Details WHERE bill_id = OLD.bill_id)
    WHERE bill_id = OLD.bill_id;
END;

-- 3. STORED PROCEDURE: Schedule Appointment
CREATE PROCEDURE ScheduleAppointment(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_date DATE,
    IN p_time TIME,
    IN p_reason VARCHAR(255)
)
BEGIN
    DECLARE appointment_exists INT;
    
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        -- Check if doctor is already booked at this time
        SELECT COUNT(*) INTO appointment_exists 
        FROM Appointments 
        WHERE doctor_id = p_doctor_id 
          AND appointment_date = p_date 
          AND appointment_time = p_time
          AND status != 'Cancelled';

        IF appointment_exists > 0 THEN
            SIGNAL SQLSTATE '45000' 
            SET MESSAGE_TEXT = 'Doctor is already booked for this date and time.';
        ELSE
            INSERT INTO Appointments (patient_id, doctor_id, appointment_date, appointment_time, reason)
            VALUES (p_patient_id, p_doctor_id, p_date, p_time, p_reason);
        END IF;
    COMMIT;
END;

-- 4. TRIGGER: Decrease Medication Stock
CREATE TRIGGER DecreaseStockOnPrescription AFTER INSERT ON Prescriptions
FOR EACH ROW
BEGIN
    UPDATE Medications 
    SET stock_quantity = stock_quantity - NEW.quantity
    WHERE medication_id = NEW.medication_id;
END;

-- 5. VIEW: Doctor Workload
CREATE VIEW DoctorWorkload AS
SELECT 
    d.doctor_id,
    CONCAT(d.first_name, ' ', d.last_name) AS doctor_name,
    d.specialization,
    dep.department_name,
    COUNT(a.appointment_id) AS total_patients_seen
FROM Doctors d
JOIN Departments dep ON d.department_id = dep.department_id
LEFT JOIN Appointments a ON d.doctor_id = a.doctor_id
GROUP BY d.doctor_id;

-- 6. TRIGGER: Update Room Status on Admission
CREATE TRIGGER UpdateRoomStatusOnAdmission AFTER INSERT ON Admissions
FOR EACH ROW
BEGIN
    UPDATE Rooms
    SET beds_occupied = beds_occupied + 1,
        status = 'Occupied'
    WHERE room_id = NEW.room_id;
END;

-- 7. TRIGGER: Update Room Status on Discharge
CREATE TRIGGER UpdateRoomStatusOnDischarge AFTER UPDATE ON Admissions
FOR EACH ROW
BEGIN
    IF OLD.status = 'Admitted' AND NEW.status = 'Discharged' THEN
        UPDATE Rooms
        SET beds_occupied = beds_occupied - 1
        WHERE room_id = NEW.room_id;
        
        UPDATE Rooms
        SET status = 'Available'
        WHERE room_id = NEW.room_id AND beds_occupied = 0;
    END IF;
END;

-- =====================================================================================
-- Sample Data
-- =====================================================================================

-- 1. Departments
INSERT INTO Departments (department_name, phone_number) VALUES 
('Cardiology', '555-0101'), ('Neurology', '555-0102'), ('Pediatrics', '555-0103'), 
('Orthopedics', '555-0104'), ('General Medicine', '555-0105'), ('Emergency', '555-0106');

-- 2. Doctors
INSERT INTO Doctors (first_name, last_name, specialization, phone_number, email, license_number, department_id) VALUES 
('John', 'Smith', 'Cardiologist', '555-1001', 'john.smith@hospital.com', 'LIC1001', 1),
('Sarah', 'Johnson', 'Neurologist', '555-1002', 'sarah.j@hospital.com', 'LIC1002', 2),
('Emily', 'Brown', 'Pediatrician', '555-1003', 'emily.b@hospital.com', 'LIC1003', 3),
('Michael', 'Davis', 'Orthopedic Surgeon', '555-1004', 'michael.d@hospital.com', 'LIC1004', 4),
('Jessica', 'Wilson', 'General Practitioner', '555-1005', 'jessica.w@hospital.com', 'LIC1005', 5),
('David', 'Miller', 'ER Specialist', '555-1006', 'david.m@hospital.com', 'LIC1006', 6);

-- 3. Update Heads of Departments
UPDATE Departments SET head_of_department = 1 WHERE department_id = 1;
UPDATE Departments SET head_of_department = 2 WHERE department_id = 2;

-- 4. Patients
INSERT INTO Patients (first_name, last_name, date_of_birth, gender, address, phone_number, email) VALUES 
('Alice', 'Williams', '1985-05-15', 'Female', '123 Pine St', '555-2001', 'alice.w@email.com'),
('Bob', 'Jones', '1970-11-20', 'Male', '456 Oak Ave', '555-2002', 'bob.j@email.com'),
('Charlie', 'Garcia', '1992-03-10', 'Male', '789 Maple Dr', '555-2003', 'charlie.g@email.com'),
('Diana', 'Martinez', '1988-07-25', 'Female', '321 Elm St', '555-2004', 'diana.m@email.com'),
('Edward', 'Rodriguez', '1965-01-30', 'Male', '654 Cedar Ln', '555-2005', 'edward.r@email.com'),
('Fiona', 'Lee', '2000-09-12', 'Female', '987 Birch Rd', '555-2006', 'fiona.l@email.com'),
('George', 'Walker', '1975-04-05', 'Male', '147 Spruce Ct', '555-2007', 'george.w@email.com'),
('Hannah', 'Hall', '1995-12-18', 'Female', '258 Aspen Way', '555-2008', 'hannah.h@email.com'),
('Ian', 'Young', '1982-08-22', 'Male', '369 Willow Blvd', '555-2009', 'ian.y@email.com'),
('Julia', 'King', '1990-02-14', 'Female', '159 Cherry St', '555-2010', 'julia.k@email.com'),
('Kevin', 'Wright', '1978-06-30', 'Male', '753 Walnut Ave', '555-2011', 'kevin.w@email.com'),
('Laura', 'Lopez', '1987-10-05', 'Female', '951 Chestnut Dr', '555-2012', 'laura.l@email.com'),
('Mike', 'Hill', '1960-03-25', 'Male', '852 Poplar Ln', '555-2013', 'mike.h@email.com'),
('Nina', 'Scott', '1998-11-15', 'Female', '456 Sycamore Rd', '555-2014', 'nina.s@email.com'),
('Oscar', 'Green', '1972-07-08', 'Male', '123 Redwood Ct', '555-2015', 'oscar.g@email.com'),
('Paula', 'Adams', '1993-05-20', 'Female', '789 Sequoia Way', '555-2016', 'paula.a@email.com'),
('Quincy', 'Baker', '1980-01-12', 'Male', '321 Juniper Blvd', '555-2017', 'quincy.b@email.com'),
('Rita', 'Clark', '1989-09-30', 'Female', '654 Hawthorn St', '555-2018', 'rita.c@email.com'),
('Steve', 'Evans', '1968-12-05', 'Male', '987 Magnolia Ave', '555-2019', 'steve.e@email.com'),
('Tina', 'Ford', '1996-04-18', 'Female', '147 Dogwood Dr', '555-2020', 'tina.f@email.com'),
('Uma', 'Gomez', '1984-02-28', 'Female', '258 Laurel Ln', '555-2021', 'uma.g@email.com');

-- 5. Rooms (Initialize with 0 beds occupied, let triggers handle admissions)
INSERT INTO Rooms (room_number, room_type, department_id, status, bed_capacity, beds_occupied, daily_rate) VALUES 
('101', 'General', 1, 'Available', 2, 0, 500.00), 
('102', 'Private', 1, 'Available', 1, 0, 1500.00),
('201', 'ICU', 2, 'Available', 1, 0, 5000.00), 
('202', 'General', 2, 'Available', 3, 0, 500.00),
('301', 'General', 3, 'Available', 2, 0, 500.00), 
('401', 'Operation', 4, 'Available', 1, 0, 2500.00),
('501', 'Emergency', 6, 'Available', 4, 0, 1000.00);

-- 6. Services
INSERT INTO Services (service_name, description, cost, department_id) VALUES 
('Consultation', 'General checkup', 50.00, 5),
('Blood Test', 'Standard CBC', 30.00, 6),
('X-Ray', 'Chest X-Ray', 100.00, 4),
('MRI Scan', 'Brain MRI', 500.00, 2),
('ECG', 'Heart rhythm test', 80.00, 1),
('Vaccination', 'Flu shot', 25.00, 3);

-- 7. Appointments
INSERT INTO Appointments (patient_id, doctor_id, appointment_date, appointment_time, status, reason) VALUES 
(1, 1, '2024-08-10', '09:00:00', 'Scheduled', 'Chest pain'),
(2, 2, '2024-08-10', '10:00:00', 'Scheduled', 'Migraine'),
(3, 3, '2024-08-11', '11:00:00', 'Scheduled', 'Child fever'),
(4, 4, '2024-08-11', '14:00:00', 'Scheduled', 'Knee pain'),
(5, 5, '2024-08-12', '09:30:00', 'Scheduled', 'Annual physical'),
(6, 6, '2024-08-12', '08:00:00', 'Scheduled', 'Accident trauma'),
(1, 1, '2024-07-01', '09:00:00', 'Completed', 'Follow-up'),
(7, 1, '2024-07-05', '10:30:00', 'Completed', 'Heart check'),
(8, 2, '2024-07-10', '14:00:00', 'Completed', 'Nerve pain'),
(9, 3, '2024-07-12', '09:00:00', 'Completed', 'Checkup'),
(10, 4, '2024-07-15', '11:00:00', 'Completed', 'Back pain');

-- 8. Medical Records
INSERT INTO Medical_Records (patient_id, doctor_id, appointment_id, diagnosis, treatment, notes, record_date) VALUES 
(1, 1, 7, 'Hypertension', 'Prescribed Lisinopril', 'Patient showed high blood pressure readings.', '2024-07-01'),
(7, 1, 8, 'Arrhythmia', 'Monitoring', 'Irregular heartbeat detected.', '2024-07-05'),
(8, 2, 9, 'Chronic Migraine', 'Rest and hydration', 'Patient reported severe headache.', '2024-07-10'),
(9, 3, 10, 'Common Cold', 'Rest', 'Symptoms include runny nose and cough.', '2024-07-12');

-- 9. Bills
INSERT INTO Bills (patient_id, appointment_id, bill_date, payment_status) VALUES 
(1, 7, '2024-07-01', 'Paid'),
(7, 8, '2024-07-05', 'Paid'),
(8, 9, '2024-07-10', 'Pending');

-- 10. Bill Details
INSERT INTO Bill_Details (bill_id, service_id, quantity, unit_price) VALUES 
(1, 1, 1, 50.00), (1, 5, 1, 80.00),
(2, 1, 1, 50.00), (2, 5, 1, 80.00),
(3, 1, 1, 50.00), (3, 4, 1, 500.00);

-- 11. Medications
INSERT INTO Medications (medication_name, description, dosage, stock_quantity, unit_price) VALUES 
('Aspirin', 'Pain reliever', '100mg', 500, 0.50),
('Amoxicillin', 'Antibiotic', '500mg', 200, 1.20),
('Lisinopril', 'Blood pressure', '10mg', 300, 0.80),
('Metformin', 'Diabetes', '500mg', 400, 0.60),
('Atorvastatin', 'Cholesterol', '20mg', 250, 1.50),
('Ibuprofen', 'Anti-inflammatory', '200mg', 600, 0.40);

-- 12. Prescriptions
INSERT INTO Prescriptions (medical_record_id, medication_id, quantity, dosage_instructions, start_date, end_date) VALUES 
(1, 3, 30, 'One tablet daily', '2024-07-01', '2024-07-31');

-- 13. Admissions (Triggers will update Rooms.beds_occupied and status)
INSERT INTO Admissions (patient_id, doctor_id, room_id, admission_date, status) VALUES
(2, 1, 2, '2024-08-01 10:00:00', 'Admitted');

-- 14. Staff
INSERT INTO Staff (first_name, last_name, role, department_id, phone_number, email) VALUES
('Joy', 'Nurse', 'Nurse', 1, '555-9001', 'joy.nurse@hospital.com');

-- 15. Users
INSERT INTO Users (username, password_hash, role, staff_id, doctor_id) VALUES
('admin', 'hashed_admin_password', 'Admin', NULL, NULL);

-- Create user accounts for all doctors with password '12345'
INSERT INTO Users (username, password_hash, role, doctor_id)
SELECT LOWER(CONCAT('dr', last_name)), '12345', 'Doctor', doctor_id 
FROM Doctors;

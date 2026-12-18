-- =============================================================================
-- DATABASE MANAGEMENT SYSTEMS - COMPLETE PROJECT SQL SCRIPT
-- Project Title : Hospital Appointment & Clinical Care Management System
-- Student Name  : Shorya Singla
-- Roll Number   : 2510993820
-- Section       : G 16
-- Database      : HospitalCareDB (MySQL 8.0.16+)
-- Description   : Consolidated script containing:
--                 1. Database & 16-Table Normalized Schema (BCNF / Phase 2 & 3)
--                 2. Sample Data INSERT Statements (aligned to schema)
--                 3. Phase 3 Relationship, JOIN & Verification Queries
--                 4. Phase 4 Stored Programs:
--                    - 2 Cursor Procedures (cur_patient_appointment_summary,
--                                           cur_lab_order_status_review)
--                    - 2 Transactional Stored Procedures (sp_book_appointment,
--                                                         sp_create_lab_order)
--                    - 2 User-Defined Functions (fn_patient_age,
--                                                fn_lab_order_estimated_fee)
--                    - 2 Triggers (trg_validate_appointment_insert,
--                                  trg_validate_appointment_update)
--                 5. Phase 4 Execution & Test Commands
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. DATABASE CREATION
-- -----------------------------------------------------------------------------
DROP DATABASE IF EXISTS HospitalCareDB;
CREATE DATABASE HospitalCareDB;
USE HospitalCareDB;

-- -----------------------------------------------------------------------------
-- 2. TABLE CREATION (16 Normalized Tables in Dependency Order)
--    Follows Phase 2 detailed DDL & Phase 4 stored-program column names
-- -----------------------------------------------------------------------------

CREATE TABLE Patient (
    PatientID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(60) NOT NULL,
    MiddleName VARCHAR(60),
    LastName VARCHAR(60) NOT NULL,
    DateOfBirth DATE NOT NULL,
    Gender VARCHAR(20),
    HouseStreet VARCHAR(200),
    City VARCHAR(80),
    State VARCHAR(80),
    PINCode VARCHAR(10),
    Email VARCHAR(254) UNIQUE,
    BloodGroup VARCHAR(5),
    RegistrationDate DATE NOT NULL,
    CHECK (Gender IS NULL OR Gender IN ('Male', 'Female', 'Other', 'Prefer not to say'))
);

CREATE TABLE PatientPhone (
    PatientID INT NOT NULL,
    Phone VARCHAR(20) NOT NULL,
    PRIMARY KEY (PatientID, Phone),
    FOREIGN KEY (PatientID) REFERENCES Patient(PatientID) ON DELETE CASCADE
);

CREATE TABLE Doctor (
    DoctorID INT AUTO_INCREMENT PRIMARY KEY,
    FirstName VARCHAR(60) NOT NULL,
    MiddleName VARCHAR(60),
    LastName VARCHAR(60) NOT NULL,
    Specialisation VARCHAR(100) NOT NULL,
    RegistrationNo VARCHAR(50) NOT NULL UNIQUE,
    Email VARCHAR(254) UNIQUE,
    Phone VARCHAR(20),
    EmploymentStartDate DATE,
    EmploymentStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active'
);

CREATE TABLE DoctorQualification (
    DoctorID INT NOT NULL,
    Qualification VARCHAR(150) NOT NULL,
    PRIMARY KEY (DoctorID, Qualification),
    FOREIGN KEY (DoctorID) REFERENCES Doctor(DoctorID) ON DELETE CASCADE
);

CREATE TABLE Department (
    DepartmentID INT AUTO_INCREMENT PRIMARY KEY,
    DepartmentName VARCHAR(100) NOT NULL UNIQUE,
    Location VARCHAR(150),
    ContactExtension VARCHAR(20),
    DepartmentStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active'
);

CREATE TABLE DoctorDepartment (
    DoctorID INT NOT NULL,
    DepartmentID INT NOT NULL,
    AssignmentStartDate DATE NOT NULL,
    AssignmentEndDate DATE,
    Role VARCHAR(80) NOT NULL,
    PRIMARY KEY (DoctorID, DepartmentID, AssignmentStartDate),
    FOREIGN KEY (DoctorID) REFERENCES Doctor(DoctorID),
    FOREIGN KEY (DepartmentID) REFERENCES Department(DepartmentID),
    CHECK (AssignmentEndDate IS NULL OR AssignmentEndDate >= AssignmentStartDate)
);

CREATE TABLE DoctorSchedule (
    ScheduleID INT AUTO_INCREMENT PRIMARY KEY,
    DoctorID INT NOT NULL,
    DayOfWeek ENUM('Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday') NOT NULL,
    StartTime TIME NOT NULL,
    EndTime TIME NOT NULL,
    SlotDuration INT NOT NULL,
    ScheduleStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    FOREIGN KEY (DoctorID) REFERENCES Doctor(DoctorID),
    CHECK (EndTime > StartTime),
    CHECK (SlotDuration > 0)
);

CREATE TABLE Appointment (
    AppointmentID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL,
    DoctorID INT NOT NULL,
    ScheduleID INT NOT NULL,
    AppointmentDateTime DATETIME NOT NULL,
    BookingDateTime DATETIME NOT NULL,
    VisitType VARCHAR(40) NOT NULL,
    Status ENUM('Scheduled', 'Confirmed', 'Completed', 'Cancelled', 'No-Show') NOT NULL DEFAULT 'Scheduled',
    ReasonForVisit TEXT,
    FOREIGN KEY (PatientID) REFERENCES Patient(PatientID),
    FOREIGN KEY (DoctorID) REFERENCES Doctor(DoctorID),
    FOREIGN KEY (ScheduleID) REFERENCES DoctorSchedule(ScheduleID),
    INDEX idx_appointment_doctor_time (DoctorID, AppointmentDateTime, Status)
);

CREATE TABLE Consultation (
    ConsultationID INT AUTO_INCREMENT PRIMARY KEY,
    AppointmentID INT NOT NULL UNIQUE,
    ConsultationDateTime DATETIME NOT NULL,
    ChiefComplaint TEXT,
    ClinicalNotes TEXT,
    Diagnosis TEXT,
    FollowUpDate DATE,
    ConsultationStatus ENUM('Open', 'Completed', 'Closed') NOT NULL DEFAULT 'Open',
    FOREIGN KEY (AppointmentID) REFERENCES Appointment(AppointmentID)
);

CREATE TABLE MedicalRecord (
    RecordID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL UNIQUE,
    RecordCreatedDate DATE NOT NULL,
    Allergies TEXT,
    ChronicConditions TEXT,
    EmergencyContactName VARCHAR(120),
    EmergencyContactRelation VARCHAR(60),
    EmergencyContactPhone VARCHAR(20),
    RecordStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    FOREIGN KEY (PatientID) REFERENCES Patient(PatientID)
);

CREATE TABLE Prescription (
    PrescriptionID INT AUTO_INCREMENT PRIMARY KEY,
    ConsultationID INT NOT NULL,
    IssueDate DATE NOT NULL,
    ValidUntil DATE NOT NULL,
    Instructions TEXT,
    PrescriptionStatus ENUM('Active', 'Expired', 'Cancelled') NOT NULL DEFAULT 'Active',
    FOREIGN KEY (ConsultationID) REFERENCES Consultation(ConsultationID),
    CHECK (ValidUntil >= IssueDate)
);

CREATE TABLE Medication (
    MedicationID INT AUTO_INCREMENT PRIMARY KEY,
    GenericName VARCHAR(150) NOT NULL,
    BrandName VARCHAR(150),
    Strength VARCHAR(80),
    DosageForm VARCHAR(60),
    Route VARCHAR(60),
    Manufacturer VARCHAR(150),
    MedicationStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active'
);

CREATE TABLE PrescriptionItem (
    PrescriptionID INT NOT NULL,
    LineNo INT NOT NULL,
    MedicationID INT NOT NULL,
    Dose VARCHAR(100) NOT NULL,
    Frequency VARCHAR(100) NOT NULL,
    Duration INT NOT NULL,
    Quantity INT NOT NULL,
    Instructions TEXT,
    PRIMARY KEY (PrescriptionID, LineNo),
    FOREIGN KEY (PrescriptionID) REFERENCES Prescription(PrescriptionID) ON DELETE CASCADE,
    FOREIGN KEY (MedicationID) REFERENCES Medication(MedicationID),
    CHECK (LineNo > 0),
    CHECK (Duration > 0),
    CHECK (Quantity > 0)
);

CREATE TABLE LabOrder (
    LabOrderID INT AUTO_INCREMENT PRIMARY KEY,
    PatientID INT NOT NULL,
    ConsultationID INT,
    OrderedDateTime DATETIME NOT NULL,
    Priority ENUM('Routine', 'Urgent', 'STAT') NOT NULL DEFAULT 'Routine',
    OrderStatus ENUM('Ordered', 'Sample Collected', 'Partially Reported', 'Completed', 'Cancelled') NOT NULL DEFAULT 'Ordered',
    ClinicalNote TEXT,
    FOREIGN KEY (PatientID) REFERENCES Patient(PatientID),
    FOREIGN KEY (ConsultationID) REFERENCES Consultation(ConsultationID)
);

CREATE TABLE LabTest (
    LabTestID INT AUTO_INCREMENT PRIMARY KEY,
    TestName VARCHAR(150) NOT NULL UNIQUE,
    Category VARCHAR(100),
    SpecimenType VARCHAR(100),
    ReferenceRange VARCHAR(150),
    Unit VARCHAR(40),
    BaseFee DECIMAL(10,2) NOT NULL,
    TestStatus ENUM('Active', 'Inactive') NOT NULL DEFAULT 'Active',
    CHECK (BaseFee >= 0)
);

CREATE TABLE LabOrderTest (
    LabOrderID INT NOT NULL,
    LabTestID INT NOT NULL,
    ResultValue TEXT,
    ResultStatus ENUM('Pending', 'Normal', 'Abnormal', 'Inconclusive') NOT NULL DEFAULT 'Pending',
    ResultDateTime DATETIME,
    ResultComment TEXT,
    PRIMARY KEY (LabOrderID, LabTestID),
    FOREIGN KEY (LabOrderID) REFERENCES LabOrder(LabOrderID) ON DELETE CASCADE,
    FOREIGN KEY (LabTestID) REFERENCES LabTest(LabTestID)
);

-- -----------------------------------------------------------------------------
-- 3. SAMPLE DATA (INSERT STATEMENTS)
--    Adapted from Phase 3 sample records to match the Phase 2/4 schema
-- -----------------------------------------------------------------------------

INSERT INTO Patient
    (PatientID, FirstName, MiddleName, LastName, DateOfBirth, Gender, HouseStreet, City, State, PINCode, Email, BloodGroup, RegistrationDate)
VALUES
    (1, 'Aarav', NULL, 'Sharma', '2002-05-14', 'Male', 'Sector 17', 'Chandigarh', 'Chandigarh', '160017', 'aarav@example.com', 'B+', '2026-09-01'),
    (2, 'Mehak', NULL, 'Gupta', '2001-11-20', 'Female', 'Phase 7', 'Mohali', 'Punjab', '160062', 'mehak@example.com', 'O+', '2026-09-03');

INSERT INTO PatientPhone (PatientID, Phone) VALUES
    (1, '9876500001'),
    (1, '9876500002'),
    (2, '9876500003');

INSERT INTO Doctor
    (DoctorID, FirstName, MiddleName, LastName, Specialisation, RegistrationNo, Email, Phone, EmploymentStartDate, EmploymentStatus)
VALUES
    (1, 'Ananya', NULL, 'Kapoor', 'Cardiology', 'REG1001', 'ananya@example.com', '9811100001', '2018-06-01', 'Active'),
    (2, 'Rohan', NULL, 'Mehta', 'Dermatology', 'REG1002', 'rohan@example.com', '9811100002', '2020-04-15', 'Active');

INSERT INTO DoctorQualification (DoctorID, Qualification) VALUES
    (1, 'MBBS'),
    (1, 'MD Cardiology'),
    (2, 'MBBS'),
    (2, 'MD Dermatology');

INSERT INTO Department
    (DepartmentID, DepartmentName, Location, ContactExtension, DepartmentStatus)
VALUES
    (1, 'Cardiology', 'Block A', '1101', 'Active'),
    (2, 'Dermatology', 'Block B', '1102', 'Active');

INSERT INTO DoctorDepartment
    (DoctorID, DepartmentID, AssignmentStartDate, AssignmentEndDate, Role)
VALUES
    (1, 1, '2024-01-01', NULL, 'Consultant'),
    (2, 2, '2024-01-01', NULL, 'Consultant');

INSERT INTO DoctorSchedule
    (ScheduleID, DoctorID, DayOfWeek, StartTime, EndTime, SlotDuration, ScheduleStatus)
VALUES
    (1, 1, 'Monday', '09:00:00', '13:00:00', 20, 'Active'),
    (2, 2, 'Tuesday', '10:00:00', '14:00:00', 20, 'Active');

INSERT INTO Appointment
    (AppointmentID, PatientID, DoctorID, ScheduleID, AppointmentDateTime, BookingDateTime, VisitType, Status, ReasonForVisit)
VALUES
    (1, 1, 1, 1, '2026-10-05 10:00:00', '2026-10-01 09:30:00', 'In-Person', 'Completed', 'Chest discomfort'),
    (2, 2, 2, 2, '2026-10-06 11:00:00', '2026-10-02 14:15:00', 'In-Person', 'Confirmed', 'Skin consultation');

INSERT INTO Consultation
    (ConsultationID, AppointmentID, ConsultationDateTime, ChiefComplaint, ClinicalNotes, Diagnosis, FollowUpDate, ConsultationStatus)
VALUES
    (1, 1, '2026-10-05 10:10:00', 'Chest discomfort', 'Follow-up advised.', 'Mild hypertension', '2026-11-05', 'Completed');

INSERT INTO MedicalRecord
    (RecordID, PatientID, RecordCreatedDate, Allergies, ChronicConditions, EmergencyContactName, EmergencyContactRelation, EmergencyContactPhone, RecordStatus)
VALUES
    (1, 1, '2026-09-01', 'None reported', 'None reported', 'Rajesh Sharma', 'Father', '9876500011', 'Active'),
    (2, 2, '2026-09-03', 'Dust', 'None reported', 'Sunita Gupta', 'Mother', '9876500012', 'Active');

INSERT INTO Medication
    (MedicationID, GenericName, BrandName, Strength, DosageForm, Route, Manufacturer, MedicationStatus)
VALUES
    (1, 'Atenolol', 'Tenormin', '25 mg', 'Tablet', 'Oral', 'Generic Pharma', 'Active'),
    (2, 'Cetirizine', 'Zyrtec', '10 mg', 'Tablet', 'Oral', 'Generic Pharma', 'Active');

INSERT INTO Prescription
    (PrescriptionID, ConsultationID, IssueDate, ValidUntil, Instructions, PrescriptionStatus)
VALUES
    (1, 1, '2026-10-05', '2026-11-05', 'Take as prescribed after meals.', 'Active');

INSERT INTO PrescriptionItem
    (PrescriptionID, LineNo, MedicationID, Dose, Frequency, Duration, Quantity, Instructions)
VALUES
    (1, 1, 1, '25 mg', 'Once daily', 30, 30, 'After breakfast'),
    (1, 2, 2, '10 mg', 'Once daily', 10, 10, 'At night');

INSERT INTO LabTest
    (LabTestID, TestName, Category, SpecimenType, ReferenceRange, Unit, BaseFee, TestStatus)
VALUES
    (1, 'CBC', 'Hematology', 'Whole Blood', 'As per laboratory range', NULL, 450.00, 'Active'),
    (2, 'Lipid Profile', 'Biochemistry', 'Serum', '<200', 'mg/dL', 800.00, 'Active');

INSERT INTO LabOrder
    (LabOrderID, PatientID, ConsultationID, OrderedDateTime, Priority, OrderStatus, ClinicalNote)
VALUES
    (1, 1, 1, '2026-10-05 11:00:00', 'Routine', 'Completed', 'Baseline investigation');

INSERT INTO LabOrderTest
    (LabOrderID, LabTestID, ResultValue, ResultStatus, ResultDateTime, ResultComment)
VALUES
    (1, 1, 'Normal', 'Normal', '2026-10-06 09:00:00', 'Within normal limits'),
    (1, 2, '185', 'Normal', '2026-10-06 09:15:00', 'Within target range');

-- -----------------------------------------------------------------------------
-- 4. PHASE 4: APPLIED STORED PROGRAMS (Cursors, Procedures, Functions, Triggers)
-- -----------------------------------------------------------------------------

DELIMITER $$

-- 4.1 Cursor Program 1: Patient Appointment Summary
DROP PROCEDURE IF EXISTS cur_patient_appointment_summary$$
CREATE PROCEDURE cur_patient_appointment_summary()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_id INT;
    DECLARE v_name VARCHAR(190);
    DECLARE v_count INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT PatientID, CONCAT_WS(' ', FirstName, MiddleName, LastName)
        FROM Patient
        ORDER BY PatientID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_patient_appointment_summary;
    CREATE TEMPORARY TABLE tmp_patient_appointment_summary (
        PatientID INT,
        PatientName VARCHAR(190),
        TotalAppointments INT
    );

    START TRANSACTION;
    OPEN cur;

    patient_loop: LOOP
        FETCH cur INTO v_id, v_name;
        IF v_done = 1 THEN
            LEAVE patient_loop;
        END IF;

        SELECT COUNT(*) INTO v_count
        FROM Appointment
        WHERE PatientID = v_id;

        INSERT INTO tmp_patient_appointment_summary (PatientID, PatientName, TotalAppointments)
        VALUES (v_id, v_name, v_count);
    END LOOP;

    CLOSE cur;
    COMMIT;

    SELECT * FROM tmp_patient_appointment_summary ORDER BY PatientID;
END$$

-- 4.2 Cursor Program 2: Laboratory Order Status Review
DROP PROCEDURE IF EXISTS cur_lab_order_status_review$$
CREATE PROCEDURE cur_lab_order_status_review()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_order INT;
    DECLARE v_total INT DEFAULT 0;
    DECLARE v_pending INT DEFAULT 0;
    DECLARE v_reported INT DEFAULT 0;

    DECLARE cur CURSOR FOR
        SELECT LabOrderID
        FROM LabOrder
        WHERE OrderStatus IN ('Ordered', 'Sample Collected', 'Partially Reported')
        ORDER BY LabOrderID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_lab_order_review;
    CREATE TEMPORARY TABLE tmp_lab_order_review (
        LabOrderID INT,
        TotalTests INT,
        PendingTests INT,
        ReportedTests INT,
        FinalOrderStatus VARCHAR(30)
    );

    START TRANSACTION;
    OPEN cur;

    order_loop: LOOP
        FETCH cur INTO v_order;
        IF v_done = 1 THEN
            LEAVE order_loop;
        END IF;

        SELECT COUNT(*),
               COALESCE(SUM(ResultStatus = 'Pending'), 0),
               COALESCE(SUM(ResultStatus <> 'Pending'), 0)
        INTO v_total, v_pending, v_reported
        FROM LabOrderTest
        WHERE LabOrderID = v_order;

        IF v_total > 0 AND v_pending = 0 THEN
            UPDATE LabOrder
            SET OrderStatus = 'Completed'
            WHERE LabOrderID = v_order;
        ELSEIF v_reported > 0 THEN
            UPDATE LabOrder
            SET OrderStatus = 'Partially Reported'
            WHERE LabOrderID = v_order;
        END IF;

        INSERT INTO tmp_lab_order_review (LabOrderID, TotalTests, PendingTests, ReportedTests, FinalOrderStatus)
        SELECT v_order, v_total, v_pending, v_reported, OrderStatus
        FROM LabOrder
        WHERE LabOrderID = v_order;
    END LOOP;

    CLOSE cur;
    COMMIT;

    SELECT * FROM tmp_lab_order_review ORDER BY LabOrderID;
END$$

-- 4.3 Stored Procedure 1: Book an Appointment
DROP PROCEDURE IF EXISTS sp_book_appointment$$
CREATE PROCEDURE sp_book_appointment(
    IN p_patient_id INT,
    IN p_doctor_id INT,
    IN p_schedule_id INT,
    IN p_datetime DATETIME,
    IN p_visit_type VARCHAR(40),
    IN p_reason TEXT,
    OUT p_new_appointment_id INT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_new_appointment_id = NULL;
    START TRANSACTION;

    SELECT COUNT(*) INTO v_count
    FROM Patient
    WHERE PatientID = p_patient_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Patient does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM Doctor d
    JOIN DoctorSchedule s ON s.DoctorID = d.DoctorID
    WHERE d.DoctorID = p_doctor_id
      AND s.ScheduleID = p_schedule_id
      AND d.EmploymentStatus = 'Active'
      AND s.ScheduleStatus = 'Active'
      AND DAYNAME(p_datetime) = s.DayOfWeek
      AND TIME(p_datetime) >= s.StartTime
      AND TIME(p_datetime) < s.EndTime
      AND MOD(TIME_TO_SEC(TIME(p_datetime)) - TIME_TO_SEC(s.StartTime), s.SlotDuration * 60) = 0;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Inactive, mismatched or invalid doctor schedule slot.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM Appointment
    WHERE DoctorID = p_doctor_id
      AND AppointmentDateTime = p_datetime
      AND Status IN ('Scheduled', 'Confirmed', 'Completed');
    IF v_count > 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Doctor already has an active appointment at this time.';
    END IF;

    INSERT INTO Appointment (
        PatientID, DoctorID, ScheduleID, AppointmentDateTime,
        BookingDateTime, VisitType, Status, ReasonForVisit
    )
    VALUES (
        p_patient_id, p_doctor_id, p_schedule_id, p_datetime,
        NOW(), p_visit_type, 'Scheduled', p_reason
    );

    SET p_new_appointment_id = LAST_INSERT_ID();
    COMMIT;
END$$

-- 4.4 Stored Procedure 2: Create a Laboratory Order with Its First Test
DROP PROCEDURE IF EXISTS sp_create_lab_order$$
CREATE PROCEDURE sp_create_lab_order(
    IN p_patient_id INT,
    IN p_consultation_id INT,
    IN p_test_id INT,
    IN p_priority VARCHAR(10),
    IN p_note TEXT,
    OUT p_new_order_id INT
)
BEGIN
    DECLARE v_count INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_new_order_id = NULL;
    START TRANSACTION;

    SELECT COUNT(*) INTO v_count
    FROM Patient
    WHERE PatientID = p_patient_id;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Patient does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM LabTest
    WHERE LabTestID = p_test_id
      AND TestStatus = 'Active';
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Laboratory test does not exist or is inactive.';
    END IF;

    IF p_consultation_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_count
        FROM Consultation c
        JOIN Appointment a ON a.AppointmentID = c.AppointmentID
        WHERE c.ConsultationID = p_consultation_id
          AND a.PatientID = p_patient_id;
        IF v_count = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Consultation does not belong to this patient.';
        END IF;
    END IF;

    IF p_priority NOT IN ('Routine', 'Urgent', 'STAT') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid lab order priority.';
    END IF;

    INSERT INTO LabOrder (
        PatientID, ConsultationID, OrderedDateTime,
        Priority, OrderStatus, ClinicalNote
    )
    VALUES (
        p_patient_id, p_consultation_id, NOW(),
        p_priority, 'Ordered', p_note
    );

    SET p_new_order_id = LAST_INSERT_ID();

    INSERT INTO LabOrderTest (LabOrderID, LabTestID, ResultStatus)
    VALUES (p_new_order_id, p_test_id, 'Pending');

    COMMIT;
END$$

-- 4.5 User-Defined Function 1: Calculate Patient Age
DROP FUNCTION IF EXISTS fn_patient_age$$
CREATE FUNCTION fn_patient_age(p_patient_id INT)
RETURNS INT
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_dob DATE;
    DECLARE v_age INT;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RESIGNAL;
    END;

    SELECT DateOfBirth INTO v_dob
    FROM Patient
    WHERE PatientID = p_patient_id;

    IF v_dob IS NULL OR v_dob > CURDATE() THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Patient date of birth is missing or invalid.';
    END IF;

    SET v_age = TIMESTAMPDIFF(YEAR, v_dob, CURDATE());
    RETURN v_age;
END$$

-- 4.6 User-Defined Function 2: Calculate Estimated Laboratory Order Fee
DROP FUNCTION IF EXISTS fn_lab_order_estimated_fee$$
CREATE FUNCTION fn_lab_order_estimated_fee(p_order_id INT)
RETURNS DECIMAL(10,2)
NOT DETERMINISTIC
READS SQL DATA
BEGIN
    DECLARE v_order_count INT DEFAULT 0;
    DECLARE v_test_count INT DEFAULT 0;
    DECLARE v_fee DECIMAL(10,2) DEFAULT 0.00;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_order_count
    FROM LabOrder
    WHERE LabOrderID = p_order_id;
    IF v_order_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Laboratory order does not exist.';
    END IF;

    SELECT COUNT(*), COALESCE(SUM(t.BaseFee), 0.00)
    INTO v_test_count, v_fee
    FROM LabOrderTest ot
    JOIN LabTest t ON t.LabTestID = ot.LabTestID
    WHERE ot.LabOrderID = p_order_id;

    IF v_test_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Laboratory order has no tests.';
    END IF;

    RETURN v_fee;
END$$

-- 4.7 Trigger 1: Validate Appointment Before Insert
DROP TRIGGER IF EXISTS trg_validate_appointment_insert$$
CREATE TRIGGER trg_validate_appointment_insert
BEFORE INSERT ON Appointment
FOR EACH ROW
BEGIN
    DECLARE v_count INT DEFAULT 0;

    SELECT COUNT(*) INTO v_count
    FROM Patient
    WHERE PatientID = NEW.PatientID;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Appointment patient does not exist.';
    END IF;

    SELECT COUNT(*) INTO v_count
    FROM Doctor d
    JOIN DoctorSchedule s ON s.DoctorID = d.DoctorID
    WHERE d.DoctorID = NEW.DoctorID
      AND s.ScheduleID = NEW.ScheduleID
      AND d.EmploymentStatus = 'Active'
      AND s.ScheduleStatus = 'Active'
      AND DAYNAME(NEW.AppointmentDateTime) = s.DayOfWeek
      AND TIME(NEW.AppointmentDateTime) >= s.StartTime
      AND TIME(NEW.AppointmentDateTime) < s.EndTime
      AND MOD(TIME_TO_SEC(TIME(NEW.AppointmentDateTime)) - TIME_TO_SEC(s.StartTime), s.SlotDuration * 60) = 0;
    IF v_count = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Invalid, inactive or mismatched doctor schedule slot.';
    END IF;

    IF NEW.Status IN ('Scheduled', 'Confirmed', 'Completed') THEN
        SELECT COUNT(*) INTO v_count
        FROM Appointment a
        WHERE a.DoctorID = NEW.DoctorID
          AND a.AppointmentDateTime = NEW.AppointmentDateTime
          AND a.Status IN ('Scheduled', 'Confirmed', 'Completed');
        IF v_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Doctor already has active appointment at this time.';
        END IF;
    END IF;
END$$

-- 4.8 Trigger 2: Validate Appointment Status Changes
DROP TRIGGER IF EXISTS trg_validate_appointment_update$$
CREATE TRIGGER trg_validate_appointment_update
BEFORE UPDATE ON Appointment
FOR EACH ROW
BEGIN
    DECLARE v_consultation_count INT DEFAULT 0;

    IF NEW.Status = 'Completed' AND OLD.Status <> 'Completed' THEN
        SELECT COUNT(*) INTO v_consultation_count
        FROM Consultation
        WHERE AppointmentID = OLD.AppointmentID;
        IF v_consultation_count = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Cannot complete appointment without consultation.';
        END IF;
    END IF;

    IF NEW.Status IN ('Cancelled', 'No-Show') THEN
        SELECT COUNT(*) INTO v_consultation_count
        FROM Consultation
        WHERE AppointmentID = OLD.AppointmentID
          AND ConsultationStatus = 'Completed';
        IF v_consultation_count > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Completed consultation cannot be Cancelled or No-Show.';
        END IF;
    END IF;
END$$

DELIMITER ;

-- -----------------------------------------------------------------------------
-- 5. PHASE 3 RELATIONSHIP & JOIN QUERIES
-- -----------------------------------------------------------------------------

-- 5.1 Patient appointments with doctor details
SELECT p.PatientID,
       CONCAT_WS(' ', p.FirstName, p.MiddleName, p.LastName) AS Patient,
       a.AppointmentDateTime,
       a.Status AS AppointmentStatus,
       CONCAT_WS(' ', d.FirstName, d.MiddleName, d.LastName) AS Doctor,
       d.Specialisation
FROM Patient p
JOIN Appointment a ON p.PatientID = a.PatientID
JOIN Doctor d ON a.DoctorID = d.DoctorID
ORDER BY a.AppointmentDateTime;

-- 5.2 Completed consultation for an appointment
SELECT a.AppointmentID,
       CONCAT_WS(' ', p.FirstName, p.MiddleName, p.LastName) AS Patient,
       CONCAT_WS(' ', d.FirstName, d.MiddleName, d.LastName) AS Doctor,
       c.Diagnosis,
       c.ClinicalNotes
FROM Appointment a
JOIN Patient p ON a.PatientID = p.PatientID
JOIN Doctor d ON a.DoctorID = d.DoctorID
JOIN Consultation c ON a.AppointmentID = c.AppointmentID
WHERE a.Status = 'Completed';

-- 5.3 Prescription with prescribed medicines
SELECT pr.PrescriptionID,
       c.ConsultationID,
       m.GenericName AS MedicationName,
       pi.Dose,
       pi.Frequency,
       pi.Duration,
       pi.Quantity
FROM Prescription pr
JOIN Consultation c ON pr.ConsultationID = c.ConsultationID
JOIN PrescriptionItem pi ON pr.PrescriptionID = pi.PrescriptionID
JOIN Medication m ON pi.MedicationID = m.MedicationID
ORDER BY pr.PrescriptionID, pi.LineNo;

-- 5.4 Laboratory order with test and result
SELECT lo.LabOrderID,
       CONCAT_WS(' ', p.FirstName, p.MiddleName, p.LastName) AS Patient,
       lt.TestName,
       lot.ResultValue,
       lt.Unit AS ResultUnit,
       lot.ResultStatus
FROM LabOrder lo
JOIN Patient p ON lo.PatientID = p.PatientID
JOIN LabOrderTest lot ON lo.LabOrderID = lot.LabOrderID
JOIN LabTest lt ON lot.LabTestID = lt.LabTestID
ORDER BY lo.LabOrderID, lt.TestName;

-- 5.5 Doctors and their departments
SELECT d.DoctorID,
       CONCAT_WS(' ', d.FirstName, d.MiddleName, d.LastName) AS Doctor,
       dep.DepartmentName,
       dd.Role,
       dd.AssignmentStartDate
FROM Doctor d
JOIN DoctorDepartment dd ON d.DoctorID = dd.DoctorID
JOIN Department dep ON dd.DepartmentID = dep.DepartmentID
ORDER BY dep.DepartmentName, Doctor;

-- -----------------------------------------------------------------------------
-- 6. PHASE 4 EXECUTION & VERIFICATION COMMANDS
-- -----------------------------------------------------------------------------

-- Test Cursor 1
CALL cur_patient_appointment_summary();

-- Test Cursor 2
CALL cur_lab_order_status_review();

-- Test Procedure 1 (Book an Appointment on a valid Monday slot)
CALL sp_book_appointment(1, 1, 1, '2026-12-14 09:00:00', 'In-Person', 'Routine consultation', @new_appointment_id);
SELECT @new_appointment_id AS NewAppointmentID;

-- Test Procedure 2 (Create a Lab Order with its first test)
CALL sp_create_lab_order(1, NULL, 1, 'Routine', 'Baseline laboratory investigation', @new_lab_order_id);
SELECT @new_lab_order_id AS NewLabOrderID;

-- Test Function 1 (Calculate Patient Age)
SELECT PatientID, FirstName, LastName, fn_patient_age(PatientID) AS Age
FROM Patient;

-- Test Function 2 (Calculate Estimated Lab Order Fee)
SELECT LabOrderID, fn_lab_order_estimated_fee(LabOrderID) AS EstimatedFee
FROM LabOrder;

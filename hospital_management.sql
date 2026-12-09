-- CASE 03: HOSPITAL MANAGEMENT SYSTEM
-- DBMS: PostgreSQL
-- Run this script after connecting to the database you want to use.
-- It creates the schema, sample data, and analytical views/queries.

-- Optional: create the database separately, then connect to it:
-- CREATE DATABASE hospital_management;

-- Clean rebuild (uncomment only if you want to delete the existing project schema):
-- DROP SCHEMA public CASCADE;
-- CREATE SCHEMA public;

-- =========================================================
-- 1. TABLES
-- =========================================================

CREATE TABLE IF NOT EXISTS departments (
    department_id SERIAL PRIMARY KEY,
    department_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS specializations (
    specialization_id SERIAL PRIMARY KEY,
    specialization_name VARCHAR(100) NOT NULL UNIQUE,
    description TEXT
);

CREATE TABLE IF NOT EXISTS patients (
    patient_id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    birth_date DATE,
    gender VARCHAR(20),
    phone VARCHAR(30),
    email VARCHAR(150),
    address TEXT,
    registration_date DATE NOT NULL DEFAULT CURRENT_DATE,
    CHECK (birth_date IS NULL OR birth_date <= CURRENT_DATE)
);

CREATE TABLE IF NOT EXISTS doctors (
    doctor_id SERIAL PRIMARY KEY,
    first_name VARCHAR(100) NOT NULL,
    last_name VARCHAR(100) NOT NULL,
    phone VARCHAR(30),
    email VARCHAR(150) UNIQUE,
    specialization_id INT REFERENCES specializations(specialization_id),
    department_id INT REFERENCES departments(department_id),
    salary NUMERIC(12,2) CHECK (salary IS NULL OR salary >= 0)
);

CREATE TABLE IF NOT EXISTS services (
    service_id SERIAL PRIMARY KEY,
    service_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    price NUMERIC(12,2) NOT NULL CHECK (price >= 0),
    department_id INT REFERENCES departments(department_id)
);

CREATE TABLE IF NOT EXISTS appointments (
    appointment_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL REFERENCES patients(patient_id),
    doctor_id INT NOT NULL REFERENCES doctors(doctor_id),
    appointment_date DATE NOT NULL,
    appointment_time TIME NOT NULL,
    status VARCHAR(30) NOT NULL DEFAULT 'Scheduled'
        CHECK (status IN ('Scheduled', 'Completed', 'Cancelled', 'No-show')),
    notes TEXT
);

CREATE TABLE IF NOT EXISTS appointment_services (
    appointment_service_id SERIAL PRIMARY KEY,
    appointment_id INT NOT NULL REFERENCES appointments(appointment_id) ON DELETE CASCADE,
    service_id INT NOT NULL REFERENCES services(service_id),
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    price NUMERIC(12,2) NOT NULL CHECK (price >= 0),
    UNIQUE (appointment_id, service_id)
);

CREATE TABLE IF NOT EXISTS medical_records (
    record_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL REFERENCES patients(patient_id),
    doctor_id INT NOT NULL REFERENCES doctors(doctor_id),
    appointment_id INT UNIQUE REFERENCES appointments(appointment_id),
    record_date DATE NOT NULL DEFAULT CURRENT_DATE,
    symptoms TEXT,
    treatment TEXT,
    recommendations TEXT
);

CREATE TABLE IF NOT EXISTS diagnoses (
    diagnosis_id SERIAL PRIMARY KEY,
    record_id INT NOT NULL REFERENCES medical_records(record_id) ON DELETE CASCADE,
    diagnosis_name VARCHAR(200) NOT NULL,
    description TEXT
);

CREATE TABLE IF NOT EXISTS medicines (
    medicine_id SERIAL PRIMARY KEY,
    medicine_name VARCHAR(150) NOT NULL,
    manufacturer VARCHAR(150),
    price NUMERIC(12,2) CHECK (price IS NULL OR price >= 0),
    stock_quantity INT NOT NULL DEFAULT 0 CHECK (stock_quantity >= 0),
    description TEXT
);

CREATE TABLE IF NOT EXISTS prescriptions (
    prescription_id SERIAL PRIMARY KEY,
    record_id INT NOT NULL REFERENCES medical_records(record_id) ON DELETE CASCADE,
    doctor_id INT NOT NULL REFERENCES doctors(doctor_id),
    prescription_date DATE NOT NULL DEFAULT CURRENT_DATE,
    instructions TEXT
);

-- Junction table: one prescription can contain several medicines.
CREATE TABLE IF NOT EXISTS prescription_items (
    prescription_item_id SERIAL PRIMARY KEY,
    prescription_id INT NOT NULL REFERENCES prescriptions(prescription_id) ON DELETE CASCADE,
    medicine_id INT NOT NULL REFERENCES medicines(medicine_id),
    dosage VARCHAR(100),
    frequency VARCHAR(100),
    duration VARCHAR(100),
    quantity INT NOT NULL CHECK (quantity > 0),
    UNIQUE (prescription_id, medicine_id)
);

CREATE TABLE IF NOT EXISTS laboratory_tests (
    test_id SERIAL PRIMARY KEY,
    test_name VARCHAR(150) NOT NULL UNIQUE,
    description TEXT,
    price NUMERIC(12,2) NOT NULL CHECK (price >= 0)
);

CREATE TABLE IF NOT EXISTS test_results (
    result_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL REFERENCES patients(patient_id),
    test_id INT NOT NULL REFERENCES laboratory_tests(test_id),
    doctor_id INT REFERENCES doctors(doctor_id),
    test_date DATE NOT NULL DEFAULT CURRENT_DATE,
    result_value TEXT,
    normal_range VARCHAR(100),
    status VARCHAR(30) DEFAULT 'Pending'
        CHECK (status IN ('Pending', 'Completed', 'Abnormal'))
);

CREATE TABLE IF NOT EXISTS payments (
    payment_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL REFERENCES patients(patient_id),
    appointment_id INT REFERENCES appointments(appointment_id),
    payment_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    amount NUMERIC(12,2) NOT NULL CHECK (amount >= 0),
    payment_method VARCHAR(30)
        CHECK (payment_method IS NULL OR payment_method IN ('Cash', 'Card', 'Bank transfer', 'Insurance')),
    payment_status VARCHAR(30) NOT NULL DEFAULT 'Pending'
        CHECK (payment_status IN ('Pending', 'Paid', 'Partially paid', 'Refunded'))
);

CREATE TABLE IF NOT EXISTS insurance_companies (
    insurance_company_id SERIAL PRIMARY KEY,
    company_name VARCHAR(150) NOT NULL UNIQUE,
    phone VARCHAR(30),
    email VARCHAR(150),
    address TEXT
);

CREATE TABLE IF NOT EXISTS patient_insurance (
    patient_insurance_id SERIAL PRIMARY KEY,
    patient_id INT NOT NULL REFERENCES patients(patient_id),
    insurance_company_id INT NOT NULL REFERENCES insurance_companies(insurance_company_id),
    policy_number VARCHAR(100) NOT NULL UNIQUE,
    start_date DATE,
    end_date DATE,
    coverage_amount NUMERIC(12,2) CHECK (coverage_amount IS NULL OR coverage_amount >= 0),
    CHECK (end_date IS NULL OR start_date IS NULL OR end_date >= start_date)
);

-- Helpful indexes for common searches and joins.
CREATE INDEX IF NOT EXISTS idx_appointments_date ON appointments(appointment_date);
CREATE INDEX IF NOT EXISTS idx_appointments_doctor ON appointments(doctor_id);
CREATE INDEX IF NOT EXISTS idx_appointments_patient ON appointments(patient_id);
CREATE INDEX IF NOT EXISTS idx_payments_status ON payments(payment_status);
CREATE INDEX IF NOT EXISTS idx_test_results_patient ON test_results(patient_id);

-- =========================================================
-- 2. SAMPLE DATA
-- =========================================================

INSERT INTO departments (department_name, description) VALUES
('Cardiology', 'Heart and cardiovascular care'),
('Neurology', 'Nervous system care'),
('Laboratory', 'Laboratory diagnostics'),
('General Medicine', 'Primary medical care')
ON CONFLICT (department_name) DO NOTHING;

INSERT INTO specializations (specialization_name, description) VALUES
('Cardiologist', 'Heart specialist'),
('Neurologist', 'Nervous system specialist'),
('General Practitioner', 'Primary care doctor')
ON CONFLICT (specialization_name) DO NOTHING;

INSERT INTO patients (first_name, last_name, birth_date, gender, phone, email, address)
SELECT v.first_name, v.last_name, v.birth_date::date, v.gender, v.phone, v.email, v.address
FROM (VALUES
    ('Ayan', 'Nurlanov', '2001-04-12', 'Male', '+77010000001', 'ayan@example.com', 'Almaty'),
    ('Aruzhan', 'Saparova', '1998-09-23', 'Female', '+77010000002', 'aruzhan@example.com', 'Almaty'),
    ('Dias', 'Kassymov', '1987-01-05', 'Male', '+77010000003', 'dias@example.com', 'Almaty')
) AS v(first_name, last_name, birth_date, gender, phone, email, address)
WHERE NOT EXISTS (SELECT 1 FROM patients p WHERE p.email = v.email);

INSERT INTO doctors (first_name, last_name, phone, email, specialization_id, department_id, salary)
SELECT v.first_name, v.last_name, v.phone, v.email, s.specialization_id, d.department_id, v.salary
FROM (VALUES
    ('Murat', 'Aliyev', '+77020000001', 'murat.doctor@example.com', 'Cardiologist', 'Cardiology', 650000),
    ('Dana', 'Omarova', '+77020000002', 'dana.doctor@example.com', 'Neurologist', 'Neurology', 620000),
    ('Aigerim', 'Bekova', '+77020000003', 'aigerim.doctor@example.com', 'General Practitioner', 'General Medicine', 580000)
) AS v(first_name, last_name, phone, email, specialization, department, salary)
JOIN specializations s ON s.specialization_name = v.specialization
JOIN departments d ON d.department_name = v.department
ON CONFLICT (email) DO NOTHING;

INSERT INTO services (service_name, description, price, department_id)
SELECT v.service_name, v.description, v.price, d.department_id
FROM (VALUES
    ('Cardiology consultation', 'Consultation with a cardiologist', 12000, 'Cardiology'),
    ('ECG', 'Electrocardiogram', 8000, 'Cardiology'),
    ('Neurology consultation', 'Consultation with a neurologist', 12000, 'Neurology'),
    ('General consultation', 'General practitioner consultation', 9000, 'General Medicine'),
    ('Blood test', 'Basic laboratory blood test', 5000, 'Laboratory')
) AS v(service_name, description, price, department)
JOIN departments d ON d.department_name = v.department
ON CONFLICT (service_name) DO NOTHING;

INSERT INTO medicines (medicine_name, manufacturer, price, stock_quantity, description)
SELECT v.medicine_name, v.manufacturer, v.price, v.stock_quantity, v.description
FROM (VALUES
    ('Example Medicine A', 'Example Pharma', 1500, 100, 'Sample record for database testing'),
    ('Example Medicine B', 'Health Labs', 2200, 60, 'Sample record for database testing')
) AS v(medicine_name, manufacturer, price, stock_quantity, description)
WHERE NOT EXISTS (
    SELECT 1 FROM medicines m WHERE m.medicine_name = v.medicine_name
);

INSERT INTO laboratory_tests (test_name, description, price) VALUES
('Complete blood count', 'Basic blood cell analysis', 5000),
('Blood glucose', 'Blood glucose measurement', 3500)
ON CONFLICT (test_name) DO NOTHING;

INSERT INTO insurance_companies (company_name, phone, email, address) VALUES
('Example Insurance', '+77270000000', 'info@example-insurance.kz', 'Almaty')
ON CONFLICT (company_name) DO NOTHING;

-- Appointments are added only when the corresponding patient/doctor exists
-- and the sample appointment does not already exist.
INSERT INTO appointments (patient_id, doctor_id, appointment_date, appointment_time, status, notes)
SELECT p.patient_id, d.doctor_id, DATE '2026-12-10', TIME '10:00', 'Completed', 'Sample appointment'
FROM patients p
JOIN doctors d ON d.email = 'murat.doctor@example.com'
WHERE p.email = 'ayan@example.com'
  AND NOT EXISTS (
      SELECT 1 FROM appointments a
      WHERE a.patient_id = p.patient_id
        AND a.doctor_id = d.doctor_id
        AND a.appointment_date = DATE '2026-12-10'
        AND a.appointment_time = TIME '10:00'
  );

INSERT INTO appointment_services (appointment_id, service_id, quantity, price)
SELECT a.appointment_id, s.service_id, 1, s.price
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
JOIN services s ON s.service_name = 'Cardiology consultation'
WHERE p.email = 'ayan@example.com'
  AND a.appointment_date = DATE '2026-12-10'
ON CONFLICT (appointment_id, service_id) DO NOTHING;

INSERT INTO medical_records (patient_id, doctor_id, appointment_id, symptoms, treatment, recommendations)
SELECT a.patient_id, a.doctor_id, a.appointment_id,
       'Sample symptoms', 'Sample treatment', 'Follow medical advice'
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
WHERE p.email = 'ayan@example.com'
  AND a.appointment_date = DATE '2026-12-10'
ON CONFLICT (appointment_id) DO NOTHING;

INSERT INTO diagnoses (record_id, diagnosis_name, description)
SELECT mr.record_id, 'Sample diagnosis', 'Demonstration diagnosis record'
FROM medical_records mr
WHERE mr.symptoms = 'Sample symptoms'
  AND NOT EXISTS (
      SELECT 1 FROM diagnoses dg
      WHERE dg.record_id = mr.record_id
        AND dg.diagnosis_name = 'Sample diagnosis'
  );

INSERT INTO prescriptions (record_id, doctor_id, instructions)
SELECT mr.record_id, mr.doctor_id, 'Use only as prescribed by the treating doctor'
FROM medical_records mr
WHERE mr.symptoms = 'Sample symptoms'
  AND NOT EXISTS (
      SELECT 1 FROM prescriptions pr WHERE pr.record_id = mr.record_id
  );

INSERT INTO prescription_items (prescription_id, medicine_id, dosage, frequency, duration, quantity)
SELECT pr.prescription_id, m.medicine_id, 'As directed', 'As directed', 'As prescribed', 1
FROM prescriptions pr
JOIN medical_records mr ON mr.record_id = pr.record_id
JOIN patients p ON p.patient_id = mr.patient_id
JOIN medicines m ON m.medicine_name = 'Example Medicine A'
WHERE p.email = 'ayan@example.com'
ON CONFLICT (prescription_id, medicine_id) DO NOTHING;

INSERT INTO test_results (patient_id, test_id, doctor_id, result_value, normal_range, status)
SELECT p.patient_id, lt.test_id, d.doctor_id, '5.2 mmol/L', '3.9–5.5 mmol/L', 'Completed'
FROM patients p
JOIN laboratory_tests lt ON lt.test_name = 'Blood glucose'
LEFT JOIN doctors d ON d.email = 'murat.doctor@example.com'
WHERE p.email = 'ayan@example.com'
  AND NOT EXISTS (
      SELECT 1 FROM test_results tr
      WHERE tr.patient_id = p.patient_id
        AND tr.test_id = lt.test_id
        AND tr.result_value = '5.2 mmol/L'
  );

INSERT INTO payments (patient_id, appointment_id, amount, payment_method, payment_status)
SELECT a.patient_id, a.appointment_id, 12000, 'Card', 'Paid'
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
WHERE p.email = 'ayan@example.com'
  AND a.appointment_date = DATE '2026-12-10'
  AND NOT EXISTS (
      SELECT 1 FROM payments pay
      WHERE pay.appointment_id = a.appointment_id
        AND pay.amount = 12000
  );

INSERT INTO patient_insurance (patient_id, insurance_company_id, policy_number, start_date, end_date, coverage_amount)
SELECT p.patient_id, ic.insurance_company_id, 'EXAMPLE-POLICY-001',
       DATE '2026-01-01', DATE '2026-12-31', 500000
FROM patients p
CROSS JOIN insurance_companies ic
WHERE p.email = 'ayan@example.com'
  AND ic.company_name = 'Example Insurance'
  AND NOT EXISTS (
      SELECT 1 FROM patient_insurance pi
      WHERE pi.policy_number = 'EXAMPLE-POLICY-001'
  );

-- =========================================================
-- 3. ANALYTICAL REPORTS (CASE REQUIREMENTS)
-- =========================================================

-- Report 1: Doctors with the most appointments.
SELECT d.doctor_id, d.first_name, d.last_name,
       COUNT(a.appointment_id) AS total_appointments
FROM doctors d
LEFT JOIN appointments a ON a.doctor_id = d.doctor_id
GROUP BY d.doctor_id, d.first_name, d.last_name
ORDER BY total_appointments DESC, d.last_name;

-- Report 2: Most requested services.
SELECT s.service_id, s.service_name,
       COALESCE(SUM(aps.quantity), 0) AS total_units_ordered
FROM services s
LEFT JOIN appointment_services aps ON aps.service_id = s.service_id
GROUP BY s.service_id, s.service_name
ORDER BY total_units_ordered DESC, s.service_name;

-- Report 3: Revenue by department (based on recorded services).
SELECT dep.department_id, dep.department_name,
       COALESCE(SUM(aps.price * aps.quantity), 0) AS calculated_service_revenue
FROM departments dep
LEFT JOIN services s ON s.department_id = dep.department_id
LEFT JOIN appointment_services aps ON aps.service_id = s.service_id
GROUP BY dep.department_id, dep.department_name
ORDER BY calculated_service_revenue DESC;

-- Report 4: Unpaid or partially paid treatment bills.
SELECT p.patient_id, p.first_name, p.last_name,
       pay.appointment_id, pay.amount, pay.payment_status, pay.payment_date
FROM payments pay
JOIN patients p ON p.patient_id = pay.patient_id
WHERE pay.payment_status IN ('Pending', 'Partially paid')
ORDER BY pay.payment_date DESC;

-- Additional report: patient appointment history.
SELECT p.patient_id, p.first_name, p.last_name,
       a.appointment_date, a.appointment_time,
       d.first_name AS doctor_first_name,
       d.last_name AS doctor_last_name,
       a.status
FROM appointments a
JOIN patients p ON p.patient_id = a.patient_id
JOIN doctors d ON d.doctor_id = a.doctor_id
ORDER BY a.appointment_date DESC, a.appointment_time DESC;

-- =========================================================
-- 4. QUICK CHECKS
-- =========================================================
-- Run these to verify that tables contain data:
SELECT 'patients' AS table_name, COUNT(*) AS row_count FROM patients
UNION ALL SELECT 'doctors', COUNT(*) FROM doctors
UNION ALL SELECT 'appointments', COUNT(*) FROM appointments
UNION ALL SELECT 'payments', COUNT(*) FROM payments;

DROP DATABASE IF EXISTS medicita_ips;
CREATE DATABASE medicita_ips;
USE medicita_ips;

CREATE TABLE sites (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    city VARCHAR(120) NOT NULL
);

CREATE TABLE rooms (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    site_id BIGINT NOT NULL,
    code VARCHAR(120) NOT NULL,
    UNIQUE(site_id,code),
    FOREIGN KEY (site_id) REFERENCES sites(id)
);

CREATE TABLE specialties (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE doctors (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    registration VARCHAR(100) NOT NULL UNIQUE,
    first_name VARCHAR(120) NOT NULL,
    last_name VARCHAR(120) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    active BOOLEAN NOT NULL
);

CREATE TABLE doctor_specialties (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    specialty_id BIGINT NOT NULL,
    UNIQUE(doctor_id,specialty_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (specialty_id) REFERENCES specialties(id)
);

CREATE TABLE doctor_sites (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    site_id BIGINT NOT NULL,
    UNIQUE(doctor_id,site_id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (site_id) REFERENCES sites(id)
);

CREATE TABLE schedules (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    room_id BIGINT NOT NULL,
    weekday INT NOT NULL,
    starts_at TIME NOT NULL,
    ends_at TIME NOT NULL,
    CHECK(weekday BETWEEN 0 AND 6),
    CHECK(ends_at>starts_at),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (room_id) REFERENCES rooms(id)
);

CREATE TABLE absences (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    starts_on DATE NOT NULL,
    ends_on DATE NOT NULL,
    reason VARCHAR(120) NOT NULL,
    CHECK(ends_on>=starts_on),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id)
);

CREATE TABLE patients (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    document_type VARCHAR(120) NOT NULL,
    document_number VARCHAR(120) NOT NULL,
    first_name VARCHAR(120) NOT NULL,
    last_name VARCHAR(120) NOT NULL,
    birth_date DATE NOT NULL,
    sex VARCHAR(120) NOT NULL,
    address VARCHAR(120) NOT NULL,
    city VARCHAR(120) NOT NULL,
    email VARCHAR(120),
    UNIQUE(document_type,document_number)
);

CREATE TABLE phones (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    number VARCHAR(120) NOT NULL,
    is_primary BOOLEAN NOT NULL,
    primary_owner BIGINT GENERATED ALWAYS AS (IF(is_primary,patient_id,NULL)) STORED UNIQUE,
    FOREIGN KEY (patient_id) REFERENCES patients(id)
);

CREATE TABLE emergency_contacts (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    name VARCHAR(120) NOT NULL,
    phone VARCHAR(120) NOT NULL,
    FOREIGN KEY (patient_id) REFERENCES patients(id)
);

CREATE TABLE insurers (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE plans (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    copay_percent DECIMAL(8,2) NOT NULL,
    CHECK(copay_percent BETWEEN 0 AND 100)
);

CREATE TABLE affiliations (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    insurer_id BIGINT NOT NULL,
    plan_id BIGINT NOT NULL,
    starts_on DATE NOT NULL,
    ends_on DATE,
    active BOOLEAN NOT NULL,
    active_owner BIGINT GENERATED ALWAYS AS (IF(active,patient_id,NULL)) STORED UNIQUE,CHECK(ends_on IS NULL OR ends_on>=starts_on),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (insurer_id) REFERENCES insurers(id),
    FOREIGN KEY (plan_id) REFERENCES plans(id)
);

CREATE TABLE appointment_types (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    duration_min INT NOT NULL,
    CHECK(duration_min IN (20,30,40))
);

CREATE TABLE cancel_reasons (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE appointments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    doctor_id BIGINT NOT NULL,
    specialty_id BIGINT NOT NULL,
    room_id BIGINT NOT NULL,
    type_id BIGINT NOT NULL,
    starts_at DATETIME NOT NULL,
    ends_at DATETIME NOT NULL,
    status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL,
    cancel_reason_id BIGINT,
    responsible VARCHAR(120) NOT NULL,
    changed_at DATETIME NOT NULL,
    CHECK(ends_at>starts_at),
    CHECK((status='CANCELADA')=(cancel_reason_id IS NOT NULL)),
    FOREIGN KEY(doctor_id,specialty_id) REFERENCES doctor_specialties(doctor_id,specialty_id),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id),
    FOREIGN KEY (specialty_id) REFERENCES specialties(id),
    FOREIGN KEY (room_id) REFERENCES rooms(id),
    FOREIGN KEY (type_id) REFERENCES appointment_types(id),
    FOREIGN KEY (cancel_reason_id) REFERENCES cancel_reasons(id)
);

ALTER TABLE appointments ADD UNIQUE (id,status);

CREATE TABLE appointment_history (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    old_status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO'),
    new_status ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL,
    changed_at DATETIME NOT NULL,
    responsible VARCHAR(120) NOT NULL,
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE reminders (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    channel VARCHAR(120) NOT NULL,
    status ENUM('PENDIENTE','ENVIADO','FALLIDO') NOT NULL,
    sent_at DATETIME,
    UNIQUE(appointment_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE surveys (
    required_state ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL DEFAULT 'ATENDIDA' CHECK(required_state='ATENDIDA'),
    FOREIGN KEY (appointment_id,required_state) REFERENCES appointments(id,status),
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    rating INT NOT NULL,
    comment VARCHAR(120),
    UNIQUE(appointment_id),
    CHECK(rating BETWEEN 1 AND 5),
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE encounters (
    required_state ENUM('PROGRAMADA','CONFIRMADA','ATENDIDA','CANCELADA','NO_ASISTIO') NOT NULL DEFAULT 'ATENDIDA' CHECK(required_state='ATENDIDA'),
    FOREIGN KEY (appointment_id,required_state) REFERENCES appointments(id,status),
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    appointment_id BIGINT NOT NULL,
    seen_at DATETIME NOT NULL,
    UNIQUE(appointment_id),
    FOREIGN KEY (appointment_id) REFERENCES appointments(id)
);

CREATE TABLE vital_signs (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    systolic INT NOT NULL,
    diastolic INT NOT NULL,
    heart_rate INT NOT NULL,
    temperature DECIMAL(8,2) NOT NULL,
    weight_kg DECIMAL(8,2) NOT NULL,
    height_cm DECIMAL(8,2) NOT NULL,
    CHECK(systolic BETWEEN 60 AND 260 AND diastolic BETWEEN 30 AND 160 AND diastolic<systolic AND temperature BETWEEN 30 AND 45 AND heart_rate BETWEEN 20 AND 250 AND weight_kg>0 AND height_cm>0),
    FOREIGN KEY (encounter_id) REFERENCES encounters(id)
);

CREATE TABLE diagnoses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL
);

CREATE TABLE encounter_diagnoses (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    diagnosis_id BIGINT NOT NULL,
    is_primary BOOLEAN NOT NULL,
    UNIQUE(encounter_id,diagnosis_id),
    primary_owner BIGINT GENERATED ALWAYS AS (IF(is_primary,encounter_id,NULL)) STORED UNIQUE,
    FOREIGN KEY (encounter_id) REFERENCES encounters(id),
    FOREIGN KEY (diagnosis_id) REFERENCES diagnoses(id)
);

CREATE TABLE ingredients (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE medicines (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    ingredient_id BIGINT NOT NULL,
    FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
);

CREATE TABLE allergies (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    patient_id BIGINT NOT NULL,
    ingredient_id BIGINT NOT NULL,
    UNIQUE(patient_id,ingredient_id),
    FOREIGN KEY (patient_id) REFERENCES patients(id),
    FOREIGN KEY (ingredient_id) REFERENCES ingredients(id)
);

CREATE TABLE prescriptions (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    issued_on DATE NOT NULL,
    FOREIGN KEY (encounter_id) REFERENCES encounters(id)
);

CREATE TABLE prescription_items (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    prescription_id BIGINT NOT NULL,
    medicine_id BIGINT NOT NULL,
    dose VARCHAR(120) NOT NULL,
    frequency VARCHAR(120) NOT NULL,
    days INT NOT NULL,
    CHECK(days>0),
    FOREIGN KEY (prescription_id) REFERENCES prescriptions(id),
    FOREIGN KEY (medicine_id) REFERENCES medicines(id)
);

CREATE TABLE lab_tests (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    name VARCHAR(100) NOT NULL UNIQUE,
    unit VARCHAR(120) NOT NULL,
    ref_min DECIMAL(8,2) NOT NULL,
    ref_max DECIMAL(8,2) NOT NULL,
    CHECK(ref_max>=ref_min)
);

CREATE TABLE lab_orders (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    ordered_on DATE NOT NULL,
    FOREIGN KEY (encounter_id) REFERENCES encounters(id)
);

CREATE TABLE lab_results (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    order_id BIGINT NOT NULL,
    test_id BIGINT NOT NULL,
    result_value DECIMAL(8,2),
    UNIQUE(order_id,test_id),
    FOREIGN KEY (order_id) REFERENCES lab_orders(id),
    FOREIGN KEY (test_id) REFERENCES lab_tests(id)
);

CREATE TABLE services (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    code VARCHAR(100) NOT NULL UNIQUE,
    name VARCHAR(120) NOT NULL
);

CREATE TABLE encounter_services (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    service_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    UNIQUE(encounter_id,service_id),
    CHECK(quantity>0),
    FOREIGN KEY (encounter_id) REFERENCES encounters(id),
    FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE rates (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    service_id BIGINT NOT NULL,
    plan_id BIGINT NOT NULL,
    starts_on DATE NOT NULL,
    ends_on DATE,
    price DECIMAL(12,2) NOT NULL,
    UNIQUE(service_id,plan_id,starts_on),
    CHECK(ends_on IS NULL OR ends_on>starts_on),
    CHECK(price>0),
    FOREIGN KEY (service_id) REFERENCES services(id),
    FOREIGN KEY (plan_id) REFERENCES plans(id)
);

CREATE TABLE invoices (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    encounter_id BIGINT NOT NULL,
    insurer_id BIGINT,
    issued_on DATE NOT NULL,
    total DECIMAL(12,2) NOT NULL,
    patient_share DECIMAL(12,2) NOT NULL,
    status ENUM('PENDIENTE','PARCIAL','PAGADA','VENCIDA','ANULADA') NOT NULL,
    voided_on DATE,
    void_reason VARCHAR(120),
    UNIQUE(encounter_id),
    CHECK(total>=0 AND patient_share BETWEEN 0 AND total),
    FOREIGN KEY (encounter_id) REFERENCES encounters(id),
    FOREIGN KEY (insurer_id) REFERENCES insurers(id)
);

CREATE TABLE invoice_lines (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    invoice_id BIGINT NOT NULL,
    service_id BIGINT NOT NULL,
    quantity INT NOT NULL,
    unit_price DECIMAL(12,2) NOT NULL,
    CHECK(quantity>0 AND unit_price>0),
    FOREIGN KEY (invoice_id) REFERENCES invoices(id),
    FOREIGN KEY (service_id) REFERENCES services(id)
);

CREATE TABLE payments (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    invoice_id BIGINT NOT NULL,
    paid_on DATE NOT NULL,
    amount DECIMAL(12,2) NOT NULL,
    method VARCHAR(120) NOT NULL,
    CHECK(amount>0),
    FOREIGN KEY (invoice_id) REFERENCES invoices(id)
);

CREATE TABLE monthly_production (
    id BIGINT AUTO_INCREMENT PRIMARY KEY,
    doctor_id BIGINT NOT NULL,
    month_start DATE NOT NULL,
    encounter_count INT NOT NULL,
    billed DECIMAL(12,2) NOT NULL,
    UNIQUE(doctor_id,month_start),
    FOREIGN KEY (doctor_id) REFERENCES doctors(id)
);
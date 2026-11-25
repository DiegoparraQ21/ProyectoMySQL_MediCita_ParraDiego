USE medicita_ips;
CREATE TEMPORARY TABLE seed (n INT PRIMARY KEY);
INSERT INTO seed (n) VALUES (1),(2),(3),(4),(5),(6),(7),(8),(9),(10);

INSERT INTO sites (name, city)
VALUES ('Cabecera','Bucaramanga'),('Cañaveral','Floridablanca'),('Girón Centro','Girón'),('Piedecuesta','Piedecuesta');

INSERT INTO rooms (site_id, code)
SELECT 1+MOD(n-1,4), CONCAT('C',100+n) FROM seed ORDER BY n;

INSERT INTO rooms (site_id, code)
VALUES (2,'C201');

INSERT INTO specialties (name)
VALUES ('General'), ('Interna'), ('Pediatría'), ('Cardiología'), ('Dermatología'), ('Psicología'), ('Ginecología'), ('Neurología'), ('Ortopedia'), ('Oftalmología');

INSERT INTO doctors (registration, first_name, last_name, email, active)
SELECT CONCAT('RM',n),ELT(n,'Ana','Luis','Rosa','Pablo','Diana','Iván','Laura','Hugo','Sara','Juan'),ELT(n,'Rojas','Pérez','Luna','Parra','Ortiz','Ruiz','Díaz','León','Gil','Mora'),CONCAT('med',n,'@example.org'),1 FROM seed ORDER BY n;

INSERT INTO doctor_specialties (doctor_id, specialty_id)
SELECT n,n FROM seed ORDER BY n;

INSERT INTO doctor_specialties (doctor_id, specialty_id)
VALUES (1,4);

INSERT INTO doctor_sites (doctor_id, site_id)
SELECT n,1+MOD(n-1,4) FROM seed ORDER BY n;

INSERT INTO doctor_sites (doctor_id, site_id)
VALUES (1,2);

INSERT INTO schedules (doctor_id, room_id, weekday, starts_at, ends_at)
SELECT n,n,day_no,'07:00','18:00' FROM seed CROSS JOIN (SELECT 0 day_no UNION ALL SELECT 1 UNION ALL SELECT 2 UNION ALL SELECT 3 UNION ALL SELECT 4 UNION ALL SELECT 5 UNION ALL SELECT 6) days;

INSERT INTO schedules (doctor_id, room_id, weekday, starts_at, ends_at)
SELECT 1,id,0,'18:00','20:00' FROM rooms WHERE code='C201';

INSERT INTO absences (doctor_id, starts_on, ends_on, reason)
SELECT n,'2026-12-10','2026-12-12','Capacitación' FROM seed ORDER BY n;

INSERT INTO patients (document_type, document_number, first_name, last_name, birth_date, sex, address, city, email)
SELECT 'CC',10000+n,ELT(n,'Ana','Luis','Rosa','Pablo','Diana','Iván','Laura','Hugo','Sara','Juan'),ELT(n,'Rojas','Pérez','Luna','Parra','Ortiz','Ruiz','Díaz','León','Gil','Mora'),DATE_ADD('1945-05-15',INTERVAL (3*n) YEAR),IF(MOD(n,2),'F','M'),CONCAT('Calle ',n),'Girón',IF(MOD(n,3),CONCAT('pac',n,'@example.org'),NULL) FROM seed ORDER BY n;

INSERT INTO phones (patient_id, number, is_primary)
SELECT n,3000000000+n,1 FROM seed ORDER BY n;

INSERT INTO emergency_contacts (patient_id, name, phone)
SELECT n,ELT(n,'Rojas','Pérez','Luna','Parra','Ortiz','Ruiz','Díaz','León','Gil','Mora'),3100000000+n FROM seed ORDER BY n;

INSERT INTO insurers (name)
SELECT CONCAT('EPS académica ',n) FROM seed ORDER BY n;

INSERT INTO plans (name, copay_percent)
VALUES ('CONTRIBUTIVO',10),('SUBSIDIADO',5),('PREPAGADA',15),('PARTICULAR',100);

INSERT INTO affiliations (patient_id, insurer_id, plan_id, starts_on, ends_on, active)
SELECT n,n,1+MOD(n-1,3),'2026-10-01',IF(n=9,'2026-11-29','2026-12-31'),1 FROM seed WHERE n<10 ORDER BY n;

INSERT INTO affiliations (patient_id, insurer_id, plan_id, starts_on, ends_on, active)
VALUES (1,2,2,'2026-09-01','2026-09-30',0);

INSERT INTO appointment_types (name, duration_min)
SELECT ELT(n,'Primera vez','Control','Procedimiento menor','Toma de muestras','Valoración','Seguimiento','Prioritaria','Control prenatal','Seguimiento posoperatorio','Revisión'),20+10*MOD(n-1,3) FROM seed ORDER BY n;

INSERT INTO cancel_reasons (name)
VALUES ('Enfermedad'), ('Viaje'), ('Olvido'), ('Cambio de EPS'), ('Solicitud del médico'), ('Trabajo'), ('Transporte'), ('Calamidad'), ('Cambio de horario'), ('Hospitalización');

INSERT INTO diagnoses (code, name)
SELECT ELT(n,'I10','E11','J06','K29','M54','F41','N39','J45','E66','L20'),ELT(n,'Hipertensión esencial','Diabetes tipo 2','Infección respiratoria aguda','Gastritis','Dorsalgia','Ansiedad','Infección urinaria','Asma','Obesidad','Dermatitis atópica') FROM seed ORDER BY n;

INSERT INTO ingredients (name)
VALUES ('Ibuprofeno'), ('Paracetamol'), ('Amoxicilina'), ('Loratadina'), ('Metformina'), ('Enalapril'), ('Omeprazol'), ('Naproxeno'), ('Cetirizina'), ('Losartán');

INSERT INTO medicines (name, ingredient_id)
SELECT CONCAT(name,' muestra'),id FROM ingredients ORDER BY id;

INSERT INTO allergies (patient_id, ingredient_id)
SELECT n,n FROM seed ORDER BY n;

INSERT INTO lab_tests (name, unit, ref_min, ref_max)
SELECT ELT(n,'Glucosa','Colesterol','Triglicéridos','HDL','LDL','Creatinina','Urea','Calcio','Fósforo','Magnesio'),'mg/dL',n,n*10 FROM seed ORDER BY n;

INSERT INTO services (code, name)
SELECT 890200+n,ELT(n,'Consulta general','Consulta especializada','Electrocardiograma','Glucometría','Curación','Toma de muestra','Espirometría','Audiometría','Optometría','Electroencefalograma') FROM seed ORDER BY n;

INSERT INTO rates (service_id, plan_id, starts_on, ends_on, price)
SELECT s.id,p.id,v.s,v.e,150000+1000*s.id+2000*p.id+v.extra FROM services s CROSS JOIN plans p CROSS JOIN (SELECT '2026-09-01' s,'2026-10-31' e,0 extra UNION ALL SELECT '2026-11-01','2026-12-31',5000) v;

INSERT INTO appointments (patient_id, doctor_id, specialty_id, room_id, type_id, starts_at, ends_at, status, cancel_reason_id, responsible, changed_at)
VALUES
(1,1,1,1,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(2,2,2,2,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(3,3,3,3,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(4,4,4,4,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(1,5,5,5,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(6,6,6,6,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(7,7,7,7,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(8,8,8,8,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(1,9,9,9,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(10,10,10,10,1,'2026-10-15 08:00','2026-10-15 08:20','ATENDIDA',NULL,'Recepción','2026-10-15 08:00'),
(1,1,1,1,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(2,2,2,2,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(1,3,3,3,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(4,4,4,4,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(5,5,5,5,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(6,6,6,6,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(1,7,7,7,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(8,8,8,8,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(9,9,9,9,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(10,10,10,10,1,'2026-11-01 08:00','2026-11-01 08:20','ATENDIDA',NULL,'Recepción','2026-11-01 08:00'),
(1,1,1,1,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(2,2,2,2,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(3,3,3,3,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(4,4,4,4,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(1,5,5,5,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(6,6,6,6,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(7,7,7,7,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(8,8,8,8,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(1,9,9,9,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(10,10,10,10,1,'2026-11-02 08:00','2026-11-02 08:20','ATENDIDA',NULL,'Recepción','2026-11-02 08:00'),
(1,1,1,1,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(2,2,2,2,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(1,3,3,3,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(4,4,4,4,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(5,5,5,5,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(6,6,6,6,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(1,7,7,7,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(8,8,8,8,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(9,9,9,9,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(10,10,10,10,1,'2026-11-03 08:00','2026-11-03 08:20','ATENDIDA',NULL,'Recepción','2026-11-03 08:00'),
(1,1,1,1,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(2,2,2,2,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(3,3,3,3,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(4,4,4,4,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(1,5,5,5,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(6,6,6,6,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(7,7,7,7,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(8,8,8,8,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(1,9,9,9,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(10,10,10,10,1,'2026-11-04 08:00','2026-11-04 08:20','ATENDIDA',NULL,'Recepción','2026-11-04 08:00'),
(1,1,1,1,1,'2026-11-20 08:00','2026-11-20 08:20','NO_ASISTIO',NULL,'Recepción','2026-11-20 08:00'),
(1,2,2,2,1,'2026-11-20 08:00','2026-11-20 08:20','NO_ASISTIO',NULL,'Recepción','2026-11-20 08:00'),
(1,3,3,3,1,'2026-11-20 08:00','2026-11-20 08:20','CANCELADA',1,'Recepción','2026-11-20 08:00'),
(4,4,4,4,1,'2026-11-20 08:00','2026-11-20 08:20','CANCELADA',1,'Recepción','2026-11-20 08:00'),
(5,5,5,5,1,'2026-11-20 08:00','2026-11-20 08:20','CANCELADA',1,'Recepción','2026-11-20 08:00'),
(6,6,6,6,1,'2026-11-20 08:00','2026-11-20 08:20','CANCELADA',1,'Recepción','2026-11-20 08:00'),
(1,7,7,7,1,'2026-11-20 08:00','2026-11-20 08:20','CONFIRMADA',NULL,'Recepción','2026-11-20 08:00'),
(8,8,8,8,1,'2026-11-20 08:00','2026-11-20 08:20','CONFIRMADA',NULL,'Recepción','2026-11-20 08:00'),
(9,9,9,9,1,'2026-11-20 08:00','2026-11-20 08:20','CONFIRMADA',NULL,'Recepción','2026-11-20 08:00'),
(10,10,10,10,1,'2026-11-20 08:00','2026-11-20 08:20','CONFIRMADA',NULL,'Recepción','2026-11-20 08:00'),
(1,1,1,1,1,'2026-12-01 08:00','2026-12-01 08:20','CONFIRMADA',NULL,'Recepción','2026-12-01 08:00'),
(2,2,2,2,1,'2026-12-01 08:00','2026-12-01 08:20','PROGRAMADA',NULL,'Recepción','2026-12-01 08:00'),
(3,3,3,3,1,'2026-12-01 08:00','2026-12-01 08:20','CONFIRMADA',NULL,'Recepción','2026-12-01 08:00'),
(4,4,4,4,1,'2026-12-01 08:00','2026-12-01 08:20','PROGRAMADA',NULL,'Recepción','2026-12-01 08:00'),
(1,5,5,5,1,'2026-12-01 08:00','2026-12-01 08:20','CONFIRMADA',NULL,'Recepción','2026-12-01 08:00'),
(6,6,6,6,1,'2026-12-01 08:00','2026-12-01 08:20','PROGRAMADA',NULL,'Recepción','2026-12-01 08:00'),
(7,7,7,7,1,'2026-12-01 08:00','2026-12-01 08:20','CONFIRMADA',NULL,'Recepción','2026-12-01 08:00'),
(8,8,8,8,1,'2026-12-01 08:00','2026-12-01 08:20','PROGRAMADA',NULL,'Recepción','2026-12-01 08:00'),
(1,1,1,1,1,'2026-12-02 08:00','2026-12-02 08:20','CONFIRMADA',NULL,'Recepción','2026-12-02 08:00'),
(10,2,2,2,1,'2026-12-02 08:00','2026-12-02 08:20','PROGRAMADA',NULL,'Recepción','2026-12-02 08:00');

INSERT INTO appointment_history (appointment_id, old_status, new_status, changed_at, responsible)
SELECT id,NULL,'PROGRAMADA',starts_at-INTERVAL 1 DAY,responsible FROM appointments;

INSERT INTO appointment_history (appointment_id, old_status, new_status, changed_at, responsible)
SELECT id,'PROGRAMADA',status,changed_at,responsible FROM appointments WHERE status<>'PROGRAMADA';

INSERT INTO reminders (appointment_id, channel, status, sent_at)
SELECT id,'SMS',IF(MOD(id,3),'ENVIADO','FALLIDO'),starts_at-INTERVAL 1 DAY FROM appointments WHERE id<=50;

INSERT INTO surveys (appointment_id, rating, comment)
SELECT id,1+MOD(id,5),NULL FROM appointments WHERE status='ATENDIDA';

INSERT INTO encounters (appointment_id, seen_at)
SELECT id,starts_at FROM appointments WHERE status='ATENDIDA' ORDER BY id;

INSERT INTO vital_signs (encounter_id, systolic, diastolic, heart_rate, temperature, weight_kg, height_cm)
SELECT e.id,IF(a.patient_id=1,145,120),80,75,36.6,70,170 FROM encounters e JOIN appointments a ON a.id=e.appointment_id;

INSERT INTO encounter_diagnoses (encounter_id, diagnosis_id, is_primary)
SELECT e.id,a.patient_id,1 FROM encounters e JOIN appointments a ON a.id=e.appointment_id;

INSERT INTO prescriptions (encounter_id, issued_on)
SELECT id,DATE(seen_at) FROM encounters ORDER BY id;

INSERT INTO prescription_items (prescription_id, medicine_id, dose, frequency, days)
SELECT p.id,1+MOD(a.patient_id,10),'1 unidad','Cada día',5 FROM prescriptions p JOIN encounters e ON e.id=p.encounter_id JOIN appointments a ON a.id=e.appointment_id;

INSERT INTO lab_orders (encounter_id, ordered_on)
SELECT id,DATE(seen_at) FROM encounters ORDER BY id;

INSERT INTO lab_results (order_id, test_id, result_value)
SELECT id,1+MOD(id-1,10),(1+MOD(id-1,10))*IF(MOD(id,2),12,5) FROM lab_orders;

INSERT INTO encounter_services (encounter_id, service_id, quantity)
SELECT id,1+MOD(id-1,10),1+MOD(id,3) FROM encounters;

INSERT INTO invoices (encounter_id, insurer_id, issued_on, total, patient_share, status, voided_on, void_reason)
SELECT e.id,f.insurer_id,DATE(e.seen_at),r.price*x.quantity,ROUND(r.price*x.quantity*p.copay_percent/100,2),ELT(1+MOD(e.id,4),'PENDIENTE','PARCIAL','PAGADA','ANULADA'),IF(MOD(e.id,4)=3,DATE(e.seen_at),NULL),IF(MOD(e.id,4)=3,'Error de registro',NULL)
FROM encounters e JOIN appointments a ON a.id=e.appointment_id LEFT JOIN affiliations f ON f.patient_id=a.patient_id AND DATE(e.seen_at) BETWEEN f.starts_on AND f.ends_on JOIN plans p ON p.id=COALESCE(f.plan_id,4) JOIN encounter_services x ON x.encounter_id=e.id JOIN rates r ON r.plan_id=p.id AND r.service_id=x.service_id AND DATE(e.seen_at) BETWEEN r.starts_on AND r.ends_on WHERE e.id<=48 ORDER BY e.id;

INSERT INTO invoice_lines (invoice_id, service_id, quantity, unit_price)
SELECT i.id,x.service_id,x.quantity,i.total/x.quantity FROM invoices i JOIN encounter_services x ON x.encounter_id=i.encounter_id;

INSERT INTO payments (invoice_id, paid_on, amount, method)
SELECT id,issued_on,IF(status='PAGADA',total,5000),'PSE' FROM invoices WHERE status IN ('PAGADA','PARCIAL');

INSERT INTO monthly_production (doctor_id, month_start, encounter_count, billed)
SELECT a.doctor_id,'2026-10-01',COUNT(*),SUM(IF(i.status='ANULADA',0,i.total)) FROM encounters e JOIN appointments a ON a.id=e.appointment_id JOIN invoices i ON i.encounter_id=e.id WHERE e.seen_at<'2026-11-01' GROUP BY a.doctor_id;
DROP TEMPORARY TABLE seed;
SELECT * FROM surveys WHERE id=1;
UPDATE surveys SET comment='Atención oportuna' WHERE id=1;
SELECT * FROM emergency_contacts WHERE id=2;
UPDATE emergency_contacts SET phone='3101100002' WHERE id=2;
SELECT * FROM patients WHERE id=3;
UPDATE patients SET email='pac3@example.org' WHERE id=3;
INSERT INTO phones (patient_id,number,is_primary) VALUES (1,'auxiliar',0),(2,'temporal',0),(1,'3002223333',0);
SELECT * FROM phones WHERE number='auxiliar';
DELETE FROM phones WHERE id>0 AND number='auxiliar';
SELECT * FROM phones WHERE number='temporal';
DELETE FROM phones WHERE id>0 AND number='temporal';
-- Ejecutar individualmente en modo estricto.
-- ⚠️ ESPERADO: ERROR 1062 (UNIQUE)
-- INSERT INTO sites (name,city) VALUES ('Cabecera','Bucaramanga');
-- ⚠️ ESPERADO: ERROR 1452 (FK)
-- INSERT INTO phones (patient_id,number,is_primary) VALUES (99999,'3000000000',0);
-- ⚠️ ESPERADO: ERROR 3819 (CHECK)
-- INSERT INTO payments (invoice_id,paid_on,amount,method) VALUES (1,'2026-11-30',0,'PSE');
-- ⚠️ ESPERADO: ERROR 1265 (ENUM)
-- UPDATE appointments SET status='OTRO' WHERE id=1;
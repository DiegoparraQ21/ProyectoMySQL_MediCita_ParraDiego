USE medicita_ips;
SET @corte = DATE('2026-11-30');

/* 1. DDL */
DROP EVENT IF EXISTS evt_alertar_sin_control_diario;
DROP TABLE IF EXISTS program_alerts;
DROP TABLE IF EXISTS control_measurements;
DROP TABLE IF EXISTS program_controls;
DROP TABLE IF EXISTS program_enrollments;
DROP TABLE IF EXISTS program_goals;

CREATE TABLE program_goals (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 program ENUM('HIPERTENSION','DIABETES') NOT NULL,
 indicator ENUM('SISTOLICA','DIASTOLICA','IMC','LDL','GLUCOSA','HBA1C') NOT NULL,
 lower_limit DECIMAL(8,2), upper_limit DECIMAL(8,2), unit VARCHAR(12) NOT NULL,
 UNIQUE(program,indicator),
 CHECK(lower_limit IS NOT NULL OR upper_limit IS NOT NULL),
 CHECK(upper_limit > lower_limit)
);
CREATE TABLE program_enrollments (
 id BIGINT AUTO_INCREMENT PRIMARY KEY,
 patient_id BIGINT NOT NULL, doctor_id BIGINT NOT NULL,
 program ENUM('HIPERTENSION','DIABETES') NOT NULL, enrolled_on DATE NOT NULL, interval_days INT NOT NULL,
 status ENUM('ACTIVA','EGRESADA') NOT NULL DEFAULT 'ACTIVA',
 discharged_on DATE, discharge_reason VARCHAR(200),
 UNIQUE(patient_id,program), CHECK(interval_days IN (30,60,90)),
 CHECK((status='EGRESADA')=(discharged_on IS NOT NULL)),
 CHECK((status='EGRESADA')=(discharge_reason IS NOT NULL)),
 CHECK(discharged_on>=enrolled_on), CHECK(CHAR_LENGTH(TRIM(discharge_reason))>0),
 FOREIGN KEY(patient_id) REFERENCES patients(id), FOREIGN KEY(doctor_id) REFERENCES doctors(id)
);
CREATE TABLE program_controls (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, enrollment_id BIGINT NOT NULL,
 scheduled_on DATE NOT NULL, kind ENUM('ENFERMERIA','MEDICINA') NOT NULL,
 status ENUM('PROGRAMADO','REALIZADO','INCUMPLIDO','CANCELADO') NOT NULL DEFAULT 'PROGRAMADO',
 performed_at DATETIME, encounter_id BIGINT UNIQUE, note VARCHAR(255),
 UNIQUE(enrollment_id,scheduled_on), CHECK((status='REALIZADO')=(performed_at IS NOT NULL)),
 FOREIGN KEY(enrollment_id) REFERENCES program_enrollments(id), FOREIGN KEY(encounter_id) REFERENCES encounters(id)
);
CREATE TABLE control_measurements (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, control_id BIGINT NOT NULL,
 indicator ENUM('SISTOLICA','DIASTOLICA','IMC','LDL','GLUCOSA','HBA1C') NOT NULL, reading DECIMAL(8,2) NOT NULL CHECK(reading>0),
 UNIQUE(control_id,indicator), FOREIGN KEY(control_id) REFERENCES program_controls(id)
);
CREATE TABLE program_alerts (
 id BIGINT AUTO_INCREMENT PRIMARY KEY, enrollment_id BIGINT NOT NULL, measurement_id BIGINT UNIQUE,
 kind ENUM('FUERA_DE_META','SIN_CONTROL') NOT NULL, opened_at DATETIME NOT NULL, detail VARCHAR(255) NOT NULL,
 status ENUM('ABIERTA','GESTIONADA') NOT NULL DEFAULT 'ABIERTA', managed_at DATETIME, note VARCHAR(255),
 open_overdue BIGINT GENERATED ALWAYS AS (IF(kind='SIN_CONTROL' AND status='ABIERTA',enrollment_id,NULL)) STORED UNIQUE,
 CHECK((kind='FUERA_DE_META')=(measurement_id IS NOT NULL)), CHECK((status='GESTIONADA')=(managed_at IS NOT NULL)),
 CHECK(status<>'GESTIONADA' OR (note IS NOT NULL AND LENGTH(TRIM(note))>0)),
 FOREIGN KEY(enrollment_id) REFERENCES program_enrollments(id), FOREIGN KEY(measurement_id) REFERENCES control_measurements(id)
);

/* 2. DML */
INSERT INTO program_goals(program,indicator,lower_limit,upper_limit,unit) VALUES
('HIPERTENSION','SISTOLICA',NULL,139,'mmHg'),
('HIPERTENSION','DIASTOLICA',NULL,89,'mmHg'),
('HIPERTENSION','IMC',18.5,24.9,'kg/m²'),
('HIPERTENSION','LDL',NULL,129,'mg/dL'),
('DIABETES','SISTOLICA',NULL,139,'mmHg'),
('DIABETES','DIASTOLICA',NULL,89,'mmHg'),
('DIABETES','IMC',18.5,24.9,'kg/m²'),
('DIABETES','LDL',NULL,99,'mg/dL'),
('DIABETES','GLUCOSA',80,130,'mg/dL'),
('DIABETES','HBA1C',NULL,6.9,'%');

-- Búsqueda activa en la primera atención de cada paciente. Conserva el diagnóstico principal.
INSERT INTO encounter_diagnoses(encounter_id,diagnosis_id,is_primary)
SELECT first_visit.encounter_id,d.id,0
FROM (SELECT a.patient_id, MIN(e.id) encounter_id FROM appointments a JOIN encounters e ON e.appointment_id=a.id
      WHERE a.patient_id BETWEEN 1 AND 10 GROUP BY a.patient_id) first_visit
JOIN diagnoses d ON d.code IN ('I10','E11')
WHERE (first_visit.patient_id IN (1,2,3) OR d.code=IF(MOD(first_visit.patient_id,2)=1,'I10','E11'))
AND NOT EXISTS(SELECT 1 FROM encounter_diagnoses x WHERE x.encounter_id=first_visit.encounter_id AND x.diagnosis_id=d.id);

INSERT INTO program_enrollments(patient_id,doctor_id,program,enrolled_on,interval_days,status,discharged_on,discharge_reason) VALUES
(1,1,'HIPERTENSION','2026-10-15',30,'ACTIVA',NULL,NULL),
(2,2,'DIABETES','2026-10-15',30,'ACTIVA',NULL,NULL),
(3,3,'HIPERTENSION','2026-10-15',30,'ACTIVA',NULL,NULL),
(4,4,'DIABETES','2026-10-15',60,'ACTIVA',NULL,NULL),
(5,5,'HIPERTENSION','2026-11-01',30,'ACTIVA',NULL,NULL),
(6,6,'DIABETES','2026-10-15',90,'ACTIVA',NULL,NULL),
(7,7,'HIPERTENSION','2026-10-15',30,'ACTIVA',NULL,NULL),
(8,8,'DIABETES','2026-10-15',30,'EGRESADA','2026-11-29','Traslado'),
(1,1,'DIABETES','2026-10-15',30,'ACTIVA',NULL,NULL),
(2,2,'HIPERTENSION','2026-10-15',30,'ACTIVA',NULL,NULL);
INSERT INTO program_controls(enrollment_id,scheduled_on,kind,status,performed_at,encounter_id) VALUES
(1,'2026-11-01','MEDICINA','REALIZADO','2026-11-01 08:00', (SELECT id FROM encounters WHERE appointment_id=11)),
(2,'2026-11-12','ENFERMERIA','REALIZADO','2026-11-12 10:00',NULL),
(3,'2026-10-20','ENFERMERIA','REALIZADO','2026-10-20 09:00',NULL),
(4,'2026-11-10','ENFERMERIA','REALIZADO','2026-11-10 09:00',NULL),
(5,'2026-11-20','ENFERMERIA','REALIZADO','2026-11-20 10:00',NULL),
(6,'2026-11-25','ENFERMERIA','CANCELADO',NULL,NULL),
(7,'2026-11-26','ENFERMERIA','PROGRAMADO',NULL,NULL),
(8,'2026-11-20','ENFERMERIA','INCUMPLIDO',NULL,NULL),
(9,'2026-12-10','ENFERMERIA','PROGRAMADO',NULL,NULL),
(10,'2026-12-11','ENFERMERIA','PROGRAMADO',NULL,NULL),
(1,'2026-11-29','ENFERMERIA','PROGRAMADO',NULL,NULL);
INSERT INTO control_measurements(control_id,indicator,reading) VALUES
(1,'SISTOLICA',150),(1,'DIASTOLICA',95),(1,'IMC',28),
(2,'GLUCOSA',140),(2,'HBA1C',8),(2,'LDL',110),
(3,'LDL',140),(3,'IMC',29),(4,'SISTOLICA',150),(4,'GLUCOSA',78),
(5,'SISTOLICA',139),(5,'IMC',24.9);
INSERT INTO program_alerts(enrollment_id,measurement_id,kind,opened_at,detail)
SELECT n.id,m.id,'FUERA_DE_META',c.performed_at,
 CONCAT(m.indicator,' = ',m.reading,'; meta ',COALESCE(g.lower_limit,'—'),' a ',COALESCE(g.upper_limit,'—'),' ',g.unit)
FROM control_measurements m JOIN program_controls c ON c.id=m.control_id
JOIN program_enrollments n ON n.id=c.enrollment_id JOIN program_goals g ON g.program=n.program AND g.indicator=m.indicator
WHERE m.reading<g.lower_limit OR m.reading>g.upper_limit;
SELECT * FROM program_alerts WHERE id=1;
UPDATE program_alerts SET status='GESTIONADA', managed_at='2026-11-28 12:00', note='Contacto telefónico realizado.' WHERE id=1;
-- ⚠️ ESPERADO: ERROR 1062 indicador repetido
-- INSERT INTO control_measurements(control_id,indicator,reading) VALUES(1,'IMC',22);
-- ⚠️ ESPERADO: ERROR 3819 valor no positivo
-- INSERT INTO control_measurements(control_id,indicator,reading) VALUES(1,'LDL',0);

/* 3. DQL */
-- 1. Llamadas de diciembre. LEFT JOIN conserva pacientes sin teléfono principal.
SELECT c.scheduled_on fecha_control, CONCAT_WS(' ',p.first_name,p.last_name) paciente,
 ph.number telefono_principal,n.program programa,c.kind tipo_control,CONCAT_WS(' ',d.first_name,d.last_name) medico_tratante
FROM program_controls c JOIN program_enrollments n ON n.id=c.enrollment_id
JOIN patients p ON p.id=n.patient_id JOIN doctors d ON d.id=n.doctor_id
LEFT JOIN phones ph ON ph.patient_id=p.id AND ph.is_primary
WHERE c.status='PROGRAMADO' AND c.scheduled_on BETWEEN '2026-12-01' AND '2026-12-31'
ORDER BY fecha_control,paciente;
-- 2. Mediciones de noviembre. El JOIN exige una meta del programa y los límites son inclusivos.
SELECT DATE(c.performed_at) fecha, CONCAT_WS(' ',p.first_name,p.last_name) paciente,n.program programa,
 m.indicator indicador,m.reading valor,g.lower_limit meta_minima,g.upper_limit meta_maxima
FROM program_controls c JOIN control_measurements m ON m.control_id=c.id
JOIN program_enrollments n ON n.id=c.enrollment_id JOIN patients p ON p.id=n.patient_id
JOIN program_goals g ON g.program=n.program AND g.indicator=m.indicator
WHERE c.status='REALIZADO' AND c.performed_at>='2026-11-01' AND c.performed_at<'2026-12-01'
 AND (m.reading<g.lower_limit OR m.reading>g.upper_limit)
ORDER BY fecha,paciente,indicador;
-- 3. Cumplimiento al corte. Cada control debido entra una vez en el denominador.
SELECT CONCAT_WS(' ',d.first_name,d.last_name) medico_tratante,COUNT(*) controles_debidos,
 SUM(c.status='REALIZADO') realizados,SUM(c.status<>'REALIZADO') no_realizados,
 ROUND(100*AVG(c.status='REALIZADO'),2) porcentaje_cumplimiento
FROM program_controls c JOIN program_enrollments n ON n.id=c.enrollment_id JOIN doctors d ON d.id=n.doctor_id
WHERE c.scheduled_on<=@corte AND c.status<>'CANCELADO' GROUP BY d.id ORDER BY porcentaje_cumplimiento,medico_tratante;
-- 4. Búsqueda activa. NOT EXISTS incluye solo pares paciente/programa sin inscripción histórica.
SELECT p.document_number documento,CONCAT_WS(' ',p.first_name,p.last_name) paciente,
 IF(d.code='I10','HIPERTENSION','DIABETES') programa_sugerido,DATE(MAX(e.seen_at)) ultimo_diagnostico
FROM patients p JOIN appointments a ON a.patient_id=p.id JOIN encounters e ON e.appointment_id=a.id
JOIN encounter_diagnoses x ON x.encounter_id=e.id JOIN diagnoses d ON d.id=x.diagnosis_id
WHERE d.code IN ('I10','E11') AND NOT EXISTS(SELECT 1 FROM program_enrollments n
 WHERE n.patient_id=p.id AND n.program=IF(d.code='I10','HIPERTENSION','DIABETES'))
GROUP BY p.id,d.code ORDER BY paciente,programa_sugerido;
-- 5. Inscripciones atrasadas. La subconsulta agrupa los controles realizados hasta el corte.
SELECT CONCAT_WS(' ',p.first_name,p.last_name) paciente,n.program programa,n.interval_days intervalo_dias,
 h.last_seen ultimo_control,DATEDIFF(@corte,COALESCE(h.last_seen,n.enrolled_on)) dias_sin_control,
 DATEDIFF(@corte,COALESCE(h.last_seen,n.enrolled_on))-n.interval_days dias_de_atraso
FROM program_enrollments n JOIN patients p ON p.id=n.patient_id
LEFT JOIN (SELECT enrollment_id,DATE(MAX(performed_at)) last_seen FROM program_controls
 WHERE status='REALIZADO' AND performed_at<@corte+INTERVAL 1 DAY GROUP BY enrollment_id) h ON h.enrollment_id=n.id
WHERE n.status='ACTIVA' HAVING dias_de_atraso>0 ORDER BY dias_de_atraso DESC,paciente;
-- 6. Última presión. La CTE reúne las dos fuentes y numera las tomas recientes de cada paciente.
WITH readings AS (
 SELECT n.patient_id,c.performed_at moment,'PROGRAMA' origin,m.reading,m.id
 FROM program_enrollments n JOIN program_controls c ON c.enrollment_id=n.id
 JOIN control_measurements m ON m.control_id=c.id WHERE m.indicator='SISTOLICA' AND c.status='REALIZADO'
 UNION ALL
 SELECT a.patient_id,e.seen_at,'CONSULTA',v.systolic,v.id FROM vital_signs v
 JOIN encounters e ON e.id=v.encounter_id JOIN appointments a ON a.id=e.appointment_id WHERE v.systolic IS NOT NULL
), ranked AS (
 SELECT readings.*,ROW_NUMBER() OVER(PARTITION BY patient_id ORDER BY moment DESC,origin DESC,id DESC) position_no
 FROM readings WHERE moment<@corte+INTERVAL 1 DAY
)
SELECT CONCAT_WS(' ',p.first_name,p.last_name) paciente,r.moment ultima_toma,r.origin origen,r.reading sistolica,
 g.upper_limit meta_maxima,IF(r.reading>g.upper_limit,'FUERA_DE_META','EN_META') estado
FROM program_enrollments n JOIN patients p ON p.id=n.patient_id JOIN ranked r ON r.patient_id=p.id AND r.position_no=1
JOIN program_goals g ON g.program=n.program AND g.indicator='SISTOLICA'
WHERE n.program='HIPERTENSION' AND n.status='ACTIVA' ORDER BY (r.reading>g.upper_limit) DESC,sistolica DESC,paciente;

/* 4. DQL avanzado */
DROP FUNCTION IF EXISTS fn_dias_sin_control;
DELIMITER $$
CREATE FUNCTION fn_dias_sin_control(p_inscripcion BIGINT,p_fecha DATE) RETURNS INT
NOT DETERMINISTIC READS SQL DATA
BEGIN
 DECLARE v_days INT;
 SELECT DATEDIFF(p_fecha,COALESCE((SELECT MAX(c.performed_at) FROM program_controls c WHERE c.enrollment_id=n.id
   AND c.status='REALIZADO' AND c.performed_at<p_fecha+INTERVAL 1 DAY),n.enrolled_on))
 INTO v_days FROM program_enrollments n WHERE n.id=p_inscripcion;
 RETURN v_days;
END$$
DELIMITER ;
-- Esperado: 41, 46, 18, 16 y NULL. El cuarto caso ignora la toma del 1 de noviembre.
SELECT fn_dias_sin_control(3,@corte) atrasado,fn_dias_sin_control(7,@corte) sin_visitas,
 fn_dias_sin_control(2,@corte) al_dia,fn_dias_sin_control(1,'2026-10-31') fecha_anterior,
 fn_dias_sin_control(-1,@corte) inexistente;

DROP PROCEDURE IF EXISTS sp_inscribir_paciente_cronico;
DELIMITER $$
CREATE PROCEDURE sp_inscribir_paciente_cronico(IN p_paciente BIGINT,IN p_programa VARCHAR(50),IN p_medico BIGINT,
 IN p_fecha DATE,IN p_intervalo_dias INT,OUT p_inscripcion_id BIGINT)
SQL SECURITY DEFINER
BEGIN
 DECLARE v_patient BIGINT;
 DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ya existe la inscripción'; END;
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 SET p_inscripcion_id=NULL;
 START TRANSACTION;
 IF p_programa IS NULL OR p_programa NOT IN ('HIPERTENSION','DIABETES') THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Programa desconocido'; END IF;
 IF p_intervalo_dias IS NULL OR p_intervalo_dias NOT IN (30,60,90) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Intervalo inválido'; END IF;
 SELECT id INTO v_patient FROM patients WHERE id=p_paciente FOR UPDATE;
 IF v_patient IS NULL OR NOT EXISTS(SELECT 1 FROM affiliations WHERE patient_id=p_paciente AND active=1
 AND starts_on<=p_fecha AND (ends_on IS NULL OR ends_on>=p_fecha)) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Paciente inexistente o sin afiliación activa en la fecha'; END IF;
 IF NOT EXISTS(SELECT 1 FROM doctors WHERE id=p_medico AND active=1) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Médico inexistente o inactivo'; END IF;
 IF NOT EXISTS(SELECT 1 FROM appointments a JOIN encounters e ON e.appointment_id=a.id
 JOIN encounter_diagnoses x ON x.encounter_id=e.id JOIN diagnoses d ON d.id=x.diagnosis_id
 WHERE a.patient_id=p_paciente AND e.seen_at<p_fecha+INTERVAL 1 DAY AND d.code=IF(p_programa='HIPERTENSION','I10','E11')) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Falta diagnóstico confirmado a la fecha'; END IF;
 IF EXISTS(SELECT 1 FROM program_enrollments WHERE patient_id=p_paciente AND program=p_programa) THEN
  SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Ya existe la inscripción'; END IF;
 INSERT INTO program_enrollments(patient_id,doctor_id,program,enrolled_on,interval_days)
 VALUES(p_paciente,p_medico,p_programa,p_fecha,p_intervalo_dias);
 SET p_inscripcion_id=LAST_INSERT_ID();
 INSERT INTO program_controls(enrollment_id,scheduled_on,kind) VALUES(p_inscripcion_id,p_fecha+INTERVAL p_intervalo_dias DAY,'ENFERMERIA');
 COMMIT;
END$$
DELIMITER ;
-- Esperado: inscripción del paciente 3 y control de enfermería el 5 de diciembre.
CALL sp_inscribir_paciente_cronico(3,'DIABETES',1,'2026-11-05',30,@nueva);
SELECT n.patient_id,n.program,c.scheduled_on,c.kind FROM program_enrollments n JOIN program_controls c ON c.enrollment_id=n.id WHERE n.id=@nueva;
-- ⚠️ ESPERADO: ERROR 1644 programa
-- CALL sp_inscribir_paciente_cronico(9,'OTRO',1,'2026-11-05',30,@otra);
-- ⚠️ ESPERADO: ERROR 1644 intervalo
-- CALL sp_inscribir_paciente_cronico(3,'DIABETES',1,'2026-11-05',45,@otra);
-- ⚠️ ESPERADO: ERROR 1644 paciente sin afiliación
-- CALL sp_inscribir_paciente_cronico(10,'DIABETES',1,'2026-11-05',30,@otra);
-- ⚠️ ESPERADO: ERROR 1644 médico inexistente
-- CALL sp_inscribir_paciente_cronico(3,'DIABETES',-1,'2026-11-05',30,@otra);
-- ⚠️ ESPERADO: ERROR 1644 diagnóstico posterior
-- CALL sp_inscribir_paciente_cronico(3,'DIABETES',1,'2026-10-14',30,@otra);
-- ⚠️ ESPERADO: ERROR 1644 inscripción duplicada
-- CALL sp_inscribir_paciente_cronico(3,'DIABETES',1,'2026-11-05',30,@otra);

DROP TRIGGER IF EXISTS trg_control_measurements_after_insert;
DELIMITER $$
CREATE TRIGGER trg_control_measurements_after_insert AFTER INSERT ON control_measurements FOR EACH ROW
BEGIN
 DECLARE v_status VARCHAR(20); DECLARE v_enrollment BIGINT; DECLARE v_time DATETIME;
 DECLARE v_min DECIMAL(8,2); DECLARE v_max DECIMAL(8,2); DECLARE v_unit VARCHAR(12);
 SELECT c.status,c.enrollment_id,c.performed_at,g.lower_limit,g.upper_limit,g.unit
 INTO v_status,v_enrollment,v_time,v_min,v_max,v_unit
 FROM program_controls c JOIN program_enrollments n ON n.id=c.enrollment_id
 LEFT JOIN program_goals g ON g.program=n.program AND g.indicator=NEW.indicator WHERE c.id=NEW.control_id;
 IF v_status<>'REALIZADO' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El control debe estar realizado'; END IF;
 IF NEW.reading<v_min OR NEW.reading>v_max THEN
 INSERT INTO program_alerts(enrollment_id,measurement_id,kind,opened_at,detail)
 VALUES(v_enrollment,NEW.id,'FUERA_DE_META',v_time,CONCAT(NEW.indicator,' = ',NEW.reading,'; meta ',
 COALESCE(v_min,'—'),' a ',COALESCE(v_max,'—'),' ',v_unit)); END IF;
END$$
DELIMITER ;
-- ⚠️ ESPERADO: ERROR 1644 control todavía programado
-- INSERT INTO control_measurements(control_id,indicator,reading) VALUES(11,'SISTOLICA',151);
SELECT * FROM program_controls WHERE id=11;
UPDATE program_controls SET status='REALIZADO',performed_at='2026-11-29 09:00' WHERE id=11;
INSERT INTO control_measurements(control_id,indicator,reading) VALUES(11,'SISTOLICA',151),(11,'IMC',24.9),(11,'GLUCOSA',150);
-- Captura del trigger. Solo SISTOLICA tiene alerta; IMC está en el límite y GLUCOSA carece de meta.
SELECT m.indicator,m.reading,a.kind,a.status,a.opened_at,a.detail FROM control_measurements m
LEFT JOIN program_alerts a ON a.measurement_id=m.id WHERE m.control_id=11 ORDER BY m.id;

DROP EVENT IF EXISTS evt_alertar_sin_control_diario;
DELIMITER $$
CREATE EVENT evt_alertar_sin_control_diario ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND
DO
BEGIN
 DECLARE v_cutoff DATE DEFAULT '2026-11-30';
 DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
 START TRANSACTION;
 UPDATE program_controls SET status='INCUMPLIDO' WHERE status='PROGRAMADO' AND scheduled_on<v_cutoff;
 INSERT INTO program_alerts(enrollment_id,kind,opened_at,detail)
 SELECT n.id,'SIN_CONTROL',v_cutoff,CONCAT('Días sin control: ',fn_dias_sin_control(n.id,v_cutoff),'; intervalo: ',n.interval_days)
 FROM program_enrollments n WHERE n.status='ACTIVA' AND fn_dias_sin_control(n.id,v_cutoff)>n.interval_days
 AND NOT EXISTS(SELECT 1 FROM program_alerts a WHERE a.open_overdue=n.id);
 COMMIT;
END$$
DELIMITER ;
SELECT SLEEP(4);
SELECT COUNT(*) INTO @first_run FROM program_alerts WHERE kind='SIN_CONTROL' AND status='ABIERTA';
ALTER EVENT evt_alertar_sin_control_diario ON SCHEDULE EVERY 1 DAY STARTS CURRENT_TIMESTAMP + INTERVAL 2 SECOND ENABLE;
SELECT SLEEP(4);
ALTER EVENT evt_alertar_sin_control_diario DISABLE;
-- Captura del evento. Ambas cantidades deben ser positivas e iguales, control 7 INCUMPLIDO y evento DISABLED.
SELECT @first_run primera_ejecucion,COUNT(*) segunda_ejecucion,
 (SELECT status FROM program_controls WHERE id=7) control_vencido,
 (SELECT status FROM information_schema.events WHERE event_schema=DATABASE() AND event_name='evt_alertar_sin_control_diario') estado_evento
FROM program_alerts WHERE kind='SIN_CONTROL' AND status='ABIERTA';

/* 5. DCL */
DROP USER IF EXISTS 'enfermera_medicita'@'localhost';
DROP ROLE IF EXISTS 'rol_enfermeria_cronicos';
CREATE ROLE 'rol_enfermeria_cronicos';
CREATE USER 'enfermera_medicita'@'localhost' IDENTIFIED BY 'Practica_Cronicos26!';
GRANT SELECT ON medicita_ips.program_goals TO 'rol_enfermeria_cronicos';
GRANT SELECT ON medicita_ips.program_enrollments TO 'rol_enfermeria_cronicos';
GRANT SELECT ON medicita_ips.program_controls TO 'rol_enfermeria_cronicos';
GRANT SELECT ON medicita_ips.control_measurements TO 'rol_enfermeria_cronicos';
GRANT SELECT ON medicita_ips.program_alerts TO 'rol_enfermeria_cronicos';
GRANT INSERT(enrollment_id,scheduled_on,kind,encounter_id,note),UPDATE(status,performed_at,note) ON medicita_ips.program_controls TO 'rol_enfermeria_cronicos';
GRANT INSERT(control_id,indicator,reading) ON medicita_ips.control_measurements TO 'rol_enfermeria_cronicos';
GRANT UPDATE(status,managed_at,note) ON medicita_ips.program_alerts TO 'rol_enfermeria_cronicos';
GRANT SELECT(id,first_name,last_name) ON medicita_ips.patients TO 'rol_enfermeria_cronicos';
GRANT SELECT(id,first_name,last_name) ON medicita_ips.doctors TO 'rol_enfermeria_cronicos';
GRANT SELECT(patient_id,number,is_primary) ON medicita_ips.phones TO 'rol_enfermeria_cronicos';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_inscribir_paciente_cronico TO 'rol_enfermeria_cronicos';
GRANT EXECUTE ON FUNCTION medicita_ips.fn_dias_sin_control TO 'rol_enfermeria_cronicos';
GRANT 'rol_enfermeria_cronicos' TO 'enfermera_medicita'@'localhost';
SET DEFAULT ROLE 'rol_enfermeria_cronicos' TO 'enfermera_medicita'@'localhost';
SHOW GRANTS FOR 'enfermera_medicita'@'localhost' USING 'rol_enfermeria_cronicos';
-- Pruebas en una segunda conexión como enfermera_medicita.
-- SHOW GRANTS;
-- SELECT COUNT(*) FROM medicita_ips.program_goals;
-- ⚠️ ESPERADO: ERROR 1143 permiso de columna denegado
-- SELECT email FROM medicita_ips.patients;
-- Limpieza opcional, después de evaluar los permisos:
-- DROP USER 'enfermera_medicita'@'localhost';
-- DROP ROLE 'rol_enfermeria_cronicos';

-- Resultado observado en MySQL 8.4.13 con la sesión de enfermería:
-- GRANT `rol_enfermeria_cronicos`@`%` TO `enfermera_medicita`@`localhost`
-- COUNT(*) = 10
-- ERROR 1143 (42000): SELECT command denied to user 'enfermera_medicita'@'localhost' for column 'email' in table 'patients'

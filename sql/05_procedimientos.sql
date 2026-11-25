USE medicita_ips;

DROP PROCEDURE IF EXISTS sp_registrar_paciente;
DELIMITER $$
CREATE PROCEDURE sp_registrar_paciente(p_tipo VARCHAR(120),p_documento VARCHAR(120),p_nombre VARCHAR(120),p_apellido VARCHAR(120),p_nacimiento DATE,p_sexo VARCHAR(120),p_direccion VARCHAR(120),p_ciudad VARCHAR(120),p_correo VARCHAR(120),p_telefono VARCHAR(120),OUT p_paciente_id BIGINT)
BEGIN
    DECLARE EXIT HANDLER FOR 1062 BEGIN ROLLBACK; SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Documento repetido dentro del tipo'; END;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    INSERT INTO patients(document_type,document_number,first_name,last_name,birth_date,sex,address,city,email)
    VALUES(p_tipo,p_documento,p_nombre,p_apellido,p_nacimiento,p_sexo,p_direccion,p_ciudad,p_correo);
    SET p_paciente_id=LAST_INSERT_ID();
    INSERT INTO phones(patient_id,number,is_primary) VALUES(p_paciente_id,p_telefono,1);
    COMMIT;
END$$
DELIMITER ;
CALL sp_registrar_paciente('CC','DEMO11','Andrea','Prueba','2000-06-01','F','Calle 1','Girón',NULL,'3001111111',@pac);
SELECT @pac;
-- ⚠️ ESPERADO: ERROR 1644 documento repetido
-- CALL sp_registrar_paciente('CC','DEMO11','Andrea','Prueba','2000-06-01','F','Calle 1','Girón',NULL,'3001111111',@pac);

DROP PROCEDURE IF EXISTS sp_cancelar_cita;
DELIMITER $$
CREATE PROCEDURE sp_cancelar_cita(p_cita BIGINT,p_motivo BIGINT,p_responsable VARCHAR(120),p_fecha DATETIME)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM cancel_reasons WHERE id=p_motivo) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Seleccione un motivo válido'; END IF;
    UPDATE appointments SET status='CANCELADA',cancel_reason_id=p_motivo,responsible=p_responsable,changed_at=p_fecha WHERE id=p_cita AND status IN ('PROGRAMADA','CONFIRMADA');
    IF ROW_COUNT()<>1 THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Cita inexistente o en estado incompatible'; END IF;
END$$
DELIMITER ;
-- Probar después de instalar el trigger de historial (archivo 06).
-- START TRANSACTION;
-- CALL sp_cancelar_cita(61,1,'Recepción','2026-11-30 12:00');
-- SELECT * FROM appointment_history WHERE appointment_id=61;
-- ROLLBACK;
-- ⚠️ ESPERADO: ERROR 1644 cita atendida
-- CALL sp_cancelar_cita(1,1,'Recepción','2026-11-30');

DROP PROCEDURE IF EXISTS sp_agendar_cita;
DELIMITER $$
CREATE PROCEDURE sp_agendar_cita(p_paciente BIGINT,p_medico BIGINT,p_especialidad BIGINT,p_consultorio BIGINT,p_tipo_cita BIGINT,p_inicio DATETIME,p_responsable VARCHAR(120),OUT p_cita_id BIGINT)
BEGIN
    DECLARE v_lock BIGINT;
    DECLARE v_site BIGINT;
    DECLARE v_duration INT;
    DECLARE v_end DATETIME;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT id INTO v_lock FROM doctors WHERE id=p_medico FOR UPDATE;
    SELECT site_id INTO v_site FROM rooms WHERE id=p_consultorio FOR UPDATE;
    SELECT duration_min INTO v_duration FROM appointment_types WHERE id=p_tipo_cita;
    SET v_end=DATE_ADD(p_inicio,INTERVAL v_duration MINUTE);
    IF NOT EXISTS(SELECT 1 FROM patients WHERE id=p_paciente) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Paciente inexistente'; END IF;
    IF NOT EXISTS(SELECT 1 FROM doctor_specialties WHERE doctor_id=p_medico AND specialty_id=p_especialidad) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Especialidad no asignada al médico'; END IF;
    IF NOT EXISTS(SELECT 1 FROM doctor_sites WHERE doctor_id=p_medico AND site_id=v_site) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El médico no atiende en esta sede'; END IF;
    IF v_duration IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Tipo de cita inexistente'; END IF;
    IF NOT fn_medico_disponible(p_medico,p_inicio,v_duration) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Médico no disponible en el intervalo'; END IF;
    IF NOT EXISTS(SELECT 1 FROM schedules WHERE doctor_id=p_medico AND room_id=p_consultorio AND weekday=WEEKDAY(p_inicio) AND starts_at<=TIME(p_inicio) AND ends_at>=TIME(v_end)) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Horario no asignado a este consultorio'; END IF;
    IF EXISTS(SELECT 1 FROM appointments WHERE room_id=p_consultorio AND status<>'CANCELADA' AND starts_at<v_end AND ends_at>p_inicio) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Consultorio ocupado'; END IF;
    INSERT INTO appointments(patient_id,doctor_id,specialty_id,room_id,type_id,starts_at,ends_at,status,responsible,changed_at)
    VALUES(p_paciente,p_medico,p_especialidad,p_consultorio,p_tipo_cita,p_inicio,v_end,'PROGRAMADA',p_responsable,'2026-11-30');
    SET p_cita_id=LAST_INSERT_ID();
    INSERT INTO appointment_history(appointment_id,old_status,new_status,changed_at,responsible) VALUES(p_cita_id,NULL,'PROGRAMADA','2026-11-30',p_responsable);
    COMMIT;
END$$
DELIMITER ;
CALL sp_agendar_cita(@pac,1,1,1,1,'2026-12-03 10:00','Recepción',@cita);
SELECT * FROM appointments WHERE id=@cita;
-- ⚠️ ESPERADO: ERROR 1644 cruce
-- CALL sp_agendar_cita(1,1,1,1,1,'2026-12-03 10:00','Recepción',@otra);

DROP PROCEDURE IF EXISTS sp_facturar_atencion;
DELIMITER $$
CREATE PROCEDURE sp_facturar_atencion(p_atencion BIGINT,p_fecha DATE,OUT p_factura_id BIGINT)
BEGIN
    DECLARE v_seen DATE;
    DECLARE v_patient BIGINT;
    DECLARE v_plan BIGINT;
    DECLARE v_insurer BIGINT;
    DECLARE v_percent DECIMAL(8,2);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT DATE(e.seen_at),a.patient_id INTO v_seen,v_patient FROM encounters e JOIN appointments a ON a.id=e.appointment_id WHERE e.id=p_atencion FOR UPDATE;
    IF v_seen IS NULL OR NOT EXISTS(SELECT 1 FROM encounter_services WHERE encounter_id=p_atencion) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Atención inexistente o sin servicios'; END IF;
    IF EXISTS(SELECT 1 FROM invoices WHERE encounter_id=p_atencion) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='La atención ya tiene factura'; END IF;
    SELECT plan_id,insurer_id INTO v_plan,v_insurer FROM affiliations WHERE patient_id=v_patient AND starts_on<=v_seen AND (ends_on IS NULL OR ends_on>=v_seen);
    IF v_plan IS NULL THEN SELECT id INTO v_plan FROM plans WHERE name='PARTICULAR'; END IF;
    SELECT copay_percent INTO v_percent FROM plans WHERE id=v_plan;
    INSERT INTO invoices(encounter_id,insurer_id,issued_on,total,patient_share,status) VALUES(p_atencion,v_insurer,p_fecha,0,0,'PENDIENTE');
    SET p_factura_id=LAST_INSERT_ID();
    INSERT INTO invoice_lines(invoice_id,service_id,quantity,unit_price)
    SELECT p_factura_id,service_id,quantity,fn_tarifa_vigente(service_id,v_plan,v_seen) FROM encounter_services WHERE encounter_id=p_atencion;
    UPDATE invoices SET total=(SELECT SUM(quantity*unit_price) FROM invoice_lines WHERE invoice_id=p_factura_id),patient_share=ROUND(total*v_percent/100,2) WHERE id=p_factura_id;
    COMMIT;
END$$
DELIMITER ;
CALL sp_facturar_atencion(49,'2026-11-30',@factura);
SELECT * FROM invoices WHERE id=@factura;
-- ⚠️ ESPERADO: ERROR 1644 doble facturación
-- CALL sp_facturar_atencion(49,'2026-11-30',@otra);

DROP PROCEDURE IF EXISTS sp_reporte_produccion;
DELIMITER $$
CREATE PROCEDURE sp_reporte_produccion(p_desde DATE,p_hasta DATE)
BEGIN
    DECLARE v_done BOOLEAN DEFAULT FALSE;
    DECLARE v_doctor BIGINT;
    DECLARE v_cursor CURSOR FOR SELECT id FROM doctors ORDER BY id;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done=TRUE;
    IF p_hasta<p_desde THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Rango invertido'; END IF;
    DROP TEMPORARY TABLE IF EXISTS report_rows;
    CREATE TEMPORARY TABLE report_rows(doctor_id BIGINT,atenciones INT,facturado DECIMAL(12,2),promedio DECIMAL(12,2));
    OPEN v_cursor;
    lectura: LOOP
        FETCH v_cursor INTO v_doctor;
        IF v_done THEN LEAVE lectura; END IF;
        INSERT INTO report_rows(doctor_id,atenciones,facturado,promedio)
        SELECT v_doctor,COUNT(*),COALESCE(SUM(IF(i.status='ANULADA',0,i.total)),0),COALESCE(SUM(IF(i.status='ANULADA',0,i.total))/NULLIF(COUNT(*),0),0)
        FROM appointments a JOIN encounters e ON e.appointment_id=a.id LEFT JOIN invoices i ON i.encounter_id=e.id
        WHERE a.doctor_id=v_doctor AND e.seen_at>=p_desde AND e.seen_at<DATE_ADD(p_hasta,INTERVAL 1 DAY);
    END LOOP;
    CLOSE v_cursor;
    SELECT r.*,d.last_name FROM report_rows r JOIN doctors d ON d.id=r.doctor_id ORDER BY r.doctor_id;
    DROP TEMPORARY TABLE report_rows;
END$$
DELIMITER ;
CALL sp_reporte_produccion('2026-11-01','2026-11-30');
-- ⚠️ ESPERADO: ERROR 1644 rango invertido
-- CALL sp_reporte_produccion('2026-12-01','2026-11-01');

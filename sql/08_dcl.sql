USE medicita_ips;
DROP PROCEDURE IF EXISTS sp_anular_factura;
DELIMITER $$
CREATE PROCEDURE sp_anular_factura(p_factura BIGINT,p_fecha DATE,p_motivo VARCHAR(120))
BEGIN
    DECLARE v_status VARCHAR(20);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION BEGIN ROLLBACK; RESIGNAL; END;
    START TRANSACTION;
    SELECT status INTO v_status FROM invoices WHERE id=p_factura FOR UPDATE;
    IF v_status IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='La factura no existe'; END IF;
    IF v_status='ANULADA' THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='La factura ya está anulada'; END IF;
    IF p_fecha IS NULL OR NULLIF(TRIM(p_motivo),'') IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Indique fecha y motivo de anulación'; END IF;
    IF EXISTS(SELECT 1 FROM payments WHERE invoice_id=p_factura) THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='No se puede anular una factura con abonos'; END IF;
    UPDATE invoices SET status='ANULADA',voided_on=p_fecha,void_reason=p_motivo WHERE id=p_factura;
    COMMIT;
END$$
DELIMITER ;


-- Para la cuenta clínica de demostración, RM1 identifica al médico asignado.
CREATE OR REPLACE SQL SECURITY DEFINER VIEW my_agenda AS
SELECT a.id,a.patient_id,a.starts_at,a.ends_at,a.status,a.room_id
FROM appointments a JOIN doctors d ON d.id=a.doctor_id
WHERE SUBSTRING_INDEX(USER(),'@',1)=CONCAT('mc_medico_',LOWER(d.registration));

CREATE ROLE IF NOT EXISTS 'rol_recepcion';
CREATE USER IF NOT EXISTS 'mc_recepcion'@'localhost' IDENTIFIED BY 'MediCita_Practica!26';
GRANT 'rol_recepcion' TO 'mc_recepcion'@'localhost';
SET DEFAULT ROLE 'rol_recepcion' TO 'mc_recepcion'@'localhost';

CREATE ROLE IF NOT EXISTS 'rol_medico';
CREATE USER IF NOT EXISTS 'mc_medico_rm1'@'localhost' IDENTIFIED BY 'MediCita_Practica!26';
GRANT 'rol_medico' TO 'mc_medico_rm1'@'localhost';
SET DEFAULT ROLE 'rol_medico' TO 'mc_medico_rm1'@'localhost';

CREATE ROLE IF NOT EXISTS 'rol_facturacion';
CREATE USER IF NOT EXISTS 'mc_facturacion'@'localhost' IDENTIFIED BY 'MediCita_Practica!26';
GRANT 'rol_facturacion' TO 'mc_facturacion'@'localhost';
SET DEFAULT ROLE 'rol_facturacion' TO 'mc_facturacion'@'localhost';

CREATE ROLE IF NOT EXISTS 'rol_auditor';
CREATE USER IF NOT EXISTS 'mc_auditor'@'localhost' IDENTIFIED BY 'MediCita_Practica!26';
GRANT 'rol_auditor' TO 'mc_auditor'@'localhost';
SET DEFAULT ROLE 'rol_auditor' TO 'mc_auditor'@'localhost';

CREATE ROLE IF NOT EXISTS 'rol_admin_bd';
CREATE USER IF NOT EXISTS 'mc_admin_bd'@'localhost' IDENTIFIED BY 'MediCita_Practica!26';
GRANT 'rol_admin_bd' TO 'mc_admin_bd'@'localhost';
SET DEFAULT ROLE 'rol_admin_bd' TO 'mc_admin_bd'@'localhost';

GRANT SELECT ON medicita_ips.patients TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.phones TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.emergency_contacts TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.doctors TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.appointments TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.schedules TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.absences TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.specialties TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.doctor_specialties TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.doctor_sites TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.sites TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.rooms TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.appointment_types TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.cancel_reasons TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.insurers TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.plans TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.affiliations TO 'rol_recepcion';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_registrar_paciente TO 'rol_recepcion';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_agendar_cita TO 'rol_recepcion';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_cancelar_cita TO 'rol_recepcion';
GRANT SELECT ON medicita_ips.patients TO 'rol_medico';
GRANT SELECT ON medicita_ips.my_agenda TO 'rol_medico';
GRANT SELECT ON medicita_ips.diagnoses TO 'rol_medico';
GRANT SELECT ON medicita_ips.medicines TO 'rol_medico';
GRANT SELECT ON medicita_ips.ingredients TO 'rol_medico';
GRANT SELECT ON medicita_ips.allergies TO 'rol_medico';
GRANT SELECT ON medicita_ips.services TO 'rol_medico';
GRANT SELECT ON medicita_ips.lab_tests TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.encounters TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.vital_signs TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.encounter_diagnoses TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.encounter_services TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.prescriptions TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.prescription_items TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.lab_orders TO 'rol_medico';
GRANT SELECT, INSERT ON medicita_ips.lab_results TO 'rol_medico';
GRANT UPDATE (result_value) ON medicita_ips.lab_results TO 'rol_medico';
GRANT SELECT ON medicita_ips.encounters TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.encounter_services TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.services TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.rates TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.invoices TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.invoice_lines TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.plans TO 'rol_facturacion';
GRANT SELECT ON medicita_ips.payments TO 'rol_facturacion';
GRANT INSERT ON medicita_ips.payments TO 'rol_facturacion';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_facturar_atencion TO 'rol_facturacion';
GRANT EXECUTE ON PROCEDURE medicita_ips.sp_anular_factura TO 'rol_facturacion';
GRANT SELECT (id,first_name,last_name,birth_date,sex) ON medicita_ips.patients TO 'rol_auditor';
GRANT SELECT ON medicita_ips.sites TO 'rol_auditor';
GRANT SELECT ON medicita_ips.rooms TO 'rol_auditor';
GRANT SELECT ON medicita_ips.specialties TO 'rol_auditor';
GRANT SELECT ON medicita_ips.doctors TO 'rol_auditor';
GRANT SELECT ON medicita_ips.doctor_specialties TO 'rol_auditor';
GRANT SELECT ON medicita_ips.doctor_sites TO 'rol_auditor';
GRANT SELECT ON medicita_ips.schedules TO 'rol_auditor';
GRANT SELECT ON medicita_ips.absences TO 'rol_auditor';
GRANT SELECT ON medicita_ips.insurers TO 'rol_auditor';
GRANT SELECT ON medicita_ips.plans TO 'rol_auditor';
GRANT SELECT ON medicita_ips.affiliations TO 'rol_auditor';
GRANT SELECT ON medicita_ips.appointment_types TO 'rol_auditor';
GRANT SELECT ON medicita_ips.cancel_reasons TO 'rol_auditor';
GRANT SELECT ON medicita_ips.appointments TO 'rol_auditor';
GRANT SELECT ON medicita_ips.appointment_history TO 'rol_auditor';
GRANT SELECT ON medicita_ips.reminders TO 'rol_auditor';
GRANT SELECT ON medicita_ips.surveys TO 'rol_auditor';
GRANT SELECT ON medicita_ips.encounters TO 'rol_auditor';
GRANT SELECT ON medicita_ips.vital_signs TO 'rol_auditor';
GRANT SELECT ON medicita_ips.diagnoses TO 'rol_auditor';
GRANT SELECT ON medicita_ips.encounter_diagnoses TO 'rol_auditor';
GRANT SELECT ON medicita_ips.ingredients TO 'rol_auditor';
GRANT SELECT ON medicita_ips.medicines TO 'rol_auditor';
GRANT SELECT ON medicita_ips.allergies TO 'rol_auditor';
GRANT SELECT ON medicita_ips.prescriptions TO 'rol_auditor';
GRANT SELECT ON medicita_ips.prescription_items TO 'rol_auditor';
GRANT SELECT ON medicita_ips.lab_tests TO 'rol_auditor';
GRANT SELECT ON medicita_ips.lab_orders TO 'rol_auditor';
GRANT SELECT ON medicita_ips.lab_results TO 'rol_auditor';
GRANT SELECT ON medicita_ips.services TO 'rol_auditor';
GRANT SELECT ON medicita_ips.encounter_services TO 'rol_auditor';
GRANT SELECT ON medicita_ips.rates TO 'rol_auditor';
GRANT SELECT ON medicita_ips.invoices TO 'rol_auditor';
GRANT SELECT ON medicita_ips.invoice_lines TO 'rol_auditor';
GRANT SELECT ON medicita_ips.payments TO 'rol_auditor';
GRANT SELECT ON medicita_ips.monthly_production TO 'rol_auditor';
GRANT ALL PRIVILEGES ON medicita_ips.* TO 'rol_admin_bd';

SHOW GRANTS FOR 'mc_recepcion'@'localhost' USING 'rol_recepcion';
-- Nueva conexión: 'mc_recepcion'@'localhost'. Ejecute las dos pruebas como ese usuario.
-- SELECT COUNT(*) FROM patients;
-- ⚠️ ESPERADO: ERROR 1142 privilegio denegado
-- SELECT * FROM vital_signs;

SHOW GRANTS FOR 'mc_medico_rm1'@'localhost' USING 'rol_medico';
-- Nueva conexión: 'mc_medico_rm1'@'localhost'. Ejecute las dos pruebas como ese usuario.
-- SELECT * FROM my_agenda;
-- ⚠️ ESPERADO: ERROR 1142 privilegio denegado
-- SELECT * FROM invoices;

SHOW GRANTS FOR 'mc_facturacion'@'localhost' USING 'rol_facturacion';
-- Nueva conexión: 'mc_facturacion'@'localhost'. Ejecute las dos pruebas como ese usuario.
-- SELECT * FROM rates LIMIT 1;
-- ⚠️ ESPERADO: ERROR 1142 privilegio denegado
-- UPDATE invoices SET status='PAGADA' WHERE id=4;

SHOW GRANTS FOR 'mc_auditor'@'localhost' USING 'rol_auditor';
-- Nueva conexión: 'mc_auditor'@'localhost'. Ejecute las dos pruebas como ese usuario.
-- SELECT first_name FROM patients LIMIT 1;
-- ⚠️ ESPERADO: ERROR 1143 privilegio denegado
-- SELECT document_number FROM patients;

SHOW GRANTS FOR 'mc_admin_bd'@'localhost' USING 'rol_admin_bd';
-- Nueva conexión: 'mc_admin_bd'@'localhost'. Ejecute las dos pruebas como ese usuario.
-- SELECT COUNT(*) FROM doctors;
-- ⚠️ ESPERADO: ERROR 1142 privilegio denegado
-- SELECT * FROM mysql.user;

-- Limpieza opcional al terminar TODA la evaluación, desde la conexión administradora.
-- DROP USER IF EXISTS 'mc_recepcion'@'localhost';
-- DROP ROLE IF EXISTS 'rol_recepcion';
-- DROP USER IF EXISTS 'mc_medico_rm1'@'localhost';
-- DROP ROLE IF EXISTS 'rol_medico';
-- DROP USER IF EXISTS 'mc_facturacion'@'localhost';
-- DROP ROLE IF EXISTS 'rol_facturacion';
-- DROP USER IF EXISTS 'mc_auditor'@'localhost';
-- DROP ROLE IF EXISTS 'rol_auditor';
-- DROP USER IF EXISTS 'mc_admin_bd'@'localhost';
-- DROP ROLE IF EXISTS 'rol_admin_bd';
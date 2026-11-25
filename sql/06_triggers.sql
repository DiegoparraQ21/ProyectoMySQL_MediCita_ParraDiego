USE medicita_ips;

DROP TRIGGER IF EXISTS trg_vital_signs_before_insert;
DELIMITER $$
CREATE TRIGGER trg_vital_signs_before_insert BEFORE INSERT ON vital_signs FOR EACH ROW
BEGIN
    IF NEW.systolic NOT BETWEEN 60 AND 260 OR NEW.diastolic NOT BETWEEN 30 AND 160 OR NEW.diastolic>=NEW.systolic OR NEW.heart_rate NOT BETWEEN 20 AND 250 OR NEW.temperature NOT BETWEEN 30 AND 45 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Signos vitales fuera del rango admitido';
    END IF;
END$$
DELIMITER ;
START TRANSACTION;
INSERT INTO vital_signs(encounter_id,systolic,diastolic,heart_rate,temperature,weight_kg,height_cm) VALUES(1,120,75,70,36.8,70,170);
ROLLBACK;
-- ⚠️ ESPERADO: ERROR 1644 sistólica fuera de rango
-- INSERT INTO vital_signs(encounter_id,systolic,diastolic,heart_rate,temperature,weight_kg,height_cm) VALUES(1,1200,75,70,36.8,70,170);

DROP TRIGGER IF EXISTS trg_invoices_before_delete;
DELIMITER $$
CREATE TRIGGER trg_invoices_before_delete BEFORE DELETE ON invoices FOR EACH ROW
SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Las facturas no se borran: anúlela.'$$
DELIMITER ;
SELECT id,status FROM invoices WHERE id=4;
-- ⚠️ ESPERADO: ERROR 1644 factura protegida
-- DELETE FROM invoices WHERE id=4;

DROP TRIGGER IF EXISTS trg_appointments_after_update;
DELIMITER $$
CREATE TRIGGER trg_appointments_after_update AFTER UPDATE ON appointments FOR EACH ROW
BEGIN
    IF NEW.status<>OLD.status THEN
        INSERT INTO appointment_history(appointment_id,old_status,new_status,changed_at,responsible)
        VALUES(NEW.id,OLD.status,NEW.status,NEW.changed_at,NEW.responsible);
    END IF;
END$$
DELIMITER ;
START TRANSACTION;
CALL sp_cancelar_cita(61,1,'Recepción','2026-11-30 12:00');
SELECT * FROM appointment_history WHERE appointment_id=61;
ROLLBACK;

DROP TRIGGER IF EXISTS trg_payments_after_insert;
DELIMITER $$
CREATE TRIGGER trg_payments_after_insert AFTER INSERT ON payments FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_paid DECIMAL(12,2);
    DECLARE v_status VARCHAR(20);
    SELECT total,status INTO v_total,v_status FROM invoices WHERE id=NEW.invoice_id FOR UPDATE;
    SELECT SUM(amount) INTO v_paid FROM payments WHERE invoice_id=NEW.invoice_id;
    IF v_status='ANULADA' OR v_paid>v_total THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Factura anulada o abono superior al saldo'; END IF;
    UPDATE invoices SET status=IF(v_paid=v_total,'PAGADA','PARCIAL') WHERE id=NEW.invoice_id;
END$$
DELIMITER ;
START TRANSACTION;
SELECT status,fn_saldo_factura(4) saldo_antes FROM invoices WHERE id=4;
INSERT INTO payments(invoice_id,paid_on,amount,method) VALUES(4,'2026-11-30',7000,'PSE');
SELECT status,fn_saldo_factura(4) saldo_despues FROM invoices WHERE id=4;
ROLLBACK;
-- ⚠️ ESPERADO: ERROR 1644 factura anulada
-- INSERT INTO payments(invoice_id,paid_on,amount,method) VALUES(3,'2026-11-30',1,'PSE');

DROP TRIGGER IF EXISTS trg_prescription_items_before_insert;
DELIMITER $$
CREATE TRIGGER trg_prescription_items_before_insert BEFORE INSERT ON prescription_items FOR EACH ROW
BEGIN
    IF EXISTS(SELECT 1 FROM prescriptions f JOIN encounters e ON e.id=f.encounter_id JOIN appointments a ON a.id=e.appointment_id JOIN allergies x ON x.patient_id=a.patient_id JOIN medicines m ON m.ingredient_id=x.ingredient_id WHERE f.id=NEW.prescription_id AND m.id=NEW.medicine_id) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='El paciente es alérgico al principio activo';
    END IF;
END$$
DELIMITER ;
START TRANSACTION;
INSERT INTO prescription_items(prescription_id,medicine_id,dose,frequency,days) VALUES(1,2,'1 unidad','Al día',3);
ROLLBACK;
-- ⚠️ ESPERADO: ERROR 1644 principio activo alérgeno
-- INSERT INTO prescription_items(prescription_id,medicine_id,dose,frequency,days) VALUES(1,1,'1 unidad','Al día',3);

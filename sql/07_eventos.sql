USE medicita_ips;
-- En el servidor de práctica debe aparecer ON. Si está OFF, el administrador puede ejecutar SET GLOBAL event_scheduler=ON.
SHOW VARIABLES LIKE 'event_scheduler';
DROP EVENT IF EXISTS evt_marcar_inasistencias_diario;
DELIMITER $$
CREATE EVENT evt_marcar_inasistencias_diario ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND ON COMPLETION PRESERVE DO
UPDATE appointments SET status='NO_ASISTIO',responsible='Evento diario',changed_at='2026-11-30 00:00' WHERE id>0 AND starts_at<'2026-11-30' AND status IN ('PROGRAMADA','CONFIRMADA')$$
DELIMITER ;
SELECT SLEEP(4);
SELECT * FROM appointment_history WHERE responsible='Evento diario';
ALTER EVENT evt_marcar_inasistencias_diario DISABLE;

DROP EVENT IF EXISTS evt_generar_recordatorios_diario;
DELIMITER $$
CREATE EVENT evt_generar_recordatorios_diario ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND ON COMPLETION PRESERVE DO
INSERT INTO reminders(appointment_id,channel,status,sent_at)
SELECT a.id,'SMS','PENDIENTE',NULL FROM appointments a WHERE a.starts_at>='2026-12-01' AND a.starts_at<'2026-12-02' AND a.status IN ('PROGRAMADA','CONFIRMADA') AND NOT EXISTS(SELECT 1 FROM reminders r WHERE r.appointment_id=a.id)$$
DELIMITER ;
SELECT SLEEP(4);
SELECT * FROM reminders WHERE status='PENDIENTE';
ALTER EVENT evt_generar_recordatorios_diario DISABLE;

DROP EVENT IF EXISTS evt_vencer_afiliaciones_diario;
DELIMITER $$
CREATE EVENT evt_vencer_afiliaciones_diario ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND ON COMPLETION PRESERVE DO
UPDATE affiliations SET active=0 WHERE id>0 AND active AND ends_on<'2026-11-30'$$
DELIMITER ;
SELECT SLEEP(4);
SELECT id,ends_on,active FROM affiliations WHERE ends_on<'2026-11-30';
ALTER EVENT evt_vencer_afiliaciones_diario DISABLE;

DROP EVENT IF EXISTS evt_marcar_facturas_vencidas_diario;
DELIMITER $$
CREATE EVENT evt_marcar_facturas_vencidas_diario ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND ON COMPLETION PRESERVE DO
UPDATE invoices SET status='VENCIDA' WHERE id>0 AND status IN ('PENDIENTE','PARCIAL') AND issued_on<DATE_SUB('2026-11-30',INTERVAL 30 DAY)$$
DELIMITER ;
SELECT SLEEP(4);
SELECT id,issued_on,status FROM invoices WHERE status='VENCIDA';
ALTER EVENT evt_marcar_facturas_vencidas_diario DISABLE;

DROP EVENT IF EXISTS evt_resumen_produccion_mensual;
DELIMITER $$
CREATE EVENT evt_resumen_produccion_mensual ON SCHEDULE AT CURRENT_TIMESTAMP + INTERVAL 2 SECOND ON COMPLETION PRESERVE DO
INSERT INTO monthly_production(doctor_id,month_start,encounter_count,billed)
SELECT d.id,'2026-11-01',COUNT(e.id),COALESCE(SUM(IF(i.status='ANULADA',0,i.total)),0)
FROM doctors d LEFT JOIN appointments a ON a.doctor_id=d.id LEFT JOIN encounters e ON e.appointment_id=a.id AND e.seen_at>='2026-11-01' AND e.seen_at<'2026-12-01' LEFT JOIN invoices i ON i.encounter_id=e.id GROUP BY d.id
ON DUPLICATE KEY UPDATE encounter_count=VALUES(encounter_count),billed=VALUES(billed)$$
DELIMITER ;
SELECT SLEEP(4);
SELECT * FROM monthly_production WHERE month_start='2026-11-01' ORDER BY doctor_id;
ALTER EVENT evt_resumen_produccion_mensual DISABLE;

USE medicita_ips;

DROP FUNCTION IF EXISTS fn_edad;
DELIMITER $$
CREATE FUNCTION fn_edad(p_fecha_nacimiento DATE,p_fecha_ref DATE) RETURNS INT DETERMINISTIC NO SQL
RETURN TIMESTAMPDIFF(YEAR,p_fecha_nacimiento,p_fecha_ref)$$
DELIMITER ;
SELECT fn_edad('2000-12-01','2026-11-30'); -- 25

DROP FUNCTION IF EXISTS fn_imc;
DELIMITER $$
CREATE FUNCTION fn_imc(p_peso_kg DECIMAL(8,2),p_talla_cm DECIMAL(8,2)) RETURNS DECIMAL(8,2) DETERMINISTIC NO SQL
RETURN ROUND(p_peso_kg/NULLIF(POW(p_talla_cm/100,2),0),2)$$
DELIMITER ;
SELECT fn_imc(70,170),fn_imc(70,0); -- 24.22 y NULL

DROP FUNCTION IF EXISTS fn_tarifa_vigente;
DELIMITER $$
CREATE FUNCTION fn_tarifa_vigente(p_servicio BIGINT,p_plan BIGINT,p_fecha DATE) RETURNS DECIMAL(12,2) NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_price DECIMAL(12,2);
    SELECT MAX(price) INTO v_price FROM rates WHERE service_id=p_servicio AND plan_id=p_plan AND starts_on<=p_fecha AND (ends_on IS NULL OR ends_on>=p_fecha);
    IF v_price IS NULL THEN SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT='Sin tarifa vigente para el servicio y plan'; END IF;
    RETURN v_price;
END$$
DELIMITER ;
SELECT fn_tarifa_vigente(1,1,'2026-11-01');
-- ⚠️ ESPERADO: ERROR 1644 sin tarifa
-- SELECT fn_tarifa_vigente(1,1,'2025-01-01');

DROP FUNCTION IF EXISTS fn_saldo_factura;
DELIMITER $$
CREATE FUNCTION fn_saldo_factura(p_factura BIGINT) RETURNS DECIMAL(12,2) NOT DETERMINISTIC READS SQL DATA
RETURN (SELECT IF(i.status='ANULADA',0,i.total-COALESCE((SELECT SUM(amount) FROM payments WHERE invoice_id=i.id),0)) FROM invoices i WHERE i.id=p_factura)$$
DELIMITER ;
SELECT fn_saldo_factura(1),fn_saldo_factura(3);

DROP FUNCTION IF EXISTS fn_medico_disponible;
DELIMITER $$
CREATE FUNCTION fn_medico_disponible(p_medico BIGINT,p_inicio DATETIME,p_duracion_min INT) RETURNS TINYINT NOT DETERMINISTIC READS SQL DATA
BEGIN
    DECLARE v_end DATETIME;
    SET v_end=DATE_ADD(p_inicio,INTERVAL p_duracion_min MINUTE);
    RETURN p_duracion_min>0 AND DATE(p_inicio)=DATE(v_end)
      AND EXISTS (SELECT 1 FROM schedules WHERE doctor_id=p_medico AND weekday=WEEKDAY(p_inicio) AND starts_at<=TIME(p_inicio) AND ends_at>=TIME(v_end))
      AND NOT EXISTS (SELECT 1 FROM absences WHERE doctor_id=p_medico AND DATE(p_inicio) BETWEEN starts_on AND ends_on)
      AND NOT EXISTS (SELECT 1 FROM appointments WHERE doctor_id=p_medico AND status<>'CANCELADA' AND starts_at<v_end AND ends_at>p_inicio);
END$$
DELIMITER ;
SELECT fn_medico_disponible(1,'2026-12-01 09:00',20),fn_medico_disponible(1,'2026-12-01 08:00',20);

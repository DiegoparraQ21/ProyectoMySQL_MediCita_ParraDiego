USE medicita_ips;
SET @corte=DATE('2026-11-30');

-- 1. Pacientes mayores · filtro y orden
SELECT document_type,document_number,CONCAT_WS(' ',first_name,last_name) full_name,birth_date
FROM patients
WHERE birth_date<'1960-01-01'
ORDER BY birth_date,id;

-- 2. Médicos activos · filtro
SELECT last_name,first_name,registration,email
FROM doctors
WHERE active
ORDER BY last_name,first_name;

-- 3. Primera semana de diciembre · intervalo semiabierto
SELECT *
FROM appointments
WHERE starts_at>='2026-12-01' AND starts_at<'2026-12-08'
ORDER BY starts_at,id;

-- 4. Exámenes en mg/dL · filtro
SELECT name,unit,ref_min,ref_max
FROM lab_tests
WHERE unit='mg/dL';

-- 5. Frecuencia de cada estado · agrupación
SELECT status,COUNT(*) citas
FROM appointments
GROUP BY status
ORDER BY citas DESC,status;

-- 6. Facturas de noviembre · rango y orden
SELECT id,issued_on,total
FROM invoices
WHERE issued_on>='2026-11-01' AND issued_on<'2026-12-01' AND total>150000
ORDER BY total DESC,id;

-- 7. Pacientes sin correo · IS NULL
SELECT id,first_name,last_name
FROM patients
WHERE email IS NULL;

-- 8. Cinco tarifas particulares más altas · una tabla, plan PARTICULAR identificado en la carga
SELECT service_id,price
FROM rates
WHERE plan_id=4 AND starts_on<=@corte AND (ends_on IS NULL OR ends_on>=@corte)
ORDER BY price DESC,service_id LIMIT 5;

-- 9. Agenda del 1 de diciembre · JOIN
SELECT TIME(a.starts_at) hora,CONCAT_WS(' ',p.first_name,p.last_name) paciente,CONCAT_WS(' ',d.first_name,d.last_name) medico,s.name especialidad,r.code consultorio,b.name sede
FROM appointments a
JOIN patients p ON p.id=a.patient_id
JOIN doctors d ON d.id=a.doctor_id
JOIN specialties s ON s.id=a.specialty_id
JOIN rooms r ON r.id=a.room_id
JOIN sites b ON b.id=r.site_id
WHERE a.starts_at>='2026-12-01' AND a.starts_at<'2026-12-02'
ORDER BY a.starts_at,a.id;

-- 10. Afiliación vigente · JOIN por fechas
SELECT p.id,p.first_name,p.last_name,i.name aseguradora,l.name plan,f.starts_on,f.ends_on
FROM patients p
JOIN affiliations f ON f.patient_id=p.id
JOIN insurers i ON i.id=f.insurer_id
JOIN plans l ON l.id=f.plan_id
WHERE f.starts_on<=@corte AND (f.ends_on IS NULL OR f.ends_on>=@corte);

-- 11. Combinaciones de médico, especialidad y sede · dos puentes
SELECT d.id,d.last_name,s.name especialidad,b.name sede
FROM doctors d
JOIN doctor_specialties x ON x.doctor_id=d.id
JOIN specialties s ON s.id=x.specialty_id
JOIN doctor_sites y ON y.doctor_id=d.id
JOIN sites b ON b.id=y.site_id;

-- 12. Diagnósticos principales de noviembre · JOIN
SELECT DATE(e.seen_at) fecha,p.last_name paciente,d.last_name medico,g.code,g.name
FROM encounters e
JOIN appointments a ON a.id=e.appointment_id
JOIN patients p ON p.id=a.patient_id
JOIN doctors d ON d.id=a.doctor_id
JOIN encounter_diagnoses x ON x.encounter_id=e.id AND x.is_primary
JOIN diagnoses g ON g.id=x.diagnosis_id
WHERE e.seen_at>='2026-11-01' AND e.seen_at<'2026-12-01';

-- 13. Detalle de fórmulas · JOIN
SELECT f.issued_on,p.last_name paciente,d.last_name medico,m.name medicamento,g.name principio_activo,x.dose,x.frequency,x.days
FROM prescriptions f
JOIN encounters e ON e.id=f.encounter_id
JOIN appointments a ON a.id=e.appointment_id
JOIN patients p ON p.id=a.patient_id
JOIN doctors d ON d.id=a.doctor_id
JOIN prescription_items x ON x.prescription_id=f.id
JOIN medicines m ON m.id=x.medicine_id
JOIN ingredients g ON g.id=m.ingredient_id;

-- 14. Exámenes fuera de rango · JOIN y comparación
SELECT p.last_name paciente,t.name examen,x.result_value,t.unit,t.ref_min,t.ref_max
FROM lab_results x
JOIN lab_tests t ON t.id=x.test_id
JOIN lab_orders o ON o.id=x.order_id
JOIN encounters e ON e.id=o.encounter_id
JOIN appointments a ON a.id=e.appointment_id
JOIN patients p ON p.id=a.patient_id
WHERE x.result_value NOT BETWEEN t.ref_min AND t.ref_max;

-- 15. Cancelaciones · historial del cambio
SELECT a.id,r.name motivo,h.responsible,h.changed_at
FROM appointments a
JOIN cancel_reasons r ON r.id=a.cancel_reason_id
JOIN appointment_history h ON h.appointment_id=a.id AND h.new_status='CANCELADA';

-- 16. Producción por especialidad y mes · HAVING
SELECT s.name,DATE_FORMAT(e.seen_at,'%Y-%m') mes,COUNT(*) atenciones
FROM encounters e
JOIN appointments a ON a.id=e.appointment_id
JOIN specialties s ON s.id=a.specialty_id
GROUP BY s.id,mes
HAVING COUNT(*)>=3;

-- 17. Médicos activos sin citas en diciembre · LEFT JOIN
SELECT d.id,d.last_name
FROM doctors d
LEFT JOIN appointments a ON a.doctor_id=d.id AND a.starts_at>='2026-12-01' AND a.starts_at<'2027-01-01'
WHERE d.active AND a.id IS NULL;

-- 18. Inasistencia por sede · agregación con canceladas en el denominador
SELECT s.name,ROUND(100*SUM(a.status='NO_ASISTIO')/COUNT(*),2) porcentaje
FROM sites s
JOIN rooms r ON r.site_id=s.id
JOIN appointments a ON a.room_id=r.id
WHERE a.starts_at<@corte
GROUP BY s.id
ORDER BY porcentaje DESC,s.name;

-- 19. Cartera por aseguradora · sumar abonos por factura antes del JOIN
SELECT s.name,COALESCE(SUM(i.total),0) facturado,COALESCE(SUM(p.abonos),0) abonado,COALESCE(SUM(i.total-COALESCE(p.abonos,0)),0) saldo
FROM insurers s
LEFT JOIN invoices i ON i.insurer_id=s.id AND i.status<>'ANULADA'
LEFT JOIN (SELECT invoice_id,SUM(amount) abonos
FROM payments
GROUP BY invoice_id) p ON p.invoice_id=i.id
GROUP BY s.id;

-- 20. Satisfacción por médico · HAVING
SELECT d.last_name,ROUND(AVG(s.rating),2) promedio,COUNT(*) encuestas
FROM surveys s
JOIN appointments a ON a.id=s.appointment_id
JOIN doctors d ON d.id=a.doctor_id
GROUP BY d.id
HAVING COUNT(*)>=2
ORDER BY promedio DESC,d.id;

-- 21. Pacientes por encima de la media · subconsulta y media incluyendo ceros
WITH counts AS (SELECT p.id,p.last_name,COUNT(a.id) citas
FROM patients p
LEFT JOIN appointments a ON a.patient_id=p.id
GROUP BY p.id) SELECT *
FROM counts
WHERE citas>(SELECT AVG(citas)
FROM counts);

-- 22. Médicos del paciente más atendido · máximo con empates
WITH counts AS (SELECT a.patient_id,COUNT(*) total
FROM encounters e
JOIN appointments a ON a.id=e.appointment_id
GROUP BY a.patient_id) SELECT DISTINCT d.id,d.last_name
FROM doctors d
JOIN appointments a ON a.doctor_id=d.id
JOIN encounters e ON e.appointment_id=a.id
WHERE a.patient_id IN (SELECT patient_id
FROM counts
WHERE total=(SELECT MAX(total)
FROM counts));

-- 23. Consultorios sin citas · NOT EXISTS
SELECT r.id,r.code
FROM rooms r
WHERE NOT EXISTS (SELECT 1
FROM appointments a
WHERE a.room_id=r.id);

-- 24. Pacientes alérgicos con fórmula · EXISTS
SELECT p.id,p.last_name
FROM patients p
WHERE EXISTS (SELECT 1
FROM allergies x
WHERE x.patient_id=p.id) AND EXISTS (SELECT 1
FROM prescriptions f
JOIN encounters e ON e.id=f.encounter_id
JOIN appointments a ON a.id=e.appointment_id
WHERE a.patient_id=p.id);

-- 25. Mayor producción por especialidad · máximo correlacionado con empates
WITH counts AS (SELECT a.specialty_id,a.doctor_id,COUNT(*) total
FROM appointments a
JOIN encounters e ON e.appointment_id=a.id
GROUP BY a.specialty_id,a.doctor_id) SELECT s.name,d.last_name,c.total
FROM counts c
JOIN specialties s ON s.id=c.specialty_id
JOIN doctors d ON d.id=c.doctor_id
WHERE c.total=(SELECT MAX(z.total)
FROM counts z
WHERE z.specialty_id=c.specialty_id);

-- 26. Facturas sobre el promedio de su aseguradora · correlacionada
SELECT i.id,i.insurer_id,i.total
FROM invoices i
WHERE i.total>(SELECT AVG(z.total)
FROM invoices z
WHERE z.insurer_id=i.insurer_id);

-- 27. Participación de cada sede en noviembre · subconsulta en FROM y ventana para el total general
SELECT name,billed,ROUND(100*billed/NULLIF(SUM(billed) OVER(),0),2) participacion
FROM (SELECT s.id,s.name,SUM(IF(i.status='ANULADA',0,i.total)) billed
FROM invoices i
JOIN encounters e ON e.id=i.encounter_id
JOIN appointments a ON a.id=e.appointment_id
JOIN rooms r ON r.id=a.room_id
JOIN sites s ON s.id=r.site_id
WHERE i.issued_on>='2026-11-01' AND i.issued_on<'2026-12-01'
GROUP BY s.id) production;

-- 28. Última cita al corte · subconsulta agrupada
SELECT p.id,p.last_name,z.ultima,DATEDIFF(@corte,z.ultima) dias
FROM patients p
JOIN (SELECT patient_id,MAX(starts_at) ultima
FROM appointments
WHERE starts_at<DATE_ADD(@corte,INTERVAL 1 DAY)
GROUP BY patient_id) z ON z.patient_id=p.id;

-- 29. Hipertensos con última sistólica elevada · EXISTS y última toma
WITH readings AS (SELECT a.patient_id,v.systolic,ROW_NUMBER() OVER(PARTITION BY a.patient_id
ORDER BY e.seen_at DESC,v.id DESC) pos
FROM vital_signs v
JOIN encounters e ON e.id=v.encounter_id
JOIN appointments a ON a.id=e.appointment_id) SELECT p.id,p.last_name,r.systolic
FROM patients p
JOIN readings r ON r.patient_id=p.id AND r.pos=1
WHERE r.systolic>=140 AND EXISTS (SELECT 1
FROM encounter_diagnoses x
JOIN diagnoses g ON g.id=x.diagnosis_id
JOIN encounters e ON e.id=x.encounter_id
JOIN appointments a ON a.id=e.appointment_id
WHERE g.code='I10' AND a.patient_id=p.id);

-- 30. Tres diagnósticos por sede · subconsulta ordenada con ROW_NUMBER para desempatar por código
WITH counts AS (SELECT s.name sede,g.code,COUNT(*) veces
FROM encounter_diagnoses x
JOIN diagnoses g ON g.id=x.diagnosis_id
JOIN encounters e ON e.id=x.encounter_id
JOIN appointments a ON a.id=e.appointment_id
JOIN rooms r ON r.id=a.room_id
JOIN sites s ON s.id=r.site_id
GROUP BY s.id,g.id) SELECT *
FROM (SELECT counts.*,ROW_NUMBER() OVER(PARTITION BY sede
ORDER BY veces DESC,code) posicion
FROM counts) ranked
WHERE posicion<=3
ORDER BY sede,posicion;
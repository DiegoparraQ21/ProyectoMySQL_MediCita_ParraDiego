# MediCita IPS

En este proyecto armé la base de datos de MediCita IPS. Separé la información de los pacientes, las citas, las atenciones y la facturación para poder consultar cada parte y relacionarla con las demás. En la carpeta sql están los ocho scripts numerados en el orden en que se ejecutan.

## Reglas corroboradas

| Regla | ¿Se confirma? | Evidencia | Corrección o implementación |
|---|---|---|---|
| RP-01 Identidad | Sí | Hernán | El tipo y el número forman una combinación única. |
| RP-02 Teléfono único | No | Hernán | Se guardan varios teléfonos y uno principal. |
| RP-03 Especialidad única | No | Dra. Ortiz | Un médico puede tener varias especialidades. |
| RP-04 Varias sedes | Sí | Dra. Ortiz | Se asignan independientemente de la especialidad. |
| RP-05 Duración de cita | Sí | Hernán | El tipo determina la duración. |
| RP-06 Cruces de médico | Sí | Hernán | Se validan también los cruces del consultorio. |
| RP-07 Horario y novedades | Sí | Dra. Ortiz y Hernán | Todo el intervalo debe caber en el horario y quedar fuera de la novedad. |
| RP-08 Cancelación libre | No | Hernán | Se exige un motivo del catálogo. |
| RP-09 Historial | Sí | Hernán | Guarda ambos estados, fecha y responsable. |
| RP-10 Varias afiliaciones vigentes | No | Hernán | Se conserva el historial y solo una afiliación activa. |
| RP-11 Diagnósticos | Sí | Dra. Ortiz | Uno o más por atención y uno principal. |
| RP-12 Alergias | Sí | Dra. Ortiz | Se comprueba el principio activo del medicamento. |
| RP-13 Precio único | No | Liliana | El precio depende del servicio, plan y fecha de atención. |
| RP-14 Borrar factura | No | Liliana | Se anula con motivo y se conserva para auditoría. |
| RP-15 Factura pagada | Sí | Liliana | La suma de abonos completa el total. |
| Encuesta y recordatorios | Sí | Hernán | Una encuesta por cita atendida, de 1 a 5, y un recordatorio previo con estado de envío. |
| Laboratorio y signos | Sí | Dra. Ortiz | Validar signos y contrastar resultados con el rango de cada examen. |
| Precio histórico y copago | Sí | Liliana | El renglón conserva el precio y la factura guarda la parte del paciente. |
| Cartera y producción | Sí | Liliana | Vencer pagos pendientes después de 30 días y resumir producción mensual. |

## Normalización

1. **1FN.** Un paciente puede tener varios teléfonos. Cada número ocupa una fila en phones.
2. **2FN.** En el par médico–especialidad, el correo depende solo del médico. Se guarda en doctors y doctor_specialties conserva el par único.
3. **3FN.** El consultorio determina la sede y la sede determina su ciudad. La ciudad se consulta desde sites.
4. **4FN.** Un médico con dos especialidades y dos sedes requeriría cuatro combinaciones en una tabla triple. doctor_sites y doctor_specialties representan por separado dos hechos independientes. La consulta 11 reconstruye las combinaciones.

## Integridad y objetos

| Regla | Protección |
|---|---|
| Una fila principal como máximo | Claves únicas sobre columnas generadas en teléfonos y diagnósticos. El procedimiento de registro crea el teléfono principal. |
| Disponibilidad y consultorio | fn_medico_disponible y sp_agendar_cita validan el intervalo completo, ausencias, sede, especialidad y ocupación. |
| Cancelación e historial | sp_cancelar_cita y trg_appointments_after_update. |
| Encuesta solo de cita atendida | Clave foránea compuesta con estado ATENDIDA y clave única de cita. |
| Alergias y signos | Triggers de prescription_items y vital_signs. |
| Factura completa, tarifa del día | sp_facturar_atencion usa una transacción y copia el precio a invoice_lines. |
| Abonos, vencimiento, anulación | Trigger de payments, evento de vencimiento y sp_anular_factura. El trigger de invoices impide borrar. |
| Afiliación vigente | Índice que admite una sola afiliación marcada activa y evento de vencimiento. |

Al mantener tarifas y afiliaciones históricas se deben revisar intervalos solapados. Al cerrar una atención se debe comprobar la existencia de al menos un diagnóstico principal: la clave única protege el máximo. Se conservan las cuatro sedes y los cuatro planes definidos por el caso. Se eligieron porcentajes de copago e importes de práctica. El modelo tiene 39 tablas.

## Funciones y permisos

fn_edad y fn_imc son DETERMINISTIC y NO SQL porque calculan usando sus parámetros. fn_tarifa_vigente, fn_saldo_factura y fn_medico_disponible son NOT DETERMINISTIC y READS SQL DATA porque los cambios en tarifas, abonos o agenda pueden cambiar los resultados.

Recepción registra pacientes, agenda y cancela mediante procedimientos. El médico consulta su agenda y registra información clínica. Facturación consulta tarifas, factura y anula mediante procedimientos y registra abonos. El auditor lee información sin el documento ni los contactos de pacientes. El administrador tiene permisos sobre medicita_ips. En el archivo 08 están los usuarios, permisos, SHOW GRANTS y pruebas individuales. En la ejecución de prueba se obtuvo 1142 para los accesos denegados de recepción, médico, facturación y administrador, y 1143 para la lectura de la columna de documento por el auditor.

## Diagramas

![Modelo hecho a mano](diagramas/00_diagrama_er.jpg)

![Ingeniería inversa](diagramas/00_diagrama_logico.png)


## Evidencias

![Agenda](evidencias/01_agenda.png)

![Laboratorio](evidencias/02_laboratorio.png)

![Diagnósticos](evidencias/03_diagnosticos.png)

![Reporte de producción](evidencias/04_procedimiento.png)

![Abono y actualización del saldo](evidencias/05_trigger.png)

![Resumen mensual](evidencias/06_evento.png)

## Conclusiones

Separar sedes y especialidades evita repetir asignaciones. El precio copiado en la factura conserva el valor histórico aunque cambien las tarifas. El historial registra quién modificó una cita y los permisos delimitan qué información puede consultar cada área.

Probé un abono de $7.000 en la factura 4. El trigger cambió el estado de PENDIENTE a PARCIAL y el saldo bajó de $312.000 a $305.000
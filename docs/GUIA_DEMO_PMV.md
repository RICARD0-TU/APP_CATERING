# Guía de demostración - PMV Catering Operativa

## Objetivo del sistema

El sistema permite gestionar la operación de eventos de catering desde la creación del evento hasta su cierre operativo.

El evento es el núcleo del sistema. Desde cada evento se conectan:

- Cliente
- Staff asignado
- Cocina
- Logística
- Inventario
- Checklist
- Incidencias
- Pagos
- Costos
- Rentabilidad
- Cierre operativo

---

# Flujo recomendado para la exposición

## 1. Iniciar sesión como administrador

Correo:
admin@catering.com

Contraseña:
Admin12345

Mostrar:
- Panel administrador
- Reportes administrativos
- Gestión de eventos
- Proveedores externos
- Personal temporal
- Consulta DNI/RUC

---

## 2. Mostrar reportes administrativos

Ruta:
Panel administrador > Reportes administrativos

Explicar:
- Total de eventos
- Eventos activos y cerrados
- Incidencias abiertas
- Proveedores verificados
- Personal temporal verificado
- Ingresos netos
- Utilidad estimada
- Margen global
- Rentabilidad por evento

---

## 3. Crear o abrir un evento

Ruta:
Panel administrador > Gestionar eventos

Mostrar:
- Lista de eventos
- Detalle del evento
- Cambio de estado
- Edición del evento
- Auditoría del evento

---

## 4. Asignar staff

En el detalle del evento:

Mostrar:
- Asignación de mozos o bartenders
- Función asignada
- Pago acordado
- Horarios
- Estado de asignación

---

## 5. Asignar cocina

En el detalle del evento:

Mostrar:
- Responsable de cocina
- Menú
- Restricciones alimentarias
- Estado de producción

---

## 6. Checklist operativo

En el detalle del evento:

Mostrar:
- Tareas por rol
- Tareas obligatorias
- Tareas críticas
- Cambio de estado de tareas
- Validación para cierre

---

## 7. Incidencias

En el detalle del evento o desde staff/cocina:

Mostrar:
- Registro de incidencia
- Tipo
- Prioridad
- Descripción
- Estado
- Foto local como evidencia en modo PMV

Nota:
En este PMV Spark no se usa Firebase Storage. Las fotos quedan guardadas localmente en el dispositivo.

---

## 8. Logística

En el detalle del evento:

Mostrar:
- Vehículo
- Placa
- Conductor
- Teléfono
- Estado logístico
- Apertura de ruta en Google Maps

---

## 9. Inventario

En el detalle del evento:

Mostrar:
- Ítems planificados
- Cantidad cargada
- Cantidad retornada
- Estado del ítem
- Costo unitario
- Pérdidas o faltantes

---

## 10. Pagos

En el detalle del evento:

Mostrar:
- Adelanto
- Saldo
- Adicionales
- Devoluciones
- Estados de pago
- Resumen financiero

---

## 11. Costos y rentabilidad

En el detalle del evento:

Mostrar:
- Registro de costos
- Costos por proveedor
- Costos logísticos
- Costos operativos
- Costo de staff
- Pérdidas de inventario
- Utilidad estimada
- Margen del evento

---

## 12. Proveedores externos

Ruta:
Panel administrador > Proveedores externos

Mostrar:
- Registro de proveedor
- RUC
- Razón social
- Rubro
- Contacto
- Estado de homologación
- Validación RUC simulada para PMV

---

## 13. Personal temporal

Ruta:
Panel administrador > Personal temporal

Mostrar:
- Registro de mozos, bartenders o apoyo
- DNI
- Nombres
- Función
- Tarifa base
- Consentimiento de tratamiento de datos
- Validación DNI simulada para PMV

---

## 14. Cierre operativo

En el detalle del evento:

Mostrar:
- Validación de tareas críticas
- Validación de incidencias abiertas
- Resumen de pagos
- Resumen de inventario
- Cierre del evento
- Cambio de estado a cerrado

---

# Conclusión de la demo

El sistema permite controlar la operación completa de un evento de catering, centralizando información operativa, financiera y de seguimiento para reducir errores, mejorar trazabilidad y apoyar la toma de decisiones.

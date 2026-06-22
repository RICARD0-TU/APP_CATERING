# Resumen final del PMV - Catering Operativa

## Nombre del proyecto

Catering Operativa

## Plataforma

Aplicación móvil Android desarrollada en Flutter con Firebase.

## Tecnologías usadas

- Flutter
- Dart
- Firebase Authentication
- Cloud Firestore
- Riverpod
- GoRouter
- Google Maps externo mediante URL
- Image Picker
- Geolocator
- Firebase Spark

## Alcance del PMV

El PMV permite gestionar la operación integral de eventos de catering.

## Módulos implementados

### 1. Autenticación y roles

- Login
- Logout
- Recuperación de contraseña
- Perfil de usuario desde Firestore
- Redirección por rol
- Bloqueo por usuario inactivo

### 2. Eventos

- Crear evento
- Listar eventos
- Ver detalle
- Editar evento
- Cambiar estado
- Eliminar evento
- Auditoría básica

### 3. Staff

- Asignación de personal staff
- Función por evento
- Horarios
- Pago acordado
- Mis eventos
- Hoja de ruta
- Check-in
- Check-out

### 4. Cocina

- Asignación de responsable de cocina
- Menú
- Restricciones
- Estado de producción
- Observaciones

### 5. Checklists

- Crear tareas
- Asignar por rol
- Prioridades
- Tareas obligatorias
- Tareas críticas
- Validación para cierre

### 6. Incidencias

- Registro de incidencias
- Tipo
- Prioridad
- Descripción
- Estado
- Evidencia fotográfica local

### 7. Logística

- Vehículo
- Placa
- Conductor
- Estado logístico
- Ruta en Google Maps

### 8. Inventario

- Registro de ítems
- Cantidad planificada
- Cantidad cargada
- Cantidad retornada
- Faltantes
- Pérdidas
- Costo unitario

### 9. Pagos

- Adelantos
- Saldos
- Adicionales
- Devoluciones
- Estados de pago
- Resumen financiero

### 10. Cierre operativo

- Validación de checklist crítico
- Validación de incidencias abiertas
- Resumen de inventario
- Resumen financiero
- Cierre del evento

### 11. Consulta DNI/RUC

- Consulta simulada para PMV
- Historial de validaciones
- Base preparada para integración real posterior

### 12. Proveedores externos

- Registro de proveedores
- RUC
- Razón social
- Rubro
- Contacto
- Homologación
- Validación RUC simulada

### 13. Personal temporal

- Registro de mozos, bartenders y apoyo eventual
- DNI
- Nombres
- Función
- Tarifa base
- Consentimiento de datos
- Validación DNI simulada

### 14. Costos y rentabilidad

- Costos por proveedor
- Costos logísticos
- Costos operativos
- Costos de staff
- Pérdidas de inventario
- Ingreso neto
- Utilidad estimada
- Margen

### 15. Reportes administrativos

- Eventos por estado
- Incidencias abiertas
- Proveedores verificados
- Personal temporal verificado
- Ingresos
- Costos
- Utilidad
- Rentabilidad por evento

## Limitaciones del PMV

- La consulta DNI/RUC está en modo simulado.
- Las fotos de incidencias se guardan localmente.
- No se usa Firebase Storage porque el proyecto está en Firebase Spark.
- No se usan Cloud Functions porque no se activó Blaze.
- La ruta se abre en Google Maps externo, no se calcula distancia/duración con Directions API.

## Próximas mejoras recomendadas

- Integrar API real DNI/RUC mediante backend externo.
- Agregar Firebase Storage en entorno de producción.
- Generar comprobantes o documentos PDF.
- Exportar reportes.
- Integrar Power BI.
- Agregar notificaciones push.
- Implementar firma digital de conformidad del cliente.
- Vincular proveedores directamente al evento como órdenes de servicio.

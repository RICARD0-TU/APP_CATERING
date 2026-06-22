# Checklist final PMV - Catering Operativa

## Compilación

- [ ] flutter pub get ejecuta correctamente.
- [ ] flutter analyze no muestra errores.
- [ ] flutter run ejecuta en Android.
- [ ] flutter build apk --release genera APK.

---

## Autenticación

- [ ] Admin inicia sesión.
- [ ] Cocina inicia sesión.
- [ ] Staff inicia sesión.
- [ ] Logout funciona.
- [ ] Usuario inactivo no debería operar.

---

## Administrador

- [ ] Ve panel administrador.
- [ ] Ve reportes administrativos.
- [ ] Gestiona eventos.
- [ ] Gestiona proveedores externos.
- [ ] Gestiona personal temporal.
- [ ] Consulta DNI/RUC.
- [ ] Registra pagos.
- [ ] Registra costos.
- [ ] Cierra eventos.

---

## Eventos

- [ ] Crear evento.
- [ ] Listar eventos.
- [ ] Abrir detalle.
- [ ] Editar evento.
- [ ] Cambiar estado.
- [ ] Ver auditoría.
- [ ] Eliminar evento.

---

## Staff

- [ ] Asignar staff a evento.
- [ ] Staff ve evento asignado.
- [ ] Staff ve hoja de ruta.
- [ ] Staff registra check-in.
- [ ] Staff registra check-out.
- [ ] Staff registra incidencia.

---

## Cocina

- [ ] Asignar responsable cocina.
- [ ] Cocina ve evento asignado.
- [ ] Cocina actualiza producción.
- [ ] Cocina ve checklist.
- [ ] Cocina registra incidencia.

---

## Checklist

- [ ] Crear tarea.
- [ ] Asignar tarea por rol.
- [ ] Completar tarea.
- [ ] Omitir tarea autorizada.
- [ ] Tarea crítica pendiente bloquea cierre.

---

## Incidencias

- [ ] Registrar incidencia.
- [ ] Cambiar estado de incidencia.
- [ ] Incidencia abierta bloquea cierre.
- [ ] Incidencia resuelta permite cierre.

---

## Logística

- [ ] Registrar vehículo.
- [ ] Registrar placa.
- [ ] Registrar conductor.
- [ ] Cambiar estado logístico.
- [ ] Abrir ruta en Google Maps.

---

## Inventario

- [ ] Crear ítem.
- [ ] Editar ítem.
- [ ] Registrar cantidad cargada.
- [ ] Registrar cantidad retornada.
- [ ] Marcar faltante.
- [ ] Marcar perdido.
- [ ] Pérdida afecta rentabilidad.

---

## Pagos

- [ ] Registrar adelanto.
- [ ] Registrar saldo.
- [ ] Registrar adicional.
- [ ] Registrar devolución.
- [ ] Confirmar pago.
- [ ] Anular pago.
- [ ] Resumen financiero calcula correctamente.

---

## Costos y rentabilidad

- [ ] Registrar costo de proveedor.
- [ ] Registrar costo logístico.
- [ ] Registrar costo operativo.
- [ ] Asociar proveedor a costo.
- [ ] Editar costo.
- [ ] Anular costo.
- [ ] Calcular ingreso neto.
- [ ] Calcular costo total.
- [ ] Calcular utilidad.
- [ ] Calcular margen.

---

## Proveedores

- [ ] Registrar proveedor.
- [ ] Validar RUC simulado.
- [ ] Editar proveedor.
- [ ] Eliminar proveedor.
- [ ] Cambiar estado de homologación.
- [ ] Buscar proveedor.

---

## Personal temporal

- [ ] Registrar personal temporal.
- [ ] Validar DNI simulado.
- [ ] Registrar consentimiento.
- [ ] Registrar tarifa base.
- [ ] Editar personal.
- [ ] Eliminar personal.
- [ ] Buscar personal.

---

## Reportes

- [ ] Ver eventos por estado.
- [ ] Ver incidencias abiertas por tipo.
- [ ] Ver proveedores verificados.
- [ ] Ver personal temporal verificado.
- [ ] Ver ingresos netos.
- [ ] Ver utilidad estimada.
- [ ] Ver rentabilidad por evento.

---

## Cierre operativo

- [ ] Evento con checklist crítico pendiente no cierra.
- [ ] Evento con incidencia abierta no cierra.
- [ ] Evento sin bloqueos cierra correctamente.
- [ ] Estado final del evento queda como cerrado.

---

## Reglas Firestore

- [ ] Admin puede operar módulos administrativos.
- [ ] Staff solo ve y actualiza lo necesario para sus eventos.
- [ ] Cocina solo ve y actualiza producción/checklist/incidencias.
- [ ] Proveedores solo admin.
- [ ] Personal temporal solo admin.
- [ ] Costos solo admin.
- [ ] Reportes solo admin desde la interfaz.

---

## APK

- [ ] APK generado.
- [ ] APK instalado en Android.
- [ ] Login probado desde APK.
- [ ] Flujo administrador probado desde APK.
- [ ] Flujo staff probado desde APK.
- [ ] Flujo cocina probado desde APK.

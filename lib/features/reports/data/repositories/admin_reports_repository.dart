import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/reports/data/models/admin_report_summary_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AdminReportsRepository {
  AdminReportsRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<AdminReportSummaryModel> getAdminSummary() async {
    final QuerySnapshot<Map<String, dynamic>> eventsSnapshot = await _firestore
        .collection(AppCollections.eventos)
        .get();

    final QuerySnapshot<Map<String, dynamic>> suppliersSnapshot =
        await _firestore.collection(AppCollections.proveedores).get();

    final QuerySnapshot<Map<String, dynamic>> temporaryStaffSnapshot =
        await _firestore.collection(AppCollections.personalTemporal).get();

    final DateTime now = DateTime.now();

    int totalEventos = 0;
    int eventosEsteMes = 0;
    int eventosActivos = 0;
    int eventosCerrados = 0;
    int incidenciasAbiertas = 0;
    int inventarioObservado = 0;

    num totalIngresos = 0;
    num totalDevoluciones = 0;
    num ingresoNeto = 0;
    num pagosConfirmados = 0;
    num costoTotal = 0;

    final Map<String, int> eventStatusCounts = <String, int>{};
    final Map<String, int> incidentTypeCounts = <String, int>{};

    final List<AdminReportEventProfitabilityItem> profitabilityItems =
        <AdminReportEventProfitabilityItem>[];

    for (final QueryDocumentSnapshot<Map<String, dynamic>> eventDocument
        in eventsSnapshot.docs) {
      final String eventId = eventDocument.id;
      final Map<String, dynamic> eventData = eventDocument.data();

      totalEventos++;

      final String estadoEvento = _readString(
        eventData,
        'estado',
        fallback: AppEventStatus.cotizado,
      );

      eventStatusCounts[estadoEvento] =
          (eventStatusCounts[estadoEvento] ?? 0) + 1;

      if (estadoEvento == AppEventStatus.cerrado) {
        eventosCerrados++;
      }

      if (estadoEvento != AppEventStatus.cerrado &&
          estadoEvento != AppEventStatus.cancelado) {
        eventosActivos++;
      }

      final DateTime? fechaEvento = _readDateTime(eventData, 'fechaEvento');

      if (fechaEvento != null &&
          fechaEvento.year == now.year &&
          fechaEvento.month == now.month) {
        eventosEsteMes++;
      }

      final DocumentReference<Map<String, dynamic>> eventRef = _firestore
          .collection(AppCollections.eventos)
          .doc(eventId);

      final QuerySnapshot<Map<String, dynamic>> paymentsSnapshot =
          await eventRef.collection(AppCollections.pagos).get();

      final QuerySnapshot<Map<String, dynamic>> costsSnapshot = await eventRef
          .collection(AppCollections.costos)
          .get();

      final QuerySnapshot<Map<String, dynamic>> staffSnapshot = await eventRef
          .collection(AppCollections.staff)
          .get();

      final QuerySnapshot<Map<String, dynamic>> inventorySnapshot =
          await eventRef.collection(AppCollections.inventario).get();

      final QuerySnapshot<Map<String, dynamic>> incidentsSnapshot =
          await eventRef.collection(AppCollections.incidentes).get();

      num eventIncome = 0;
      num eventRefunds = 0;
      num eventConfirmedPayments = 0;

      for (final QueryDocumentSnapshot<Map<String, dynamic>> paymentDocument
          in paymentsSnapshot.docs) {
        final Map<String, dynamic> paymentData = paymentDocument.data();

        final String tipo = _readString(paymentData, 'tipo');
        final String estado = _readString(paymentData, 'estado');
        final num monto = _readNum(paymentData, 'monto');

        if (estado == AppPaymentStatus.anulado) {
          continue;
        }

        if (tipo == 'devolucion') {
          eventRefunds += monto;
          continue;
        }

        eventIncome += monto;

        if (estado == AppPaymentStatus.confirmado) {
          eventConfirmedPayments += monto;
        }
      }

      totalIngresos += eventIncome;
      totalDevoluciones += eventRefunds;
      pagosConfirmados += eventConfirmedPayments;

      num eventManualCosts = 0;

      for (final QueryDocumentSnapshot<Map<String, dynamic>> costDocument
          in costsSnapshot.docs) {
        final Map<String, dynamic> costData = costDocument.data();

        final String estado = _readString(costData, 'estado');
        final num monto = _readNum(costData, 'monto');

        if (estado == AppCostStatus.anulado) {
          continue;
        }

        eventManualCosts += monto;
      }

      num eventStaffCost = 0;

      for (final QueryDocumentSnapshot<Map<String, dynamic>> staffDocument
          in staffSnapshot.docs) {
        final Map<String, dynamic> staffData = staffDocument.data();

        eventStaffCost += _readNum(staffData, 'pagoAcordado');
      }

      num eventInventoryLoss = 0;

      for (final QueryDocumentSnapshot<Map<String, dynamic>> inventoryDocument
          in inventorySnapshot.docs) {
        final Map<String, dynamic> inventoryData = inventoryDocument.data();

        final String estado = _readString(inventoryData, 'estado');

        final bool observed =
            estado == AppInventoryStatus.faltante ||
            estado == AppInventoryStatus.perdido ||
            estado == AppInventoryStatus.parcial;

        if (observed) {
          inventarioObservado++;
        }

        final num costoUnitario = _readNum(inventoryData, 'costoUnitario');

        if (!observed || costoUnitario <= 0) {
          continue;
        }

        final num planificada = _readNum(inventoryData, 'cantidadPlanificada');
        final num cargada = _readNum(inventoryData, 'cantidadCargada');
        final num retornada = _readNum(inventoryData, 'cantidadRetornada');

        final num diferenciaRetorno = cargada - retornada;
        final num diferenciaCarga = planificada - cargada;

        final num cantidadObservada =
            <num>[diferenciaRetorno, diferenciaCarga, 0].reduce((
              num current,
              num next,
            ) {
              return current > next ? current : next;
            });

        eventInventoryLoss += cantidadObservada * costoUnitario;
      }

      for (final QueryDocumentSnapshot<Map<String, dynamic>> incidentDocument
          in incidentsSnapshot.docs) {
        final Map<String, dynamic> incidentData = incidentDocument.data();

        final String estado = _readString(incidentData, 'estado');
        final String tipo = _readString(
          incidentData,
          'tipo',
          fallback: 'sin_tipo',
        );

        final bool closed =
            estado == AppIncidentStatus.resuelto ||
            estado == AppIncidentStatus.rechazado ||
            estado == AppIncidentStatus.cargadoAlCosto;

        if (!closed) {
          incidenciasAbiertas++;
          incidentTypeCounts[tipo] = (incidentTypeCounts[tipo] ?? 0) + 1;
        }
      }

      final num eventNetIncome = eventIncome - eventRefunds;
      final num eventCostTotal =
          eventManualCosts + eventStaffCost + eventInventoryLoss;
      final num eventUtility = eventNetIncome - eventCostTotal;
      final num eventMargin = eventNetIncome == 0
          ? 0
          : (eventUtility / eventNetIncome) * 100;

      ingresoNeto += eventNetIncome;
      costoTotal += eventCostTotal;

      profitabilityItems.add(
        AdminReportEventProfitabilityItem(
          eventId: eventId,
          clienteNombre: _readString(eventData, 'clienteNombre'),
          tipoEvento: _readString(eventData, 'tipoEvento'),
          fechaEvento: fechaEvento,
          ingresoNeto: eventNetIncome,
          costoTotal: eventCostTotal,
          utilidad: eventUtility,
          margen: eventMargin,
        ),
      );
    }

    final int totalProveedores = suppliersSnapshot.docs.length;
    int proveedoresVerificados = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> supplierDocument
        in suppliersSnapshot.docs) {
      final Map<String, dynamic> supplierData = supplierDocument.data();

      final String estado = _readString(supplierData, 'estadoHomologacion');
      final bool activo = _readBool(supplierData, 'activo', fallback: true);

      if (activo && estado == AppSupplierStatus.verificado) {
        proveedoresVerificados++;
      }
    }

    final int totalPersonalTemporal = temporaryStaffSnapshot.docs.length;
    int personalTemporalVerificado = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> staffDocument
        in temporaryStaffSnapshot.docs) {
      final Map<String, dynamic> staffData = staffDocument.data();

      final String estado = _readString(staffData, 'estadoRegistro');
      final bool activo = _readBool(staffData, 'activo', fallback: true);

      if (activo && estado == AppTemporaryStaffStatus.verificado) {
        personalTemporalVerificado++;
      }
    }

    final num utilidadEstimada = ingresoNeto - costoTotal;
    final num margenGlobal = ingresoNeto == 0
        ? 0
        : (utilidadEstimada / ingresoNeto) * 100;

    profitabilityItems.sort((
      AdminReportEventProfitabilityItem first,
      AdminReportEventProfitabilityItem second,
    ) {
      return second.utilidad.compareTo(first.utilidad);
    });

    return AdminReportSummaryModel(
      totalEventos: totalEventos,
      eventosEsteMes: eventosEsteMes,
      eventosActivos: eventosActivos,
      eventosCerrados: eventosCerrados,
      incidenciasAbiertas: incidenciasAbiertas,
      inventarioObservado: inventarioObservado,
      totalProveedores: totalProveedores,
      proveedoresVerificados: proveedoresVerificados,
      totalPersonalTemporal: totalPersonalTemporal,
      personalTemporalVerificado: personalTemporalVerificado,
      totalIngresos: totalIngresos,
      totalDevoluciones: totalDevoluciones,
      ingresoNeto: ingresoNeto,
      pagosConfirmados: pagosConfirmados,
      costoTotal: costoTotal,
      utilidadEstimada: utilidadEstimada,
      margenGlobal: margenGlobal,
      eventStatusCounts: eventStatusCounts,
      incidentTypeCounts: incidentTypeCounts,
      topEventProfitability: profitabilityItems.take(8).toList(),
    );
  }

  static String _readString(
    Map<String, dynamic> data,
    String key, {
    String fallback = '',
  }) {
    final Object? value = data[key];

    if (value is String) {
      return value;
    }

    return fallback;
  }

  static bool _readBool(
    Map<String, dynamic> data,
    String key, {
    bool fallback = false,
  }) {
    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return fallback;
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is num) {
      return value;
    }

    return 0;
  }

  static DateTime? _readDateTime(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    return null;
  }
}

import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/closure/data/models/event_closure_summary_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventClosureRepository {
  EventClosureRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  Future<EventClosureSummaryModel> validateClosure(String eventId) async {
    final CollectionReference<Map<String, dynamic>> checklistCollection =
        _firestore
            .collection(AppCollections.eventos)
            .doc(eventId)
            .collection(AppCollections.checklist);

    final CollectionReference<Map<String, dynamic>> incidentsCollection =
        _firestore
            .collection(AppCollections.eventos)
            .doc(eventId)
            .collection(AppCollections.incidentes);

    final CollectionReference<Map<String, dynamic>> inventoryCollection =
        _firestore
            .collection(AppCollections.eventos)
            .doc(eventId)
            .collection(AppCollections.inventario);

    final CollectionReference<Map<String, dynamic>> paymentsCollection =
        _firestore
            .collection(AppCollections.eventos)
            .doc(eventId)
            .collection(AppCollections.pagos);

    final QuerySnapshot<Map<String, dynamic>> checklistSnapshot =
        await checklistCollection.get();

    final QuerySnapshot<Map<String, dynamic>> incidentsSnapshot =
        await incidentsCollection.get();

    final QuerySnapshot<Map<String, dynamic>> inventorySnapshot =
        await inventoryCollection.get();

    final QuerySnapshot<Map<String, dynamic>> paymentsSnapshot =
        await paymentsCollection.get();

    int totalTareas = 0;
    int tareasCompletadas = 0;
    int tareasCriticasPendientes = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in checklistSnapshot.docs) {
      final Map<String, dynamic> data = document.data();

      final String estado = _readString(data, 'estado');
      final String prioridad = _readString(data, 'prioridad');
      final bool obligatoria = _readBool(data, 'obligatoria');

      totalTareas++;

      if (estado == AppChecklistStatus.completada) {
        tareasCompletadas++;
      }

      final bool isCritical = prioridad == 'critica' || obligatoria;

      final bool isClosed =
          estado == AppChecklistStatus.completada ||
          estado == AppChecklistStatus.omitidaAutorizada;

      if (isCritical && !isClosed) {
        tareasCriticasPendientes++;
      }
    }

    int incidenciasAbiertas = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in incidentsSnapshot.docs) {
      final Map<String, dynamic> data = document.data();

      final String estado = _readString(data, 'estado');

      final bool isClosed =
          estado == AppIncidentStatus.resuelto ||
          estado == AppIncidentStatus.rechazado ||
          estado == AppIncidentStatus.cargadoAlCosto;

      if (!isClosed) {
        incidenciasAbiertas++;
      }
    }

    int inventarioObservado = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in inventorySnapshot.docs) {
      final Map<String, dynamic> data = document.data();

      final String estado = _readString(data, 'estado');

      if (estado == AppInventoryStatus.faltante ||
          estado == AppInventoryStatus.perdido ||
          estado == AppInventoryStatus.parcial) {
        inventarioObservado++;
      }
    }

    num totalPagosRegistrado = 0;
    num totalPagosConfirmado = 0;
    num totalDevoluciones = 0;

    for (final QueryDocumentSnapshot<Map<String, dynamic>> document
        in paymentsSnapshot.docs) {
      final Map<String, dynamic> data = document.data();

      final String tipo = _readString(data, 'tipo');
      final String estado = _readString(data, 'estado');
      final num monto = _readNum(data, 'monto');

      if (estado == AppPaymentStatus.anulado) {
        continue;
      }

      if (tipo == 'devolucion') {
        totalDevoluciones += monto;
        continue;
      }

      totalPagosRegistrado += monto;

      if (estado == AppPaymentStatus.confirmado) {
        totalPagosConfirmado += monto;
      }
    }

    return EventClosureSummaryModel(
      eventId: eventId,
      totalTareas: totalTareas,
      tareasCompletadas: tareasCompletadas,
      tareasCriticasPendientes: tareasCriticasPendientes,
      incidenciasAbiertas: incidenciasAbiertas,
      inventarioObservado: inventarioObservado,
      totalPagosRegistrado: totalPagosRegistrado,
      totalPagosConfirmado: totalPagosConfirmado,
      totalDevoluciones: totalDevoluciones,
      netoPagos: totalPagosRegistrado - totalDevoluciones,
    );
  }

  Future<void> closeEvent({
    required String eventId,
    required String closedBy,
  }) async {
    final EventClosureSummaryModel summary = await validateClosure(eventId);

    if (!summary.canClose) {
      throw StateError(summary.bloqueoPrincipal);
    }

    final WriteBatch batch = _firestore.batch();

    final DocumentReference<Map<String, dynamic>> eventDocument = _firestore
        .collection(AppCollections.eventos)
        .doc(eventId);

    final DocumentReference<Map<String, dynamic>> closureDocument =
        eventDocument.collection(AppCollections.cierre).doc('principal');

    batch.set(closureDocument, <String, dynamic>{
      'eventId': eventId,
      'estado': AppEventStatus.cerrado,
      'cerradoPor': closedBy,
      'fechaCierre': FieldValue.serverTimestamp(),
      'fechaActualizacion': FieldValue.serverTimestamp(),
      'resumen': <String, dynamic>{
        'totalTareas': summary.totalTareas,
        'tareasCompletadas': summary.tareasCompletadas,
        'tareasCriticasPendientes': summary.tareasCriticasPendientes,
        'incidenciasAbiertas': summary.incidenciasAbiertas,
        'inventarioObservado': summary.inventarioObservado,
        'totalPagosRegistrado': summary.totalPagosRegistrado,
        'totalPagosConfirmado': summary.totalPagosConfirmado,
        'totalDevoluciones': summary.totalDevoluciones,
        'netoPagos': summary.netoPagos,
      },
    }, SetOptions(merge: true));

    batch.update(eventDocument, <String, dynamic>{
      'estado': AppEventStatus.cerrado,
      'fechaActualizacion': FieldValue.serverTimestamp(),
    });

    await batch.commit();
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

  static bool _readBool(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is bool) {
      return value;
    }

    return false;
  }

  static num _readNum(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is num) {
      return value;
    }

    return 0;
  }
}

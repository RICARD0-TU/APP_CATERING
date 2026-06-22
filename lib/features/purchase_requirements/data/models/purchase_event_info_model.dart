import 'package:cloud_firestore/cloud_firestore.dart';

class PurchaseEventInfoModel {
  const PurchaseEventInfoModel({
    required this.id,
    required this.clienteNombre,
    required this.tipoEvento,
    required this.numeroInvitados,
    required this.fechaEvento,
  });

  final String id;
  final String clienteNombre;
  final String tipoEvento;
  final int numeroInvitados;
  final DateTime? fechaEvento;

  factory PurchaseEventInfoModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final Map<String, dynamic> data = document.data() ?? <String, dynamic>{};

    return PurchaseEventInfoModel(
      id: document.id,
      clienteNombre: _readString(data, 'clienteNombre'),
      tipoEvento: _readString(data, 'tipoEvento'),
      numeroInvitados: _readInt(data, 'numeroInvitados'),
      fechaEvento: _readDateTime(data, 'fechaEvento'),
    );
  }

  static String _readString(Map<String, dynamic> data, String key) {
    final Object? value = data[key];
    return value is String ? value : '';
  }

  static int _readInt(Map<String, dynamic> data, String key) {
    final Object? value = data[key];

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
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

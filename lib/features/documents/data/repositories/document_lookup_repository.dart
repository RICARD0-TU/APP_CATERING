import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/documents/data/models/document_lookup_result_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class DocumentLookupRepository {
  DocumentLookupRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _validationsCollection {
    return _firestore.collection(AppCollections.validacionesDocumentos);
  }

  Future<DocumentLookupResultModel> lookupDocument({
    required String tipoDocumento,
    required String numeroDocumento,
    required String consultadoPor,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));

    final String tipo = tipoDocumento.trim().toUpperCase();
    final String numero = numeroDocumento.trim();

    if (!RegExp(r'^\d+$').hasMatch(numero)) {
      return _notFound(
        tipoDocumento: tipo,
        numeroDocumento: numero,
        consultadoPor: consultadoPor,
        mensaje: 'El documento debe contener solo números.',
      );
    }

    if (tipo == 'DNI' && numero.length != 8) {
      return _notFound(
        tipoDocumento: tipo,
        numeroDocumento: numero,
        consultadoPor: consultadoPor,
        mensaje: 'El DNI debe tener 8 dígitos.',
      );
    }

    if (tipo == 'RUC' && numero.length != 11) {
      return _notFound(
        tipoDocumento: tipo,
        numeroDocumento: numero,
        consultadoPor: consultadoPor,
        mensaje: 'El RUC debe tener 11 dígitos.',
      );
    }

    final Map<String, Map<String, String>> localDirectory =
        <String, Map<String, String>>{
          'DNI-12345678': <String, String>{
            'nombre': 'Juan Carlos Pérez López',
            'direccion': 'Av. Los Jardines 145, Lima',
            'estado': 'activo',
            'condicion': '-',
          },
          'DNI-87654321': <String, String>{
            'nombre': 'María Fernanda Rojas Salas',
            'direccion': 'Jr. Los Olivos 220, Huancayo',
            'estado': 'activo',
            'condicion': '-',
          },
          'DNI-44556677': <String, String>{
            'nombre': 'Rosa Elena Huamán Torres',
            'direccion': 'Av. Ferrocarril 580, Huancayo',
            'estado': 'activo',
            'condicion': '-',
          },
          'DNI-45892136': <String, String>{
            'nombre': 'Luis Alberto Quispe Vargas',
            'direccion': 'Jr. Puno 320, El Tambo',
            'estado': 'activo',
            'condicion': '-',
          },
          'DNI-70214589': <String, String>{
            'nombre': 'Carmen Milagros Rojas Medina',
            'direccion': 'Psje. San Carlos 118, Chilca',
            'estado': 'activo',
            'condicion': '-',
          },
          'RUC-20123456786': <String, String>{
            'nombre': 'Servicios Generales Andina S.A.C.',
            'direccion': 'Av. Industrial 450, Lima',
            'estado': 'activo',
            'condicion': 'habido',
          },
          'RUC-20601234565': <String, String>{
            'nombre': 'Catering Eventos del Perú S.A.C.',
            'direccion': 'Av. Primavera 780, San Borja',
            'estado': 'activo',
            'condicion': 'habido',
          },
          'RUC-20567890121': <String, String>{
            'nombre': 'Distribuidora de Alimentos Valle Verde S.A.C.',
            'direccion': 'Av. Huancavelica 1260, Huancayo',
            'estado': 'activo',
            'condicion': 'habido',
          },
          'RUC-10458921364': <String, String>{
            'nombre': 'Luis Alberto Quispe Vargas',
            'direccion': 'Jr. Puno 320, El Tambo',
            'estado': 'activo',
            'condicion': 'habido',
          },
          'RUC-20604567891': <String, String>{
            'nombre': 'Bebidas y Descartables Central S.A.C.',
            'direccion': 'Av. Giráldez 755, Huancayo',
            'estado': 'activo',
            'condicion': 'habido',
          },
        };

    final Map<String, String>? result = localDirectory['$tipo-$numero'];

    if (result == null) {
      return DocumentLookupResultModel(
        id: '',
        tipoDocumento: tipo,
        numeroDocumento: numero,
        nombreORazonSocial: '',
        direccion: '',
        estado: 'formato_valido',
        condicion: tipo == 'RUC' && !_isValidRuc(numero)
            ? 'digito_verificador_observado'
            : 'validacion_local',
        validado: tipo == 'DNI' || _isValidRuc(numero),
        fuente: 'Validación local',
        mensaje: tipo == 'RUC' && !_isValidRuc(numero)
            ? 'El RUC tiene longitud correcta, pero no supera la validación local de dígito verificador.'
            : 'Formato validado correctamente.',
        consultadoPor: consultadoPor,
        fechaConsulta: null,
      );
    }

    return DocumentLookupResultModel(
      id: '',
      tipoDocumento: tipo,
      numeroDocumento: numero,
      nombreORazonSocial: result['nombre'] ?? '',
      direccion: result['direccion'] ?? '',
      estado: result['estado'] ?? '',
      condicion: result['condicion'] ?? '',
      validado: true,
      fuente: 'Validación local',
      mensaje: 'Documento validado correctamente.',
      consultadoPor: consultadoPor,
      fechaConsulta: null,
    );
  }

  Future<void> saveValidation(DocumentLookupResultModel result) async {
    await _validationsCollection.add(result.toCreateMap());
  }

  Stream<List<DocumentLookupResultModel>> watchRecentValidations() {
    return _validationsCollection
        .orderBy('fechaConsulta', descending: true)
        .limit(20)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          return snapshot.docs.map((
            QueryDocumentSnapshot<Map<String, dynamic>> document,
          ) {
            return DocumentLookupResultModel.fromFirestore(document);
          }).toList();
        });
  }

  DocumentLookupResultModel _notFound({
    required String tipoDocumento,
    required String numeroDocumento,
    required String consultadoPor,
    required String mensaje,
  }) {
    return DocumentLookupResultModel(
      id: '',
      tipoDocumento: tipoDocumento,
      numeroDocumento: numeroDocumento,
      nombreORazonSocial: '',
      direccion: '',
      estado: '',
      condicion: '',
      validado: false,
      fuente: 'Validación local',
      mensaje: mensaje,
      consultadoPor: consultadoPor,
      fechaConsulta: null,
    );
  }

  bool _isValidRuc(String ruc) {
    if (ruc.length != 11) {
      return false;
    }

    final List<int> digits = ruc.split('').map(int.parse).toList();
    const List<int> factors = <int>[5, 4, 3, 2, 7, 6, 5, 4, 3, 2];
    int sum = 0;

    for (int index = 0; index < factors.length; index++) {
      sum += digits[index] * factors[index];
    }

    final int remainder = sum % 11;
    final int checkDigit = remainder < 2 ? remainder : 11 - remainder;

    return digits.last == checkDigit;
  }
}

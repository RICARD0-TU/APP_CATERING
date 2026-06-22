import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class UsersRepository {
  UsersRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _usersCollection {
    return _firestore.collection(AppCollections.usuarios);
  }

  Future<AppUserModel?> getUserByUid(String uid) async {
    final DocumentSnapshot<Map<String, dynamic>> snapshot =
        await _usersCollection.doc(uid).get();

    if (!snapshot.exists) {
      return null;
    }

    return AppUserModel.fromFirestore(snapshot);
  }

  Future<AppUserModel?> getUserByEmail(String email) async {
    final String normalizedEmail = email.trim();

    if (normalizedEmail.isEmpty) {
      return null;
    }

    final QuerySnapshot<Map<String, dynamic>> emailSnapshot =
        await _usersCollection
            .where('email', isEqualTo: normalizedEmail)
            .limit(1)
            .get();

    if (emailSnapshot.docs.isNotEmpty) {
      return AppUserModel.fromFirestore(emailSnapshot.docs.first);
    }

    final QuerySnapshot<Map<String, dynamic>> correoSnapshot =
        await _usersCollection
            .where('correo', isEqualTo: normalizedEmail)
            .limit(1)
            .get();

    if (correoSnapshot.docs.isNotEmpty) {
      return AppUserModel.fromFirestore(correoSnapshot.docs.first);
    }

    return null;
  }

  Future<AppUserModel?> getUserByAuthUser(User user) async {
    final AppUserModel? userByUid = await getUserByUid(user.uid);

    if (userByUid != null) {
      return userByUid;
    }

    return getUserByEmail(user.email ?? '');
  }

  Stream<AppUserModel?> watchUserByUid(String uid) {
    return _usersCollection.doc(uid).snapshots().map((
      DocumentSnapshot<Map<String, dynamic>> snapshot,
    ) {
      if (!snapshot.exists) {
        return null;
      }

      return AppUserModel.fromFirestore(snapshot);
    });
  }

  Stream<List<AppUserModel>> watchUsersByRole(String role) {
    return _usersCollection.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<AppUserModel> users = snapshot.docs
          .map(AppUserModel.fromFirestore)
          .where((AppUserModel user) => user.activo && user.hasRole(role))
          .toList();

      users.sort((AppUserModel first, AppUserModel second) {
        return first.nombreCompleto.compareTo(second.nombreCompleto);
      });

      return users;
    });
  }

  Stream<List<AppUserModel>> watchUsers() {
    return _usersCollection.snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      final List<AppUserModel> users = snapshot.docs
          .map(AppUserModel.fromFirestore)
          .toList();

      users.sort((AppUserModel first, AppUserModel second) {
        if (first.activo != second.activo) {
          return first.activo ? -1 : 1;
        }

        return first.nombreCompleto.compareTo(second.nombreCompleto);
      });

      return users;
    });
  }

  Future<void> createUser({
    required String email,
    required String password,
    required String dni,
    required String nombres,
    required String apellidos,
    required String telefono,
    required String rolPrincipal,
    required num tarifaBase,
    required String especialidad,
    required String creadoPor,
  }) async {
    final FirebaseApp defaultApp = Firebase.app();
    final FirebaseApp secondaryApp = await _secondaryFirebaseApp(defaultApp);
    final FirebaseAuth secondaryAuth = FirebaseAuth.instanceFor(
      app: secondaryApp,
    );

    try {
      final UserCredential credential = await secondaryAuth
          .createUserWithEmailAndPassword(
            email: email.trim(),
            password: password,
          );
      final User? firebaseUser = credential.user;

      if (firebaseUser == null) {
        throw StateError('Firebase no devolvio el usuario creado.');
      }

      final String normalizedRole = AppRoles.normalize(rolPrincipal);
      final DateTime now = DateTime.now();
      final AppUserModel appUser = AppUserModel(
        uid: firebaseUser.uid,
        dni: dni.trim(),
        nombres: nombres.trim(),
        apellidos: apellidos.trim(),
        email: email.trim(),
        telefono: telefono.trim(),
        roles: <String>[normalizedRole],
        rolPrincipal: normalizedRole,
        activo: true,
        tarifaBase: tarifaBase,
        especialidad: especialidad.trim(),
        validadoPorApi: false,
        fechaValidacion: null,
        fechaCreacion: now,
        fechaActualizacion: now,
        creadoPor: creadoPor,
      );

      await _usersCollection.doc(firebaseUser.uid).set(appUser.toMap());
      await firebaseUser.updateDisplayName(appUser.nombreCompleto);
    } finally {
      await secondaryAuth.signOut();
    }
  }

  Future<FirebaseApp> _secondaryFirebaseApp(FirebaseApp defaultApp) async {
    const String appName = 'user_creation';

    try {
      return Firebase.app(appName);
    } on FirebaseException {
      return Firebase.initializeApp(name: appName, options: defaultApp.options);
    }
  }
}

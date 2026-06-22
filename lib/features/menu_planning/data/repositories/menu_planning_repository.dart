import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MenuPlanningRepository {
  MenuPlanningRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _menus {
    return _firestore.collection(AppCollections.menus);
  }

  CollectionReference<Map<String, dynamic>> get _supplies {
    return _firestore.collection(AppCollections.insumosMaestros);
  }

  CollectionReference<Map<String, dynamic>> get _recipes {
    return _firestore.collection(AppCollections.recetas);
  }

  Stream<List<MenuModel>> watchMenus() {
    return _menus.orderBy('nombre').snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs.map(MenuModel.fromFirestore).toList();
    });
  }

  Stream<List<MasterSupplyModel>> watchSupplies() {
    return _supplies.orderBy('nombre').snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs.map(MasterSupplyModel.fromFirestore).toList();
    });
  }

  Stream<List<RecipeModel>> watchRecipes() {
    return _recipes.orderBy('nombre').snapshots().map((
      QuerySnapshot<Map<String, dynamic>> snapshot,
    ) {
      return snapshot.docs.map(RecipeModel.fromFirestore).toList();
    });
  }

  Future<MenuModel?> getMenuById(String id) async {
    if (id.trim().isEmpty) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _menus
        .doc(id)
        .get();

    if (!snapshot.exists) {
      return null;
    }

    return MenuModel.fromFirestore(snapshot);
  }

  Future<MasterSupplyModel?> getSupplyById(String id) async {
    if (id.trim().isEmpty) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _supplies
        .doc(id)
        .get();

    if (!snapshot.exists) {
      return null;
    }

    return MasterSupplyModel.fromFirestore(snapshot);
  }

  Future<RecipeModel?> getRecipeById(String id) async {
    if (id.trim().isEmpty) {
      return null;
    }

    final DocumentSnapshot<Map<String, dynamic>> snapshot = await _recipes
        .doc(id)
        .get();

    if (!snapshot.exists) {
      return null;
    }

    return RecipeModel.fromFirestore(snapshot);
  }

  Future<void> saveMenu(MenuModel menu) async {
    final bool isNew = menu.id.trim().isEmpty;
    final DocumentReference<Map<String, dynamic>> document = isNew
        ? _menus.doc()
        : _menus.doc(menu.id);

    await document.set(menu.toSaveMap(isNew: isNew), SetOptions(merge: true));
  }

  Future<void> saveSupply(MasterSupplyModel supply) async {
    final bool isNew = supply.id.trim().isEmpty;
    final DocumentReference<Map<String, dynamic>> document = isNew
        ? _supplies.doc()
        : _supplies.doc(supply.id);

    await document.set(supply.toSaveMap(isNew: isNew), SetOptions(merge: true));
  }

  Future<void> saveRecipe(RecipeModel recipe) async {
    final bool isNew = recipe.id.trim().isEmpty;
    final DocumentReference<Map<String, dynamic>> document = isNew
        ? _recipes.doc()
        : _recipes.doc(recipe.id);

    await document.set(recipe.toSaveMap(isNew: isNew), SetOptions(merge: true));
  }
}

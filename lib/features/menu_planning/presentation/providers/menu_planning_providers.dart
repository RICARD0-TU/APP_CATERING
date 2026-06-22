import 'package:catering_app/features/menu_planning/data/models/master_supply_model.dart';
import 'package:catering_app/features/menu_planning/data/models/menu_model.dart';
import 'package:catering_app/features/menu_planning/data/models/recipe_model.dart';
import 'package:catering_app/features/menu_planning/data/repositories/menu_planning_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final Provider<MenuPlanningRepository> menuPlanningRepositoryProvider =
    Provider<MenuPlanningRepository>((Ref ref) {
      return MenuPlanningRepository();
    });

final menusStreamProvider = StreamProvider<List<MenuModel>>((Ref ref) {
  return ref.watch(menuPlanningRepositoryProvider).watchMenus();
});

final suppliesStreamProvider = StreamProvider<List<MasterSupplyModel>>((
  Ref ref,
) {
  return ref.watch(menuPlanningRepositoryProvider).watchSupplies();
});

final recipesStreamProvider = StreamProvider<List<RecipeModel>>((Ref ref) {
  return ref.watch(menuPlanningRepositoryProvider).watchRecipes();
});

final menuByIdProvider = FutureProvider.family<MenuModel?, String>((
  Ref ref,
  String menuId,
) {
  return ref.watch(menuPlanningRepositoryProvider).getMenuById(menuId);
});

final supplyByIdProvider = FutureProvider.family<MasterSupplyModel?, String>((
  Ref ref,
  String supplyId,
) {
  return ref.watch(menuPlanningRepositoryProvider).getSupplyById(supplyId);
});

final recipeByIdProvider = FutureProvider.family<RecipeModel?, String>((
  Ref ref,
  String recipeId,
) {
  return ref.watch(menuPlanningRepositoryProvider).getRecipeById(recipeId);
});

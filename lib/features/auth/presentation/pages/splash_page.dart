import 'dart:async';

import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class SplashPage extends ConsumerStatefulWidget {
  const SplashPage({super.key});

  @override
  ConsumerState<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends ConsumerState<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    _animation = CurvedAnimation(parent: _controller, curve: Curves.easeInOut);
    _controller.forward();

    _navigationTimer = Timer(const Duration(seconds: 3), _checkSession);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _checkSession() async {
    final authRepository = ref.read(authRepositoryProvider);
    final User? firebaseUser = await authRepository.authStateChanges().first;

    if (!mounted) {
      return;
    }

    if (firebaseUser == null) {
      context.go(AppRoutes.login);
      return;
    }

    final AppUserModel? appUser;

    try {
      appUser = await ref
          .read(usersRepositoryProvider)
          .getUserByAuthUser(firebaseUser);
    } catch (_) {
      await authRepository.signOut();
      if (mounted) {
        _goToLoginWithMessage(
          'No se pudo leer el perfil del usuario. Verifica los permisos de Firestore.',
        );
      }
      return;
    }

    if (!mounted) {
      return;
    }

    if (appUser == null) {
      await authRepository.signOut();
      if (mounted) {
        _goToLoginWithMessage(
          'Perfil de usuario no encontrado. Contacte al administrador.',
        );
      }
      return;
    }

    if (!appUser.activo) {
      await authRepository.signOut();
      if (mounted) {
        _goToLoginWithMessage('Este usuario está inactivo.');
      }
      return;
    }

    if (!appUser.tieneRolPmv) {
      await authRepository.signOut();
      if (mounted) {
        _goToLoginWithMessage('Rol no autorizado para el PMV.');
      }
      return;
    }

    if (!mounted) {
      return;
    }

    context.go(_dashboardRouteByRole(appUser.rolPrincipal)!);
  }

  void _goToLoginWithMessage(String message) {
    context.go('${AppRoutes.login}?message=${Uri.encodeComponent(message)}');
  }

  String? _dashboardRouteByRole(String role) {
    switch (role) {
      case AppRoles.admin:
        return AppRoutes.adminDashboard;
      case AppRoles.cocina:
        return AppRoutes.kitchenDashboard;
      case AppRoles.staff:
        return AppRoutes.staffDashboard;
      default:
        return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ScaleTransition(
                  scale: _animation,
                  child: BrandLogo(
                    size: 128,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Sistema de Gestión Operativa para Catering',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Verificando sesión y permisos...',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, height: 1.4),
                ),
                const SizedBox(height: 32),
                const CircularProgressIndicator(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

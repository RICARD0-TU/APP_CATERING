import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key, this.initialMessage});

  final String? initialMessage;

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();

    final String message = widget.initialMessage?.trim() ?? '';
    if (message.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _showMessage(message);
      });
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final UserCredential credential = await ref
          .read(authRepositoryProvider)
          .signInWithEmailAndPassword(
            email: _emailController.text,
            password: _passwordController.text,
          );

      final User? firebaseUser = credential.user;

      if (firebaseUser == null) {
        _showMessage('No se pudo obtener la sesión del usuario.');
        return;
      }

      final AppUserModel? appUser = await ref
          .read(usersRepositoryProvider)
          .getUserByAuthUser(firebaseUser);

      if (appUser == null) {
        await ref.read(authRepositoryProvider).signOut();
        _showMessage(
          'Perfil de usuario no encontrado. Contacte al administrador.',
        );
        return;
      }

      if (!appUser.activo) {
        await ref.read(authRepositoryProvider).signOut();
        _showMessage('Este usuario está inactivo.');
        return;
      }

      if (!appUser.tieneRolPmv) {
        await ref.read(authRepositoryProvider).signOut();
        _showMessage('Rol no autorizado para el PMV.');
        return;
      }

      if (!mounted) {
        return;
      }

      context.go(_dashboardRouteByRole(appUser.rolPrincipal)!);
    } on FirebaseAuthException catch (error) {
      _showMessage(_mapFirebaseAuthError(error));
    } on FirebaseException catch (error) {
      if (error.code == 'permission-denied') {
        _showMessage(
          'No se pudo leer el perfil del usuario. Verifica los permisos de Firestore.',
        );
        return;
      }

      _showMessage('Ocurrió un error inesperado. Intenta nuevamente.');
    } catch (_) {
      _showMessage('Ocurrió un error inesperado. Intenta nuevamente.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _resetPassword() async {
    final String email = _emailController.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      _showMessage('Ingresa un correo válido para recuperar la contraseña.');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await ref
          .read(authRepositoryProvider)
          .sendPasswordResetEmail(email: email);

      _showMessage('Se envió un correo de recuperación.');
    } on FirebaseAuthException catch (error) {
      _showMessage(_mapFirebaseAuthError(error));
    } catch (_) {
      _showMessage('No se pudo enviar el correo de recuperación.');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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

  String _mapFirebaseAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'El correo ingresado no es válido.';
      case 'user-disabled':
        return 'Este usuario está deshabilitado.';
      case 'user-not-found':
        return 'No existe un usuario con este correo.';
      case 'wrong-password':
        return 'La contraseña es incorrecta.';
      case 'invalid-credential':
        return 'Correo o contraseña incorrectos.';
      case 'network-request-failed':
        return 'No hay conexión a internet.';
      default:
        return 'No se pudo iniciar sesión. Verifica tus datos.';
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Ingresa tu correo.';
    }

    if (!email.contains('@')) {
      return 'Ingresa un correo válido.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'Ingresa tu contraseña.';
    }

    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        BrandLogo(
                          size: 82,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 20),
                        const Text(
                          'Catering Operativa',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Inicia sesión para gestionar eventos, cocina, staff e incidencias.',
                          textAlign: TextAlign.center,
                          style: TextStyle(height: 1.4),
                        ),
                        const SizedBox(height: 28),
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          validator: _validateEmail,
                          enabled: !_isLoading,
                          decoration: const InputDecoration(
                            labelText: 'Correo electrónico',
                            prefixIcon: Icon(Icons.email_outlined),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          validator: _validatePassword,
                          enabled: !_isLoading,
                          onFieldSubmitted: (_) => _login(),
                          decoration: InputDecoration(
                            labelText: 'Contraseña',
                            prefixIcon: const Icon(Icons.lock_outline),
                            suffixIcon: IconButton(
                              onPressed: _isLoading
                                  ? null
                                  : () {
                                      setState(() {
                                        _obscurePassword = !_obscurePassword;
                                      });
                                    },
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: _isLoading ? null : _login,
                          child: _isLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                  ),
                                )
                              : const Text('Iniciar sesión'),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: _isLoading ? null : _resetPassword,
                          child: const Text('Olvidé mi contraseña'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

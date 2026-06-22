import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/core/utils/app_formatters.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

class UserFormPage extends ConsumerStatefulWidget {
  const UserFormPage({super.key});

  @override
  ConsumerState<UserFormPage> createState() => _UserFormPageState();
}

class _UserFormPageState extends ConsumerState<UserFormPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _dniController = TextEditingController();
  final TextEditingController _nombresController = TextEditingController();
  final TextEditingController _apellidosController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _telefonoController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _tarifaController = TextEditingController();
  final TextEditingController _especialidadController = TextEditingController();

  String _rolPrincipal = AppRoles.staff;
  bool _isSaving = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _dniController.dispose();
    _nombresController.dispose();
    _apellidosController.dispose();
    _emailController.dispose();
    _telefonoController.dispose();
    _passwordController.dispose();
    _tarifaController.dispose();
    _especialidadController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final FormState? form = _formKey.currentState;

    if (form == null || !form.validate()) {
      return;
    }

    final User? currentUser = ref.read(authRepositoryProvider).currentUser;

    if (currentUser == null) {
      _showMessage('No se encontro una sesion activa.');
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(usersRepositoryProvider)
          .createUser(
            email: _emailController.text,
            password: _passwordController.text,
            dni: _dniController.text,
            nombres: _nombresController.text,
            apellidos: _apellidosController.text,
            telefono: _telefonoController.text,
            rolPrincipal: _rolPrincipal,
            tarifaBase: _parseMoney(_tarifaController.text),
            especialidad: _especialidadController.text,
            creadoPor: currentUser.uid,
          );

      if (!mounted) {
        return;
      }

      _showMessage('Usuario creado correctamente.');
      context.go(AppRoutes.users);
    } on FirebaseAuthException catch (error) {
      _showMessage(_authMessage(error));
    } catch (error) {
      _showMessage('No se pudo crear el usuario: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  num _parseMoney(String value) {
    final String normalized = value.trim().replaceAll(',', '.');
    return num.tryParse(normalized) ?? 0;
  }

  String? _requiredText(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }
    return null;
  }

  String? _validateDni(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }
    if (text.length != 8) {
      return 'El DNI debe tener 8 digitos.';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return 'Campo obligatorio.';
    }
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(text)) {
      return 'Ingresa un correo valido.';
    }
    return null;
  }

  String? _validatePassword(String? value) {
    final String text = value ?? '';
    if (text.length < 6) {
      return 'Minimo 6 caracteres.';
    }
    return null;
  }

  String? _optionalMoney(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) {
      return null;
    }
    if (num.tryParse(text.replaceAll(',', '.')) == null) {
      return 'Ingresa un monto valido.';
    }
    return null;
  }

  String _authMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'Ese correo ya esta registrado.';
      case 'invalid-email':
        return 'El correo no es valido.';
      case 'weak-password':
        return 'La contrasena temporal es muy debil.';
      default:
        return 'No se pudo crear el usuario: ${error.message ?? error.code}';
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crear usuario')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              _SectionCard(
                title: 'Datos personales',
                children: <Widget>[
                  TextFormField(
                    controller: _dniController,
                    validator: _validateDni,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(8),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'DNI',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _nombresController,
                    validator: _requiredText,
                    enabled: !_isSaving,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nombres',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _apellidosController,
                    validator: _requiredText,
                    enabled: !_isSaving,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Apellidos',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _telefonoController,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Telefono',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Acceso a la app',
                children: <Widget>[
                  TextFormField(
                    controller: _emailController,
                    validator: _validateEmail,
                    enabled: !_isSaving,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Correo de acceso',
                      prefixIcon: Icon(Icons.email_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _passwordController,
                    validator: _validatePassword,
                    enabled: !_isSaving,
                    obscureText: _obscurePassword,
                    decoration: InputDecoration(
                      labelText: 'Contrasena temporal',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        tooltip: _obscurePassword
                            ? 'Mostrar contrasena'
                            : 'Ocultar contrasena',
                        onPressed: () {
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
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: _rolPrincipal,
                    decoration: const InputDecoration(
                      labelText: 'Rol',
                      prefixIcon: Icon(Icons.verified_user_outlined),
                    ),
                    items: AppRoles.allRoles.map((String role) {
                      return DropdownMenuItem<String>(
                        value: role,
                        child: Text(AppFormatters.labelFromKey(role)),
                      );
                    }).toList(),
                    onChanged: _isSaving
                        ? null
                        : (String? value) {
                            if (value == null) {
                              return;
                            }

                            setState(() {
                              _rolPrincipal = value;
                            });
                          },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _SectionCard(
                title: 'Datos operativos',
                children: <Widget>[
                  TextFormField(
                    controller: _especialidadController,
                    enabled: !_isSaving,
                    decoration: const InputDecoration(
                      labelText: 'Especialidad / funcion',
                      prefixIcon: Icon(Icons.work_outline),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _tarifaController,
                    validator: _optionalMoney,
                    enabled: !_isSaving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Tarifa base',
                      prefixIcon: Icon(Icons.payments_outlined),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _save,
                icon: _isSaving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(_isSaving ? 'Creando...' : 'Crear usuario'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}

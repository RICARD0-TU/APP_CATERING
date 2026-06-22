import 'dart:convert';
import 'dart:typed_data';

import 'package:catering_app/core/widgets/brand_logo.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:catering_app/features/users/data/models/app_user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePage extends ConsumerStatefulWidget {
  const ProfilePage({super.key});

  @override
  ConsumerState<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends ConsumerState<ProfilePage> {
  bool _isUploading = false;

  Future<void> _pickImage(ImageSource source) async {
    final User? user = ref.read(authRepositoryProvider).currentUser;

    if (user == null) {
      _showMessage('No se encontro una sesion activa.');
      return;
    }

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 600,
      );

      if (image == null) {
        return;
      }

      setState(() {
        _isUploading = true;
      });

      final Uint8List bytes = await image.readAsBytes();
      final String base64Image = base64Encode(bytes);

      await FirebaseFirestore.instance
          .collection('usuarios')
          .doc(user.uid)
          .set(<String, dynamic>{
            'fotoBase64': base64Image,
            'fechaActualizacion': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      _showMessage('Foto actualizada correctamente.');
    } catch (error) {
      _showMessage('No se pudo actualizar la foto: $error');
    } finally {
      if (mounted) {
        setState(() {
          _isUploading = false;
        });
      }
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
    final AsyncValue<AppUserModel?> userState = ref.watch(
      currentAppUserProvider,
    );
    final User? firebaseUser = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(title: const BrandedAppBarTitle('Mi perfil')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: <Widget>[
            userState.when(
              data: (AppUserModel? user) {
                if (firebaseUser == null) {
                  return const _ProfileStateCard(
                    message: 'No hay una sesion activa.',
                  );
                }

                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('usuarios')
                      .doc(firebaseUser.uid)
                      .snapshots(),
                  builder: (BuildContext context, snapshot) {
                    final Map<String, dynamic> data =
                        snapshot.data?.data() ?? <String, dynamic>{};
                    final String? photoBase64 = data['fotoBase64'] is String
                        ? data['fotoBase64'] as String
                        : null;

                    return Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: <Widget>[
                            _ProfileAvatar(
                              photoBase64: photoBase64,
                              isUploading: _isUploading,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              user?.nombreCompleto ??
                                  firebaseUser.email ??
                                  'Usuario',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              user?.email ?? firebaseUser.email ?? '',
                              textAlign: TextAlign.center,
                            ),
                            if (user != null && user.telefono.isNotEmpty)
                              Text(user.telefono, textAlign: TextAlign.center),
                            const SizedBox(height: 18),
                            Row(
                              children: <Widget>[
                                Expanded(
                                  child: OutlinedButton.icon(
                                    onPressed: _isUploading
                                        ? null
                                        : () {
                                            _pickImage(ImageSource.camera);
                                          },
                                    icon: const Icon(Icons.camera_alt_outlined),
                                    label: const Text('Camara'),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: FilledButton.icon(
                                    onPressed: _isUploading
                                        ? null
                                        : () {
                                            _pickImage(ImageSource.gallery);
                                          },
                                    icon: const Icon(
                                      Icons.photo_library_outlined,
                                    ),
                                    label: const Text('Galeria'),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () {
                return const _ProfileStateCard.loading();
              },
              error: (Object error, StackTrace stackTrace) {
                return _ProfileStateCard(
                  message: 'No se pudo cargar el perfil: $error',
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.photoBase64, required this.isUploading});

  final String? photoBase64;
  final bool isUploading;

  @override
  Widget build(BuildContext context) {
    Widget avatarChild = BrandLogo(
      size: 72,
      color: Theme.of(context).colorScheme.primary,
    );

    final String? encoded = photoBase64;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        avatarChild = CircleAvatar(
          radius: 70,
          backgroundImage: MemoryImage(base64Decode(encoded)),
        );
      } catch (_) {
        avatarChild = const CircleAvatar(
          radius: 70,
          child: Icon(Icons.person_outline, size: 62),
        );
      }
    } else {
      avatarChild = CircleAvatar(
        radius: 70,
        backgroundColor: Theme.of(
          context,
        ).colorScheme.primary.withValues(alpha: 0.10),
        child: avatarChild,
      );
    }

    if (!isUploading) {
      return avatarChild;
    }

    return Stack(
      alignment: Alignment.center,
      children: <Widget>[
        Opacity(opacity: 0.45, child: avatarChild),
        const CircularProgressIndicator(),
      ],
    );
  }
}

class _ProfileStateCard extends StatelessWidget {
  const _ProfileStateCard({required this.message}) : isLoading = false;

  const _ProfileStateCard.loading() : message = '', isLoading = true;

  final String message;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Center(
          child: isLoading
              ? const CircularProgressIndicator()
              : Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

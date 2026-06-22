import 'dart:async';

import 'package:catering_app/app/router.dart';
import 'package:catering_app/app/theme.dart';
import 'package:catering_app/core/constants/constants.dart';
import 'package:catering_app/features/auth/presentation/providers/auth_providers.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CateringOperativaApp extends ConsumerStatefulWidget {
  const CateringOperativaApp({super.key});

  @override
  ConsumerState<CateringOperativaApp> createState() =>
      _CateringOperativaAppState();
}

class _CateringOperativaAppState extends ConsumerState<CateringOperativaApp>
    with WidgetsBindingObserver {
  static const Duration _inactivityDuration = Duration(minutes: 5);

  Timer? _inactivityTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _inactivityTimer?.cancel();
    super.dispose();
  }

  void _startInactivityTimer() {
    _inactivityTimer?.cancel();

    if (ref.read(authRepositoryProvider).currentUser == null) {
      return;
    }

    _inactivityTimer = Timer(_inactivityDuration, () async {
      await ref.read(authRepositoryProvider).signOut();

      if (mounted) {
        appRouter.go(AppRoutes.login);
      }
    });
  }

  void _handleUserActivity() {
    _startInactivityTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _startInactivityTimer();
    } else if (state == AppLifecycleState.paused) {
      _inactivityTimer?.cancel();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<AsyncValue<User?>>(authStateProvider, (
      AsyncValue<User?>? previous,
      AsyncValue<User?> next,
    ) {
      next.whenData((User? user) {
        if (user == null) {
          _inactivityTimer?.cancel();
          return;
        }

        _startInactivityTimer();
      });
    });

    return Listener(
      onPointerDown: (_) => _handleUserActivity(),
      onPointerMove: (_) => _handleUserActivity(),
      child: MaterialApp.router(
        title: 'Catering Operativa',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.light,
        locale: const Locale('es', 'PE'),
        supportedLocales: const <Locale>[Locale('es', 'PE'), Locale('es')],
        localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
          GlobalMaterialLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
        ],
        routerConfig: appRouter,
      ),
    );
  }
}

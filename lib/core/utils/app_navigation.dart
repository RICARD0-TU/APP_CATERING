import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class AppNavigation {
  AppNavigation._();

  static void backOrGo(BuildContext context, String fallbackRoute) {
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    context.go(fallbackRoute);
  }
}

class AppBackScope extends StatelessWidget {
  const AppBackScope({
    required this.fallbackRoute,
    required this.child,
    super.key,
  });

  final String fallbackRoute;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? result) {
        if (didPop) {
          return;
        }

        AppNavigation.backOrGo(context, fallbackRoute);
      },
      child: child,
    );
  }
}

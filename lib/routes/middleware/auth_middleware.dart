// lib/routes/middleware/auth_middleware.dart

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../modules/auth/services/auth_service.dart';
import '../app_routes.dart';

/// Blocks unauthenticated users.
/// Apply to protected routes (e.g. /home).
class AuthMiddleware extends GetMiddleware {
  @override
  int? get priority => 1;

  @override
  RouteSettings? redirect(String? route) {
    final auth = Get.find<AuthService>();
    if (!auth.signedIn) return const RouteSettings(name: Routes.LOGIN);

    return null; // signed in — allow
  }
}

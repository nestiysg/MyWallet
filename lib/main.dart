import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'app/install_analytics.dart';
import 'di.dart';
import 'app_bindings.dart';
import 'routes/routes.dart';
import 'theme/theme.dart';
import 'shared/constants/app_constants.dart';
import 'shared/services/theme_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await startInstallAnalytics();

  // Initialize Dependencies
  await initDependencies();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,

      // Themes
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: Get.find<ThemeService>().mode.value,

      // Routing
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
      initialBinding: AppBindings(),

      // App locale
      locale: const Locale('en', 'US'),
      fallbackLocale: const Locale('en', 'US'),

      // Navigation logging
      navigatorObservers: [GetObserver()],
    );
  }
}

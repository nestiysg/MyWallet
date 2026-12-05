import 'dart:io' show Platform;

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// iPhone only: starts Firebase so Firebase Analytics records the automatic
/// `first_open` event, which Google Ads counts as an app install (owner, Dec 2026).
/// Nothing else: no own events, no screen tracking, no advertising ID
/// (`FirebaseAnalyticsWithoutAdIdSupport` in ios/Podfile, flags in Info.plist).
/// Reads ios/Runner/GoogleService-Info.plist (Firebase project nestiy-6a9d7); if Firebase fails, the app runs as before.
Future<void> startInstallAnalytics() async {
  if (kIsWeb || !Platform.isIOS) return;
  try {
    await Firebase.initializeApp();
  } catch (e) {
    debugPrint('Install analytics off: $e');
  }
}

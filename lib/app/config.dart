import 'dart:io' show Platform;

/// App-wide settings. My Wallet talks to the nestiy.com API, with the same
/// accounts and data as the website, My Grocery and Smart Office.
class AppConfig {
  AppConfig._();

  /// Website the API lives on. Override for testing with
  /// `--dart-define=NESTIY_SITE=http://10.0.2.2:8099`.
  static const String siteUrl = String.fromEnvironment('NESTIY_SITE', defaultValue: 'https://www.nestiy.com');

  static String get apiBase => '$siteUrl/api';

  /// Turns a path the API returns (e.g. a photo's `/api/photos.php?...`) into a full address.
  static String absolute(String pathOrUrl) =>
      pathOrUrl.startsWith('http') ? pathOrUrl : '$siteUrl$pathOrUrl';

  static const String supportEmail = 'hello@nestiy.com';

  /// Google sign-in. The Android "web" client is shared with My Grocery: nestiy.com
  /// accepts its tokens (google_app_client_ids in the website's config.php).
  static const String googleServerClientId = '482392428890-n358j9emt3chvd4n9emi4vdmf3viubie.apps.googleusercontent.com';

  /// The iOS OAuth client for com.nestiy.mywallet, made in the same Google Cloud project as
  /// the website's Google client (the one Smart Office's iOS client is in: 599386397163).
  /// Until it exists, the Google button is hidden on iPhone. When adding it, also put it in
  /// `GIDClientID` and its reversed ID in the URL schemes in ios/Runner/Info.plist.
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '599386397163-cr3gjp9bdgbc6cdirjn2rld93vcn43pp.apps.googleusercontent.com',
  );

  /// Android needs an Android OAuth client for com.nestiy.mywallet with the signing
  /// key's SHA-1; set to true once it exists.
  static const bool googleAndroidReady = bool.fromEnvironment('GOOGLE_ANDROID_READY', defaultValue: false);

  static bool get googleSignInAvailable => Platform.isIOS ? googleIosClientId.isNotEmpty : googleAndroidReady;

  /// Sent as `X-Nestiy-Device` so people can tell their signed-in devices apart.
  static String get deviceLabel => Platform.isIOS ? 'My Wallet for iPhone' : 'My Wallet for Android';
}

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

  /// The iOS OAuth client for com.nestiy.mywallet, made in the same Google Cloud project as
  /// the website's Google client (the one Smart Office's iOS client is in: 599386397163).
  /// Until it exists, the Google button is hidden on iPhone. When adding it, also put it in
  /// `GIDClientID` and its reversed ID in the URL schemes in ios/Runner/Info.plist.
  static const String googleIosClientId = String.fromEnvironment(
    'GOOGLE_IOS_CLIENT_ID',
    defaultValue: '599386397163-cr3gjp9bdgbc6cdirjn2rld93vcn43pp.apps.googleusercontent.com',
  );

  /// Android: the Android OAuth client for com.nestiy.mywallet is in the Firebase project
  /// nestiy-6a9d7 (Google Cloud 482392428890, My Grocery's) with the SHA-1 of the Play app signing
  /// key (and the upload key). Google wants the server client from the same project, so Android
  /// addresses that project's "web" client; nestiy.com accepts its tokens
  /// (google_app_client_ids in the website's config.php).
  static const String googleAndroidServerClientId = '482392428890-n358j9emt3chvd4n9emi4vdmf3viubie.apps.googleusercontent.com';

  static const bool googleAndroidReady = bool.fromEnvironment('GOOGLE_ANDROID_READY', defaultValue: true);

  static bool get googleSignInAvailable => Platform.isIOS ? googleIosClientId.isNotEmpty : googleAndroidReady;

  /// Sent as `X-Nestiy-Device` so people can tell their signed-in devices apart.
  static String get deviceLabel => Platform.isIOS ? 'My Wallet for iPhone' : 'My Wallet for Android';
}

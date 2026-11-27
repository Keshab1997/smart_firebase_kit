import 'package:firebase_core/firebase_core.dart';

class FirebaseBootResult {
  final bool isReady;
  final String? webApiKey;
  final String? offlineReason;

  const FirebaseBootResult({
    required this.isReady,
    this.webApiKey,
    this.offlineReason,
  });
}

class FirebaseSafeBoot {
  /// Initializes Firebase without ever crashing an unconfigured app, CI test,
  /// or web preview when `google-services.json` / `FirebaseOptions` is absent.
  static Future<FirebaseBootResult> initialize({
    FirebaseOptions? options,
    String? webApiKeyOverride,
  }) async {
    final envKey = const String.fromEnvironment('FIREBASE_WEB_API_KEY');
    final resolvedOverride =
        (webApiKeyOverride != null && webApiKeyOverride.trim().isNotEmpty)
            ? webApiKeyOverride.trim()
            : (envKey.trim().isNotEmpty ? envKey.trim() : null);

    try {
      final app = Firebase.apps.isNotEmpty
          ? Firebase.app()
          : await Firebase.initializeApp(options: options);
      final apiKey = resolvedOverride ?? app.options.apiKey;
      return FirebaseBootResult(
        isReady: true,
        webApiKey: apiKey.trim().isEmpty ? null : apiKey.trim(),
      );
    } catch (err) {
      return FirebaseBootResult(
        isReady: false,
        webApiKey: resolvedOverride,
        offlineReason: err.toString(),
      );
    }
  }
}

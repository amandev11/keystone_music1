import 'package:flutter/foundation.dart';

/// Secure configuration loader.
/// Secrets are loaded from environment variables (via --dart-define at compile time).
/// In production, these MUST be set. Placeholders will fail validation at runtime.
class Secrets {
  Secrets._();

  static const _devNotice = '''
⚠️  SECURITY WARNING: Using placeholder secrets!
    Set these via --dart-define at compile time:
    - PO_TOKEN_API_KEY
    - PO_TOKEN_REQUEST_KEY
    - JIOSAAVN_DES_KEY
''';

  /// Google API key for BotGuard PO token service.
  static String get poTokenApiKey {
    const env = String.fromEnvironment('PO_TOKEN_API_KEY');
    if (env.isNotEmpty) return env;
    debugPrint(_devNotice);
    return 'REPLACE_WITH_YOUR_GOOGLE_API_KEY';
  }

  /// BotGuard request key for PO token generation.
  static String get poTokenRequestKey {
    const env = String.fromEnvironment('PO_TOKEN_REQUEST_KEY');
    if (env.isNotEmpty) return env;
    debugPrint(_devNotice);
    return 'REPLACE_WITH_YOUR_BOTGUARD_REQUEST_KEY';
  }

  /// 3DES key for JioSaavn URL decryption (8 bytes, repeated 3x for 3DES).
  static String get jiosaavnDesKey {
    const env = String.fromEnvironment('JIOSAAVN_DES_KEY');
    if (env.isNotEmpty) return env;
    debugPrint(_devNotice);
    return 'REPLACE_WITH_DES_KEY';
  }

  /// Validates that all required secrets are configured.
  /// Throws if any secret is still using a placeholder.
  static void validate() {
    final missing = <String>[];
    if (poTokenApiKey.startsWith('REPLACE_')) missing.add('PO_TOKEN_API_KEY');
    if (poTokenRequestKey.startsWith('REPLACE_')) missing.add('PO_TOKEN_REQUEST_KEY');
    if (jiosaavnDesKey.startsWith('REPLACE_')) missing.add('JIOSAAVN_DES_KEY');

    if (missing.isNotEmpty) {
      throw StateError(
        'Missing required secrets: ${missing.join(', ')}. '
        'Set them via --dart-define at compile time.',
      );
    }
  }
}
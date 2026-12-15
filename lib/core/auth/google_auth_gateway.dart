import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../config/app_config.dart';

/// Thin seam over the Google SDK so screens and tests never touch it.
abstract class GoogleAuthGateway {
  /// Shows the Google account picker and returns the ID token, or `null` when
  /// the user cancels.
  Future<String?> signInAndGetIdToken();
}

class GoogleSignInGateway implements GoogleAuthGateway {
  GoogleSignInGateway(this.serverClientId);

  final String serverClientId;
  Future<void>? _init;

  @override
  Future<String?> signInAndGetIdToken() async {
    // google_sign_in 7.x: initialize() exactly once, then authenticate().
    await (_init ??= GoogleSignIn.instance.initialize(
      serverClientId: serverClientId,
    ));
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return account.authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        return null;
      }
      rethrow;
    }
  }
}

final Provider<GoogleAuthGateway> googleAuthGatewayProvider =
    Provider<GoogleAuthGateway>(
      (ref) => GoogleSignInGateway(AppConfig.googleServerClientId),
    );

/// The Google buttons only show once a web client id was passed at build time.
final Provider<bool> googleSignInEnabledProvider = Provider<bool>(
  (ref) => AppConfig.googleServerClientId.isNotEmpty,
);

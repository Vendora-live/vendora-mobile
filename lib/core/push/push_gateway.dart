import 'package:flutter_riverpod/flutter_riverpod.dart';

enum PushPermission { granted, notAsked, denied }

/// Thin seam over Firebase so screens and tests never touch it.
abstract class PushGateway {
  /// This phone's installation id, after every [register].
  Stream<String> get registered;

  /// The data of every push the user taps, also of the one that started the app.
  Stream<Map<String, dynamic>> get tapped;

  Future<void> register();

  /// Firebase stops delivering to this phone.
  Future<void> unregister();

  Future<PushPermission> permission();

  /// Shows Android's question when it may still be shown. True: allowed.
  Future<bool> askPermission();
}

/// Null where there is no push (everything but Android); set in `main()`.
final pushGatewayProvider = Provider<PushGateway?>((ref) => null);

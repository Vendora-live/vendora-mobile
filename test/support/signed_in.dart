import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/auth/token_storage.dart';
import 'package:vendora_mobile/core/services/auth_service.dart';

import 'fake_token_storage.dart';

class MockAuthService extends Mock implements AuthService {}

/// Overrides that make `authProvider` resolve to a signed-in individual user.
List<Override> signedInOverrides() => [
  authServiceProvider.overrideWithValue(MockAuthService()),
  tokenStorageProvider.overrideWithValue(
    FakeTokenStorage()
      ..meta = {'userId': 1, 'email': 'a@b.c', 'role': 'INDIVIDUAL'},
  ),
];

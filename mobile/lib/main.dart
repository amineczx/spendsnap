import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/api/token_storage.dart';
import 'features/auth/data/auth_repository.dart';

void main() {
  final tokenStorage = TokenStorage();
  runApp(
    SpendSnapApp(
      authRepository: AuthRepository(
        apiClient: ApiClient(tokenStorage: tokenStorage),
        tokenStorage: tokenStorage,
      ),
    ),
  );
}

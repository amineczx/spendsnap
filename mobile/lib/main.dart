import 'package:flutter/material.dart';

import 'app.dart';
import 'core/api/api_client.dart';
import 'core/api/token_storage.dart';
import 'core/format/formatters.dart';
import 'features/auth/data/auth_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initFormats();
  final tokenStorage = TokenStorage();
  final apiClient = ApiClient(tokenStorage: tokenStorage);
  runApp(
    SpendSnapApp(
      apiClient: apiClient,
      authRepository: AuthRepository(
        apiClient: apiClient,
        tokenStorage: tokenStorage,
      ),
    ),
  );
}

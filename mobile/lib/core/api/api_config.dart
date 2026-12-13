/// Override with --dart-define=API_URL=... (Android emulator: http://10.0.2.2:8084).
const String apiUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'http://localhost:8084',
);

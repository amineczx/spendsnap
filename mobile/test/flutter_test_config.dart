import 'dart:async';

import 'package:spendsnap/core/format/formatters.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await initFormats();
  await testMain();
}

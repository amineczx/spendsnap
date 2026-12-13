import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/api/api_client.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/api/guard.dart';
import 'receipt_image.dart';
import 'scan_result.dart';

enum ReceiptSource { camera, gallery }

class ScanRepository {
  ScanRepository({required ApiClient apiClient, ImagePicker? picker})
    : _api = apiClient,
      _picker = picker ?? ImagePicker();

  final ApiClient _api;
  final ImagePicker _picker;

  /// The camera is only offered in the Android app.
  bool get hasCamera =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Returns null when the user cancels.
  Future<ReceiptImage?> pick(ReceiptSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source == ReceiptSource.camera
            ? ImageSource.camera
            : ImageSource.gallery,
        // Phone pictures are shrunk under the upload limit; the web keeps files
        // as they are.
        maxWidth: kIsWeb ? null : 2400,
        maxHeight: kIsWeb ? null : 2400,
        imageQuality: kIsWeb ? null : 90,
      );
      if (file == null) return null;
      return ReceiptImage(bytes: await file.readAsBytes(), name: file.name);
    } on PlatformException {
      throw const ApiException(
        "Impossible d'ouvrir l'image. Vérifiez les autorisations.",
      );
    }
  }

  Future<ScanResult> scan(ReceiptImage image) async => ScanResult.fromJson(
    await guard(
      () => _api.dio.post<Map<String, dynamic>>(
        '/receipts/scan',
        data: FormData.fromMap({
          'file': MultipartFile.fromBytes(image.bytes, filename: image.name),
        }),
        // OCR takes longer than a normal request.
        options: Options(receiveTimeout: const Duration(seconds: 90)),
      ),
    ),
  );
}

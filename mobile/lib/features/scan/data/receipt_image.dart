import 'dart:typed_data';

import 'package:equatable/equatable.dart';

class ReceiptImage extends Equatable {
  const ReceiptImage({required this.bytes, required this.name});

  final Uint8List bytes;
  final String name;

  /// Same limit as the API.
  static const maxBytes = 5 * 1024 * 1024;

  /// JPG, PNG or WebP, judged on the first bytes like the API does.
  bool get isSupported {
    bool starts(List<int> magic, [int offset = 0]) {
      if (bytes.length < offset + magic.length) return false;
      for (var i = 0; i < magic.length; i++) {
        if (bytes[offset + i] != magic[i]) return false;
      }
      return true;
    }

    return starts([0xFF, 0xD8, 0xFF]) ||
        starts([0x89, 0x50, 0x4E, 0x47]) ||
        (starts([0x52, 0x49, 0x46, 0x46]) &&
            starts([0x57, 0x45, 0x42, 0x50], 8));
  }

  @override
  List<Object?> get props => [bytes, name];
}

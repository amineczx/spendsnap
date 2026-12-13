import 'dart:typed_data';

import 'package:flutter/material.dart';

/// Full screen receipt that can be zoomed and moved.
Future<void> showImageViewer(BuildContext context, Uint8List bytes) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            foregroundColor: Colors.white,
            title: const Text('Reçu'),
          ),
          body: InteractiveViewer(
            maxScale: 6,
            child: SizedBox.expand(
              child: Image.memory(bytes, semanticLabel: 'Image du reçu'),
            ),
          ),
        ),
      ),
    );

/// Tappable preview that opens [showImageViewer].
class ReceiptThumbnail extends StatelessWidget {
  const ReceiptThumbnail(this.bytes, {super.key, this.height = 220});

  final Uint8List bytes;
  final double height;

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    margin: EdgeInsets.zero,
    child: InkWell(
      onTap: () => showImageViewer(context, bytes),
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          SizedBox(
            height: height,
            width: double.infinity,
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              semanticLabel: 'Image du reçu',
              errorBuilder: (_, _, _) =>
                  const Center(child: Icon(Icons.broken_image, size: 48)),
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(8),
            child: CircleAvatar(radius: 18, child: Icon(Icons.zoom_in)),
          ),
        ],
      ),
    ),
  );
}

import 'dart:io';
import 'dart:ui' as ui;

import 'package:dealpulse_jo/widgets/dealpulse_logo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _renderPng({
  required String path,
  required int size,
  required double borderRadiusRatio,
  bool showBackground = true,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  final painter = DealPulseLogoPainter(
    borderRadiusRatio: borderRadiusRatio,
    showBackground: showBackground,
  );
  painter.paint(canvas, Size(size.toDouble(), size.toDouble()));
  final picture = recorder.endRecording();
  final image = await picture.toImage(size, size);
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final file = File(path);
  file.parent.createSync(recursive: true);
  file.writeAsBytesSync(byteData!.buffer.asUint8List());
  image.dispose();
  picture.dispose();
}

void main() {
  test('render all Android and Web PNG icons from DealPulseLogoPainter', () async {
    final targets = <(String, int, double)>[
      // Android legacy mipmap fallbacks
      ('android/app/src/main/res/mipmap-mdpi/ic_launcher.png', 48, 0.24),
      ('android/app/src/main/res/mipmap-hdpi/ic_launcher.png', 72, 0.24),
      ('android/app/src/main/res/mipmap-xhdpi/ic_launcher.png', 96, 0.24),
      ('android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png', 144, 0.24),
      ('android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png', 192, 0.24),
      // Web icons & favicon
      ('web/favicon.png', 64, 0.24),
      ('web/icons/Icon-192.png', 192, 0.24),
      ('web/icons/Icon-512.png', 512, 0.24),
      ('web/icons/Icon-maskable-192.png', 192, 0.0),
      ('web/icons/Icon-maskable-512.png', 512, 0.0),
    ];

    for (final t in targets) {
      await _renderPng(path: t.$1, size: t.$2, borderRadiusRatio: t.$3);
    }
  });
}

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

final _rasterAsset = RegExp(r'^assets/.*\.(png|webp|jpe?g|gif|bmp)$', caseSensitive: false);

/// Test setUp runs outside the widget test's fake clock. Prime both the asset
/// manifest and the real image cache so Image.asset can paint on the first pump.
Future<void> warmBundledImages() async {
  // Leave pure Dart tests and custom bindings (including decoder probes) alone.
  final binding = BindingBase.debugBindingType();
  if (binding != AutomatedTestWidgetsFlutterBinding && binding != LiveTestWidgetsFlutterBinding) return;
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  for (final asset in manifest.listAssets().where(_rasterAsset.hasMatch)) {
    await warmTestImage(AssetImage(asset), ImageConfiguration.empty);
  }
}

/// Wait for the actual provider, including the size key of a ResizeImage.
Future<void> warmTestImage(ImageProvider provider, ImageConfiguration configuration) async {
  final stream = provider.resolve(configuration);
  final firstFrame = Completer<void>();
  final listener = ImageStreamListener(
    (info, _) {
      info.dispose();
      if (!firstFrame.isCompleted) firstFrame.complete();
    },
    onError: (error, stack) {
      if (!firstFrame.isCompleted) firstFrame.completeError(error, stack);
    },
  );
  stream.addListener(listener);
  try {
    await firstFrame.future;
  } finally {
    stream.removeListener(listener);
  }
}

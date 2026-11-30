// Runs around every test file under test/: real fonts first (strict: a
// missing font fails the run), so no test measures or draws the test
// engine's box font. No binding here: tests that never pump keep real
// sockets and HTTP.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:val_latex_flutter/val_latex_flutter.dart';

import 'support/test_defaults.dart';
import 'support/test_fonts.dart';
import 'support/test_images.dart';

Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  await loadTestFonts();
  // Formulas draw as outlines until the math font registers (async, off the
  // fake clock), so whichever test drew the first formula in a file used to
  // look different from the rest. Register it before any test runs.
  await MathPainter.preloadFont(MathFont.latinModern);
  applyTestDefaults();
  setUp(warmBundledImages);
  await testMain();
}

import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Checks the shared AI World icon and wordmark layout.
Future<Rect> expectBrandLockup(WidgetTester tester, Finder lockup) async {
  final widget = tester.widget<BrandLockup>(lockup);
  final mark = find.descendant(of: lockup, matching: find.byType(BrandMark));
  final icon = find.descendant(of: mark, matching: find.byType(Image));
  final word = tester.getRect(find.descendant(of: lockup, matching: find.text(widget.label)));
  final glyph = tester.getRect(mark);
  final size = widget.fontSize ?? widget.height;
  final image = tester.widget<Image>(icon);
  expect((image.image as AssetImage).assetName, 'assets/aiworld/launcher.png');
  expect(tester.getSize(mark), Size.square(size));
  expect(glyph.height, closeTo(glyph.width, 0.01));
  expect(word.left - glyph.right, closeTo(6 * glyph.width / size, 0.01));
  expect(word.center.dy, closeTo(glyph.center.dy, 0.01));
  return word;
}

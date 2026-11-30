import 'package:dsh_app/state/app_info.dart';
import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'brand_support.dart';

void main() {
  testWidgets('brand mark uses the labelled square AI World launcher asset', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Center(child: BrandMark(size: 52, tile: true))));
    final icon = find.byType(Image);
    final loaded = tester.widget<Image>(icon);
    expect((loaded.image as AssetImage).assetName, 'assets/aiworld/launcher.png');
    expect(loaded.semanticLabel, AppInfo.wordmark);
    expect(tester.getSize(icon), const Size.square(52));
    expect(BrandMark.opticalShift(52), Offset.zero);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets('AI World lockup stays aligned at text scale $scale', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: const Center(child: BrandLockup(height: 19)),
          ),
        ),
      );
      expect(find.text(AppInfo.wordmark), findsOneWidget);
      await expectBrandLockup(tester, find.byType(BrandLockup));
    });
  }
}

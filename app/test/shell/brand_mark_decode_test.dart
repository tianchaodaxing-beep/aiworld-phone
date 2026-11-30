import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_harness.dart' show usePhoneSurface;

void main() {
  testWidgets('every brand mark paints the bundled image on its first frame', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Row(children: [BrandMark(size: 20), BrandMark(size: 52, tile: true)]),
      ),
    );

    final image = find.descendant(of: find.byType(BrandMark), matching: find.byType(RawImage));
    expect(image, findsNWidgets(2));
    for (final mark in tester.widgetList<RawImage>(image)) {
      expect(mark.image, isNotNull);
    }
  });
}

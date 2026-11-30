import 'package:dsh_app/ui/shell/brand_mark.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'golden_harness.dart';

void main() {
  testWidgets('the golden harness waits for the bundled brand image', (tester) async {
    usePhoneSurface(tester);
    await tester.pumpWidget(const Directionality(textDirection: TextDirection.ltr, child: BrandMark()));

    await settleBrandMark(tester);

    final image = find.descendant(of: find.byType(BrandMark), matching: find.byType(RawImage));
    expect(tester.widget<RawImage>(image).image, isNotNull);
  });
}

// The companion and the desktop pets are off in this app, and one constant
// (ProductFeatures.companion / ProductFeatures.pets) decides it: a person who
// saved the companion as their start-up mode before still opens the work page,
// and the saved value stays where it is.

import 'package:dsh_app/state/app_mode_state.dart';
import 'package:dsh_app/state/product_features.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('the companion and the pets are switched off by the one constant', () {
    expect(ProductFeatures.companion, isFalse);
    expect(ProductFeatures.pets, isFalse);
  });

  test('a saved companion start-up mode opens the work page and keeps its saved value', () async {
    SharedPreferences.setMockInitialValues({AppModeController.key: AppMode.companion.name});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    container.read(appModeProvider);
    for (var i = 0; i < 20 && !container.read(appModeProvider).loaded; i++) {
      await Future<void>.delayed(Duration.zero);
    }
    expect(container.read(appModeProvider).startup, AppMode.work);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppModeController.key), AppMode.companion.name, reason: 'saved data is not cleared');
  });

  test('choosing the companion as the start-up mode is refused', () async {
    SharedPreferences.setMockInitialValues({});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await container.read(appModeProvider.notifier).setStartup(AppMode.companion);
    expect(container.read(appModeProvider).startup, isNot(AppMode.companion));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AppModeController.key), isNull);
  });
}

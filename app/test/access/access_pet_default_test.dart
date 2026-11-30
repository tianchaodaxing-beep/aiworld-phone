import 'package:dsh_app/performance/performance_state.dart';
import 'package:dsh_app/pets/overlay_channel.dart';
import 'package:dsh_app/pets/pet_prefs.dart';
import 'package:dsh_app/pets/pet_state.dart';
import 'package:dsh_app/runtime/runtime_bridge.dart';
import 'package:dsh_app/runtime/runtime_state.dart';
import 'package:dsh_app/state/access_state.dart';
import 'package:dsh_app/state/phone_state.dart';
import 'package:dsh_app/state/settings_state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../performance/support.dart';
import '../pets/overlay/fake_overlay_native.dart';
import '../phone/support.dart';
import '../shell/golden_harness.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeOverlayNative pet;

  Future<ProviderContainer> container({Map<String, Object> prefs = const {}, DeviceTier tier = DeviceTier.low}) async {
    SharedPreferences.setMockInitialValues(prefs);
    FakePhoneNative(status: phoneStatus()).install();
    pet = FakeOverlayNative(permission: 'granted')..install();
    final c = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(() => FakeSettings(const AppSettings(loaded: true))),
        localRuntimeProvider.overrideWith(
          () => FakeRuntime(const LocalRuntimeState(loaded: true, status: RuntimeStatus(phase: RuntimePhase.notInstalled))),
        ),
        accessDriverProvider.overrideWithValue(FakeAccessDriver(offPhone)),
        performanceChannelProvider.overrideWithValue(FakePerformanceChannel(Future.value(snapshot(tier)))),
      ],
    );
    addTearDown(c.dispose);
    c.read(accessSetupProvider);
    c.read(petOverlayProvider);
    c.read(petPrefsProvider);
    await Future<void>.delayed(Duration.zero);
    await c.read(phoneProvider.notifier).refreshStatus();
    return c;
  }

  Future<String?> storedPack() async => (await SharedPreferences.getInstance()).getString(PetPrefsController.keys.pack);

  for (final tier in [DeviceTier.low, DeviceTier.high]) {
    test('neither setup nor a saved pack enables a pet on a ${tier.name} device', () async {
      final c = await container(tier: tier, prefs: {PetPrefsController.keys.pack: 'whale-girl'});
      expect(c.read(petPrefsProvider).packId, noPetId);
      expect(c.read(petPrefsProvider).enabled, isFalse);

      final setup = c.read(accessSetupProvider.notifier);
      await setup.choose({AccessFeature.pet});
      await setup.apply(offPhone);
      expect(c.read(petPrefsProvider).packId, noPetId);
      expect(c.read(petPrefsProvider).enabled, isFalse);
      expect(await storedPack(), 'whale-girl');
      expect(pet.methods, isNot(contains('setEnabled')));
    });
  }

  test('onboarding does not request a native pet overlay', () async {
    final c = await container();
    final setup = c.read(accessSetupProvider.notifier);
    await setup.choose({AccessFeature.pet});
    await setup.apply(readingsWith(offPhone, overlay: true));
    final enabledCalls = pet.calls.where(
      (call) => call.method == 'setEnabled' && (call.arguments as Map)['enabled'] == true,
    );
    expect(enabledCalls, isEmpty);
    expect(accessFeaturesFor('android'), isNot(contains(AccessFeature.pet)));
    expect(accessItemsFor(AccessFeature.pet, null), isEmpty);
    expect(c.read(petPrefsProvider).enabled, isFalse);
    expect(await storedPack(), isNull);
  });

  test('finishing setup with voice alone does not choose or show a pet', () async {
    final c = await container();
    final setup = c.read(accessSetupProvider.notifier);
    await setup.choose({AccessFeature.voice});
    await setup.finish();
    expect(c.read(petPrefsProvider).packId, noPetId);
    expect(c.read(petPrefsProvider).enabled, isFalse);
    expect(await storedPack(), isNull);
    expect(pet.methods, isNot(contains('setEnabled')));
  });
}

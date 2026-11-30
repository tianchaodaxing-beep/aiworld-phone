import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:dsh_app/remote/relay/relay_backend.dart';
import 'package:dsh_app/remote/link_status.dart';
import 'package:dsh_app/state/hosts_state.dart';

import 'support/fake_relay.dart';


void main() {
  for (final legacy in <bool?>[null, false, true]) {
    test('a legacy direct setting does not enable relay transport: $legacy', () async {
      SharedPreferences.setMockInitialValues({'remote_direct_p2p': ?legacy});
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final backend = container.read(relayBackendProvider);
      expect(backend, isA<UnavailableRelayBackend>());
      final account = await container.read(relayAccountProvider.future);
      expect(account.available, isFalse);
      expect(account.hosts, isEmpty);
      expect((await SharedPreferences.getInstance()).getBool('remote_direct_p2p'), legacy);
      expect(container.read(relayBackendProvider), same(backend));
    });
  }
  test('a connected Remote link reports the actual selected path', () async {
    final relay = FakeRelayBackend(user: sampleRelayUser)..path = RelayPath.p2p;
    final link = RelayHostLink(backend: relay, hostId: 'mac', resolveHost: () async => sampleRelayHosts.first);
    addTearDown(link.close);
    await link.open();
    expect(link.status.isConnected, isTrue);
    expect(link.status.path, RelayPath.p2p);
  });
}

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dsh_app/state/update_state.dart';
import 'package:dsh_app/update/update_http.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final badCache in [true, false]) {
    for (final stop in ['complete', 'headers', 'body']) {
      test('${badCache ? 'bad complete cache' : 'uncached control'} $stop: downloading phase and retry', () async {
        final dir = await Directory.systemTemp.createTemp('updater-retry-phase-');
        const name = 'dsh-go-1.2.0-arm64.apk';
        final bytes = Uint8List.fromList(List.generate(1024 * 1024, (i) => i % 251));
        final target = File('${dir.path}/$name');
        if (badCache) await target.writeAsBytes(Uint8List(bytes.length));
        final headersEntered = Completer<void>();
        final sendHeaders = Completer<void>();
        final sendRest = Completer<void>();
        final bodyProgress = Completer<void>();
        final url = Uri.parse(fixtureFeed).resolve(name);
        var requests = 0;
        final http = FakeHttp({
          '$url': (_, requestHeaders) async {
            requests++;
            if (requests > 1) {
              final start = int.tryParse(
                RegExp(r'^bytes=(\d+)-$').firstMatch(requestHeaders['range'] ?? '')?.group(1) ?? '',
              ) ?? 0;
              return UpdateHttpResponse(
                status: start == 0 ? 200 : 206,
                headers: {
                  if (start != 0) 'content-range': 'bytes $start-${bytes.length - 1}/${bytes.length}',
                },
                contentLength: bytes.length - start,
                body: Stream.value(bytes.sublist(start)),
              );
            }
            headersEntered.complete();
            await sendHeaders.future;
            final body = StreamController<List<int>>();
            body.add(bytes.sublist(0, 600 * 1024));
            unawaited(sendRest.future.then((_) {
              if (body.hasListener) body.add(bytes.sublist(600 * 1024));
              unawaited(body.close());
            }));
            return UpdateHttpResponse(status: 200, contentLength: bytes.length, body: body.stream);
          },
        });
        SharedPreferences.setMockInitialValues({
          signedOfferKey: await signedOffer({
            'schema': 1,
            'version': '1.2.0',
            'tag': 'v1.2.0',
            'assets': {
              'arm64': {
                'name': name,
                'url': '$url',
                'size': bytes.length,
                'sha256': sha256.convert(bytes).toString(),
              },
            },
          }),
        });
        final installer = FakeInstaller();
        final container = ProviderContainer(
          overrides: [
            updateHttpProvider.overrideWithValue(http),
            updateInstallerProvider.overrideWithValue(installer),
            updateSourcesProvider.overrideWithValue(signedSources()),
            updateFlavorNameProvider.overrideWithValue('arm64'),
            updateDirectoryProvider.overrideWithValue(() async => dir),
          ],
        );
        Future<void>? pending;
        addTearDown(() async {
          if (!sendHeaders.isCompleted) sendHeaders.complete();
          if (!sendRest.isCompleted) sendRest.complete();
          await pending;
          container.dispose();
          await dir.delete(recursive: true);
        });
        final controller = container.read(appUpdateProvider.notifier);
        await controller.ready;
        container.listen(appUpdateProvider, (_, next) {
          if (next.received >= 512 * 1024 && !bodyProgress.isCompleted) bodyProgress.complete();
        });
        pending = controller.startDownload();
        await headersEntered.future.timeout(const Duration(seconds: 5));
        final duringHeaders = container.read(appUpdateProvider).task;
        expect(await target.exists(), isFalse, reason: 'bad cached file was really hashed and removed');
        if (stop == 'headers') controller.cancelDownload();
        sendHeaders.complete();
        UpdateTaskPhase? duringBody;
        if (stop != 'headers') {
          await bodyProgress.future.timeout(const Duration(seconds: 5));
          duringBody = container.read(appUpdateProvider).task;
          if (stop == 'body') controller.cancelDownload();
        }
        // Release the producer after requesting cancellation, before awaiting
        // the cancelled transaction's cleanup.
        sendRest.complete();
        await pending;
        if (stop != 'complete') {
          expect(container.read(appUpdateProvider).task, UpdateTaskPhase.idle);
          expect(await target.exists(), isFalse);
          pending = controller.startDownload();
          await pending;
        }
        expect(container.read(appUpdateProvider).task, UpdateTaskPhase.ready);
        expect(await target.readAsBytes(), bytes);
        expect(requests, stop == 'complete' ? 1 : 2);
        expect(installer.installed, isEmpty);
        expect(duringHeaders, UpdateTaskPhase.downloading);
        if (duringBody != null) expect(duringBody, UpdateTaskPhase.downloading);
      });
    }
  }
}

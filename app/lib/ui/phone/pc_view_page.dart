// 电脑对话: the PC's AIWorld page in a WebView, through [PcViewLink].
//
// The WebView only ever loads the phone's own loopback listener; anything else
// it is asked to open is refused. A scanned pairing code goes straight into
// AIWorld's own pairing page and is not kept, shown or logged here.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../l10n/l10n.dart';
import '../../phone/link/phone_link.dart';
import '../../phone/pc_view/pc_view_link.dart';
import '../theme/app_icons.dart';
import '../web/web_view_guard.dart';

String pcViewLabel(L10n l10n, PcViewStatus status) => switch (status) {
  PcViewStatus.off => l10n.pcViewOff,
  PcViewStatus.connecting => l10n.pcViewConnecting,
  PcViewStatus.ready => l10n.pcViewReady,
  PcViewStatus.unreachable => l10n.pcViewUnreachable,
  PcViewStatus.retrying => l10n.pcViewRetrying,
  PcViewStatus.idle => l10n.pcViewIdle,
  PcViewStatus.configuration => l10n.pcViewConfiguration,
  PcViewStatus.fingerprint => l10n.pcViewFingerprint,
};

class PcViewPage extends ConsumerStatefulWidget {
  const PcViewPage({super.key});

  @override
  ConsumerState<PcViewPage> createState() => _PcViewPageState();
}

class _PcViewPageState extends ConsumerState<PcViewPage> {
  late final PcViewLink _link;
  late final AppLifecycleListener _lifecycle;
  late final WebViewGuard _guard = WebViewGuard(onGone: (_) => unawaited(_reload()));
  WebViewController? _controller;
  int? _loadedPort;

  @override
  void initState() {
    super.initState();
    _link = PcViewLink(ref.read(phoneLinkProvider).connectRelay);
    _link.addListener(_changed);
    // A hidden page holds no listener and no relay login.
    _lifecycle = AppLifecycleListener(onHide: () => unawaited(_link.stop()), onShow: () => unawaited(_open()));
    unawaited(_open());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _link.removeListener(_changed);
    _link.dispose();
    WebViewGuard.release(_controller);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  Future<void> _open() async {
    await _link.start();
    final port = _link.port;
    if (!mounted || port == null) return;
    final controller = _controller ?? await _createController();
    if (!mounted || controller == null) return;
    if (_loadedPort != port) {
      _loadedPort = port;
      await controller.loadRequest(pcViewHomeUri(port));
    }
  }

  Future<WebViewController?> _createController() async {
    final controller = WebViewController();
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          final port = _link.port;
          return port != null && pcViewAllows(request.url, port)
              ? NavigationDecision.navigate
              : NavigationDecision.prevent;
        },
      ),
    );
    final platform = controller.platform;
    if (platform is AndroidWebViewController) {
      await platform.setAllowFileAccess(false);
      await platform.setAllowContentAccess(false);
      await platform.setMixedContentMode(MixedContentMode.neverAllow);
      await platform.setGeolocationEnabled(false);
      final cookies = WebViewCookieManager().platform as AndroidWebViewCookieManager;
      await cookies.setAcceptThirdPartyCookies(platform, false);
    }
    if (!mounted) return null;
    await _guard.attach(controller, dark: Theme.of(context).brightness == Brightness.dark, textZoom: 100);
    if (!mounted) return null;
    setState(() => _controller = controller);
    return controller;
  }

  Future<void> _reload() async {
    _loadedPort = null;
    await _open();
  }

  Future<void> _scan() async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final scanned = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const _PairScanner(), fullscreenDialog: true),
    );
    if (!mounted || scanned == null) return;
    final token = pcViewPairingToken(scanned);
    if (token == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pcViewBadCode)));
      return;
    }
    await _link.start();
    final port = _link.port;
    final controller = _controller ?? await _createController();
    if (!mounted || port == null || controller == null) return;
    _loadedPort = port;
    await controller.loadRequest(pcViewPairUri(port, token));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _link.status;
    final controller = _controller;
    final problem = switch (status) {
      PcViewStatus.ready || PcViewStatus.connecting => false,
      _ => true,
    };
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.pcViewTitle),
        actions: [
          IconButton(tooltip: l10n.pcViewScan, icon: const Icon(AppIcons.qrCode), onPressed: () => unawaited(_scan())),
          IconButton(tooltip: l10n.pcViewReconnect, icon: const Icon(AppIcons.refresh), onPressed: () => unawaited(_reload())),
        ],
      ),
      body: Column(
        children: [
          if (problem || status == PcViewStatus.connecting)
            Material(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: ListTile(
                dense: true,
                title: Text(pcViewLabel(l10n, status)),
                subtitle: status == PcViewStatus.ready ? null : Text(l10n.pcViewScanHint),
                trailing: problem
                    ? TextButton(onPressed: () => unawaited(_reload()), child: Text(l10n.pcViewReconnect))
                    : null,
              ),
            ),
          Expanded(
            child: controller == null
                ? const Center(child: CircularProgressIndicator())
                : WebViewWidget(controller: controller),
          ),
        ],
      ),
    );
  }
}

/// Camera only: returns the first QR text and closes.
class _PairScanner extends StatefulWidget {
  const _PairScanner();

  @override
  State<_PairScanner> createState() => _PairScannerState();
}

class _PairScannerState extends State<_PairScanner> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  late final Future<void> _initialization;
  bool _reported = false;

  @override
  void initState() {
    super.initState();
    // Same ML Kit start-up as the remote pairing scanner (pairing_page.dart).
    _initialization = !kIsWeb && defaultTargetPlatform == TargetPlatform.android
        ? const MethodChannel('dsh/app').invokeMethod<void>('initializePairingScanner')
        : Future<void>.value();
  }

  @override
  void dispose() {
    unawaited(_controller.dispose());
    super.dispose();
  }

  void _report(BarcodeCapture capture) {
    if (!mounted || _reported) return;
    for (final code in capture.barcodes) {
      final text = code.rawValue;
      if (text == null || text.isEmpty) continue;
      _reported = true;
      unawaited(_controller.stop());
      Navigator.of(context).pop(text);
      return;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.pcViewScan)),
      body: FutureBuilder<void>(
        future: _initialization,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(l10n.pcViewCameraFailed));
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          return MobileScanner(
            controller: _controller,
            onDetect: _report,
            errorBuilder: (context, error) => Center(child: Text(l10n.pcViewCameraFailed)),
          );
        },
      ),
    );
  }
}

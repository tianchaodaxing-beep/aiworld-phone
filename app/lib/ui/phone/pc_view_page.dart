// 电脑对话: the PC's AIWorld page in a WebView, through [PcViewLink].
//
// The WebView only ever loads the phone's own loopback listener; a link to a
// web page elsewhere goes to the phone's browser, and anything else is refused.
// The WebView lives only while the listener is open: when the link stops
// (app away for [_awayTime], reconnect) the view is destroyed, so its scripts
// never send the session cookie to a port that is no longer ours. A short trip
// to another app keeps both, so coming back shows the same page at once
// instead of loading it again (owner, 2026-12-06 22:02:30: 「每次这样子是很麻烦的」).
// Back goes back inside AIWorld first. As the app's home (界面 › 电脑 AI世界)
// the page leaves the app from AIWorld's first page and offers a key to the
// phone's own interface. A scanned pairing
// code goes straight into AIWorld's own pairing page and is not kept, shown or
// logged here; the scanner's window is kept out of screenshots and the app
// switcher.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

import '../../l10n/l10n.dart';
import '../../phone/link/phone_link.dart';
import '../../phone/pc_view/pc_view_fit.dart';
import '../../phone/pc_view/pc_view_link.dart';
import '../../state/ui_mode_state.dart';
import '../theme/app_icons.dart';
import '../web/web_view_guard.dart';

const _app = MethodChannel('dsh/app');

bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

String pcViewLabel(L10n l10n, PcViewStatus status) => switch (status) {
  PcViewStatus.off => l10n.pcViewOff,
  PcViewStatus.connecting => l10n.pcViewConnecting,
  PcViewStatus.ready => l10n.pcViewReady,
  PcViewStatus.unreachable => l10n.pcViewUnreachable,
  PcViewStatus.retrying => l10n.pcViewRetrying,
  PcViewStatus.idle => l10n.pcViewIdle,
  PcViewStatus.configuration => l10n.pcViewConfiguration,
  PcViewStatus.fingerprint => l10n.pcViewFingerprint,
  PcViewStatus.refused => l10n.pcViewRefused,
};

/// The listener's last port, in this app's own preferences (no secret: a port).
class _SavedPort implements PcViewPortMemory {
  const _SavedPort();

  static const _key = 'pc_view.listener_port';

  @override
  Future<int?> load() async => (await SharedPreferences.getInstance()).getInt(_key);

  @override
  Future<void> save(int port) async {
    await (await SharedPreferences.getInstance()).setInt(_key, port);
  }
}

/// How long the app may stay in the background before the link and the page
/// close; within it, coming back keeps the loaded page.
const _awayTime = Duration(minutes: 15);

class PcViewPage extends ConsumerStatefulWidget {
  const PcViewPage({super.key, this.home = false});

  /// The app's home (界面 › 电脑 AI世界): back leaves the app from AIWorld's
  /// first page, and a key leads to the phone's own interface.
  final bool home;

  @override
  ConsumerState<PcViewPage> createState() => _PcViewPageState();
}

class _PcViewPageState extends ConsumerState<PcViewPage> {
  late final PcViewLink _link;
  late final AppLifecycleListener _lifecycle;
  // A dead renderer runs no scripts and its view may not be used any more,
  // so that view is only dropped, never blanked.
  late final WebViewGuard _guard = WebViewGuard(onGone: (_) => unawaited(_rebuildView(blank: false)));
  WebViewController? _controller;
  Future<WebViewController?>? _creating;
  int? _loadedPort;
  Timer? _away;

  /// When the app went to the background: Android may freeze a hidden app
  /// and its timers with it, so coming back also checks the clock.
  DateTime? _hiddenAt;

  /// Counts retired views; a view set up across a retirement is discarded.
  int _epoch = 0;

  @override
  void initState() {
    super.initState();
    _link = PcViewLink(ref.read(phoneLinkProvider).connectRelay, portMemory: const _SavedPort());
    _link.addListener(_changed);
    // A page hidden for longer than [_awayTime] holds no listener, no relay
    // login and no running page.
    _lifecycle = AppLifecycleListener(onHide: _hide, onShow: _show);
    unawaited(_open());
    // Built while the app is already in the background: no onHide comes.
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) _hide();
  }

  @override
  void dispose() {
    _away?.cancel();
    _lifecycle.dispose();
    _link.removeListener(_changed);
    _link.dispose();
    _retireView(rebuild: false);
    _guard.dispose();
    super.dispose();
  }

  void _hide() {
    _away?.cancel();
    _hiddenAt = DateTime.now();
    _away = Timer(_awayTime, _leave);
  }

  /// Away too long: the page and the link close, as they did on every hide.
  void _leave() {
    _away?.cancel();
    _away = null;
    _retireView();
    unawaited(_link.stop());
  }

  void _show() {
    final hiddenAt = _hiddenAt;
    _hiddenAt = null;
    final kept = _away?.isActive ?? false;
    _away?.cancel();
    _away = null;
    if (kept && hiddenAt != null && DateTime.now().difference(hiddenAt) >= _awayTime) {
      // The timer was frozen with the app: what it would have done, now.
      _leave();
    } else if (kept && _link.open) {
      // Back within the time: the same page, with the relay login checked now.
      unawaited(_link.resume());
      return;
    }
    unawaited(_open());
  }

  /// Back goes back inside AIWorld first; on its first page it leaves (the
  /// app's home) or closes this page.
  Future<void> _back() async {
    final controller = _controller;
    try {
      if (controller != null && await controller.canGoBack()) {
        await controller.goBack();
        return;
      }
    } on Object {
      // A retired view: leave as if there were no history.
    }
    if (!mounted) return;
    if (widget.home) {
      await SystemNavigator.pop();
    } else if (ModalRoute.of(context)?.isCurrent ?? false) {
      // A second quick press finds this page already leaving: it must not
      // close the page underneath.
      Navigator.of(context).pop();
    }
  }

  void _changed() {
    if (!mounted) return;
    if (!_link.open && _controller != null) {
      _retireView();
    } else {
      setState(() {});
    }
  }

  Future<void> _open() async {
    await _link.start();
    if (!mounted || !_link.open) return;
    await _load(pcViewHomeUri, onlyIfNew: true);
  }

  /// Loads [page] on the listener's port. A failed WebView setup or load
  /// closes the link, so the page shows 重新连接 instead of a spinner; nothing
  /// is thrown into an unawaited caller.
  Future<void> _load(Uri Function(int port) page, {bool onlyIfNew = false}) async {
    try {
      final controller = await _view();
      final port = _link.port;
      if (!mounted || controller == null || port == null) return;
      if (onlyIfNew && _loadedPort == port) return;
      _loadedPort = port;
      await controller.loadRequest(page(port));
    } on Object {
      if (mounted) unawaited(_link.stop());
    }
  }

  /// The one WebView for the open listener; concurrent callers share its setup.
  Future<WebViewController?> _view() {
    final controller = _controller;
    if (controller != null) return Future.value(controller);
    final pending = _creating;
    if (pending != null) return pending;
    final next = _createController();
    _creating = next;
    void done() {
      if (identical(_creating, next)) _creating = null;
    }

    unawaited(next.then<void>((_) => done(), onError: (Object _) => done()));
    return next;
  }

  Future<WebViewController?> _createController() async {
    final epoch = _epoch;
    final controller = WebViewController();
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          // A retired view, or one whose listener is gone, opens nothing.
          final port = _link.port;
          if (!identical(controller, _controller) || port == null) return NavigationDecision.prevent;
          if (pcViewAllows(request.url, port)) return NavigationDecision.navigate;
          if (request.isMainFrame && pcViewOpensOutside(request.url)) {
            unawaited(
              launchUrl(Uri.parse(request.url), mode: LaunchMode.externalApplication).catchError((Object _) => false),
            );
          }
          return NavigationDecision.prevent;
        },
        onPageStarted: (url) {
          // Android skips onNavigationRequest for some POST navigations: a
          // document from anywhere else drops the view. Never log the URL.
          // Events of a retired view (its blank page included) are ignored.
          if (!identical(controller, _controller)) return;
          final port = _link.port;
          if (port == null || !pcViewAllows(url, port)) unawaited(_rebuildView());
        },
        onPageFinished: (url) {
          // Fits AI世界 to the phone screen; only on our own listener's pages.
          if (!identical(controller, _controller)) return;
          final port = _link.port;
          if (port == null || !pcViewAllows(url, port)) return;
          unawaited(
            // Nothing is logged here, so no page address reaches a log; if the script
            // does not run, the page simply keeps its desktop layout.
            controller.runJavaScript(pcViewFitScript).catchError((Object _) {}),
          );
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
    if (mounted && _link.open) {
      await _guard.attach(controller, dark: Theme.of(context).brightness == Brightness.dark, textZoom: 100);
    }
    if (!mounted || !_link.open || epoch != _epoch) {
      // The listener closed or the page was retired during setup (its guard
      // subscription went with it): this view must not load anything.
      WebViewGuard.release(controller);
      return null;
    }
    setState(() => _controller = controller);
    return controller;
  }

  /// Blanks the WebView at once, so its scripts stop sending requests, and
  /// destroys it once no frame shows it: a hidden app may draw no frame for a
  /// long time.
  void _retireView({bool rebuild = true, bool blank = true}) {
    final controller = _controller;
    _controller = null;
    _creating = null;
    _epoch++;
    _loadedPort = null;
    _guard.dispose();
    if (blank && controller != null) {
      unawaited(controller.loadHtmlString('<!doctype html><title></title>').catchError((Object _) {}));
    }
    WebViewGuard.release(controller);
    if (rebuild && mounted) setState(() {});
  }

  /// The renderer died or the page left the listener: a fresh view, same link.
  Future<void> _rebuildView({bool blank = true}) async {
    _retireView(blank: blank);
    await _open();
  }

  Future<void> _reconnect() async {
    await _link.stop();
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
    if (!mounted || !_link.open) return;
    await _load((port) => pcViewPairUri(port, token));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _link.status;
    final controller = _controller;
    final working = status == PcViewStatus.ready || status == PcViewStatus.connecting;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.home,
          leading: widget.home
              ? IconButton(
                  tooltip: l10n.pcViewToPhone,
                  icon: const Icon(AppIcons.swap),
                  onPressed: () => unawaited(ref.read(uiModeProvider.notifier).set(UiMode.native)),
                )
              : null,
          title: Text(l10n.pcViewTitle),
          actions: [
            IconButton(tooltip: l10n.pcViewScan, icon: const Icon(AppIcons.qrCode), onPressed: () => unawaited(_scan())),
            IconButton(
              tooltip: l10n.pcViewReconnect,
              icon: const Icon(AppIcons.refresh),
              onPressed: () => unawaited(_reconnect()),
            ),
          ],
        ),
        body: Column(
          children: [
            if (status != PcViewStatus.ready)
              Material(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                child: ListTile(
                  dense: true,
                  title: Text(pcViewLabel(l10n, status)),
                  trailing: working
                      ? null
                      : TextButton(onPressed: () => unawaited(_reconnect()), child: Text(l10n.pcViewReconnect)),
                ),
              ),
            Expanded(
              child: controller != null
                  // Touches on the page are what keeps the link from idling out.
                  ? Listener(onPointerDown: (_) => _link.touch(), child: WebViewWidget(controller: controller))
                  : working
                  ? const Center(child: CircularProgressIndicator())
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

/// Camera only: returns the first QR text and closes. Its window stays out of
/// screenshots and the app switcher while it is open.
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
    if (_android) unawaited(_secure(true));
    // ML Kit's start-up provider is off for privacy; this page starts it itself.
    _initialization = _android ? _app.invokeMethod<void>('initializePcViewScanner') : Future<void>.value();
  }

  @override
  void dispose() {
    if (_android) unawaited(_secure(false));
    unawaited(_controller.dispose());
    super.dispose();
  }

  static Future<void> _secure(bool on) async {
    try {
      await _app.invokeMethod<void>('setSecureScreen', on);
    } on Object {
      // Best effort: the code is single use and expires in 5 minutes.
    }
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
          return Stack(
            fit: StackFit.expand,
            children: [
              MobileScanner(
                controller: _controller,
                onDetect: _report,
                errorBuilder: (context, error) => Center(child: Text(l10n.pcViewCameraFailed)),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        child: Text(l10n.pcViewScanHint, style: const TextStyle(color: Colors.white)),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

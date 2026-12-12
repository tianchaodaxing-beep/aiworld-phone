// 电脑对话: the PC's AIWorld page in a WebView, through [PcViewLink].
//
// The WebView only ever loads the phone's own loopback listener; a link to a
// web page elsewhere goes to the phone's browser, and anything else is refused.
// The WebView lives only while the listener is open: when the link stops
// (app away for [_awayTime], reconnect) the view is destroyed and only the
// status line stays, so its scripts never send the session cookie to a port
// that is no longer ours. While the link retries with its listener open, the
// page stays and what it shows can still be read. A short trip to another app
// keeps both, so coming back shows the same page at once instead of loading
// it again, and the page is told it is in front ([pcViewWakeScript]) so AIWorld
// catches up on what changed on the PC meanwhile. Until a load has finished,
// a placeholder with its step and progress covers the WebView, so a cold start
// shows no blank page; a failed load stays covered and loads again once the
// link is back. When AIWorld sends the page to its pairing page, the status
// line asks for a new scan. Nothing of the page is kept on the phone.
// Back goes back inside AIWorld first. As the app's home (界面 › 电脑 AI世界)
// the page leaves the app from AIWorld's first page and offers a key to the
// app's settings. A scanned pairing
// code goes straight into AIWorld's own pairing page and is not kept, shown or
// logged here; the scanner's window is kept out of screenshots and the app
// switcher.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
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
import '../../phone/pc_view/pc_desk_fit.dart';
import '../../phone/pc_view/pc_view_fit.dart';
import '../../phone/pc_view/pc_view_link.dart';
import '../settings/settings_screen.dart';
import '../theme/app_icons.dart';
import '../web/web_file_chooser.dart';
import '../web/web_view_guard.dart';

const _app = MethodChannel('dsh/app');

// Let the platform view own each Android touch sequence from its first event.
// Chromium handles pan, hit-testing and click cancellation after a drag.
const _androidGestures = <Factory<OneSequenceGestureRecognizer>>{
  Factory<EagerGestureRecognizer>(EagerGestureRecognizer.new),
};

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

/// How long a load may go without finishing before the page says the PC is
/// not answering. A PC that lost power can leave its old port on the relay
/// accepting connections for a while with nothing behind it, so the link looks
/// up while the page never arrives.
const _slowTime = Duration(seconds: 20);

/// The app's settings, from 电脑 AI世界 as the home and from its setup guide.
class PcSettingsButton extends StatelessWidget {
  const PcSettingsButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    key: const ValueKey('pc-settings'),
    tooltip: context.l10n.pcViewSettings,
    icon: const Icon(AppIcons.settings),
    onPressed: () =>
        unawaited(Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()))),
  );
}

/// What covers the page until it has loaded: the current [step] and, once the
/// page is loading, its [progress] (0–1).
class PcViewPlaceholder extends StatelessWidget {
  const PcViewPlaceholder({super.key, required this.step, this.progress});

  final String step;
  final double? progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      key: const ValueKey('pc-view-placeholder'),
      color: theme.colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 20),
              Text(step, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              SizedBox(width: 200, child: LinearProgressIndicator(value: progress)),
            ],
          ),
        ),
      ),
    );
  }
}

class PcViewPage extends ConsumerStatefulWidget {
  const PcViewPage({super.key, this.home = false, this.link});

  /// The app's home (界面 › 电脑 AI世界): back leaves the app from AIWorld's
  /// first page, and a key leads to the app's settings.
  final bool home;

  /// Stands in for the relay link (tests); the page disposes it.
  @visibleForTesting
  final PcViewLink? link;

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
  WebFileChooser? _files;
  // Lazy second page, same listener and cookie jar. Switching never navigates
  // the chat away from a draft or drops a half-written desk reply.
  WebViewController? _desk;
  WebFileChooser? _deskFiles;
  bool _inDesk = false;
  bool _deskBusy = false;
  bool _deskFailed = false;
  Timer? _deskTimer;
  int _deskEpoch = 0;
  Future<WebViewController?>? _creating;
  int? _loadedPort;
  Timer? _away;

  /// Runs while a load has not finished; see [_slowTime].
  Timer? _slowTimer;

  /// A load went past [_slowTime]: the status line says the PC is not
  /// answering, and the load goes again every [_slowTime] until it finishes.
  bool _slow = false;

  /// When the app went to the background: Android may freeze a hidden app
  /// and its timers with it, so coming back also checks the clock.
  DateTime? _hiddenAt;

  /// Counts retired views; a view set up across a retirement is discarded.
  int _epoch = 0;

  /// The current view finished a load: the placeholder is gone.
  bool _shown = false;

  /// The current load's progress, 0–100.
  int _progress = 0;

  /// The last load of the page itself failed: it stays covered, and loads
  /// again once the link is back.
  bool _failed = false;

  /// AIWorld showed its pairing page on its own: the session is gone.
  bool _needsPairing = false;

  /// A scanned code is on its way through AIWorld's pairing page.
  bool _pairing = false;

  /// The link is being opened and has said nothing yet: the placeholder, not
  /// 「已关闭」.
  bool _opening = false;

  PcViewStatus? _lastStatus;

  @override
  void initState() {
    super.initState();
    _link = widget.link ?? PcViewLink(ref.read(phoneLinkProvider).connectRelay, portMemory: const _SavedPort());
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
    _slowTimer?.cancel();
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
      // Back within the time: the same page, with the relay login checked now,
      // then told it is in front so it catches up with the PC.
      unawaited(_link.resume().then((_) => _wake()));
      return;
    }
    unawaited(_open());
  }

  /// AIWorld checks its connection and resubscribes from where it left off
  /// when its document turns visible; this WebView is never paused or resumed,
  /// so it may not have noticed the app was away.
  void _wake() {
    final controller = _controller;
    final port = _link.port;
    if (!mounted || controller == null || !_shown || port == null || _loadedPort != port) return;
    final visible = _inDesk ? _desk : controller;
    if (visible != null) unawaited(visible.runJavaScript(pcViewWakeScript).catchError((Object _) {}));
  }

  /// Back goes back inside AIWorld first; on its first page it leaves (the
  /// app's home) or closes this page.
  Future<void> _back() async {
    if (_inDesk) {
      _selectDesk(false);
      return;
    }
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
    final status = _link.status;
    final back = status == PcViewStatus.ready && _lastStatus != PcViewStatus.ready;
    _lastStatus = status;
    if (!_link.open && _controller != null) {
      _retireView();
      return;
    }
    final controller = _controller;
    if (back && _failed && controller != null) {
      // The relay or the PC is back: the load that failed meanwhile goes again.
      _failed = false;
      _progress = 0;
      unawaited(controller.reload().catchError((Object _) {}));
    }
    setState(() {});
  }

  /// Where the page is now, from the WebView's events on our listener.
  void _noteUrl(String url) {
    final pair = pcViewIsPairPage(url);
    if (!pair) _pairing = false;
    final needs = pair && !_pairing;
    if (needs != _needsPairing) {
      if (needs) _dropDesk();
      setState(() => _needsPairing = needs);
    }
  }

  void _selectDesk(bool desk) {
    if (!_shown || _needsPairing || !_link.open || _inDesk == desk) return;
    _link.touch();
    (_inDesk ? _deskFiles : _files)?.invalidate();
    FocusManager.instance.primaryFocus?.unfocus();
    unawaited(SystemChannels.textInput.invokeMethod<void>('TextInput.hide'));
    setState(() => _inDesk = desk);
    if (desk && _desk == null && !_deskBusy) {
      unawaited(_openDesk());
    } else {
      _wake();
    }
  }

  Future<void> _openDesk() async {
    final port = _link.port;
    if (port == null || !_inDesk || _deskBusy) return;
    final generation = ++_deskEpoch;
    setState(() {
      _deskBusy = true;
      _deskFailed = false;
    });
    _deskTimer?.cancel();
    _deskTimer = Timer(_slowTime, _deskError);
    try {
      final view = _desk ?? await _createController(desk: true);
      if (generation != _deskEpoch || view == null || _link.port != port) return;
      // The desktop route owns its authenticated frame, renewal and access checks.
      await view.loadRequest(pcViewHomeUri(port).resolve('/desk'));
    } on Object {
      if (mounted && generation == _deskEpoch) _deskError();
    }
  }

  void _deskError() {
    _deskTimer?.cancel();
    setState(() {
      _deskBusy = false;
      _deskFailed = true;
    });
  }

  void _dropDesk({bool blank = true}) {
    _deskTimer?.cancel();
    _deskEpoch++;
    final desk = _desk;
    _desk = null;
    _inDesk = _deskBusy = _deskFailed = false;
    _deskFiles?.dispose();
    _deskFiles = null;
    if (blank && desk != null) {
      unawaited(desk.loadHtmlString('<!doctype html><title></title>').catchError((Object _) {}));
    }
    WebViewGuard.release(desk);
  }

  Future<void> _open() async {
    _opening = true;
    try {
      await _link.start();
    } finally {
      _opening = false;
    }
    if (!mounted) return;
    if (!_link.open) {
      // Closed for a reason: the status line says which.
      setState(() {});
      return;
    }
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
      setState(() {
        _shown = false;
        _progress = 0;
        _failed = false;
        _slow = false;
      });
      _armSlow();
      await controller.loadRequest(page(port));
    } on Object {
      if (mounted) unawaited(_link.stop());
    }
  }

  /// The chat WebView for the open listener; concurrent callers share its setup.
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

  Future<WebViewController?> _createController({bool desk = false}) async {
    final epoch = _epoch;
    final generation = _deskEpoch;
    final controller = WebViewController();
    bool current() => mounted && identical(controller, desk ? _desk : _controller);
    bool retired() => !mounted || !_link.open || epoch != _epoch || (desk && generation != _deskEpoch);
    final files = WebFileChooser(
      canChoose: () =>
          current() &&
          desk == _inDesk &&
          _link.open &&
          _shown &&
          !_needsPairing &&
          (!desk || (!_deskBusy && !_deskFailed)),
    );
    final background = Theme.of(context).colorScheme.surface;
    // Read before the first await: the theme does not change while the view is set up.
    final dark = Theme.of(context).brightness == Brightness.dark;
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    // Not the WebView's white while AIWorld draws its first frame.
    await controller.setBackgroundColor(background);
    await controller.setNavigationDelegate(
      NavigationDelegate(
        onNavigationRequest: (request) {
          // A retired view, or one whose listener is gone, opens nothing.
          final port = _link.port;
          if (!current() || port == null) return NavigationDecision.prevent;
          if (pcViewAllows(request.url, port)) return NavigationDecision.navigate;
          if (_inDesk == desk && request.isMainFrame && pcViewOpensOutside(request.url)) {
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
          if (!current()) return;
          files.invalidate();
          final port = _link.port;
          if (port == null || !pcViewAllows(url, port)) {
            unawaited(_rebuildView());
            return;
          }
          _noteUrl(url);
        },
        onProgress: (progress) {
          if (!desk && current() && !_shown) setState(() => _progress = progress);
        },
        onUrlChange: (change) {
          // AIWorld moves between its pages without loading a document.
          final url = change.url;
          final port = _link.port;
          if (!current() || url == null || port == null || !pcViewAllows(url, port)) return;
          files.invalidate();
          _noteUrl(url);
        },
        onWebResourceError: (error) {
          // The page itself did not load (the relay or the PC went away
          // mid-load): keep it covered until the link is back.
          if (!current() || error.isForMainFrame != true) return;
          files.invalidate();
          if (desk) {
            _deskError();
            return;
          }
          _dropDesk();
          setState(() {
            _failed = true;
            _shown = false;
          });
        },
        onPageFinished: (url) {
          // Fits AI世界 to the phone screen; only on our own listener's pages.
          if (!current()) return;
          final port = _link.port;
          if (port == null || !pcViewAllows(url, port)) return;
          _noteUrl(url);
          if (desk) {
            if (!current() || _deskFailed) return;
            _deskTimer?.cancel();
            setState(() => _deskBusy = false);
            unawaited(controller.runJavaScript(pcDeskFitScript).catchError((Object _) {}));
            return;
          }
          // A failed load ends with the WebView's own error page: still covered.
          if (!_failed && !_shown && mounted) {
            _slowTimer?.cancel();
            setState(() {
              _shown = true;
              _slow = false;
            });
          }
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
      await files.attach(controller);
      await platform.setMixedContentMode(MixedContentMode.neverAllow);
      await platform.setGeolocationEnabled(false);
      final cookies = WebViewCookieManager().platform as AndroidWebViewCookieManager;
      await cookies.setAcceptThirdPartyCookies(platform, false);
    }
    if (!retired()) {
      await _guard.attach(controller, dark: dark, textZoom: 100);
    }
    if (retired()) {
      // The listener closed or the page was retired during setup (its guard
      // subscription went with it): this view must not load anything.
      WebViewGuard.release(controller);
      files.dispose();
      return null;
    }
    if (desk) {
      _deskFiles = files;
      setState(() => _desk = controller);
    } else {
      _files = files;
      setState(() => _controller = controller);
    }
    return controller;
  }

  /// Blanks the WebView at once, so its scripts stop sending requests, and
  /// destroys it once no frame shows it: a hidden app may draw no frame for a
  /// long time.
  void _retireView({bool rebuild = true, bool blank = true}) {
    _dropDesk(blank: blank);
    final controller = _controller;
    _controller = null;
    _files?.dispose();
    _files = null;
    _creating = null;
    _epoch++;
    _loadedPort = null;
    _shown = false;
    _progress = 0;
    _failed = false;
    _slowTimer?.cancel();
    _slowTimer = null;
    _slow = false;
    _needsPairing = false;
    _pairing = false;
    _guard.dispose();
    if (blank && controller != null) {
      unawaited(controller.loadHtmlString('<!doctype html><title></title>').catchError((Object _) {}));
    }
    WebViewGuard.release(controller);
    if (rebuild && mounted) setState(() {});
  }

  void _armSlow() {
    _slowTimer?.cancel();
    _slowTimer = Timer(_slowTime, _onSlow);
  }

  /// The load is still not done: say so and try it again. Not while the app is
  /// in the background, so a hidden page sends nothing new; it checks again
  /// on the next tick.
  void _onSlow() {
    final controller = _controller;
    if (!mounted || _shown || controller == null) return;
    if (!_slow) setState(() => _slow = true);
    final state = WidgetsBinding.instance.lifecycleState;
    final hidden = state == AppLifecycleState.hidden || state == AppLifecycleState.paused;
    if (!hidden && _link.status == PcViewStatus.ready) {
      _progress = 0;
      unawaited(controller.reload().catchError((Object _) {}));
    }
    _armSlow();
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
    final scanned = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const _PairScanner(), fullscreenDialog: true));
    if (!mounted || scanned == null) return;
    final token = pcViewPairingToken(scanned);
    if (token == null) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.pcViewBadCode)));
      return;
    }
    await _link.start();
    if (!mounted || !_link.open) return;
    _pairing = true;
    _dropDesk();
    if (_needsPairing) setState(() => _needsPairing = false);
    await _load((port) => pcViewPairUri(port, token));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final status = _link.status;
    final controller = _controller;
    final working = status == PcViewStatus.ready || status == PcViewStatus.connecting;
    final starting = _opening && status == PcViewStatus.off;
    // Covered until a load finished, also while the link retries before the
    // first one: a page that was shown stays readable while it retries.
    final covered = controller == null ? starting || _link.open || working : !_shown;
    final tabs = _shown && !_needsPairing && !_pairing;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_back());
      },
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !widget.home,
          leading: widget.home ? const PcSettingsButton() : null,
          titleSpacing: tabs ? 0 : null,
          title: tabs
              ? SegmentedButton<bool>(
                  showSelectedIcon: false,
                  expandedInsets: EdgeInsets.zero,
                  style: SegmentedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 4)),
                  segments: [
                    ButtonSegment(value: false, label: Text(l10n.pcViewChatTab, maxLines: 1)),
                    ButtonSegment(value: true, label: Text(l10n.pcViewDeskTab, maxLines: 1)),
                  ],
                  selected: {_inDesk},
                  onSelectionChanged: (selection) => _selectDesk(selection.single),
                )
              : Text(widget.home ? l10n.stateUiPc : l10n.pcViewTitle),
          actions: [
            IconButton(
              tooltip: l10n.pcViewScan,
              icon: const Icon(AppIcons.qrCode),
              onPressed: () => unawaited(_scan()),
            ),
            IconButton(
              tooltip: l10n.pcViewReconnect,
              icon: const Icon(AppIcons.refresh),
              onPressed: () => unawaited(_reconnect()),
            ),
          ],
        ),
        body: Column(
          children: [
            if (status != PcViewStatus.ready && !starting)
              _StatusLine(
                key: const ValueKey('pc-view-status'),
                text: pcViewLabel(l10n, status),
                action: working
                    ? null
                    : TextButton(onPressed: () => unawaited(_reconnect()), child: Text(l10n.pcViewReconnect)),
              )
            else if (_slow && !_shown && !_needsPairing)
              _StatusLine(
                key: const ValueKey('pc-view-slow'),
                text: l10n.pcViewUnreachable,
                action: TextButton(onPressed: () => unawaited(_reconnect()), child: Text(l10n.pcViewReconnect)),
              )
            else if (_needsPairing)
              _StatusLine(
                key: const ValueKey('pc-view-needs-pairing'),
                text: l10n.pcViewNeedsPairing,
                action: TextButton(onPressed: () => unawaited(_scan()), child: Text(l10n.pcViewScan)),
              ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (controller != null)
                    // Touches on the page are what keeps the link from idling out.
                    Listener(
                      onPointerDown: (_) => _link.touch(),
                      child: IndexedStack(
                        index: _inDesk ? 1 : 0,
                        sizing: StackFit.expand,
                        children: [
                          WebViewWidget(
                            controller: controller,
                            gestureRecognizers: _android ? _androidGestures : const {},
                          ),
                          if (_desk case final desk?)
                            WebViewWidget(controller: desk, gestureRecognizers: _android ? _androidGestures : const {})
                          else
                            const SizedBox.shrink(),
                        ],
                      ),
                    ),
                  if (_inDesk && (_deskFailed || _deskBusy))
                    ColoredBox(
                      color: Theme.of(context).colorScheme.surface,
                      child: Center(
                        child: _deskFailed
                            ? TextButton(onPressed: () => unawaited(_openDesk()), child: Text(l10n.pcViewDeskRetry))
                            : const CircularProgressIndicator(),
                      ),
                    ),
                  if (covered)
                    PcViewPlaceholder(
                      step: status == PcViewStatus.ready ? l10n.pcViewStepPage : l10n.pcViewStepRelay,
                      progress: controller == null || _progress == 0 ? null : _progress / 100,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Why the page is not plain AIWorld right now, with what to do about it.
class _StatusLine extends StatelessWidget {
  const _StatusLine({super.key, required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Material(
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    child: ListTile(dense: true, title: Text(text), trailing: action),
  );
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

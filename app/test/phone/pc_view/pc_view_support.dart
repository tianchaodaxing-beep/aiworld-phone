// The PC view's relay link without sockets, for widget and golden tests: a
// test says when it is open and what it reports.

import 'dart:async';

import 'package:dsh_app/phone/pc_view/pc_view_link.dart';

class FakePcViewLink extends PcViewLink {
  FakePcViewLink() : super(() async => throw StateError('no relay in widget tests'));

  /// The listener's port once open (the page loads `http://127.0.0.1:<port>/`).
  static const listenerPort = 40123;

  /// What the link says once it has opened.
  PcViewStatus answer = PcViewStatus.ready;

  /// Holds start() until completed: a cold start still connecting.
  Completer<void>? gate;

  bool listening = false;
  int starts = 0;
  int resumes = 0;

  @override
  bool get open => listening;

  @override
  Future<void> start() async {
    starts++;
    final gate = this.gate;
    if (gate != null) await gate.future;
    if (listening) return;
    listening = true;
    port = listenerPort;
    say(answer);
  }

  @override
  Future<void> resume() async => resumes++;

  @override
  Future<void> stop([PcViewStatus next = PcViewStatus.off]) async {
    listening = false;
    port = null;
    say(next);
  }

  @override
  void touch() {}

  void say(PcViewStatus next) {
    status = next;
    notifyListeners();
  }
}

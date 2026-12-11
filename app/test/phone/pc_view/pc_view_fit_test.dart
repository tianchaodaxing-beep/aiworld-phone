import 'package:dsh_app/phone/pc_view/pc_view_fit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('runs once per page and only on narrow touch screens', () {
    expect(pcViewFitScript.trim(), startsWith('(() => {'));
    expect(pcViewFitScript.trim(), endsWith('})();'));
    expect(pcViewFitScript, contains('if (window.__aiworldPhoneFit) return;'));
    // Every layout rule sits in the one media block; nothing else changes the page's look.
    final css = RegExp(r'const css = `([^`]*)`;').firstMatch(pcViewFitScript)!.group(1)!.trim();
    expect(css, startsWith('@media (pointer: coarse) and (max-width: 700px) {'));
    expect(css, endsWith('}'));
    expect('@media'.allMatches(css), hasLength(1));
    expect('{'.allMatches(css).length, '}'.allMatches(css).length);
    expect(pcViewFitScript, isNot(contains('.style.')));
  });

  test('keeps the parent link of a subthread and drops only the project name', () {
    // The project item and the "/" separator after it go; a subthread keeps "parent / title".
    expect(pcViewFitScript, contains('nav ol > li:first-child:not(:last-child),\n'));
    expect(
      pcViewFitScript,
      contains('nav ol > li:first-child:not(:last-child) + li[aria-hidden="true"] { display: none !important; }'),
    );
    expect(pcViewFitScript, isNot(contains('li:not(:last-child)')));
    expect(pcViewFitScript, contains('[class*="-new-chat-kbd"] { display: none !important; }'));
    expect(pcViewFitScript, contains(r'li[class*="-thread-li "], li[class$="-thread-li"] { min-height: 44px;'));
  });

  test('closes only the permissions notice, through its own Dismiss button', () {
    expect(pcViewFitScript, contains("const TITLES = ['的权限已变更', 'Permissions have changed for'];"));
    expect(pcViewFitScript, contains("const DISMISS = ['忽略', 'Dismiss'];"));
    expect(
      pcViewFitScript,
      contains('if (TITLES.some((title) => (toast.innerText || \'\').includes(title))) button.click();'),
    );
  });

  test('the short phone drawer scrolls as one column', () {
    expect(pcViewFitScript, contains('[data-slot="sidebar"][data-mobile="true"] [data-pandao-sidebar]'));
    expect(pcViewFitScript, contains('overflow-y: auto;'));
    expect(pcViewFitScript, contains('[data-slot="scroll-area-viewport"]:has([data-slot="sidebar-content"])'));
    expect(pcViewFitScript, contains('max-height: none;'));
  });

  test('a collapsed attachment tap delegates to the same composer on the same page', () {
    expect(pcViewFitScript, contains('if (!event.isTrusted) return;'));
    expect(pcViewFitScript, contains('if (location.href !== page || !form.isConnected) return;'));
    expect(pcViewFitScript, contains('[data-chat-composer-footer="true"] input[type="file"][multiple]'));
  });

  test('matches each AI世界 control in both languages', () {
    for (final pair in [
      ['切换终端抽屉', 'Toggle terminal drawer'],
      ['切换会话详情面板', 'Toggle thread details panel'],
      ['切换右侧面板', 'Toggle right panel'],
      ['复制消息', 'Copy message'],
      ['从这条回复分叉', 'Fork from this response'],
      ['回复这条回答', 'Reply to this response'],
    ]) {
      expect(pcViewFitScript, contains('button[aria-label="${pair[0]}"]'));
      expect(pcViewFitScript, contains('button[aria-label="${pair[1]}"]'));
    }
  });

  test('sends nothing and stores nothing', () {
    for (final token in [
      'fetch(',
      'XMLHttpRequest',
      'sendBeacon',
      'WebSocket',
      'localStorage',
      'sessionStorage',
      'document.cookie',
      'postMessage',
      'import(',
    ]) {
      expect(pcViewFitScript, isNot(contains(token)), reason: token);
    }
  });
}

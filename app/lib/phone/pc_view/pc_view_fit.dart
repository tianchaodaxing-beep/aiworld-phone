// Fits the PC's AI世界 page to a phone screen inside the 电脑对话 WebView.
//
// It runs only in this app's WebView after each page load, so the PC's own
// AI世界 is not changed. Every layout rule is limited to narrow touch screens.
// It closes only AI世界's 「权限已变更」 notice, through AI世界's own Dismiss
// button: the phone link is paired with view-and-send permissions on purpose.
// File selection uses AI世界's own attachment input after a user tap.

// The labels below are AI世界's own, matched as they are, not text of this app.
// l10n:keep-begin
/// The script [PcViewPage] runs after each page load.
const pcViewFitScript = r'''
(() => {
  // AIWorld Phone: fits the PC's AI世界 page to a phone screen. Runs only in the phone app's WebView,
  // so the PC's own AI世界 is untouched. Every rule is limited to narrow touch screens.
  if (window.__aiworldPhoneFit) return;
  window.__aiworldPhoneFit = true;

  const mobileDrawer = '[data-slot="sidebar"][data-mobile="true"]';
  const listViewport = '[data-slot="scroll-area-viewport"]';
  const listContent = '[data-slot="sidebar-content"]';
  const drawerBody = `${mobileDrawer} :has(> div > ${listViewport} ${listContent})`;

  const css = `
@media (pointer: coarse) and (max-width: 700px) {
  /* The terminal drawer is a desktop tool; the phone link has no terminal anyway. */
  header[data-chat-header] button[aria-label="切换终端抽屉"],
  header[data-chat-header] button[aria-label="Toggle terminal drawer"] { display: none !important; }
  /* Header buttons at finger size. */
  header[data-chat-header] button[aria-label="切换会话详情面板"],
  header[data-chat-header] button[aria-label="Toggle thread details panel"],
  header[data-chat-header] button[aria-label="切换右侧面板"],
  header[data-chat-header] button[aria-label="Toggle right panel"],
  header[data-chat-header] [data-slot="sidebar-trigger"] { min-width: 44px !important; min-height: 44px !important; }
  /* The breadcrumb drops the project name, so the title is not cut short; a subthread keeps its parent link. */
  header[data-chat-header] nav ol > li:first-child:not(:last-child),
  header[data-chat-header] nav ol > li:first-child:not(:last-child) + li[aria-hidden="true"] { display: none !important; }
  /* A phone has no keyboard shortcuts: no "Ctrl+Shift+O" chip on 新对话. */
  [class*="-new-chat-kbd"] { display: none !important; }
  /* Copy, fork and reply under each answer, at finger size. */
  button[aria-label="复制消息"], button[aria-label="Copy message"],
  button[aria-label="从这条回复分叉"], button[aria-label="Fork from this response"],
  button[aria-label="回复这条回答"], button[aria-label="Reply to this response"] { min-width: 40px !important; min-height: 40px !important; }
  /* Conversation rows in the sidebar, at finger size. Matched by the class suffix AI世界 gives each row. */
  li[class*="-thread-li "], li[class$="-thread-li"] { min-height: 44px; display: flex; align-items: stretch; }
  li[class*="-thread-li "] > *, li[class$="-thread-li"] > * { min-height: 44px; flex: 1 1 auto; }
  /* Scroll the mobile drawer as one column so the header and footer cannot squeeze out the list. */
  ${drawerBody} {
    overflow-y: auto;
    overscroll-behavior-y: contain;
  }
  ${drawerBody} > div:has(> ${listViewport} ${listContent}) {
    flex: 0 0 auto;
    height: auto;
    overflow: visible;
  }
  ${drawerBody} > div > ${listViewport}:has(${listContent}) {
    height: auto;
    max-height: none;
    overflow: visible;
    mask: none;
  }
  [data-aiworld-phone-attach] {
    display: grid;
    place-items: center;
    flex: 0 0 44px;
    min-height: 44px;
    color: inherit;
  }
  /* Keep the virtual timeline as the scroller, including over code and tables. */
  [data-chat-canvas] {
    min-width: 0;
    min-height: 0;
  }
  [data-chat-canvas] .messages-timeline-scroll {
    overflow-y: auto !important;
    touch-action: pan-x pan-y pinch-zoom;
    scrollbar-gutter: auto;
  }
  [data-chat-canvas] [data-testid="timeline-minimap"] { display: none !important; }
  [data-chat-canvas] .messages-timeline-scroll .chat-content-lane {
    min-width: 0;
    overflow-wrap: anywhere;
  }
  [data-chat-canvas] .messages-timeline-scroll :is(pre, .chat-markdown-table-container, div:has(> table)) {
    max-width: 100%;
    overflow-x: auto;
    overscroll-behavior-y: auto;
  }
  [data-chat-canvas] [data-testid="composer-editor"] {
    font-size: max(16px, 1em);
    line-height: 1.45;
  }
  header[data-chat-header] nav { min-width: 0; overflow: hidden; }
  [data-chat-canvas] button[data-scroll-to-end="true"] {
    min-height: 44px;
    max-width: calc(100% - 24px);
  }
  [data-chat-canvas] button[data-scroll-to-end="true"] > span {
    min-width: 0;
    overflow: hidden;
    text-overflow: ellipsis;
    white-space: nowrap;
  }
}`;

  const addStyle = () => {
    if (document.getElementById('aiworld-phone-fit')) return;
    const style = document.createElement('style');
    style.id = 'aiworld-phone-fit';
    style.textContent = css;
    (document.head || document.documentElement).appendChild(style);
  };

  // The phone link is paired with view-and-send permissions on purpose, so AI世界 shows
  // "权限已变更" on every screen. Close it through AI世界's own Dismiss button, which also
  // remembers the choice for this address. No other notice is touched.
  const TITLES = ['的权限已变更', 'Permissions have changed for'];
  const DISMISS = ['忽略', 'Dismiss'];
  const phone = matchMedia('(pointer: coarse) and (max-width: 700px)');
  // The live list tests whether a touch has *already* left the end, before
  // Chromium has applied the movement. With one coalesced move the next
  // streamed chunk can therefore pull the reader straight back to the end.
  // The list's wheel path understands direction even on that first frame.
  // Keep real taps, horizontal scrolling, pinch and kinetic panning native.
  let drag;
  const passiveCapture = { capture: true, passive: true };
  const stop = () => { drag = null; };
  window.addEventListener('touchstart', (event) => {
    stop();
    if (!phone.matches || event.touches.length !== 1 || window.visualViewport?.scale > 1.01) return;
    const target = event.target;
    if (!(target instanceof Element) ||
        target.closest('input, textarea, select, [contenteditable="true"], [role="slider"], [role="dialog"], [data-chat-composer-form]')) return;
    const timeline = target.closest('[data-chat-canvas] .messages-timeline-scroll');
    const list = timeline || target.closest(drawerBody);
    if (!list || list.scrollHeight <= list.clientHeight) return;
    const touch = event.touches[0];
    drag = { list, timeline, target, x: touch.clientX, y: touch.clientY, top: list.scrollTop, delta: 0 };
  }, passiveCapture);
  window.addEventListener('touchmove', (event) => {
    const d = drag;
    if (!d) return;
    if (!phone.matches || event.touches.length !== 1 || !d.list.isConnected ||
        !window.getSelection()?.isCollapsed) return stop();
    const touch = event.touches[0];
    const delta = d.y - touch.clientY;
    if (!d.vertical) {
      const dx = Math.abs(touch.clientX - d.x);
      if (Math.max(dx, Math.abs(delta)) < 7) return;
      if (dx >= Math.abs(delta)) return stop();
      // An expanded log or an open media panel may itself scroll.
      for (let el = d.target; el && el !== d.list; el = el.parentElement) {
        if (el.scrollHeight > el.clientHeight + 1 && /auto|scroll/.test(getComputedStyle(el).overflowY) &&
            (delta < 0 ? el.scrollTop > 0 : el.scrollTop + el.clientHeight < el.scrollHeight - 1)) return stop();
      }
      d.vertical = true;
    }
    if (d.timeline && !d.released && delta < d.delta && d.list.scrollTop > 0) {
      d.released = true;
      d.list.dispatchEvent(new WheelEvent('wheel', { deltaY: delta - d.delta }));
    }
    d.delta = delta;
    // Some nested surfaces consume the pan without moving either scroller.
    // Wait for composited scrolling first. Never add to a native pan.
    if (d.pending || d.native) return;
    d.pending = true;
    requestAnimationFrame(() => requestAnimationFrame(() => {
      d.pending = false;
      if (drag !== d || !d.list.isConnected || !phone.matches) return;
      if (d.ended) stop();
      if (Math.abs(d.list.scrollTop - (d.applied ?? d.top)) > 1) {
        d.native = true;
        return;
      }
      d.list.scrollTop = d.top + d.delta;
      d.applied = d.list.scrollTop;
    }));
  }, passiveCapture);
  window.addEventListener('touchend', () => {
    // A short flick can end before its two animation frames arrive.
    if (drag?.pending) drag.ended = true;
    else stop();
  }, passiveCapture);
  window.addEventListener('touchcancel', stop, passiveCapture);
  window.addEventListener('pagehide', stop);
  const addCollapsedAttachment = () => {
    if (!phone.matches) {
      document.querySelector('[data-aiworld-phone-attach]')?.remove();
      return;
    }
    const expand = document.querySelector(
      '[data-chat-composer-mobile-collapsed="true"] button[data-chat-composer-transition-prompt="true"]',
    );
    const form = expand?.closest('[data-chat-composer-form="true"]');
    if (!form || form.querySelector('[data-aiworld-phone-attach]')) return;

    const button = document.createElement('button');
    button.type = 'button';
    button.setAttribute('data-aiworld-phone-attach', '');
    button.setAttribute('aria-label', document.documentElement.lang.startsWith('zh') ? '添加附件' : 'Attach files');
    button.textContent = '📎︎';
    button.addEventListener('pointerdown', (event) => event.preventDefault());
    button.addEventListener('click', (event) => {
      if (!event.isTrusted) return;
      const page = location.href;
      // React mounts the real attachment input when its own composer expands.
      expand.click();
      requestAnimationFrame(() => {
        if (location.href !== page || !form.isConnected) return;
        form.querySelector('[data-chat-composer-footer="true"] input[type="file"][multiple]')?.click();
      });
    });
    expand.after(button);
  };
  const sweep = () => {
    addStyle();
    addCollapsedAttachment();
    const viewport = document.querySelector('[data-slot="toast-viewport"]');
    if (!viewport) return;
    for (const button of viewport.querySelectorAll('button')) {
      if (!DISMISS.includes((button.innerText || '').trim())) continue;
      let toast = button;
      while (toast.parentElement && toast.parentElement !== viewport) toast = toast.parentElement;
      if (TITLES.some((title) => (toast.innerText || '').includes(title))) button.click();
    }
  };

  let queued = false;
  new MutationObserver(() => {
    if (queued) return;
    queued = true;
    requestAnimationFrame(() => {
      queued = false;
      sweep();
    });
  }).observe(document.documentElement, { childList: true, subtree: true });
  phone.addEventListener('change', addCollapsedAttachment);
  sweep();
})();
''';
// l10n:keep-end

/// What [PcViewPage] runs when the app comes back to the front with the page
/// kept: AI世界 checks its connection and catches up on what changed on the PC
/// when the document turns visible (its `visibilitychange` wakeup), and nothing
/// pauses or resumes this WebView, so the page may never hear the app was away.
/// It sends nothing anywhere.
const pcViewWakeScript = "document.dispatchEvent(new Event('visibilitychange'));";

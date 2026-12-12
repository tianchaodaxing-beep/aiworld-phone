// The PC route owns authentication, renewal, the original questions and all
// writes. Adapt only its same-origin desk frame, never an attachment preview.
// l10n:keep-begin
const pcDeskFitScript = r'''
(() => {
  if (window.__aiworldPhoneDesk) return;
  window.__aiworldPhoneDesk = true;
  const narrow = matchMedia('(pointer: coarse) and (max-width: 700px)');
  const style = (doc, css) => {
    const sheet = doc.createElement('style');
    sheet.textContent = '@media ' + narrow.media + '{' + css + '}';
    doc.head.appendChild(sheet);
  };
  style(document, `
    iframe[data-testid="desk-frame"][data-mobile-desk] {
      position: fixed !important; inset: 0 !important; z-index: 40;
      width: 100% !important; height: 100% !important; border: 0;
    }
  `);
  const css = `
    html:has(#confirm-list.is-active) { scroll-padding-top: 68px; }
    body:has(#confirm-list.is-active) { margin: 0; padding: 0 !important; background: var(--bg); }
    body:has(#confirm-list.is-active) :is(#pc-load,#desk-numbers,.assistant-section,#data-dates-strip),
    body:has(#confirm-list.is-active) > .topbar:not(:has(#connection.offline)),
    body:has(#confirm-list.is-active) > .topbar > :not(#connection) { display: none !important; }
    body:has(#confirm-list.is-active) > .topbar { min-height: 0; padding: 4px 12px; }
    body:has(#confirm-list.is-active) :is(.shell,main,#decision-pane,#daily-results),
    #confirm-list.is-active, #confirm-list.is-active :is(.confirm-body,.panel-scroll) {
      padding: 0 !important; margin: 0 !important; width: 100% !important; max-width: none !important;
      min-width: 0 !important; height: auto !important; min-height: 0 !important; max-height: none !important;
      overflow: visible !important; border: 0 !important; border-radius: 0; box-shadow: none;
    }
    #confirm-list.is-active { background: var(--bg); }
    #confirm-list.is-active > .panel-head {
      position: sticky; inset-block-start: 0; z-index: 10; padding: 6px 10px !important;
      display: grid !important; grid-template-columns: minmax(0,1fr) minmax(0,1fr) auto;
      gap: 6px !important; background: var(--surface); border-bottom: 1px solid var(--border);
    }
    #confirm-list.is-active > .panel-head :is(.panel-marker,.daily-heading,#confirm-hand,#confirm-all-desks,.flow-arrow,.flow-no,.flow-parts),
    #confirm-list.is-active #confirm-nav { display: none !important; }
    #confirm-list.is-active > .panel-head :is(.confirm-status,#fuse-status,#fuse-grid,.flow-step) {
      display: contents !important;
    }
    #confirm-list.is-active #fuse-grid .flow-step > button,
    #confirm-list.is-active [data-phone-filter] {
      display: flex !important; flex-direction: row !important; justify-content: center; align-items: center; min-width: 0 !important;
      width: 100% !important; height: auto !important; min-height: 44px; padding: 6px 10px !important;
      gap: 6px; border: none !important; border-radius: 12px !important; box-shadow: none !important;
      background: var(--surface-2) !important; color: var(--text-2) !important; font: 600 15px/1.3 system-ui;
    }
    #confirm-list.is-active #fuse-grid .flow-step > button :is(span,strong) {
      font: inherit !important; color: inherit !important; background: transparent !important;
    }
    #confirm-list.is-active #fuse-grid .flow-step > button i { display: none; }
    #confirm-list.is-active #fuse-grid .flow-step > button[aria-pressed="true"],
    #confirm-list.is-active [data-phone-filter][aria-expanded="true"] {
      background: var(--accent-soft) !important; color: var(--accent-strong) !important;
    }
    #confirm-list.is-active [data-phone-filter] { grid-column: 3; grid-row: 1; }
    #confirm-list.is-active .fuse-tools { grid-column: 1 / -1; max-height: 24dvh; overflow: auto; }
    #confirm-list.is-active:not([data-show-filters]) :is(.fuse-tools,#desk-sort,#decision-controls,.confirm-filters) {
      display: none !important;
    }
    #confirm-list.is-active[data-show-filters] > .panel-head { position: static; }
    #confirm-list.is-active #cards { gap: 12px; padding: 10px !important; }
    #confirm-list.is-active #cards .card {
      min-width: 0; width: 100%; border: 1px solid var(--border); border-radius: 16px; background: var(--surface);
      overflow-wrap: anywhere; scroll-margin-top: 12px;
    }
    #confirm-list.is-active #cards .group-heading { min-height: 0; padding: 8px 12px; flex-wrap: wrap; }
    #confirm-list.is-active #cards .question-body {
      min-width: 0; padding: 12px !important; grid-template-columns: minmax(0,1fr); gap: 10px;
    }
    #confirm-list.is-active #cards .question { font-size: 17px; line-height: 1.45; text-wrap: pretty; }
    #confirm-list.is-active #cards .question-context { font-size: 14px; line-height: 1.6; }
    #confirm-list.is-active #cards .card-top { flex-wrap: wrap; gap: 6px; }
    #confirm-list.is-active #cards .options {
      display: grid; grid-template-columns: minmax(0,1fr); gap: 8px; padding-top: 0; margin-top: 0; border: 0;
    }
    #confirm-list.is-active #cards .option {
      display: flex; width: 100%; min-height: 48px; align-items: center; gap: 10px;
      white-space: normal; text-align: start; font-size: 15px; line-height: 1.45;
      padding: 10px 12px; border-radius: 12px;
    }
    #confirm-list.is-active #cards .option-text { min-width: 0; overflow-wrap: anywhere; }
    #confirm-list.is-active #cards :is(.add-note,.attach,.submit,.copy,.item-link,.close-item,.loop-done-item) {
      min-height: 44px; display: inline-flex; align-items: center; justify-content: center;
    }
    #confirm-list.is-active #cards .close-item { min-width: 44px; }
    #confirm-list.is-active #cards :is(.compose-tools,.submit-row,.note-row) { flex-wrap: wrap; gap: 8px; }
    #confirm-list.is-active #cards textarea {
      box-sizing: border-box; width: 100%; min-height: 90px; font-size: 16px; scroll-margin-block: 72px;
    }
    #confirm-list.is-active #cards :is(img,video,pre,iframe) { max-width: 100%; }
    #confirm-list.is-active #cards pre { overflow-x: auto; }
    #confirm-list.is-active #cards [hidden] { display: none !important; }
  `;
  const seen = new WeakSet();
  const fit = (frame) => {
    frame.removeAttribute('data-mobile-desk');
    if (!narrow.matches || !frame.isConnected) return;
    const doc = frame.contentDocument;
    const list = doc?.getElementById('confirm-list');
    const head = list?.querySelector('.panel-head');
    if (!head || !list.querySelector('#cards') || !head.querySelector('#fuse-grid')) return;
    if (!head.querySelector('[data-phone-filter]')) {
      const button = doc.createElement('button');
      button.type = 'button';
      button.dataset.phoneFilter = '';
      button.textContent = '筛选';
      button.setAttribute('aria-expanded', 'false');
      button.addEventListener('click', () => {
        const open = list.toggleAttribute('data-show-filters');
        button.setAttribute('aria-expanded', String(open));
        button.textContent = open ? '收起' : '筛选';
      });
      head.appendChild(button);
      style(doc, css);
      // The saved desktop panel can be the dashboard, a report or a tool.
      // Enter the inbox once, preserving direct question links and filters.
      const board = doc.defaultView.Workbench;
      if (board && !['confirm', 'total'].includes(board.activePanel) && typeof board.selectPanel === 'function') {
        board.selectPanel('total', { remember: false });
      }
    }
    frame.setAttribute('data-mobile-desk', '');
  };
  const findFrame = () => {
    const frame = document.querySelector('iframe[data-testid="desk-frame"]');
    if (!frame || seen.has(frame)) return;
    seen.add(frame);
    frame.addEventListener('load', () => fit(frame));
    if (frame.contentDocument?.readyState === 'complete') fit(frame);
  };
  new MutationObserver(findFrame).observe(document.documentElement, { childList: true, subtree: true });
  narrow.addEventListener('change', () => {
    const frame = document.querySelector('iframe[data-testid="desk-frame"]');
    if (frame) fit(frame);
  });
  findFrame();
})();
''';
// l10n:keep-end

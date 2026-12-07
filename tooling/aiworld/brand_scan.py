#!/usr/bin/env python3
"""Scans the text a user can see for upstream brand words.

What is scanned (comments, identifiers and import paths are skipped):
  - ARB values under app/lib/l10n/parts (keys and "@key" metadata are skipped)
  - Android <string>, <item> values under app/android/app/src/main/res/values*
  - every Dart string literal under app/lib, except l10n/gen and *.g.dart
  - Kotlin string literals under app/android/app/src/main/kotlin
  - bundled .md .json .css .js .mjs .html text under app/assets (JSON: values only)
  - colour words (4D6BFE, 7A98FB) are also searched in the raw text of all Dart
    files and all Android resources.

Words that do not belong in our own product are listed in WORDS. Hits that are
real services or legal text are listed in ALLOWLIST, each with a reason.

    python3 tooling/aiworld/brand_scan.py [--root REPO] [--details] [--no-allowlist]

Prints a per-word and a per-file count table. Exit code 1 when any hit is not
covered by the allowlist.
"""
from __future__ import annotations

import argparse
import fnmatch
import json
import re
import sys
import xml.etree.ElementTree as ET
from collections import Counter, defaultdict
from dataclasses import dataclass
from pathlib import Path

# word -> compiled pattern. Latin words ignore case, except DSH (it would match
# ordinary words otherwise).
WORDS = {
    'DeepSeek': re.compile(r'deepseek', re.I),
    'DSH': re.compile(r'DSH'),
    'Deepy': re.compile(r'deepy', re.I),
    'dshtui': re.compile(r'dshtui', re.I),
    'DS Bot': re.compile(r'DS[ _-]?Bot', re.I),
    '鲸': re.compile('鲸'),
    'whale': re.compile(r'whale', re.I),
    '深度求索': re.compile('深度求索'),
    '想go就Go': re.compile(r'想\s*go\s*就\s*go', re.I),
    'Just Go': re.compile(r'Just Go', re.I),
    '4D6BFE': re.compile(r'4D6BFE', re.I),
    '7A98FB': re.compile(r'7A98FB', re.I),
}
COLOR_WORDS = ('4D6BFE', '7A98FB')


@dataclass(frozen=True)
class Allow:
    file: str            # glob on the repo-relative path (forward slashes)
    reason: str
    text: str | None = None   # regex on the literal / value (search)
    key: str | None = None    # glob on the ARB key or XML name
    words: tuple[str, ...] | None = None


# Real services, legal text and protocol strings stay as they are. One reason each.
# Matching is by ARB key, by narrow text pattern, or by file plus text; never a
# whole-file exemption for a file that also holds ordinary UI text.
ARB = 'app/lib/l10n/parts/*.arb'
DART = 'app/lib/*.dart'
KOTLIN = 'app/android/app/src/main/kotlin/*.kt'
ALLOWLIST: list[Allow] = [
    Allow(ARB, 'Disclaimer that this is not the official DeepSeek app (trademark safety).',
          key='stateAppDisclaimer'),
    Allow(ARB, 'DeepSeek account sign-in and wallet: the real service the user logs into and tops up.',
          key='engineAccount*|activityUsageBalance|viewBalanceTitle|hubSettingsAccount|hubSettingsSignInAccount|setupAwaitSignIn'
              '|stateDeepSeekAccount|stateAccountUnreachable|stateAccountUnavailable|shellConnectDeepSeek*'
              '|shellSignInDeepSeek|remotePairEntryHint|remotePairSubtitle|remotePairNeedsDeepSeek*'
              '|searchKwAccount|tavernErrorBalance|engineTranslationAccountPaid|engineChatLogUpload'
              '|engineSearchDeepSeek'),
    Allow(ARB, 'API Key titles and billing notes on the pages where the user pastes a DeepSeek key.',
          key='hubSettingsApiKey|shellApiKeyPrefixWarning|shellApiKeyBilling|tavernApiKey'
              '|tavernChannelDeepSeekNote|engineTranslationApiPaid'),
    Allow(ARB, 'DeepSeek speech recognition and voice output: the real service that does the work and bills it.',
          key='speech*|voiceMode*|harmonyVoiceAutoHint|iosSpeechCallEndNoRecognizer*'),
    Allow(ARB, 'Importing chats exported from DeepSeek: names the real source of the file.',
          key='localEnvTavernDetail|tavernEmptyMessage|tavernImportFromDeepSeek*|tavernDeepSeekTitle'
              '|tavernDeepSeekNotExport*'),
    Allow(ARB, 'DeepSeek as a model provider: channel list entry, official price basis, model-specific behaviour.',
          key='tavernInspectCost*|tavernShowUsageSubtitle|tavernCostAlertSubtitle|tavernSessionUsageCost'
              '|tavernStageCost|tavernGroupHelperModelNote|tavernToolPolicyNote|tavernChannelDeepSeek'
              '|tavernChannelDeepSeekApi*|tavernChannelsNote|tavernChannelDeleteMessage|tavernAuxiliary*'
              '|pluginsNamespaceDeepSeekModel|pluginsNamespaceAccountModel|viewModelProvidersHint'),
    Allow(ARB, 'About page: AGPL attribution to the upstream author, required by the licence.',
          key='hubAboutForkNotice'),
    Allow(ARB, 'The engine home folder variable $DSH_HOME in an install path typed on a computer.',
          key='shellSkillInstallDirectory'),
    Allow(DART, 'Env var names, log tags, shell markers and template placeholders the user never sees '
                '(includes the update feed settings and the delta patch magic).',
          text=r'DSHAPP|DSHGO_|__DSHGO|DSHDLT01|\bDSH_[A-Z0-9_]+|DSH__'),
    Allow(KOTLIN, 'Env var names, wire markers and log tags between the app and the engine; the user never sees them.',
          text=r'\bDSH_[A-Z0-9_]+'),
    Allow(KOTLIN, 'Package scope and env prefix inside script text written for the engine host; never displayed.',
          text=r"@deepseek-ai/|^DSH_$"),
    Allow('app/assets/engine/*.mjs', 'Engine bridge code: env vars, install paths and package names, not text anyone reads.',
          text=r"\bDSH_[A-Z0-9_]+|GUEST_DSH_BIN|isDSHRemoteError|@deepseek-ai/"),
    Allow('app/assets/islands/island.js', 'Page-bridge global variable set by the host page; never displayed.',
          text=r"__DSH_BOOT__"),
    Allow('app/assets/skills/*', 'Engine home folder variables and paths ($DSH_HOME, DSH_DIR) that skills tell the AI to read and write.',
          text=r"\bDSH_[A-Z0-9_]+"),
    Allow('app/assets/skills/*', 'Real npm package names (@deepseek-ai/dsh-*) that plugin code and docs import or install.',
          text=r"@deepseek-ai/"),
    Allow('app/assets/skills/dsh-go-ui/*', 'Saved UI-config slot id of the activity-line animation; the id cannot change without breaking saved configs.',
          text=r"whaleTail"),
    Allow('app/lib/ui/common/third_party_licenses.dart',
          'Licence entries for code copied from upstream projects: their names, copyright lines and source URL must stay verbatim.',
          text=r"^DeepSeek Harness$|^DS Bot$|^DSHA$|Copyright \(c\) 2026 DeepSeek|github\.com/Fei2411/DeepSeek-Bot|DS Bot Copyright 2026 Fei2411"),
    Allow('app/lib/companion/companion_voice_source.dart',
          'Saved preference key and internal error code for the real DeepSeek voice service; never shown, the page maps the code to text.',
          text=r"^deepseekVoice$|^deepseek $"),
    Allow('app/lib/ui/companion/companion_voice_page.dart',
          'Internal reason codes of the DeepSeek voice service, mapped to translated text right there; never shown.',
          text=r"^no-deepseek$|^deepseek $"),
    Allow('app/lib/companion/companion_state.dart',
          'Name an imported character pack was published under, compared to recognise it; never shown.',
          text=r"^鲸鱼娘$"),
    Allow('app/assets/companion/*', 'CSS class, CSS variable and script constants of the drawn scene; identifiers, not visible text.',
          text=r'class="whale"|--whale\b|\.whale\b|\bWHALE_S\b|\bconst whale\b|^\s*whale,\s*$'),
    Allow('app/assets/skills/dsh-go-guide/*.md',
          'Guide pages name the real DeepSeek service where it applies: account, API key, DEEPSEEK_API_KEY, speech and voice, importing and uploading chats.',
          words=('DeepSeek',),
          text=r"account|账号|API|Key|key|speech|voice|语音|声音|sign in|Sign in|登录|import|导入|export|导出|upload|上传|Bring over|Official|official|官方|DEEPSEEK_|平台|platform|from DeepSeek|to DeepSeek|DeepSeek[*][*]|DeepSeek.s own|从 DeepSeek|DeepSeek 接回|DeepSeek 里|FromDeepSeek|talks to DeepSeek"),
    Allow(KOTLIN, 'Native engine-exit message; the Dart side matches this prefix to show a plain-language one.',
          text=r'^DSH exited unexpectedly'),
    Allow(KOTLIN, 'Real npm package names written into the engine config (the engine is published under them).',
          text=r'@deepseek-ai/dsh'),
    Allow(DART, 'Model ids start with deepseek-: this regex strips the prefix for a short display name.',
          text=r'\^deepseek'),
    Allow(DART, 'Real npm package names the user installs on a computer (the engine is published under them).',
          text=r'@deepseek-ai/dsh'),
    Allow(DART, 'The real command that adds the bot plugin to the web profile on a computer.',
          text=r'add ds-bot'),
    Allow('app/lib/ui/account/account_page.dart', 'Title of the row that opens the DeepSeek API Key page.',
          text=r'^DeepSeek API Key$'),
    Allow('app/lib/ui/providers/providers_page.dart', 'The DeepSeek entry in the model provider list.',
          text=r'^DeepSeek$'),
    Allow('app/lib/speech/*.dart', 'DeepSeek speech service code: its error and log words name the real service.',
          words=('DeepSeek',)),
    Allow('app/lib/ui/engine/engine_status.dart',
          'Prefix of the native engine-exit message, matched to show a plain-language one.',
          text=r'^DSH exited unexpectedly'),
    Allow('app/lib/remote/ssh/ssh_link.dart', 'Internal StateError text in a log, not shown to the user.',
          text=r'cannot restart DSH'),
    Allow('app/lib/ui_config/ui_config_schema.dart',
          'Saved UI-config key id of the activity-line setting; never displayed.',
          text=r'^whaleTail$'),
]


def _key_match(pattern: str, key: str) -> bool:
    return any(fnmatch.fnmatchcase(key, p) for p in pattern.split('|'))


def allowed(hit: 'Hit', allowlist: list[Allow]) -> Allow | None:
    for a in allowlist:
        if not fnmatch.fnmatchcase(hit.file, a.file):
            continue
        if a.words and hit.word not in a.words:
            continue
        if a.key is not None and not (hit.key and _key_match(a.key, hit.key)):
            continue
        if a.text is not None and not re.search(a.text, hit.value):
            continue
        return a
    return None


@dataclass
class Hit:
    file: str
    line: int
    word: str
    key: str | None
    value: str


# ---------------------------------------------------------------------------
# string literal extraction

def _line_of(text: str, pos: int) -> int:
    return text.count('\n', 0, pos) + 1


def extract_dart(text: str):
    """Return [(line, literal text)] for every string literal, nested ones too."""
    return _code(text, 0, False, False)[0]


def extract_kotlin(text: str):
    return _code(text, 0, True, False)[0]


NL = chr(10)
BS = chr(92)
QUOTES = chr(39) + chr(34)
_DIRECTIVE = re.compile(r'(import|export|part of|part|package)\b')


def _code(text: str, i: int, kotlin: bool, in_interp: bool):
    """Walk code from i, skipping comments and import/package directives.
    Returns (items, index). With in_interp it stops at the unmatched '}'."""
    items: list[tuple[int, str]] = []
    n = len(text)
    depth = 0
    while i < n:
        c = text[i]
        if text.startswith('//', i):
            j = text.find(NL, i)
            i = n if j < 0 else j
            continue
        if text.startswith('/*', i):
            d, i = 1, i + 2
            while i < n and d:
                if text.startswith('/*', i):
                    d, i = d + 1, i + 2
                elif text.startswith('*/', i):
                    d, i = d - 1, i + 2
                else:
                    i += 1
            continue
        if in_interp:
            if c == '{':
                depth += 1
            elif c == '}':
                if depth == 0:
                    return items, i
                depth -= 1
        if c.isalpha() and (i == 0 or text[i - 1] in NL + ';') and _DIRECTIVE.match(text, i):
            # a directive ends at ';' (Dart) or at the end of the line (Kotlin)
            j = text.find(NL if kotlin else ';', i)
            i = n if j < 0 else j + 1
            continue
        if c in QUOTES:
            raw = i > 0 and text[i - 1] == 'r' and not kotlin
            sub, i = _string(text, i, raw, kotlin)
            items.extend(sub)
            continue
        i += 1
    return items, i


def _string(text: str, i: int, raw: bool, kotlin: bool):
    """Read one literal starting at the quote. Returns (items, next index)."""
    n = len(text)
    q = text[i]
    triple = text.startswith(q * 3, i)
    i += 3 if triple else 1
    line = _line_of(text, i)
    buf: list[str] = []
    nested: list[tuple[int, str]] = []
    while i < n:
        c = text[i]
        if triple and text.startswith(q * 3, i):
            i += 3
            break
        if not triple and c == q:
            i += 1
            break
        if c == BS and not raw and not (kotlin and triple):
            buf.append(text[i:i + 2])
            i += 2
            continue
        if c == '$' and not raw and i + 1 < n:
            if text[i + 1] == '{':
                sub, j = _code(text, i + 2, kotlin, True)
                nested.extend(sub)
                i = j + 1
                continue
            m = re.match(r'[A-Za-z_]\w*', text[i + 1:])
            if m:
                i += 1 + m.end()
                continue
        buf.append(c)
        i += 1
    return [(line, ''.join(buf))] + nested, i


# ---------------------------------------------------------------------------
# collectors: each yields (file, line, key, value)

def collect_arb(root: Path):
    for p in sorted((root / 'app/lib/l10n/parts').glob('*.arb')):
        rel = p.relative_to(root).as_posix()
        data = json.loads(p.read_text('utf-8'))
        text = p.read_text('utf-8')
        for k, v in data.items():
            if k.startswith('@') or not isinstance(v, str):
                continue
            m = re.search(r'"%s"\s*:' % re.escape(k), text)
            yield rel, _line_of(text, m.start()) if m else 0, k, v


def collect_xml(root: Path):
    res = root / 'app/android/app/src/main/res'
    for p in sorted(res.glob('values*/*.xml')):
        rel = p.relative_to(root).as_posix()
        try:
            tree = ET.parse(p)
        except ET.ParseError:
            continue
        for el in tree.getroot().iter():
            if el.tag in ('string', 'item') and el.text and el.text.strip():
                if el.tag == 'item' and el.get('type'):
                    continue
                name = el.get('name') or el.get('quantity') or ''
                yield rel, 0, name, ''.join(el.itertext())


def collect_dart(root: Path):
    for p in sorted((root / 'app/lib').rglob('*.dart')):
        rel = p.relative_to(root).as_posix()
        if '/l10n/gen/' in rel or rel.endswith('.g.dart'):
            continue
        text = p.read_text('utf-8', errors='replace')
        for line, lit in extract_dart(text):
            yield rel, line, None, lit


def collect_kotlin(root: Path):
    base = root / 'app/android/app/src/main/kotlin'
    for p in sorted(base.rglob('*.kt')):
        rel = p.relative_to(root).as_posix()
        text = p.read_text('utf-8', errors='replace')
        for line, lit in extract_kotlin(text):
            yield rel, line, None, lit


def _strip_js_css(text: str) -> str:
    text = re.sub(r'/\*.*?\*/', lambda m: '\n' * m.group(0).count('\n'), text, flags=re.S)
    return re.sub(r'(?m)^\s*//.*$', '', text)


def _json_values(obj, key=None):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from _json_values(v, k)
    elif isinstance(obj, list):
        for v in obj:
            yield from _json_values(v, key)
    elif isinstance(obj, str):
        yield key, obj


def collect_assets(root: Path):
    base = root / 'app/assets'
    for p in sorted(base.rglob('*')):
        if not p.is_file() or p.suffix not in ('.md', '.json', '.css', '.js', '.mjs', '.html'):
            continue
        rel = p.relative_to(root).as_posix()
        text = p.read_text('utf-8', errors='replace')
        if p.suffix == '.json':
            try:
                data = json.loads(text)
            except ValueError:
                data = None
            if data is not None:
                for k, v in _json_values(data):
                    yield rel, 0, k, v
                continue
        elif p.suffix in ('.css', '.js', '.mjs'):
            text = _strip_js_css(text)
        elif p.suffix == '.html':
            text = re.sub(r'<!--.*?-->', lambda m: '\n' * m.group(0).count('\n'), text, flags=re.S)
        for i, line in enumerate(text.splitlines(), 1):
            yield rel, i, None, line


def collect_color_text(root: Path):
    """Raw text of all Dart and Android resources, for the colour words."""
    files = list((root / 'app/lib').rglob('*.dart'))
    files += [p for p in (root / 'app/android/app/src/main/res').rglob('*.xml')]
    for p in sorted(files):
        rel = p.relative_to(root).as_posix()
        for i, line in enumerate(p.read_text('utf-8', errors='replace').splitlines(), 1):
            yield rel, i, None, line


BRAND_CASE = re.compile(r'DeepSeek|DSH|Deepy|Whale')
TECH = re.compile(r'[^\s一-鿿]+')


def is_technical(lit: str) -> bool:
    """An identifier, key, URL or path (no spaces, no Chinese): not shown to users.
    A capitalised brand form such as DeepSeek still counts as text."""
    if not TECH.fullmatch(lit) or BRAND_CASE.search(lit):
        return False
    return any(ch in lit for ch in '/._:-') or lit == lit.lower()


def scan(root: Path) -> list[Hit]:
    hits: list[Hit] = []
    seen: set[tuple] = set()

    def add(file, line, key, value, words):
        for name in words:
            m = WORDS[name].search(value)
            if not m:
                continue
            sig = (file, line, name, key, value if line == 0 else '')
            if sig in seen:
                continue
            seen.add(sig)
            s = max(0, m.start() - 20)
            snippet = value[s:m.end() + 30].replace(NL, ' ')
            hits.append(Hit(file, line, name, key, snippet))

    text_words = [w for w in WORDS if w not in COLOR_WORDS]
    for collector in (collect_arb, collect_xml, collect_dart, collect_kotlin, collect_assets):
        for file, line, key, value in collector(root):
            if collector in (collect_dart, collect_kotlin) and is_technical(value):
                continue
            add(file, line, key, value, WORDS if file.startswith('app/assets') else text_words)
    # colour words: raw text of Dart / resources (asset text already scanned above)
    for file, line, key, value in collect_color_text(root):
        add(file, line, key, value, COLOR_WORDS)
    return hits


def report(hits: list[Hit], allowlist: list[Allow], details: bool, out) -> int:
    ok = Counter()
    bad = Counter()
    by_file = defaultdict(lambda: [0, 0])
    bad_hits = []
    for h in hits:
        a = allowed(h, allowlist)
        if a:
            ok[h.word] += 1
            by_file[h.file][1] += 1
        else:
            bad[h.word] += 1
            by_file[h.file][0] += 1
            bad_hits.append(h)
    print('== per word (blocked / allowed) ==', file=out)
    for w in WORDS:
        print(f'{w:<10} {bad[w]:>5} {ok[w]:>5}', file=out)
    print(f'{"total":<10} {sum(bad.values()):>5} {sum(ok.values()):>5}', file=out)
    print('\n== per file (blocked / allowed) ==', file=out)
    for f, (b, a) in sorted(by_file.items(), key=lambda kv: (-kv[1][0], kv[0])):
        print(f'{b:>5} {a:>5}  {f}', file=out)
    if details:
        print('\n== blocked hits ==', file=out)
        for h in bad_hits:
            print(f'{h.file}:{h.line} [{h.word}] {h.key or ""} | {h.value}', file=out)
    print('\n== allowlist ==', file=out)
    for a in allowlist:
        sel = a.key or a.text or '*'
        print(f'{a.file}  {sel}  -- {a.reason}', file=out)
    return 1 if bad_hits else 0


def main(argv=None) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    ap.add_argument('--root', default=str(Path(__file__).resolve().parents[2]))
    ap.add_argument('--details', action='store_true', help='list every blocked hit')
    ap.add_argument('--no-allowlist', action='store_true')
    args = ap.parse_args(argv)
    if hasattr(sys.stdout, 'reconfigure'):
        sys.stdout.reconfigure(encoding='utf-8')
    hits = scan(Path(args.root))
    return report(hits, [] if args.no_allowlist else ALLOWLIST, args.details, sys.stdout)


if __name__ == '__main__':
    sys.exit(main())

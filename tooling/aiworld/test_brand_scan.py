import io
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

import brand_scan as scan

REPO = Path(__file__).resolve().parents[2]


def write(root: Path, rel: str, text: str) -> None:
    path = root / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding='utf-8')


def words_of(hits, file=None):
    return sorted(h.word for h in hits if file is None or h.file == file)


class ExtractTest(unittest.TestCase):
    def test_dart_skips_comments_imports_and_finds_interpolation(self):
        src = (
            "import 'package:x/deepseek_helper.dart';\n"
            "// DeepSeek in a comment\n"
            "/* DSH in a block comment */\n"
            "final a = 'plain';\n"
            "final b = 'hello ${user ? 'DSH Go' : 'x'}';\n"
        )
        values = [v for _, v in scan.extract_dart(src)]
        self.assertIn('plain', values)
        self.assertIn('DSH Go', values)
        self.assertFalse([v for v in values if 'deepseek_helper' in v or 'comment' in v])

    def test_kotlin_triple_quoted_string(self):
        src = 'val s = """Deepy says\nhi"""\n'
        values = [v for _, v in scan.extract_kotlin(src)]
        self.assertTrue(any('Deepy' in v for v in values))


class ScanTreeTest(unittest.TestCase):
    def setUp(self):
        self.tmp = TemporaryDirectory()
        self.root = Path(self.tmp.name)
        write(self.root, 'app/lib/l10n/parts/a_zh.arb', json.dumps({
            'plainKey': '你好',
            'hubSettingsApiKey': 'DeepSeek API Key',
            'leakKey': '欢迎使用 DSH Go',
            '@leakKey': {'description': 'DSH Go lives only in metadata'},
        }, ensure_ascii=False))
        write(self.root, 'app/lib/ui/page.dart', (
            "// DeepSeek comment\n"
            "const t = '鲸鱼娘';\n"
            "const env = 'DSH_UI_TRACE';\n"
            "const id = 'deepseek-v4-pro';\n"
            "const blue = Color(0xFF4D6BFE);\n"
        ))
        write(self.root, 'app/android/app/src/main/res/values/s.xml',
              '<resources><string name="x">Whale tail</string>'
              '<string name="ok">Hello</string></resources>')
        write(self.root, 'app/assets/skills/g/README.md', '# Intro\nDS Bot lives here\n')
        write(self.root, 'app/assets/skills/g/data.json', json.dumps({'DeepSeekKey': 'fine', 'text': 'Deepy'}))

    def tearDown(self):
        self.tmp.cleanup()

    def test_hits_come_from_values_not_keys_or_comments(self):
        hits = scan.scan(self.root)
        by = {(h.file, h.word, h.key) for h in hits}
        self.assertIn(('app/lib/l10n/parts/a_zh.arb', 'DSH', 'leakKey'), by)
        self.assertIn(('app/lib/l10n/parts/a_zh.arb', 'DeepSeek', 'hubSettingsApiKey'), by)
        self.assertIn(('app/lib/ui/page.dart', '鲸', None), by)
        self.assertIn(('app/lib/ui/page.dart', '4D6BFE', None), by)
        self.assertIn(('app/android/app/src/main/res/values/s.xml', 'whale', 'x'), by)
        self.assertIn(('app/assets/skills/g/README.md', 'DS Bot', None), by)
        self.assertIn(('app/assets/skills/g/data.json', 'Deepy', 'text'), by)
        # a comment, an ARB metadata block, a JSON key and a plain model id are not text
        self.assertFalse([h for h in hits if h.value == 'DeepSeek comment'])
        self.assertFalse([h for h in hits if h.key == '@leakKey'])
        self.assertFalse([h for h in hits if h.key == 'DeepSeekKey'])
        self.assertFalse([h for h in hits if 'v4-pro' in h.value])

    def test_allowlist_matches_by_key_and_pattern_and_leaves_the_rest(self):
        hits = scan.scan(self.root)
        allowed = {(h.file, h.key or h.value) for h in hits if scan.allowed(h, scan.ALLOWLIST)}
        self.assertIn(('app/lib/l10n/parts/a_zh.arb', 'hubSettingsApiKey'), allowed)
        self.assertIn(('app/lib/ui/page.dart', 'DSH_UI_TRACE'), allowed)
        self.assertNotIn(('app/lib/l10n/parts/a_zh.arb', 'leakKey'), allowed)
        self.assertNotIn(('app/lib/ui/page.dart', '鲸鱼娘'), allowed)

    def test_main_exit_code_follows_unallowed_hits(self):
        out = io.StringIO()
        real = scan.sys.stdout
        scan.sys.stdout = out
        try:
            self.assertEqual(scan.main(['--root', str(self.root)]), 1)
            write(self.root, 'app/lib/l10n/parts/a_zh.arb', json.dumps({'k': '你好'}, ensure_ascii=False))
            for rel in ('app/lib/ui/page.dart', 'app/android/app/src/main/res/values/s.xml',
                        'app/assets/skills/g/README.md', 'app/assets/skills/g/data.json'):
                (self.root / rel).unlink()
            self.assertEqual(scan.main(['--root', str(self.root)]), 0)
        finally:
            scan.sys.stdout = real
        self.assertIn('per word', out.getvalue())


class AllowlistRulesTest(unittest.TestCase):
    def test_every_entry_has_a_reason_and_a_narrow_selector(self):
        for entry in scan.ALLOWLIST:
            with self.subTest(entry=entry.file + ' ' + str(entry.key or entry.text)):
                self.assertGreater(len(entry.reason.split()), 3)
                self.assertTrue(
                    entry.key is not None or entry.text is not None or entry.words is not None,
                    'an entry needs a key, a text pattern or a word list, never a bare file',
                )

    def test_update_feed_names_are_covered_but_ordinary_text_is_not(self):
        hit = scan.Hit('app/lib/update/update_config.dart', 1, 'DSH', None, 'DSH_UPDATE_PUBLIC_KEY')
        self.assertIsNotNone(scan.allowed(hit, scan.ALLOWLIST))
        text = scan.Hit('app/lib/ui/home.dart', 1, 'DSH', None, 'DSH 启动失败')
        self.assertIsNone(scan.allowed(text, scan.ALLOWLIST))
        goes = scan.Hit('app/lib/ui/home.dart', 1, 'DSH', None, '欢迎使用 DSH Go')
        self.assertIsNone(scan.allowed(goes, scan.ALLOWLIST))


class RepoTest(unittest.TestCase):
    def test_repo_has_no_brand_word_outside_the_allowlist(self):
        blocked = [h for h in scan.scan(REPO) if not scan.allowed(h, scan.ALLOWLIST)]
        shown = [f'{h.file}:{h.line} [{h.word}] {h.value[:60]}' for h in blocked[:20]]
        self.assertEqual(blocked, [], '\n'.join(shown))


if __name__ == '__main__':
    unittest.main()

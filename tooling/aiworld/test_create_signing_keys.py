import base64
from contextlib import redirect_stdout
from datetime import timedelta
import io
import json
from pathlib import Path
from subprocess import CompletedProcess
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from cryptography.hazmat.primitives.serialization import (
    Encoding, PublicFormat, load_pem_private_key, pkcs12,
)
from cryptography.x509.oid import NameOID

import create_signing_keys as wizard


FIXTURE_PASSWORD = 'test fixture only'
REPO_ARGS = ['--repo', 'github.com/tianchaodaxing-beep/aiworld-phone']


class SigningFilesTest(unittest.TestCase):
    def test_pkcs12_and_update_key(self):
        with TemporaryDirectory() as scratch:
            output = Path(scratch) / 'keys'
            wizard.generate_signing_keys(output, FIXTURE_PASSWORD)
            bundle = (output / 'aiworld-phone.p12').read_bytes()
            wrapper = (output / 'aiworld-phone.p12.base64').read_bytes()
            self.assertTrue(base64.b64decode(wrapper, validate=True) == bundle)
            decoded = pkcs12.load_pkcs12(bundle, FIXTURE_PASSWORD.encode('ascii'))
            self.assertEqual(decoded.key.key_size, 4096)
            self.assertEqual(decoded.cert.friendly_name, b'aiworld-phone')
            cert = decoded.cert.certificate
            cert.verify_directly_issued_by(cert)
            self.assertEqual(cert.subject.get_attributes_for_oid(NameOID.COMMON_NAME)[0].value,
                             'AIWorld Phone')
            self.assertEqual(cert.not_valid_after_utc - cert.not_valid_before_utc,
                             timedelta(days=10000))
            update = load_pem_private_key((output / 'update.pem').read_bytes(), password=None)
            public = update.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)
            self.assertTrue(base64.b64decode((output / 'update-public-key.base64').read_bytes(),
                                            validate=True) == public)

    def test_refuses_existing_or_git_worktree_directory(self):
        with TemporaryDirectory() as scratch:
            root = Path(scratch)
            with self.assertRaisesRegex(wizard.WizardError, '尚不存在'):
                wizard.generate_signing_keys(root, FIXTURE_PASSWORD)
            (root / '.git').touch()
            with self.assertRaisesRegex(wizard.WizardError, 'Git 工作树'):
                wizard.generate_signing_keys(root / 'keys', FIXTURE_PASSWORD)

    def test_default_output_uses_local_appdata_if_profile_is_synced(self):
        with TemporaryDirectory() as scratch:
            profile = Path(scratch) / 'profile'
            local = Path(scratch) / 'local'
            profile.mkdir()
            local.mkdir()
            with patch.object(wizard.Path, 'home', return_value=profile), \
                 patch.object(wizard, 'onedrive_roots', return_value={profile.resolve()}), \
                 patch.dict(wizard.os.environ, {'LOCALAPPDATA': str(local)}):
                self.assertEqual(wizard.default_output().parent, local.resolve())

    def test_rejects_non_ascii_or_mismatching_password(self):
        for first, second in [('测试字符口令', '测试字符口令'), ('first sample', 'other sample')]:
            with patch.object(wizard, 'getpass', side_effect=[first, second]), \
                 self.assertRaises(wizard.WizardError):
                wizard.password()


class UploadTest(unittest.TestCase):
    def setUp(self):
        scratch = self.enterContext(TemporaryDirectory())
        self.output = Path(scratch)
        self.values = {
            'AIWORLD_APK_KEYSTORE_BASE64': base64.b64encode(b'fake keystore fixture'),
            'AIWORLD_APK_KEYSTORE_PASSWORD': FIXTURE_PASSWORD.encode('ascii'),
            'AIWORLD_APK_KEY_PASSWORD': FIXTURE_PASSWORD.encode('ascii'),
            'AIWORLD_APK_KEY_ALIAS': b'aiworld-phone',
            'AIWORLD_UPDATE_SIGNING_KEY_PEM': b'fake update fixture\n',
            'DSH_UPDATE_PUBLIC_KEY': base64.b64encode(b'fake public fixture'),
        }
        for filename, name in [
            ('aiworld-phone.p12.base64', 'AIWORLD_APK_KEYSTORE_BASE64'),
            ('update.pem', 'AIWORLD_UPDATE_SIGNING_KEY_PEM'),
            ('update-public-key.base64', 'DSH_UPDATE_PUBLIC_KEY'),
        ]:
            (self.output / filename).write_bytes(self.values[name])
        self.names = {'secret': set(), 'variable': set()}
        self.fail_at = None
        self.omit_from_readback = None
        self.enterContext(patch.object(wizard.shutil, 'which', return_value='fake-gh'))
        self.run = self.enterContext(patch.object(wizard.subprocess, 'run', side_effect=self.fake_gh))

    def fake_gh(self, args, **kwargs):
        kind, action = args[1:3]
        self.assertEqual(kwargs['stderr'], wizard.subprocess.DEVNULL)
        self.assertEqual(kwargs['env']['GH_PROMPT_DISABLED'], '1')
        if (kind, action) == ('auth', 'status'):
            self.assertEqual(args, ['fake-gh', 'auth', 'status', '--active', '--hostname', 'github.com'])
            self.assertTrue(kwargs['input'] == b'')
            return CompletedProcess(args, self.fail_at == 'auth')
        if action == 'list':
            self.assertEqual(args, ['fake-gh', kind, 'list', *REPO_ARGS, '--json', 'name'])
            self.assertTrue(kwargs['input'] == b'')
            self.assertEqual(kwargs['stdout'], wizard.subprocess.PIPE)
            names = self.names[kind] - {self.omit_from_readback}
            return CompletedProcess(args, 0, json.dumps([{'name': n} for n in names]).encode())
        name = args[3]
        expected_kind = 'variable' if name == 'DSH_UPDATE_PUBLIC_KEY' else 'secret'
        self.assertEqual(args, ['fake-gh', expected_kind, 'set', name, *REPO_ARGS])
        self.assertEqual(kwargs['stdout'], wizard.subprocess.DEVNULL)
        self.assertTrue(kwargs['input'] == self.values[name])
        if name == self.fail_at:
            return CompletedProcess(args, 1, kwargs['input'], kwargs['input'])
        self.names[kind].add(name)
        return CompletedProcess(args, 0)

    def test_upload_passes_values_only_over_stdin_and_reads_back_names(self):
        output = io.StringIO()
        with redirect_stdout(output):
            names = wizard.upload_signing_keys(self.output, FIXTURE_PASSWORD)
        self.assertEqual(set(names), set(self.values))
        self.assertEqual(output.getvalue(), '')

    def test_main_reports_failed_write_without_echoing_gh_output(self):
        self.fail_at = 'AIWORLD_APK_KEYSTORE_PASSWORD'
        # Pretend the mocked generation saved files to this previously unused path.
        with patch.object(wizard, 'default_output', return_value=self.output), \
             patch.object(wizard, 'validate_output', return_value=self.output), \
             patch.object(wizard.os, 'isatty', return_value=True), \
             patch.object(wizard, 'password', return_value=FIXTURE_PASSWORD), \
             patch.object(wizard, 'generate_signing_keys'), \
             patch('sys.argv', ['create_signing_keys.py']), redirect_stdout(io.StringIO()) as screen:
            self.assertEqual(wizard.main(), 1)
        self.assertTrue(FIXTURE_PASSWORD not in screen.getvalue())
        self.assertIn('写入 AIWORLD_APK_KEYSTORE_PASSWORD失败', screen.getvalue())
        self.assertIn('SIGNING_KEYS.md', screen.getvalue())
        self.assertEqual(self.run.call_args.args[0][3], self.fail_at)
        self.assertEqual(self.names['secret'], {'AIWORLD_APK_KEYSTORE_BASE64'})
        self.assertFalse(self.names['variable'])
        self.assertTrue((self.output / 'update.pem').is_file())

    def test_auth_failure_stops_before_repository_calls(self):
        self.fail_at = 'auth'
        with self.assertRaisesRegex(wizard.WizardError, '登录状态'):
            wizard.upload_signing_keys(self.output, FIXTURE_PASSWORD)
        self.assertEqual(self.run.call_count, 1)

    def test_missing_gh_stops_before_any_command(self):
        with patch.object(wizard.shutil, 'which', return_value=None), \
             self.assertRaisesRegex(wizard.WizardError, '找不到 GitHub CLI'):
            wizard.upload_signing_keys(self.output, FIXTURE_PASSWORD)
        self.run.assert_not_called()

    def test_no_upload_never_invokes_gh(self):
        with patch.object(wizard, 'default_output', return_value=self.output / 'new'), \
             patch.object(wizard.os, 'isatty', return_value=True), \
             patch.object(wizard, 'password', return_value=FIXTURE_PASSWORD), \
             patch.object(wizard, 'generate_signing_keys') as generate, \
             patch('sys.argv', ['create_signing_keys.py', '--no-upload']), \
             redirect_stdout(io.StringIO()):
            self.assertEqual(wizard.main(), 0)
        generate.assert_called_once_with((self.output / 'new').resolve(), FIXTURE_PASSWORD)
        self.run.assert_not_called()

    def test_existing_settings_are_not_overwritten(self):
        self.names['variable'].add('DSH_UPDATE_PUBLIC_KEY')
        with self.assertRaisesRegex(wizard.WizardError, '已有签名设置'):
            wizard.upload_signing_keys(self.output, FIXTURE_PASSWORD)
        self.assertFalse(self.names['secret'])

    def test_missing_readback_is_a_failure(self):
        self.omit_from_readback = 'DSH_UPDATE_PUBLIC_KEY'
        with self.assertRaisesRegex(wizard.WizardError, '未核验到.*DSH_UPDATE_PUBLIC_KEY'):
            wizard.upload_signing_keys(self.output, FIXTURE_PASSWORD)


if __name__ == '__main__':
    unittest.main()

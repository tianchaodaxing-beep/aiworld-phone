import base64
from contextlib import redirect_stdout
from datetime import timedelta
import io
import json
import os
from pathlib import Path
from subprocess import CalledProcessError, CompletedProcess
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
            wizard.signing_values(output, FIXTURE_PASSWORD, resume=True)
            with self.assertRaisesRegex(wizard.WizardError, '密码核对失败'):
                wizard.signing_values(output, 'incorrect fixture password', resume=True)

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

    def test_custom_output_rejects_common_sync_folders(self):
        with TemporaryDirectory() as scratch:
            for name in ('OneDrive', 'Dropbox', 'Google Drive', 'My Drive', 'iCloudDrive'):
                with self.subTest(name=name):
                    parent = Path(scratch) / name
                    parent.mkdir()
                    with self.assertRaisesRegex(wizard.WizardError, '云盘同步'):
                        wizard.generate_signing_keys(parent / 'keys', FIXTURE_PASSWORD)
                    self.assertFalse((parent / 'keys').exists())

    @unittest.skipUnless(os.name == 'nt', 'Windows icacls')
    def test_icacls_failure_stops_before_generating_keys(self):
        with TemporaryDirectory() as scratch:
            output = Path(scratch) / 'keys'
            identity = CompletedProcess([], 0, b'"fixture-user","S-1-5-21-111-222-333-1001"\r\n')
            failure = CalledProcessError(5, ['icacls.exe'])
            with patch.object(wizard.subprocess, 'run', side_effect=[identity, failure]) as run, \
                 patch.object(wizard.rsa, 'generate_private_key') as rsa_key, \
                 patch.object(wizard.Ed25519PrivateKey, 'generate') as update_key, \
                 self.assertRaisesRegex(wizard.WizardError, '无法设置签名目录权限'):
                wizard.generate_signing_keys(output, FIXTURE_PASSWORD)
            self.assertEqual(run.call_args.args[0][1:],
                             [str(output.resolve()), '/inheritance:r', '/grant:r',
                              '*S-1-5-21-111-222-333-1001:(OI)(CI)F',
                              '*S-1-5-18:(OI)(CI)F', '*S-1-5-32-544:(OI)(CI)F'])
            rsa_key.assert_not_called()
            update_key.assert_not_called()
            self.assertEqual(list(output.iterdir()), [])


class UploadTest(unittest.TestCase):
    def setUp(self):
        scratch = self.enterContext(TemporaryDirectory())
        self.output = Path(scratch).resolve()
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
        self.fail_list = None
        self.fail_list_after_write = None
        self.omit_from_readback = None
        self.remote_public_key = self.values[wizard.UPDATE_PUBLIC_KEY]
        self.gh = self.output / 'bin' / ('gh.exe' if os.name == 'nt' else 'gh')
        self.which = self.enterContext(patch.object(wizard.shutil, 'which', return_value=str(self.gh)))
        self.run = self.enterContext(patch.object(wizard.subprocess, 'run', side_effect=self.fake_gh))

    def fake_gh(self, args, **kwargs):
        kind, action = args[1:3]
        self.assertEqual(kwargs['stderr'], wizard.subprocess.DEVNULL)
        self.assertEqual(kwargs['env']['GH_PROMPT_DISABLED'], '1')
        if (kind, action) == ('auth', 'status'):
            self.assertEqual(args, [str(self.gh), 'auth', 'status', '--active', '--hostname', 'github.com'])
            self.assertTrue(kwargs['input'] == b'')
            return CompletedProcess(args, self.fail_at == 'auth')
        if action == 'list':
            self.assertEqual(args, [str(self.gh), kind, 'list', *REPO_ARGS, '--json', 'name'])
            self.assertTrue(kwargs['input'] == b'')
            self.assertEqual(kwargs['stdout'], wizard.subprocess.PIPE)
            names = self.names[kind] - {self.omit_from_readback}
            return CompletedProcess(args, self.fail_list == kind,
                                    json.dumps([{'name': n} for n in names]).encode())
        if (kind, action) == ('variable', 'get'):
            self.assertEqual(args, [str(self.gh), 'variable', 'get', wizard.UPDATE_PUBLIC_KEY, *REPO_ARGS])
            self.assertEqual(kwargs['input'], b'')
            self.assertEqual(kwargs['stdout'], wizard.subprocess.PIPE)
            return CompletedProcess(args, 0, self.remote_public_key + b'\r\n')
        name = args[3]
        expected_kind = 'variable' if name == 'DSH_UPDATE_PUBLIC_KEY' else 'secret'
        self.assertEqual(args, [str(self.gh), expected_kind, 'set', name, *REPO_ARGS])
        self.assertEqual(kwargs['stdout'], wizard.subprocess.DEVNULL)
        self.assertTrue(kwargs['input'] == self.values[name])
        if name == self.fail_at:
            self.fail_list = self.fail_list_after_write
            return CompletedProcess(args, 1, kwargs['input'], kwargs['input'])
        self.names[kind].add(name)
        return CompletedProcess(args, 0)

    def test_upload_passes_values_only_over_stdin_and_reads_back_names(self):
        output = io.StringIO()
        with redirect_stdout(output):
            names = wizard.upload_signing_keys(self.gh, self.output, FIXTURE_PASSWORD, resume=False)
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
        self.assertIn('已写入：AIWORLD_APK_KEYSTORE_BASE64、DSH_UPDATE_PUBLIC_KEY\n', screen.getvalue())
        self.assertIn('还缺：AIWORLD_APK_KEYSTORE_PASSWORD、AIWORLD_APK_KEY_ALIAS、'
                      'AIWORLD_APK_KEY_PASSWORD、AIWORLD_UPDATE_SIGNING_KEY_PEM\n',
                      screen.getvalue())
        self.assertIn(f'签名目录：{self.output}', screen.getvalue())
        self.assertIn('SIGNING_KEYS.md', screen.getvalue())
        self.assertEqual([call.args[0][1:3] for call in self.run.call_args_list[-2:]],
                         [['secret', 'list'], ['variable', 'list']])
        self.assertEqual(self.names['secret'], {'AIWORLD_APK_KEYSTORE_BASE64'})
        self.assertEqual(self.names['variable'], {wizard.UPDATE_PUBLIC_KEY})
        self.assertTrue((self.output / 'update.pem').is_file())

    def test_preflight_stops_before_prompt_and_generation(self):
        for case, expected, calls in [
            ('missing', '找不到 GitHub CLI', 0),
            ('auth', '登录状态', 1),
            ('list', '读取 GitHub variable 名称', 3),
            ('existing', '仓库已有签名设置：DSH_UPDATE_PUBLIC_KEY', 3),
        ]:
            with self.subTest(case=case):
                self.run.reset_mock()
                self.which.return_value = None if case == 'missing' else str(self.gh)
                self.fail_at = 'auth' if case == 'auth' else None
                self.fail_list = 'variable' if case == 'list' else None
                self.names['variable'] = {'DSH_UPDATE_PUBLIC_KEY'} if case == 'existing' else set()
                target = self.output / 'new'
                with patch.object(wizard, 'password') as password, \
                     patch.object(wizard, 'generate_signing_keys') as generate, \
                     patch('sys.argv', ['create_signing_keys.py', str(target)]), \
                     redirect_stdout(io.StringIO()) as screen:
                    self.assertEqual(wizard.main(), 1)
                self.assertIn(expected, screen.getvalue())
                if case == 'existing':
                    self.assertIn('--resume', screen.getvalue())
                self.assertEqual(self.run.call_count, calls)
                password.assert_not_called()
                generate.assert_not_called()
                self.assertFalse(target.exists())

    def test_current_directory_gh_is_rejected_before_any_command(self):
        executable = self.output / self.gh.name
        executable.touch()
        self.which.return_value = executable.name
        with patch.object(wizard.Path, 'cwd', return_value=self.output), \
             self.assertRaisesRegex(wizard.WizardError, '当前目录'):
            wizard.find_gh()
        if os.name == 'nt':
            self.which.assert_not_called()
        else:
            self.which.assert_called_once_with(self.gh.name, path=os.environ.get('PATH', ''))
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

    def resume_fixture(self):
        original = self.output / 'original'
        with patch.object(wizard, 'restrict_windows_permissions'):
            wizard.generate_signing_keys(original, FIXTURE_PASSWORD)
        self.values = wizard.signing_values(original, FIXTURE_PASSWORD, resume=True)
        self.remote_public_key = self.values[wizard.UPDATE_PUBLIC_KEY]
        self.names['variable'].add(wizard.UPDATE_PUBLIC_KEY)
        self.names['secret'] = set(wizard.SECRET_NAMES) - {wizard.KEY_ALIAS}
        return original

    def test_resume_only_writes_missing_settings(self):
        original = self.resume_fixture()
        with patch.object(wizard.os, 'isatty', return_value=True), \
             patch.object(wizard, 'password', return_value=FIXTURE_PASSWORD) as password, \
             patch.object(wizard, 'generate_signing_keys') as generate, \
             patch('sys.argv', ['create_signing_keys.py', '--resume', str(original)]), \
             redirect_stdout(io.StringIO()) as screen:
            self.assertEqual(wizard.main(), 0)
        self.assertIn('已加好', screen.getvalue())
        password.assert_called_once_with(resume=True)
        generate.assert_not_called()
        self.assertEqual([call.args[0][1:4] for call in self.run.call_args_list
                          if call.args[0][2] in ('get', 'set')],
                         [['variable', 'get', wizard.UPDATE_PUBLIC_KEY],
                          ['variable', 'get', wizard.UPDATE_PUBLIC_KEY],
                          ['secret', 'set', wizard.KEY_ALIAS]])

    def test_resume_refuses_a_different_repository_public_key_before_prompt_or_write(self):
        original = self.resume_fixture()
        self.remote_public_key = base64.b64encode(bytes(32))
        with patch.object(wizard, 'password') as password, \
             patch('sys.argv', ['create_signing_keys.py', '--resume', str(original)]), \
             redirect_stdout(io.StringIO()) as screen:
            self.assertEqual(wizard.main(), 1)
        self.assertIn('更新公钥不匹配', screen.getvalue())
        self.assertTrue(self.remote_public_key.decode() not in screen.getvalue())
        password.assert_not_called()
        self.assertEqual([call.args[0][2] for call in self.run.call_args_list],
                         ['status', 'list', 'list', 'get'])

    def test_resume_refuses_wrong_password_before_write(self):
        original = self.resume_fixture()
        wrong_password = 'wrong fixture password'
        with patch.object(wizard.os, 'isatty', return_value=True), \
             patch.object(wizard, 'password', return_value=wrong_password), \
             patch('sys.argv', ['create_signing_keys.py', '--resume', str(original)]), \
             redirect_stdout(io.StringIO()) as screen:
            self.assertEqual(wizard.main(), 1)
        self.assertIn('原签名文件和密码核对失败', screen.getvalue())
        self.assertTrue(wrong_password not in screen.getvalue())
        self.assertEqual([call.args[0][2] for call in self.run.call_args_list],
                         ['status', 'list', 'list', 'get'])

    def test_resume_refuses_partially_written_secrets_without_a_public_key(self):
        original = self.resume_fixture()
        self.names['variable'].clear()
        with self.assertRaisesRegex(wizard.WizardError, '缺少可核对的更新公钥'):
            wizard.upload_signing_keys(self.gh, original, FIXTURE_PASSWORD, resume=True)
        self.assertEqual([call.args[0][2] for call in self.run.call_args_list], ['list', 'list'])

    def test_settings_added_after_preflight_are_not_overwritten(self):
        self.names['variable'].add('DSH_UPDATE_PUBLIC_KEY')
        with redirect_stdout(io.StringIO()), self.assertRaisesRegex(wizard.WizardError, '--resume'):
            wizard.upload_signing_keys(self.gh, self.output, FIXTURE_PASSWORD, resume=False)
        self.assertFalse(self.names['secret'])

    def test_missing_readback_is_a_failure(self):
        self.omit_from_readback = 'DSH_UPDATE_PUBLIC_KEY'
        with redirect_stdout(io.StringIO()) as screen, \
             self.assertRaisesRegex(wizard.WizardError, '未核验到全部'):
            wizard.upload_signing_keys(self.gh, self.output, FIXTURE_PASSWORD, resume=False)
        self.assertIn('还缺：DSH_UPDATE_PUBLIC_KEY\n', screen.getvalue())

    def test_failed_readback_is_reported_as_unknown(self):
        self.fail_at = 'AIWORLD_APK_KEYSTORE_PASSWORD'
        self.fail_list_after_write = 'secret'
        with redirect_stdout(io.StringIO()) as screen, self.assertRaisesRegex(wizard.WizardError, '--resume'):
            wizard.upload_signing_keys(self.gh, self.output, FIXTURE_PASSWORD, resume=False)
        self.assertIn('还缺：暂未确认\n', screen.getvalue())
        self.assertIn('暂未核验：AIWORLD_APK_KEYSTORE_BASE64、', screen.getvalue())


if __name__ == '__main__':
    unittest.main()

#!/usr/bin/env python3
"""在本机生成 Android 和更新清单签名文件，按需写入 GitHub 仓库设置。"""

import argparse
import base64
from datetime import datetime, timedelta, timezone
from getpass import GetPassWarning, getpass
import json
import os
from pathlib import Path
import shutil
import subprocess
import warnings

from cryptography import x509
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import (
    BestAvailableEncryption, Encoding, NoEncryption, PrivateFormat, PublicFormat, pkcs12,
)
from cryptography.x509.oid import NameOID


REPO = 'github.com/tianchaodaxing-beep/aiworld-phone'
ALIAS = 'aiworld-phone'
KEYSTORE = 'aiworld-phone.p12'
UPDATE_KEY = 'update.pem'
UPDATE_PUBLIC_KEY = 'DSH_UPDATE_PUBLIC_KEY'


class WizardError(Exception):
    """An error with a message safe to show on the console."""


def onedrive_roots() -> set[Path]:
    paths = {os.environ.get(name) for name in ('OneDrive', 'OneDriveConsumer', 'OneDriveCommercial')}
    if os.name == 'nt':
        import winreg

        try:
            accounts = winreg.OpenKey(winreg.HKEY_CURRENT_USER, r'Software\Microsoft\OneDrive\Accounts')
        except FileNotFoundError:
            pass
        else:
            with accounts:
                for index in range(winreg.QueryInfoKey(accounts)[0]):
                    with winreg.OpenKey(accounts, winreg.EnumKey(accounts, index)) as account:
                        try:
                            paths.add(winreg.QueryValueEx(account, 'UserFolder')[0])
                        except FileNotFoundError:
                            continue
    return {Path(os.path.expandvars(path)).resolve() for path in paths if path}


def default_output() -> Path:
    name = datetime.now().strftime('aiworld-phone-signing-%Y%m%d-%H%M%S')
    roots = onedrive_roots()
    parents = [Path.home()]
    if os.environ.get('LOCALAPPDATA'):
        parents.append(Path(os.environ['LOCALAPPDATA']))
    for parent in parents:
        output = (parent / name).resolve()
        if parent.is_dir() and not any(output.is_relative_to(root) for root in roots):
            return output
    raise WizardError('找不到 OneDrive 同步范围外的默认目录。请指定一个本机新目录。')


def validate_output(output: Path) -> Path:
    output = output.resolve()
    for parent in (output, *output.parents):
        marker = parent / '.git'
        # Linked worktrees use a file; an empty .git directory does not define a worktree.
        if (marker / 'HEAD').is_file() or (os.path.lexists(marker) and not marker.is_dir()):
            raise WizardError('请选择所有 Git 工作树之外的目录。')
    if os.path.lexists(output) or not output.parent.is_dir():
        raise WizardError('目标目录必须尚不存在，且父目录必须已存在。')
    return output


def password() -> str:
    with warnings.catch_warnings():
        warnings.simplefilter('error', GetPassWarning)
        first = getpass('请设置签名密码（至少 6 个字符，可用英文字母、数字和英文符号）：')
        second = getpass('请再输一次签名密码：')
    if len(first) < 6 or any(not ' ' <= char <= '~' for char in first):
        raise WizardError('签名密码须至少 6 位，并使用 Java 支持的英文键盘字符。请重新运行。')
    if first != second:
        raise WizardError('两次输入不一致。请重新运行。')
    return first


def generate_signing_keys(output: Path, signing_password: str) -> None:
    output = validate_output(output)
    key = rsa.generate_private_key(public_exponent=65537, key_size=4096)
    subject = x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, 'AIWorld Phone')])
    now = datetime.now(timezone.utc)
    certificate = (
        x509.CertificateBuilder()
        .subject_name(subject)
        .issuer_name(subject)
        .public_key(key.public_key())
        .serial_number(x509.random_serial_number())
        .not_valid_before(now)
        .not_valid_after(now + timedelta(days=10000))
        .sign(key, hashes.SHA256())
    )
    keystore = pkcs12.serialize_key_and_certificates(
        ALIAS.encode('ascii'), key, certificate, None,
        BestAvailableEncryption(signing_password.encode('ascii')),
    )
    update_key = Ed25519PrivateKey.generate()
    pem = update_key.private_bytes(Encoding.PEM, PrivateFormat.PKCS8, NoEncryption())
    public = update_key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)

    os.umask(0o077)
    output.mkdir(mode=0o700)
    (output / KEYSTORE).write_bytes(keystore)
    (output / (KEYSTORE + '.base64')).write_bytes(base64.b64encode(keystore))
    (output / UPDATE_KEY).write_bytes(pem)
    (output / 'update-public-key.base64').write_bytes(base64.b64encode(public))


def upload_signing_keys(output: Path, signing_password: str) -> list[str]:
    gh = shutil.which('gh.exe' if os.name == 'nt' else 'gh')
    if not gh:
        raise WizardError('找不到 GitHub CLI（gh）。')

    def run_gh(args: list[str], step: str, value: bytes = b'', read_names: bool = False) -> bytes:
        try:
            result = subprocess.run(
                [gh, *args], input=value,
                stdout=subprocess.PIPE if read_names else subprocess.DEVNULL,
                stderr=subprocess.DEVNULL,
                env={**os.environ, 'GH_PROMPT_DISABLED': '1', 'GH_DEBUG': ''},
                creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0,
                timeout=60, check=False,
            )
        except (OSError, subprocess.TimeoutExpired):
            raise WizardError(f'{step}失败或超时。') from None
        if result.returncode:
            raise WizardError(f'{step}失败。')
        return result.stdout if read_names else b''

    def setting_names(kind: str) -> set[str]:
        raw = run_gh([kind, 'list', '--repo', REPO, '--json', 'name'],
                     f'读取 GitHub {kind} 名称', read_names=True)
        try:
            return {setting['name'] for setting in json.loads(raw)}
        except (ValueError, TypeError, KeyError):
            raise WizardError(f'GitHub {kind} 名称无法核对。') from None

    run_gh(['auth', 'status', '--active', '--hostname', 'github.com'], '核对 GitHub 登录状态')
    encoded_password = signing_password.encode('ascii')
    secrets = {
        'AIWORLD_APK_KEYSTORE_BASE64': (output / (KEYSTORE + '.base64')).read_bytes(),
        'AIWORLD_APK_KEYSTORE_PASSWORD': encoded_password,
        'AIWORLD_APK_KEY_PASSWORD': encoded_password,
        'AIWORLD_APK_KEY_ALIAS': ALIAS.encode('ascii'),
        'AIWORLD_UPDATE_SIGNING_KEY_PEM': (output / UPDATE_KEY).read_bytes(),
    }
    if secrets.keys() & setting_names('secret') or UPDATE_PUBLIC_KEY in setting_names('variable'):
        raise WizardError('仓库已有签名设置。请核对已有设置，按说明补齐同一套签名材料。')

    for name, value in secrets.items():
        run_gh(['secret', 'set', name, '--repo', REPO], f'写入 {name}', value)
    public = (output / 'update-public-key.base64').read_bytes()
    run_gh(['variable', 'set', UPDATE_PUBLIC_KEY, '--repo', REPO], f'写入 {UPDATE_PUBLIC_KEY}', public)
    missing = secrets.keys() - setting_names('secret')
    if UPDATE_PUBLIC_KEY not in setting_names('variable'):
        missing.add(UPDATE_PUBLIC_KEY)
    if missing:
        raise WizardError('GitHub 未核验到以下名称。' + '、'.join(sorted(missing)))
    return [*secrets, UPDATE_PUBLIC_KEY]


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, nargs='?', help='仓库外、尚不存在的私密目录')
    parser.add_argument('--no-upload', action='store_true', help='只生成本机签名文件')
    args = parser.parse_args()
    try:
        output = validate_output(args.output if args.output is not None else default_output())
        if not os.isatty(0):
            raise WizardError('请本人在交互式窗口运行。')
        signing_password = password()
        generate_signing_keys(output, signing_password)
    except (EOFError, GetPassWarning, KeyboardInterrupt):
        print('密码输入已取消，或当前窗口无法隐藏输入。请在交互式窗口重试。')
        return 1
    except WizardError as error:
        print(error)
        return 1
    except (OSError, ValueError):
        print('保存签名文件失败。请检查目录权限和剩余空间，再选一个新目录重试。')
        return 1

    print(f'签名文件已保存在 {output}')
    if args.no_upload:
        return 0
    try:
        names = upload_signing_keys(output, signing_password)
    except (WizardError, OSError, KeyboardInterrupt) as error:
        print(error if isinstance(error, WizardError) else '读取签名文件或写入 GitHub 时中断。')
        print('签名文件保留在原目录。请按 SIGNING_KEYS.md 的备用步骤核对并补齐仓库设置。')
        return 1
    print('已加好：' + '、'.join(names))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

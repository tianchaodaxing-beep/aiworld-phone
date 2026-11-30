#!/usr/bin/env python3
"""在本机生成 Android 和更新清单签名文件，按需写入 GitHub 仓库设置。"""

import argparse
import base64
from datetime import datetime, timedelta, timezone
from getpass import GetPassWarning, getpass
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import warnings

from cryptography import x509
from cryptography.exceptions import UnsupportedAlgorithm
from cryptography.hazmat.primitives import hashes
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import (
    BestAvailableEncryption, Encoding, NoEncryption, PrivateFormat, PublicFormat,
    load_pem_private_key, pkcs12,
)
from cryptography.x509.oid import NameOID


REPO = 'github.com/tianchaodaxing-beep/aiworld-phone'
ALIAS = 'aiworld-phone'
KEYSTORE = 'aiworld-phone.p12'
UPDATE_KEY = 'update.pem'
UPDATE_PUBLIC_FILE = 'update-public-key.base64'
UPDATE_PUBLIC_KEY = 'DSH_UPDATE_PUBLIC_KEY'
KEYSTORE_BASE64, KEYSTORE_PASSWORD, KEY_PASSWORD, KEY_ALIAS, UPDATE_SIGNING_KEY = SECRET_NAMES = (
    'AIWORLD_APK_KEYSTORE_BASE64',
    'AIWORLD_APK_KEYSTORE_PASSWORD',
    'AIWORLD_APK_KEY_PASSWORD',
    'AIWORLD_APK_KEY_ALIAS',
    'AIWORLD_UPDATE_SIGNING_KEY_PEM',
)
# Establish the public-key identity before writing any private signing settings.
SIGNING_NAMES = {'variable': (UPDATE_PUBLIC_KEY,), 'secret': SECRET_NAMES}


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


def is_sync_path(output: Path) -> bool:
    if any(output.is_relative_to(root) for root in onedrive_roots()):
        return True
    for part in output.parts:
        name = part.casefold()
        if name in {
            'onedrive', 'dropbox', 'google drive', 'googledrive', 'google drive file stream',
            'my drive', 'shared drives', 'iclouddrive', 'icloud drive',
            'com~apple~clouddocs',
        } or name.startswith(('onedrive - ', 'onedrive-', 'dropbox (', 'dropbox-', 'googledrive-')):
            return True
    return False


def default_output() -> Path:
    name = datetime.now().strftime('aiworld-phone-signing-%Y%m%d-%H%M%S')
    parents = [Path.home()]
    if os.environ.get('LOCALAPPDATA'):
        parents.append(Path(os.environ['LOCALAPPDATA']))
    for parent in parents:
        output = (parent / name).resolve()
        if parent.is_dir() and not is_sync_path(output):
            return output
    raise WizardError('找不到云盘同步范围外的默认目录。请指定一个本机新目录。')


def validate_output(output: Path, *, resume: bool = False) -> Path:
    if is_sync_path(output.absolute()):
        raise WizardError('请选择云盘同步范围之外的本机目录。')
    output = output.resolve()
    if is_sync_path(output):
        raise WizardError('请选择云盘同步范围之外的本机目录。')
    for parent in (output, *output.parents):
        marker = parent / '.git'
        # Linked worktrees use a file; an empty .git directory does not define a worktree.
        if (marker / 'HEAD').is_file() or (os.path.lexists(marker) and not marker.is_dir()):
            raise WizardError('请选择所有 Git 工作树之外的目录。')
    if resume:
        if not output.is_dir():
            raise WizardError('找不到原签名目录。请核对上次提示的完整路径。')
    elif os.path.lexists(output) or not output.parent.is_dir():
        raise WizardError('目标目录必须尚不存在，且父目录必须已存在。')
    return output


def password(*, resume: bool = False) -> str:
    with warnings.catch_warnings():
        warnings.simplefilter('error', GetPassWarning)
        if resume:
            first = getpass('请输入生成这套文件时使用的签名密码：')
            second = first
        else:
            first = getpass('请设置签名密码（至少 6 个字符，可用英文字母、数字和英文符号）：')
            second = getpass('请再输一次签名密码：')
    if len(first) < 6 or any(not ' ' <= char <= '~' for char in first):
        raise WizardError('签名密码须至少 6 位，并使用 Java 支持的英文键盘字符。请重新运行。')
    if first != second:
        raise WizardError('两次输入不一致。请重新运行。')
    return first


def restrict_windows_permissions(output: Path) -> None:
    system = Path(os.environ['SystemRoot']) / 'System32'
    options = dict(stderr=subprocess.DEVNULL, creationflags=subprocess.CREATE_NO_WINDOW, check=True)
    step = 'whoami'
    try:
        identity = subprocess.run([str(system / 'whoami.exe'), '/user', '/fo', 'csv', '/nh'],
                                  stdout=subprocess.PIPE, **options)
        sid = re.search(rb',"(S-1-(?:\d+-)*\d+)"\s*$', identity.stdout)
        if not sid:
            raise WizardError('无法确认当前 Windows 用户的目录权限。')
        principals = dict.fromkeys((sid[1].decode('ascii'), 'S-1-5-18', 'S-1-5-32-544'))
        step = 'icacls'
        subprocess.run(
            [str(system / 'icacls.exe'), str(output), '/inheritance:r', '/grant:r',
             *(f'*{principal}:(OI)(CI)F' for principal in principals)],
            stdout=subprocess.DEVNULL, **options,
        )
    except (OSError, subprocess.CalledProcessError) as error:
        code = error.returncode if isinstance(error, subprocess.CalledProcessError) else error.errno
        raise WizardError(f'无法设置签名目录权限：{output}。{step} 错误码 {code}。'
                          '目录内尚未生成签名文件。') from None


def generate_signing_keys(output: Path, signing_password: str) -> None:
    output = validate_output(output)
    output.mkdir(mode=0o700)
    if os.name == 'nt':
        restrict_windows_permissions(output)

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

    previous_umask = os.umask(0o077)
    try:
        (output / KEYSTORE).write_bytes(keystore)
        (output / (KEYSTORE + '.base64')).write_bytes(base64.b64encode(keystore))
        (output / UPDATE_KEY).write_bytes(pem)
        (output / UPDATE_PUBLIC_FILE).write_bytes(base64.b64encode(public))
    finally:
        os.umask(previous_umask)


def find_gh() -> Path:
    cwd = Path.cwd()
    local_error = '检测到当前目录里的 GitHub CLI（gh）。请使用正式安装的 GitHub CLI。'
    if os.name == 'nt' and ((cwd / 'gh.exe').exists() or (cwd / 'gh.exe').is_symlink()):
        raise WizardError(local_error)
    gh = shutil.which('gh.exe' if os.name == 'nt' else 'gh', path=os.environ.get('PATH', ''))
    if not gh:
        raise WizardError('找不到 GitHub CLI（gh）。')
    executable = cwd / gh
    resolved = executable.resolve()
    if executable.is_relative_to(cwd) or resolved.is_relative_to(cwd.resolve()):
        raise WizardError(local_error)
    return resolved


def run_gh(gh: Path, args: list[str], step: str, value: bytes = b'',
           *, capture_stdout: bool = False) -> bytes:
    try:
        result = subprocess.run(
            [str(gh), *args], input=value,
            stdout=subprocess.PIPE if capture_stdout else subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
            env={**os.environ, 'GH_PROMPT_DISABLED': '1', 'GH_DEBUG': ''},
            creationflags=subprocess.CREATE_NO_WINDOW if os.name == 'nt' else 0,
            timeout=60, check=False,
        )
    except (OSError, subprocess.TimeoutExpired):
        raise WizardError(f'{step}失败或超时。') from None
    if result.returncode:
        raise WizardError(f'{step}失败。')
    return result.stdout if capture_stdout else b''


def setting_names(gh: Path, kind: str) -> set[str]:
    raw = run_gh(gh, [kind, 'list', '--repo', REPO, '--json', 'name'],
                 f'读取 GitHub {kind} 名称', capture_stdout=True)
    try:
        settings = json.loads(raw)
        if not isinstance(settings, list):
            raise ValueError
        names = {setting['name'] for setting in settings}
        if any(not isinstance(name, str) for name in names):
            raise ValueError
    except (ValueError, TypeError, KeyError):
        raise WizardError(f'GitHub {kind} 名称无法核对。') from None
    return set(SIGNING_NAMES[kind]) & names


def signing_names(gh: Path, *, resume: bool) -> set[str]:
    present = setting_names(gh, 'secret') | setting_names(gh, 'variable')
    if present and not resume:
        print('仓库已有签名设置：' + '、'.join(sorted(present)))
        raise WizardError('请用 --resume "原签名目录的完整路径" 补传原来那套文件，详见 SIGNING_KEYS.md。')
    return present


def verify_resume_public_key(gh: Path, output: Path, present: set[str]) -> None:
    if UPDATE_PUBLIC_KEY not in present:
        if present:
            raise WizardError('仓库已有签名设置，但缺少可核对的更新公钥。请先核对原签名备份，详见 SIGNING_KEYS.md。')
        return
    remote_public_key = run_gh(
        gh, ['variable', 'get', UPDATE_PUBLIC_KEY, '--repo', REPO],
        '读取 GitHub 更新公钥', capture_stdout=True,
    ).strip()
    try:
        update = load_pem_private_key((output / UPDATE_KEY).read_bytes(), password=None)
        if not isinstance(update, Ed25519PrivateKey):
            raise ValueError
        local_public_key = base64.b64encode(update.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw))
    except (OSError, ValueError, TypeError, UnsupportedAlgorithm):
        raise WizardError('原签名目录的更新私钥无法核对。') from None
    if remote_public_key != local_public_key:
        raise WizardError('原签名目录与 GitHub 的更新公钥不匹配，已停止补传。')


def report_upload_progress(gh: Path, output: Path, *, write_failed: bool = False) -> set[str]:
    written = set()
    missing = set()
    unknown = set()
    for kind in ('secret', 'variable'):
        expected = SIGNING_NAMES[kind]
        try:
            present = setting_names(gh, kind)
        except WizardError:
            unknown.update(expected)
        else:
            written.update(present)
            missing.update(set(expected) - present)
    if write_failed or missing or unknown:
        print('已写入：' + ('、'.join(sorted(written)) or '无已确认项'))
        print('还缺：' + ('、'.join(sorted(missing)) or ('暂未确认' if unknown else '无')))
        if unknown:
            print('暂未核验：' + '、'.join(sorted(unknown)))
        print(f'签名目录：{output}')
    return missing | unknown


def signing_values(output: Path, signing_password: str, *, resume: bool) -> dict[str, bytes]:
    encoded_password = signing_password.encode('ascii')
    values = {
        KEYSTORE_BASE64: (output / (KEYSTORE + '.base64')).read_bytes(),
        KEYSTORE_PASSWORD: encoded_password,
        KEY_PASSWORD: encoded_password,
        KEY_ALIAS: ALIAS.encode('ascii'),
        UPDATE_SIGNING_KEY: (output / UPDATE_KEY).read_bytes(),
        UPDATE_PUBLIC_KEY: (output / UPDATE_PUBLIC_FILE).read_bytes(),
    }
    if resume:
        try:
            keystore = (output / KEYSTORE).read_bytes()
            bundle = pkcs12.load_pkcs12(keystore, encoded_password)
            update = load_pem_private_key(values[UPDATE_SIGNING_KEY], password=None)
            if (bundle.key is None or bundle.cert is None or bundle.cert.friendly_name != values[KEY_ALIAS]
                    or base64.b64encode(keystore) != values[KEYSTORE_BASE64]
                    or not isinstance(update, Ed25519PrivateKey)
                    or base64.b64encode(update.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw))
                    != values[UPDATE_PUBLIC_KEY]):
                raise ValueError
        except (ValueError, TypeError, UnsupportedAlgorithm):
            raise WizardError('原签名文件和密码核对失败。请使用同一个原签名目录和密码。') from None
    return values


def upload_signing_keys(gh: Path, output: Path, signing_password: str, *, resume: bool) -> list[str]:
    values = signing_values(output, signing_password, resume=resume)
    # Refresh names after local work, before deciding which entries can be written.
    present = signing_names(gh, resume=resume)
    if resume:
        verify_resume_public_key(gh, output, present)
    try:
        for kind, expected in SIGNING_NAMES.items():
            for name in expected:
                if name not in present:
                    run_gh(gh, [kind, 'set', name, '--repo', REPO], f'写入 {name}', values[name])
    except (WizardError, KeyboardInterrupt) as error:
        print(error if isinstance(error, WizardError) else '写入 GitHub 时中断。')
        if report_upload_progress(gh, output, write_failed=True):
            raise WizardError('请用 --resume 和原签名目录补齐，详见 SIGNING_KEYS.md。') from None
    else:
        if report_upload_progress(gh, output):
            raise WizardError('GitHub 未核验到全部名称。请用 --resume 和原签名目录补齐，详见 SIGNING_KEYS.md。')
    return list(values)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, nargs='?', help='仓库外、尚不存在的私密目录')
    mode = parser.add_mutually_exclusive_group()
    mode.add_argument('--choose-output', action='store_true', help=argparse.SUPPRESS)
    mode.add_argument('--no-upload', action='store_true', help='只生成本机签名文件')
    mode.add_argument('--resume', type=Path, metavar='原签名目录', help='沿用原签名文件，只补传缺少的设置')
    args = parser.parse_args()
    if args.resume is not None and args.output is not None:
        parser.error('--resume 后只需提供原签名目录。')
    resume = args.resume is not None
    try:
        if args.choose_output:
            if not os.isatty(0):
                raise WizardError('请本人在交互式窗口运行。')
            selected = input('按回车生成新签名，或粘贴原签名目录的完整路径来补传：').strip().strip('"')
            if selected:
                args.resume = Path(selected)
                resume = True
        output = validate_output(args.resume or args.output or default_output(), resume=resume)
        if not args.no_upload:
            gh = find_gh()
            run_gh(gh, ['auth', 'status', '--active', '--hostname', 'github.com'], '核对 GitHub 登录状态')
            present = signing_names(gh, resume=resume)
            if resume:
                verify_resume_public_key(gh, output, present)
            if len(present) == len(SECRET_NAMES) + 1:
                print('GitHub 已有全部六个签名设置。')
                return 0
        if not os.isatty(0):
            raise WizardError('请本人在交互式窗口运行。')
        signing_password = password(resume=resume)
        if not resume:
            generate_signing_keys(output, signing_password)
            print(f'签名文件已保存在 {output}')
    except (EOFError, GetPassWarning, KeyboardInterrupt):
        print('密码输入已取消，或当前窗口无法隐藏输入。请在交互式窗口重试。')
        return 1
    except WizardError as error:
        print(error)
        return 1
    except (OSError, ValueError):
        print('保存签名文件失败。请检查目录权限和剩余空间，再选一个新目录重试。')
        return 1

    if args.no_upload:
        return 0
    try:
        names = upload_signing_keys(gh, output, signing_password, resume=resume)
    except (WizardError, OSError, KeyboardInterrupt) as error:
        print(error if isinstance(error, WizardError) else '读取签名文件或写入 GitHub 时中断。')
        print(f'签名文件保留在 {output}。')
        return 1
    print('已加好：' + '、'.join(names))
    return 0


if __name__ == '__main__':
    raise SystemExit(main())

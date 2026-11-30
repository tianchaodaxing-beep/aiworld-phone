#!/usr/bin/env python3
"""在本机仓库外生成 Android 与更新清单签名材料。"""

import argparse
import base64
from getpass import getpass
import os
from pathlib import Path
import shutil
import subprocess
import warnings

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives.serialization import Encoding, NoEncryption, PrivateFormat, PublicFormat


def password(label: str) -> str:
    first = getpass(label)
    if len(first) < 6:
        raise SystemExit('JDK 要求密码至少 6 个字符。请重新运行。')
    if first != getpass('请再输入一次以核对：'):
        raise SystemExit('两次输入不一致。请重新运行。')
    return first


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path, help='仓库外、尚不存在的私密目录')
    args = parser.parse_args()
    output = args.output.resolve()
    repo = Path(__file__).resolve().parents[2]
    if output.is_relative_to(repo) or any((parent / '.git').exists() for parent in output.parents):
        parser.error('请选择所有 Git 工作树之外的目录。')
    if output.exists() or not output.parent.is_dir():
        parser.error('目标目录必须尚不存在，且父目录必须已存在。')
    keytool = shutil.which('keytool')
    if not keytool:
        parser.error('请先在 PATH 配置 JDK 17 的 keytool。')
    if not os.isatty(0):
        parser.error('请本人在交互式终端运行。')

    from getpass import GetPassWarning
    with warnings.catch_warnings():
        warnings.simplefilter('error', GetPassWarning)
        store_password = password('请输入自定的 Android 密钥库密码：')
        key_password = password('请输入自定的 Android 签名条目密码：')

    os.umask(0o077)
    output.mkdir(mode=0o700)
    keystore = output / 'aiworld-phone.jks'
    signing_env = {**os.environ, 'AIWORLD_WIZARD_STORE_PASS': store_password,
                   'AIWORLD_WIZARD_KEY_PASS': key_password}
    result = subprocess.run(
        [keytool, '-genkeypair', '-storetype', 'JKS', '-keystore', str(keystore),
         '-alias', 'aiworld-phone', '-keyalg', 'RSA', '-keysize', '4096', '-validity', '10000',
         '-dname', 'CN=AIWorld Phone', '-storepass:env', 'AIWORLD_WIZARD_STORE_PASS',
         '-keypass:env', 'AIWORLD_WIZARD_KEY_PASS', '-noprompt'],
        env=signing_env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, check=False,
    )
    if result.returncode:
        raise SystemExit('生成 Android 签名材料失败。请核对 JDK 与目录权限，再选一个新目录重试。')
    (output / 'aiworld-phone.jks.base64').write_bytes(base64.b64encode(keystore.read_bytes()))
    key = Ed25519PrivateKey.generate()
    (output / 'update.pem').write_bytes(
        key.private_bytes(Encoding.PEM, PrivateFormat.PKCS8, NoEncryption())
    )
    public = base64.b64encode(key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)).decode('ascii')
    print(f'签名文件保存在 {output}')
    print(f'DSH_UPDATE_PUBLIC_KEY（可公开）\n{public}')
    print('请本人打开目标仓库 Settings → Secrets and variables → Actions。')
    print('1. 在 Secrets 添加 AIWORLD_APK_KEYSTORE_BASE64，值取 .jks.base64 文件的全部内容。')
    print('2. 添加 AIWORLD_APK_KEYSTORE_PASSWORD，填刚才输入的密钥库密码。')
    print('3. 添加 AIWORLD_APK_KEY_ALIAS，填 SIGNING_KEYS.md 中的固定别名。')
    print('4. 添加 AIWORLD_APK_KEY_PASSWORD，填刚才输入的签名条目密码。')
    print('5. 添加 AIWORLD_UPDATE_SIGNING_KEY_PEM，粘贴 update.pem 的全文。')
    print('6. 在 Variables 添加 DSH_UPDATE_PUBLIC_KEY，填上面显示的公钥。')
    print('请在仓库外安全备份签名文件和两个密码。')


if __name__ == '__main__':
    main()

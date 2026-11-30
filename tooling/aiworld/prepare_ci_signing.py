#!/usr/bin/env python3
"""Validate GitHub signing inputs and stage them for the Android release build."""

import base64
import binascii
import os
from pathlib import Path

from cryptography.hazmat.primitives.serialization import Encoding, PublicFormat, load_pem_private_key
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey


def property_value(value: str) -> str:
    # Java Properties.load reads ISO-8859-1. Escape all other UTF-16 code units.
    units = value.encode('utf-16-be')
    return ''.join(
        rf'\u{int.from_bytes(units[index:index + 2], "big"):04x}'
        for index in range(0, len(units), 2)
    )


def main() -> None:
    names = {
        'storePassword': 'AIWORLD_APK_KEYSTORE_PASSWORD',
        'keyAlias': 'AIWORLD_APK_KEY_ALIAS',
        'keyPassword': 'AIWORLD_APK_KEY_PASSWORD',
    }
    required = [*names.values(), 'AIWORLD_APK_KEYSTORE_BASE64',
                'AIWORLD_UPDATE_SIGNING_KEY_PEM', 'DSH_UPDATE_PUBLIC_KEY']
    missing = [name for name in required if not os.environ.get(name)]
    if missing:
        raise SystemExit('Missing required signing settings: ' + ', '.join(missing))
    if os.environ[names['storePassword']] != os.environ[names['keyPassword']]:
        raise SystemExit('PKCS#12 requires the same store and entry password')
    try:
        keystore = base64.b64decode(os.environ['AIWORLD_APK_KEYSTORE_BASE64'].strip(), validate=True)
        if not keystore:
            raise ValueError
    except (ValueError, binascii.Error):
        raise SystemExit('AIWORLD_APK_KEYSTORE_BASE64 is not a nonempty Base64 value') from None
    pem = os.environ['AIWORLD_UPDATE_SIGNING_KEY_PEM'].encode()
    try:
        key = load_pem_private_key(pem, password=None)
        if not isinstance(key, Ed25519PrivateKey):
            raise ValueError
    except (ValueError, TypeError):
        raise SystemExit('AIWORLD_UPDATE_SIGNING_KEY_PEM must contain an unencrypted Ed25519 PEM') from None
    public_key = base64.b64encode(key.public_key().public_bytes(Encoding.Raw, PublicFormat.Raw)).decode()
    if public_key != os.environ['DSH_UPDATE_PUBLIC_KEY']:
        raise SystemExit('DSH_UPDATE_PUBLIC_KEY does not match the update signing key')

    os.umask(0o077)
    signing = Path(os.environ['RUNNER_TEMP']) / 'aiworld-signing'
    signing.mkdir(mode=0o700)
    apk_key = signing / 'app.p12'
    apk_key.write_bytes(keystore)
    (signing / 'update.pem').write_bytes(pem)
    properties = {'storeFile': str(apk_key), 'storeType': 'pkcs12',
                  **{prop: os.environ[name] for prop, name in names.items()}}
    with Path('app/android/key.properties').open('x', encoding='ascii') as stream:
        for name, value in properties.items():
            stream.write(f'{name}={property_value(value)}\n')


if __name__ == '__main__':
    main()

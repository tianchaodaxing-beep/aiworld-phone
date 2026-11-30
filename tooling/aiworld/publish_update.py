#!/usr/bin/env python3
"""Prepare signed AIWorld update metadata on the release computer."""

import argparse
import base64
import hashlib
import json
import re
from pathlib import Path

from cryptography.hazmat.primitives.serialization import load_pem_private_key
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey


def prepare(apk: Path, key_path: Path, output: Path, version: str,
            build: int, flavor: str) -> None:
    if not re.fullmatch(r"(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)", version):
        raise ValueError("Version must be in the form X.Y.Z")
    if not 1 <= build <= 2_100_000_000:
        raise ValueError("Build must be a valid Android version code")
    if not re.fullmatch(r"[0-9A-Za-z][0-9A-Za-z._+-]*\.apk", apk.name):
        raise ValueError("APK file name contains unsupported characters")
    try:
        key = load_pem_private_key(key_path.read_bytes(), password=None)
    except Exception:
        raise ValueError("Could not load the Ed25519 PEM signing key") from None
    if not isinstance(key, Ed25519PrivateKey):
        raise ValueError("Update signing key must be Ed25519")

    sha256 = hashlib.sha256()
    size = 0
    with apk.open("rb") as stream:
        while chunk := stream.read(2 * 1024 * 1024):
            sha256.update(chunk)
            size += len(chunk)
    digest = sha256.hexdigest()
    if size <= 0:
        raise ValueError("APK must be nonempty")
    manifest = {
        "schema": 1,
        "version": f"{version}+{build}",
        "assets": {
            flavor: {"name": apk.name, "url": apk.name, "size": size, "sha256": digest},
        },
    }
    body = (json.dumps(manifest, ensure_ascii=False, indent=2) + "\n").encode("utf-8")
    signature = base64.b64encode(key.sign(body)) + b"\n"
    output.mkdir(parents=True, exist_ok=False)
    (output / "SHA256SUMS").write_bytes(f"{digest}  {apk.name}\n".encode("ascii"))
    (output / "update.json.sig").write_bytes(signature)
    (output / "update.json").write_bytes(body)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("private_key_file", type=Path)
    parser.add_argument("--out", type=Path, required=True, help="New staging directory")
    parser.add_argument("--version", required=True)
    parser.add_argument("--build", type=int, required=True)
    parser.add_argument("--flavor", choices=("arm64", "x64"), required=True)
    args = parser.parse_args()
    try:
        prepare(args.apk, args.private_key_file, args.out, args.version, args.build, args.flavor)
    except ValueError as error:
        parser.exit(1, f"{error}\n")
    except OSError:
        parser.exit(1, "Could not read the APK or create the update files\n")


if __name__ == "__main__":
    main()

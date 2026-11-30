# AI世界手机端升级清单

GitHub 发版的签名配置见 [签名钥匙向导](SIGNING_KEYS.md)。

GitHub Actions 使用 Ubuntu 24.04 x64 的 Python 3.12。本机 Windows x64 使用 Python 3.11。
在仓库根目录使用对应 Python 环境安装锁定的依赖。

    python -m pip install --require-hashes --only-binary=:all: -r tooling/aiworld/requirements.txt

`publish_update.py` 接收已签名 APK 的路径，
以及由发布维护者本人创建的未加密 Ed25519 PKCS#8 PEM 私钥文件路径。私钥在仓库之外单独保管，
禁止将私钥材料提交到仓库。APK 的安装签名与清单签名是两把独立的钥匙。

    python tooling/aiworld/publish_update.py app.apk /path/to/private.pem --version 1.0.1 --build 2 --flavor arm64 --out release-1.0.1

脚本在新目录写入 update.json、update.json.sig 和 SHA256SUMS。
发布时将 APK 与三份文件原样放到同一个 HTTPS 目录。清单签名覆盖其原始字节，
不要重新格式化 JSON。先放 APK 与哈希文件，再切换站点上清单及签名所在的目录。
多种 ABI 可以配置各自的发布目录。脚本不打包，不上传，也不生成密钥。

使用 `tooling/build-apk.sh` 打包时，必须在 `--` 后用 `--dart-define=名称=值`
传入 `DSH_UPDATE_*` 参数，脚本会将它们转交给 `flutter build apk`。

    tooling/build-apk.sh -f arm64 -- \
      --dart-define=DSH_UPDATE_FEED=https://updates.example.com/arm64/update.json \
      --dart-define=DSH_UPDATE_PUBLIC_KEY="$UPDATE_PUBLIC_KEY_BASE64"

- DSH_UPDATE_FEED 指向 update.json 的 HTTPS 地址。
- DSH_UPDATE_MIRROR、DSH_UPDATE_MIRRORS 可指定发布目录，后者可传逗号分隔的目录。
- DSH_UPDATE_PUBLIC_KEY 传入 Ed25519 的 32 字节原始公钥的 Base64。
- 静态站点需直接返回文件。升级请求不跟随重定向。

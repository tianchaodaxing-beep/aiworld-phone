# 为 GitHub Android 发版配置签名

在自己的电脑上准备 Windows x64 上的 Python 3.11、JDK 17（`keytool` 在 PATH）和 [requirements.txt](requirements.txt) 中的 Python 依赖。从仓库根目录在交互式终端运行：

    python -m pip install --require-hashes --only-binary=:all: -r tooling/aiworld/requirements.txt
    python tooling/aiworld/create_signing_keys.py "<仓库外私密父目录>/<新目录名>"

选择一个只有自己可访问的父目录。Windows 上应避免共享文件夹或云同步目录。两次密码的输入均不回显。向导离线运行，不会覆盖已有目录。屏幕显示唯一可公开的签名值，即 Ed25519 公钥 Base64。

打开本项目仓库的 **Settings → Secrets and variables → Actions**。在 **Secrets** 依次选择 **New repository secret**。

| Name | Value |
| --- | --- |
| `AIWORLD_APK_KEYSTORE_BASE64` | `aiworld-phone.jks.base64` 的全文 |
| `AIWORLD_APK_KEYSTORE_PASSWORD` | 自己输入的密钥库密码 |
| `AIWORLD_APK_KEY_ALIAS` | `aiworld-phone` |
| `AIWORLD_APK_KEY_PASSWORD` | 自己输入的签名条目密码 |
| `AIWORLD_UPDATE_SIGNING_KEY_PEM` | `update.pem` 的全文，含首尾标记 |

在仓库外独立备份 `aiworld-phone.jks`、`update.pem` 和两个密码，妥善保管 `.jks.base64` 副本。Android 覆盖升级依赖原 APK 签名证书，已安装版本依赖原清单验证公钥。配置已有发行渠道时，应沿用原密钥。

仓库建好后，由负责发布的自动化用 `gh` 将 **Settings → Pages → Build and deployment → Source** 设为 **GitHub Actions**，确认 `github-pages` 环境允许 `v*` 标签部署，并将向导生成的公开 Ed25519 公钥 Base64 写入仓库变量 `DSH_UPDATE_PUBLIC_KEY`。签名维护者负责添加上表的仓库 secrets。

[发布工作流](../../.github/workflows/release.yml) 由 `vX.Y.Z` 标签触发。它签名并验证 arm64 APK 和更新清单。GitHub Pages 每次部署只包含本次构建的 `arm64/update.json`、`arm64/update.json.sig`、APK 和 `arm64/SHA256SUMS`。手机从 `https://tianchaodaxing-beep.github.io/aiworld-phone/arm64/update.json` 检查更新，清单中的 APK 文件名指向同一目录。GitHub Release 同时保留一份供手动下载。

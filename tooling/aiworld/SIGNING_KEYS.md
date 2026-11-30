# 首次配置 Android 发版签名

1. 双击 [tooling/aiworld/create_signing_keys.cmd](create_signing_keys.cmd)。电脑需要装有 Windows x64 版 Python 3.11，并已在 GitHub CLI 登录有仓库设置权限的账号。
2. 自定一个至少 6 位的密码，用英文字母、数字或英文符号，输入两遍。输入时屏幕上不会显示字符。
3. 看到「已加好」和六个设置名就成功了。记下「签名文件已保存在」后面的目录，再按任意键关窗口。如果首次上传失败，文件仍保存在原目录，可以按下面的备用步骤补齐。
4. 把整个签名目录和密码备份到 U 盘或其他离线位置。手机用原来的签名识别新版，所以丢了签名文件或密码，又没有可用备份，就无法再发能覆盖升级的新版。已有发版渠道要继续使用原来那套签名文件和密码。

默认目录是 `%USERPROFILE%\aiworld-phone-signing-<日期时间>`。如果它落在 OneDrive 同步范围内，向导会尝试改用 `%LOCALAPPDATA%`。从终端运行时，可以用 `--no-upload` 只生成文件，也可以指定一个仓库外、尚不存在的新目录。

## 备用步骤

打开 [目标仓库的 Actions 设置](https://github.com/tianchaodaxing-beep/aiworld-phone/settings/secrets/actions)。在 **Settings → Secrets and variables → Actions → Secrets** 选择 **New repository secret**，依照下表填写缺少的项。若刚才上传中途失败，沿用同一个目录和密码。已有发行渠道请先确认原签名材料。

| Name | Value |
| --- | --- |
| `AIWORLD_APK_KEYSTORE_BASE64` | `aiworld-phone.p12.base64` 的全文 |
| `AIWORLD_APK_KEYSTORE_PASSWORD` | 自己刚才输入的签名密码 |
| `AIWORLD_APK_KEY_ALIAS` | `aiworld-phone` |
| `AIWORLD_APK_KEY_PASSWORD` | 与上面的签名密码相同 |
| `AIWORLD_UPDATE_SIGNING_KEY_PEM` | `update.pem` 的全文，含首尾标记 |

在 **Variables** 选择 **New repository variable**，添加 `DSH_UPDATE_PUBLIC_KEY`，值取 `update-public-key.base64` 的全文。保存后，在 Secrets 和 Variables 两个列表中核对这六个名称。

[发布工作流](../../.github/workflows/release.yml)由 `vX.Y.Z` 标签触发。它签名并验证 arm64 APK 和更新清单。GitHub Pages 发布本次构建的清单、签名、APK 和 SHA256SUMS，GitHub Release 也保留一份供手动下载。

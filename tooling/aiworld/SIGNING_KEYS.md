# 首次配置 Android 发版签名

电脑需要 Windows x64 版 Python 3.11 和 GitHub CLI 2.89.0 或更新版本。打开 Windows 终端，输入 `gh --version` 核对版本。首次登录时输入 `gh auth login --hostname github.com --web`，按照浏览器提示使用有目标仓库设置权限的账号登录。

1. 在文件资源管理器打开仓库里的 `tooling\aiworld`，双击 [create_signing_keys.cmd](create_signing_keys.cmd)，看到目录提示时直接按回车。
2. 向导先检查 GitHub 登录和仓库设置。提示可以输入密码时，自定一个至少 6 位的密码，用英文字母、数字或英文符号，输入两遍。输入时屏幕上不会显示字符。
3. 看到「已加好」和六个设置名就成功了。记下「签名文件已保存在」后面的目录，再按任意键关窗口。上传中途失败时，窗口会列出已写入、还缺和暂未核验的设置名，并显示原目录。直接按下面的「补传原来的签名文件」继续。
4. 把整个签名目录和密码备份到 U 盘或其他离线位置。手机用原来的签名识别新版，所以丢了签名文件或密码，又没有可用备份，就无法再发能覆盖升级的新版。已有发版渠道要继续使用原来那套签名文件和密码。

默认目录是 `%USERPROFILE%\aiworld-phone-signing-<日期时间>`。如果它在云盘同步范围内，向导会尝试改用 `%LOCALAPPDATA%`。也可以手动指定一个仓库外、尚不存在的新目录。请选本机目录，避开 OneDrive、Dropbox、Google Drive 和 iCloud Drive。Windows 无法设好目录权限时，向导会在生成文件前停下。

从终端运行时，可以用 `--no-upload` 只生成本机文件。这个选项会另建一套签名文件。已有签名文件时请用下面的补传步骤。

## 补传原来的签名文件

1. 在文件资源管理器里打开仓库中的 `tooling\aiworld`，双击 [create_signing_keys.cmd](create_signing_keys.cmd)。看到目录提示时，粘贴首次生成时显示的完整签名目录，然后按回车。

2. 输入第一次设的密码。向导先核对原目录的更新私钥与仓库中的公钥，再用原密码解开签名文件，只补传缺项。公钥匹配且六项齐全时，向导会直接提示。
3. 等窗口显示「已加好」或「GitHub 已有全部六个签名设置」再关窗口。还缺项目时，可以用同一个目录再补传，也可以按下面的步骤手动补齐。

如果是旧版向导留下的缺项，且仓库里已有签名设置却仍缺更新公钥，先核对离线备份和初次上传使用的签名目录。确认是同一套文件后，按下文添加对应的公钥，再运行补传。

## 手动补齐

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

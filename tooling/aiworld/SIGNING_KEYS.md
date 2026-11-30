# 首次配置 Android 发版签名

1. 双击 [tooling/aiworld/create_signing_keys.cmd](create_signing_keys.cmd)。电脑需要装有 Windows x64 版 Python 3.11 和 GitHub CLI。先在 GitHub CLI 登录有仓库设置权限的账号。
2. 向导先检查 GitHub 登录和仓库设置。提示可以输入密码时，自定一个至少 6 位的密码，用英文字母、数字或英文符号，输入两遍。输入时屏幕上不会显示字符。
3. 看到「已加好」和六个设置名就成功了。记下「签名文件已保存在」后面的目录，再按任意键关窗口。上传中途失败时，窗口会列出已写入、还缺和暂未核验的设置名，并显示原目录。直接按下面的「补传原来的签名文件」继续。
4. 把整个签名目录和密码备份到 U 盘或其他离线位置。手机用原来的签名识别新版，所以丢了签名文件或密码，又没有可用备份，就无法再发能覆盖升级的新版。已有发版渠道要继续使用原来那套签名文件和密码。

默认目录是 `%USERPROFILE%\aiworld-phone-signing-<日期时间>`。如果它在云盘同步范围内，向导会尝试改用 `%LOCALAPPDATA%`。也可以手动指定一个仓库外、尚不存在的新目录。请选本机目录，避开 OneDrive、Dropbox、Google Drive 和 iCloud Drive。Windows 无法设好目录权限时，向导会在生成文件前停下。

从终端运行时，可以用 `--no-upload` 只生成本机文件。这个选项会另建一套签名文件。已有签名文件时请用下面的补传步骤。

## 补传原来的签名文件

1. 在仓库根目录打开 PowerShell，把示例里的路径换成第一次生成文件时显示的完整目录。

   ```powershell
   .\tooling\aiworld\create_signing_keys.cmd --resume "C:\原签名目录"
   ```

2. 输入第一次设的密码。向导会用原目录里的文件，只补传仓库里缺的设置。仓库里已经有全部六项时，向导会直接提示。
3. 等窗口显示「已加好」或「GitHub 已有全部六个签名设置」再关窗口。还缺项目时，可以用同一个目录再补传，也可以按下面的步骤手动补齐。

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

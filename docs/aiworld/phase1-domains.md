# 一期源码域名清单

范围为 Android 主源码、Flutter 运行源码和随包资源、通信包、运行时桥接与构建配方。列出静态域名的用途，未做真机流量实测。用户导入的配置、链接、主机地址与未构建的引擎依赖不在静态域名清单内。

| 场景 | 静态域名或目的地 | 一期访问条件 |
| --- | --- | --- |
| 升级 | 由 DSH_UPDATE_FEED、DSH_UPDATE_MIRROR、DSH_UPDATE_MIRRORS 指定，源码无默认地址 | 有有效编译公钥且配置 HTTPS 清单时才会请求。应用源、清单和 APK 跳转受限制 |
| 本地引擎 | 127.0.0.1 | 仅回环。手机桥为 Android 抽象 socket，无 TCP 服务端 |
| 模型与授权 | api.deepseek.com、platform.deepseek.com、api.openai.com、chatgpt.com、developers.openai.com、api.anthropic.com、api.siliconflow.cn、ark.cn-beijing.volces.com、dashscope.aliyuncs.com、generativelanguage.googleapis.com | 用户选用、登录或配置模型时访问。普通新装空配置不调用 |
| 模型文档 | ai.google.dev、api-docs.deepseek.com、api-docs.siliconflow.cn、docs.volcengine.com、help.aliyun.com、developers.google.com | 资源目录、文档或许可链接 |
| 可选语音模型 | www.modelscope.cn、huggingface.co、hf-mirror.com | 用户请求下载后才访问，未完成的下载可继续。部分地址仅在关闭的伙伴能力里 |
| 自选渲染或媒体 | cdn.jsdelivr.net、registry.npmmirror.com、unpkg.com、www.youtube.com、vimeo.com | 处理用户打开的 Mermaid 文档或外部媒体。npm 镜像也用于显式安装依赖 |
| 署名、链接、文档 | github.com、b23.tv、x.com、www.npmjs.com、shizuku.rikka.app | 署名与帮助的静态引用。关于页项目源码链接由用户点击打开 |
| 已关闭服务和遗留解析 | dsh.r2049.cn、forum.dshtui.com、go.dshtui.com、dl.dshtui.com、api.dshfind.com、fastly.jsdelivr.net、ccch1mneyyy.github.io、api.github.com、gist.github.com、gist.githubusercontent.com、api.xiaomimimo.com | 对应中继、论坛、托管分享、工坊、插件市场等入口已关闭。保留的源码或资源可能仍有字面引用。兼容外部链接解析和导入不属于启动操作 |
| 构建与依赖配方 | registry.npmjs.org、registry.npmmirror.com、npmmirror.com、raw.githubusercontent.com、codeload.github.com、github.com、packages.termux.dev、bellard.org、launchpad.net、mirrors.tuna.tsinghua.edu.cn、pypi.org、pypi.tuna.tsinghua.edu.cn、repo.huaweicloud.com | 开发、打包或用户显式安装依赖 |
| 规范、示例、许可证和第三方库注释 | developer.android.com、schemas.android.com、schemas.openxmlformats.org、json-schema.org、www.w3.org、purl.org、www.daisy.org、www.idpf.org、fsf.org、www.gnu.org、www.apache.org、www.bouncycastle.org、harmony.apache.org、scripts.sil.org、phosphoricons.com、netty.io、feross.org、lodash.com、underscorejs.org、npms.io、openjsf.org、tools.ietf.org、www.patreon.com、reddit.com、twitter.com、ns.adobe.com、dshtui.com、example.com、api.example.com、tts.example.com、remote.example.com、dsh-go.invalid、tavern.dshgo.invalid、external.invalid、10.0.2.2 | 字面引用、测试环境或内部协议标记。无启动请求 |

一期静态结论：普通新装的应用代码无固定公网启动请求。升级源与模型端点均需先配置。更新请求拒绝重定向，GitHub Release 的下载地址需要经过单独的兼容性验证。运行时使用系统提供的 DNS，系统 DNS 不可用时可沿用配方里的解析器 IP。真机和整包依赖的实际出站仍待验收。

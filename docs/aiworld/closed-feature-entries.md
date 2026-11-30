# 一期关闭功能入口

核对 Dart 页面和快捷方式注册、原生事件接收、已保存状态恢复、共享接收和网络 provider。原生桌宠生成事件经过 `LauncherEntry.parse`，iOS 桌宠画中画设置组件没有装载点。保留本机及 SSH、已安装插件、离线分享码和文件导出。

| 文件和行 | 打开的功能 | 关闭位置 | 测试 |
| --- | --- | --- | --- |
| [`app/lib/links/launcher_entries.dart:37`](../../app/lib/links/launcher_entries.dart#L37) | 伙伴助手、伙伴任务、旧伙伴房间和浮窗快捷入口 | 解析拒绝，检查 companion | system_entry/launcher_entries_test.dart |
| [`app/lib/links/launcher_entries.dart:43`](../../app/lib/links/launcher_entries.dart#L43) | 旧中继主机的对话快捷方式 | 解析拒绝，检查 relay | system_entry/launcher_entries_test.dart |
| [`app/lib/links/launcher_entries.dart:52`](../../app/lib/links/launcher_entries.dart#L52) | 桌宠截图快捷入口 | 解析拒绝，检查 pets | system_entry/launcher_entries_test.dart |
| [`app/lib/links/launcher_entries.dart:72`](../../app/lib/links/launcher_entries.dart#L72) | 识别旧伙伴对话并改走伙伴房间 | 关闭 companion 时保留普通对话入口 | system_entry/launcher_entries_test.dart |
| [`app/lib/ui/shell/system_entry_host.dart:148`](../../app/lib/ui/shell/system_entry_host.dart#L148) | 原生壳尝试恢复旧伙伴对话 | companion 控制旧伙伴资料读取和房间分流。伙伴事件仍由统一解析拒绝 | system_entry/launcher_entries_test.dart（解析与分流） |
| [`app/lib/ui/web/web_home.dart:332`](../../app/lib/ui/web/web_home.dart#L332) | 网页壳尝试恢复旧伙伴对话 | companion 控制旧伙伴资料读取和房间分流。伙伴事件仍由统一解析拒绝 | system_entry/launcher_entries_test.dart（解析与分流） |
| [`app/lib/links/page_links.dart:65`](../../app/lib/links/page_links.dart#L65) | 打开伙伴小屋、桌宠、论坛等已退役页面的 open 深链 | 没有对应的页面注册或设置别名 | links/page_links_test.dart |
| [`app/lib/ui/speech/call/call_backdrop.dart:266`](../../app/lib/ui/speech/call/call_backdrop.dart#L266) | 通话背景的伙伴卡片和小屋提示 | companion 控制卡片、提示和伙伴资料读取 | speech/voice_call_page_test.dart |
| [`app/lib/ui/speech/voice_call_page.dart:550`](../../app/lib/ui/speech/voice_call_page.dart#L550) | 已保存或显式传入的伙伴通话背景 | companion 关闭时渲染深海背景 | speech/voice_call_page_test.dart |
| [`app/lib/ui/chat/chat_screen.dart:1867`](../../app/lib/ui/chat/chat_screen.dart#L1867) | 聊天页桌宠场景和系统浮窗监听 | pets 关闭时直接渲染聊天内容 | chat/new_chat_options_test.dart |
| [`app/lib/ui/web/web_home.dart:201`](../../app/lib/ui/web/web_home.dart#L201) | 网页壳系统浮窗监听和宠物设置回调 | pets 关闭时不挂载监听宿主 | 无独立用例 |
| [`app/lib/ui/settings/search/settings_search.dart:150`](../../app/lib/ui/settings/search/settings_search.dart#L150) | 设置搜索和搜索结果里的桌宠页面与行 | pets 关闭时从索引结果过滤 | settings/search/settings_search_test.dart |
| [`app/lib/ui/settings/index/settings_pages.dart:94`](../../app/lib/ui/settings/index/settings_pages.dart#L94) | 通用设置页面解析和插件间接打开桌宠设置 | 桌宠未登记路由别名。行解析额外检查 pets | links/page_links_test.dart（公开路由） |
| [`app/lib/state/access_state.dart:65`](../../app/lib/state/access_state.dart#L65) | 权限总览和引导里的桌宠卡片 | pets 控制权限入口和关联项 | access 下权限测试 |
| [`app/lib/state/access_state.dart:334`](../../app/lib/state/access_state.dart#L334) | 读取权限快照时刷新桌宠浮窗 | pets 控制浮窗 provider | access 下权限测试 |
| [`app/lib/state/access_state.dart:392`](../../app/lib/state/access_state.dart#L392) | 按权限操作开启或修复桌宠 | pets 关闭时拒绝，批量路径也受 pets 控制 | access 下权限测试 |
| [`app/lib/ui/web/web_home.dart:201`](../../app/lib/ui/web/web_home.dart#L201) | 论坛和论坛登录回调 | forum 关闭时不挂载。原生壳没有论坛处理器 | links/page_links_test.dart（公开路由） |
| [`app/lib/ui/plugins/plugins_screen.dart:37`](../../app/lib/ui/plugins/plugins_screen.dart#L37) | 插件页初始市场标签、安装列表浏览按钮、市场刷新 | pluginMarket 关闭时落在已安装标签，无市场标签或浏览按钮 | plugins 下市场和已安装插件测试 |
| [`app/lib/links/app_links.dart:375`](../../app/lib/links/app_links.dart#L375) | 插件市场的网页链接和原生深链 | pluginMarket 控制注册 | links/plugin_links_test.dart、links/page_links_test.dart |
| [`app/lib/state/plugins/plugin_market.dart:183`](../../app/lib/state/plugins/plugin_market.dart#L183) | 市场目录和官方源客户端 | pluginMarket 关闭时返回空目录，官方 fetcher 不初始化 | plugins 下市场测试 |
| [`app/lib/ui/settings/media_settings_page.dart:125`](../../app/lib/ui/settings/media_settings_page.dart#L125) | 图像生成配置跳到市场安装 | pluginMarket 关且未安装时隐藏操作，已安装插件仍可配置 | 媒体配置测试 |
| [`app/lib/state/workshop_dependencies.dart:22`](../../app/lib/state/workshop_dependencies.dart#L22) | 外观页主题创意工坊入口及目录客户端 | 一期 origin 为空。外观页不显示入口，客户端在创建 HTTP 前拒绝 | workshop 下配置与客户端测试 |
| [`app/lib/ui/remote/remote_screen.dart:157`](../../app/lib/ui/remote/remote_screen.dart#L157) | 远程页中继账号、第三方及自建登录、扫码配对 | relay 控制账号卡片，不生成账号卡内登录与配对按钮 | remote/remote_widgets_test.dart |
| [`app/lib/ui/remote/remote_screen.dart:159`](../../app/lib/ui/remote/remote_screen.dart#L159) | 中继主机与重试入口 | relay 控制主机区 | remote/remote_widgets_test.dart |
| [`app/lib/ui/remote/remote_screen.dart:59`](../../app/lib/ui/remote/remote_screen.dart#L59) | 进入远程页时后台刷新中继账号、主机与 provider | relay 控制进页刷新与订阅 | remote/remote_widgets_test.dart |
| [`app/lib/ui/remote/remote_screen.dart:213`](../../app/lib/ui/remote/remote_screen.dart#L213) | DSH Remote 网页控制台 | relay 控制控制台行 | remote/remote_widgets_test.dart |
| [`app/lib/ui/remote/host_switcher.dart:87`](../../app/lib/ui/remote/host_switcher.dart#L87) | 主机切换器显示旧中继主机、连接警告 | relay 关闭时不读账号，只列本机和 SSH | remote/remote_widgets_test.dart（注入已登录账号） |
| [`app/lib/ui/remote/host_key_dialog.dart:106`](../../app/lib/ui/remote/host_key_dialog.dart#L106) | 已知中继主机走通用切换、信任和连接 | relay 关闭时在账号读取和信任前拒绝 | remote/remote_widgets_test.dart（界面），无直接方法用例 |
| [`app/lib/state/hosts_state.dart:341`](../../app/lib/state/hosts_state.dart#L341) | 冷启动恢复上次中继主机 | relay 关闭时保留本机选择，保留历史配置 | remote/remote_widgets_test.dart |
| [`app/lib/state/hosts_state.dart:481`](../../app/lib/state/hosts_state.dart#L481) | 远程账号登录、代理连接、配对客户端 | 默认 UnavailableRelayBackend，拒绝账号和中继连接。SSH 独立 | remote/relay_backend_test.dart、remote/hosts_state_test.dart |
| [`app/lib/ui/remote/remote_screen.dart:201`](../../app/lib/ui/remote/remote_screen.dart#L201) | 远程主机页「更多」中的对话备份 | `ProductFeatures.relay` 控制整组和 `SessionBackupPage` 的构造 | remote/remote_network_details_test.dart，aiworld/brand_strings_test.dart |
| [`app/lib/ui/settings/index/spots.dart:1291`](../../app/lib/ui/settings/index/spots.dart#L1291) | 对话备份的设置搜索和索引直达 | 同一开关控制索引注册。搜索、按 ID 查询和设置行链接共用该索引 | settings/search/settings_search_test.dart，links/page_links_test.dart，remote/remote_network_details_test.dart |
| [中英文主机指南](../guide/en/03-engine-hosts.md) | 随包指南中的对话备份说明 | 移除该章节并同步内置指南。远程主机与 SSH 指南保留 | aiworld/brand_strings_test.dart |
| [`app/lib/ui/remote/session_backup_page.dart:52`](../../app/lib/ui/remote/session_backup_page.dart#L52) | 对话备份页的旧中继身份和传输 | 要求真实中继 backend 和当前中继主机，生产条件不可达。保留已有备份管理 | remote/session_backup_page_test.dart（有 backend 的独立测试） |
| [`app/lib/notify/notify_channel.dart:120`](../../app/lib/notify/notify_channel.dart#L120) | 点按系统保留的旧中继通知，恢复中继会话 | relay 关闭时在通知事件解析处拒绝 | notify/notify_state_test.dart |
| [`app/lib/links/app_links.dart:373`](../../app/lib/links/app_links.dart#L373) | 浏览器传入的托管分享链接 | hostedSharing 控制注册 | links/page_links_test.dart |
| [`app/lib/links/share_intake.dart:75`](../../app/lib/links/share_intake.dart#L75) | 共享面板将第三方链接作为托管分享打开 | hostedSharing 关闭时不进入托管分流，正常文本和分享码留在原路径 | share_hosted/hosted_open_test.dart |
| [`app/lib/ui/replay/conversation_out.dart:189`](../../app/lib/ui/replay/conversation_out.dart#L189) | 对话导出准备托管上传或管理客户端 | hostedSharing 关闭时 provider 为 null | share_hosted/hosted_open_test.dart |
| [`app/lib/ui/share/share_panel_pages.dart:115`](../../app/lib/ui/share/share_panel_pages.dart#L115) | 分享面板托管快捷动作及其结果页的管理链接 | hostedSharing 和 linkMaker 控制入口 | share/share_panel_test.dart |
| [`app/lib/share_hosted/hosted_client.dart:136`](../../app/lib/share_hosted/hosted_client.dart#L136) | 托管上传、下载和删除的网络边界 | hostedSharing 关闭时先抛 unavailable | share_hosted 下客户端和路由测试 |
| [ui_skill.dart](../../app/lib/ui_config/ui_skill.dart) | 引擎启动时给 AI 加载受管技能 | companion / pets 控制加载。Android 通过原生运行时事务将已有受管定义改名保留，用户自管定义原样保留 | ui_config/skill_native_lifecycle_test.dart，ManagedSkillInstallerTest.kt |
| [empty_state.dart](../../app/lib/ui/chat/empty_state.dart) | 空白对话的桌宠和伙伴提示 | pets / companion 控制提示和桌宠头像联动 | chat/empty_actions_test.dart |
| [voice_settings_page.dart](../../app/lib/ui/settings/voice_settings_page.dart) | 语音页脚和旧通话背景选择 | companion 控制扩展文案和背景标签 | settings/voice_settings_test.dart |
| [tavern_live2d_tile.dart](../../app/lib/ui/tavern/tavern_live2d_tile.dart) | 缺少 Live2D 运行库时的提示 | companion 控制小屋提示，保留完整素材包导入 | tavern/tavern_live2d_test.dart |
| [settings_search.dart](../../app/lib/ui/settings/search/settings_search.dart) | 设置搜索与设置深链里的市场和中继精简历史 | pluginMarket / relay 检查搜索及直达入口 | settings/search/settings_search_test.dart，remote/remote_network_details_test.dart |
| [community_page.dart](../../app/lib/ui/community/community_page.dart) | 社区首页的论坛卡片回调 | forum 控制卡片及回调显示 | aiworld/brand_strings_test.dart |

共 46 行，一期第 3 轮审阅补修增加 3 条中继备份入口记录。

# 独立 DSH 放行原文逐条核对

以下清单从源码扫描结果生成，逐条核对放行表中的路径和 SHA-256。每条列出源文件位置、放行原因及原文。相同路径和哈希下的多个出现位置合列。指南源文件与随包副本共用放行记录。Dart 代码块保留字面量源码，包括引号、转义和插值表达式。

## 指南、技能、ARB 和 Android 显示资源（348 条）

1. `app/assets/skills/dsh-go-guide/README.md:37`、`docs/guide/README.md:37`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - [All features](en/14-all-features.md): the index of DSH Web features on the phone, current-chat entries, plugin panels, share profiles
   ```

2. `app/assets/skills/dsh-go-guide/en-02-models.md:79`、`docs/guide/en/02-models.md:79`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Sign in with DeepSeek**: sign in with your browser. Needs DSH installed on this phone.
   ```

3. `app/assets/skills/dsh-go-guide/en-02-models.md:39`、`docs/guide/en/02-models.md:39`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Custom**: providers you add, plus ones configured in DSH Web or the engine's config file. Connect to the engine to add one.
   ```

4. `app/assets/skills/dsh-go-guide/en-02-models.md:80`、`docs/guide/en/02-models.md:80`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **DeepSeek API key**: enter one if you haven't; otherwise **Replace key** or **Clear**. Clearing while this phone's engine is running deletes the engine's key too. If the engine isn't running, the engine keeps its key; remove it in DSH Web's model settings.
   ```

5. `app/assets/skills/dsh-go-guide/en-02-models.md:73`、`docs/guide/en/02-models.md:73`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Providers configured in DSH Web can only be viewed or deleted here. Providers from the engine's config file can't be deleted here.
   ```

6. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:48`、`docs/guide/en/03-engine-hosts.md:48`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Start when AI世界手机端 opens**: on by default. As long as DSH is installed on this phone, opening the app starts it, even while you use a remote host. Turn it off if you don't need that.
   ```

7. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:108`、`docs/guide/en/03-engine-hosts.md:108`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   In managed mode, testing starts or reuses DSH on the host, and it keeps running afterwards. **Attach only** opens an SSH tunnel to the specified port on remote `127.0.0.1`. It never discovers instances, starts, stops or restarts DSH, or reads/writes managed state files. Start the instance yourself first and keep it running. If connection fails, check the port and token; the app never restarts it as a repair. The token stays in secure storage on this phone, like the SSH password and private key.
   ```

8. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:110`、`docs/guide/en/03-engine-hosts.md:110`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Managed mode refuses to replace a live instance whose start command differs or launch log is missing. A rejected token or refused reused port never authorizes a restart either. Check the settings or use **Attach only** first. If you really intend to replace the app-recorded instance, choose **Restart managed DSH** in the DSH section of Edit host and confirm. This may interrupt other clients and active chats; normal **Test connection** never performs it. Confirmed dead managed processes can still be started automatically.
   ```

9. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:56`、`docs/guide/en/03-engine-hosts.md:56`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Normal engine updates replace only app-managed engine components, without rebuilding your Linux system. Apt tools such as gh, npm global packages in their default location, Python/pip packages, settings and workspaces stay. Bundled DSH, Node, pnpm, the bridge and their dedicated directories remain app-managed; do not install your own software there. A Node version change may still require rebuilding third-party native extensions: preserving files does not guarantee extension compatibility.
   ```

10. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:99`、`docs/guide/en/03-engine-hosts.md:99`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   The host needs SSH enabled and DSH installed (`npm i -g @deepseek-ai/dsh`).
   ```

11. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:104`、`docs/guide/en/03-engine-hosts.md:104`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   4. **Instance management** defaults to **Managed**: **Start command** defaults to `dsh web`; if you installed DSH with nvm, enter its full path. For an instance you manage yourself, select **Attach only** and enter its **Remote DSH port** and **DSH launch token** from its launch URL. **Working directory (optional)** is where new chats start; use an absolute path in attach-only mode.
   ```

12. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:3`、`docs/guide/en/03-engine-hosts.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   DSH can run right on this phone (this phone's engine), or on your computer or server with your phone connecting to it. Chats, workspaces and plugins belong to each host.
   ```

13. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:36`、`docs/guide/en/03-engine-hosts.md:36`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Remote host**: uses DSH on your computer or server, with nothing installed on the phone. Recommended when the phone is short on memory or storage.
   ```

14. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:114`、`docs/guide/en/03-engine-hosts.md:114`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   To change or delete a host, tap **Edit** next to it to open **Edit host**; **Delete this host** is at the bottom. Deleting removes only the settings, password, key and launch token saved on this phone; DSH and chats on the host stay.
   ```

15. `app/assets/skills/dsh-go-guide/en-03-engine-hosts.md:39`、`docs/guide/en/03-engine-hosts.md:39`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   You can add DSH to this phone anytime: tap **Install runtime** on the engine page, or tap **This phone** when switching hosts. It starts once installed.
   ```

16. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:74`、`docs/guide/en/04-phone-control.md:74`

   原因：DSH on-device agent performing phone tasks.

   ```
   When a task runs on the background screen of Do Not Disturb mode and **Live background preview** is on, there is no floating bar: a small window at the screen's side shows the background screen itself (view only), with what DSH is doing, **Pause** (hold to stop) and **Back to AI世界手机端** under it. Tap the picture to switch between two sizes; drag it to the left or right side, and it stays there next time. The key in the picture's corner minimizes the window to a ball at the side (just the app's icon; the live preview stops, while DSH still looks at the screen to work); tap the ball to expand it, or hold it for a second to stop. It only minimizes when you tap that key, and every task starts with the full window. No light runs round your screen then, as your own screen isn't being operated.
   ```

17. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:37`、`docs/guide/en/04-phone-control.md:37`

   原因：DSH on-device agent performing phone tasks.

   ```
   4. Tap **Read current screen** to see what DSH can read. This reading isn't sent to the model.
   ```

18. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:3`、`docs/guide/en/04-phone-control.md:3`

   原因：DSH on-device agent performing phone tasks.

   ```
   Let DSH read the screen, tap and type to get things done on your phone. Pause or stop it anytime. Phone control works only with this phone's engine and isn't loaded in Safe mode.
   ```

19. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:76`、`docs/guide/en/04-phone-control.md:76`

   原因：DSH on-device agent performing phone tasks.

   ```
   When DSH needs your approval, the capsule says "Waiting for you below" and the approval card appears at the bottom of the screen.
   ```

20. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:71`、`docs/guide/en/04-phone-control.md:71`

   原因：DSH on-device agent performing phone tasks.

   ```
   - Card: tap the line on the capsule to open it and watch DSH work: what it says it is thinking in the chat, and its last few steps (each new one slides in); it also says when approvals are off. A field lets you steer DSH another way; at the far end are **Shrink to a ball** and **Stop**. The card stays open; tap the line again to close it.
   ```

21. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:68`、`docs/guide/en/04-phone-control.md:68`

   原因：DSH on-device agent performing phone tasks.

   ```
   If the phone has an island of its own (Xiaomi's HyperOS, ColorOS, Honor's MagicOS) and the system lets AI世界手机端 use it (notifications allowed, **Live activity** on, and the phone's own permission for the island granted), progress goes into the system's island instead and no floating bar shows: the island has the app, what DSH is doing and the time; opened, it has **Pause** and **Stop phone control**, and tapping it takes you back to AI世界手机端 (pausing first if DSH is operating your screen). To see the card's thoughts and steps, turn off **Show in the system island** in the settings below.
   ```

22. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:54`、`docs/guide/en/04-phone-control.md:54`

   原因：DSH on-device agent performing phone tasks.

   ```
   ## Ask DSH to do something
   ```

23. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:81`、`docs/guide/en/04-phone-control.md:81`

   原因：DSH on-device agent performing phone tasks.

   ```
   - **Screen edge glow**: on by default. Turned off, no light runs round the screen while DSH works.
   ```

24. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:60`、`docs/guide/en/04-phone-control.md:60`

   原因：DSH on-device agent performing phone tasks.

   ```
   - A task ends on its own when DSH makes no new move for 3 minutes.
   ```

25. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:134`、`docs/guide/en/04-phone-control.md:134`

   原因：DSH on-device agent performing phone tasks.

   ```
   The drafting model receives your original goal, the final DSH answer, a summary of phone actions, and short descriptions of existing skills. The action summary omits screen text, images and coordinates, and replaces typed input with a placeholder. The model is asked to turn names, numbers, amounts, addresses and message text into parameters. Before saving the draft, DSH checks for secret fields and masks quoted values, groups of digits and amounts.
   ```

26. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:132`、`docs/guide/en/04-phone-control.md:132`

   原因：DSH on-device agent performing phone tasks.

   ```
   When a phone task ends normally and the phone has accepted at least three actions, DSH can ask the same model and provider to draft a reusable procedure. Learning is on by default. If you take over, decline a confirmation, stop the task, or complete it by following an existing skill, DSH skips the new draft.
   ```

27. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:19`、`docs/guide/en/04-phone-control.md:19`

   原因：DSH on-device agent performing phone tasks.

   ```
   If CoreDevice input is unavailable, stop the action. If XCTest enhancement is already enabled, ask DSH to call screen again: before dispatching any action, it can prepare a new XCTest observation according to availability and app rules. Do not ask the user to enable the switch again. Only enable it in the foreground if it is off, or take over manually. XCTest needs the matching signed PhoneRunner. If iOS asks to Enable UI Automation, enter the passcode only in the iPhone's system interface. Dispatched or uncertain actions are never replayed through another route, and observation IDs cannot cross backends.
   ```

28. `app/assets/skills/dsh-go-guide/en-04-phone-control.md:70`、`docs/guide/en/04-phone-control.md:70`

   原因：DSH on-device agent performing phone tasks.

   ```
   - Capsule: on the left, the icon of the app DSH is working in; the first line says what DSH is doing, like "Tap “Send”", the second the app, the step and how long it has taken. While DSH works, a thin light runs round the capsule's edge. On the right are **Pause** and **Back to AI世界手机端**. After **Pause**, the button reads **Continue**; tap it to let DSH carry on. Hold the pause key for a second to stop: a ring closes round it first, and letting go cancels. **Back to AI世界手机端** opens the chat this task belongs to; if DSH is operating your screen, it pauses first. Hold and drag the capsule to move it: it stays at the height you let go, against the left, the middle or the right, and is there next time. Drag it off the left or right edge to shrink it to a ball on that side. In the upper half of the screen the card opens downward, in the lower half upward.
   ```

29. `app/assets/skills/dsh-go-guide/en-05-web.md:38`、`docs/guide/en/05-web.md:38`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Further down **Interface** are DSH Web's own options, kept in the current host's engine and read only by DSH Web: under **Web display**, **Show coding view**, how work steps show and when they fold, and performance and usage; under **Web sending**, how messages send while the AI works and how links open. They appear once a host is connected.
   ```

30. `app/assets/skills/dsh-go-guide/en-05-web.md:27`、`docs/guide/en/05-web.md:27`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   On by default: adapts DSH Web to phone screens, folding the sidebar into a menu button in the header on narrow screens. Turn it off for DSH Web's original layout. The page reloads when you change it.
   ```

31. `app/assets/skills/dsh-go-guide/en-05-web.md:43`、`docs/guide/en/05-web.md:43`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **SSH hosts**: DSH Web appears once the host is connected.
   ```

32. `app/assets/skills/dsh-go-guide/en-05-web.md:42`、`docs/guide/en/05-web.md:42`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **This phone**: if the engine isn't running, tap **Start engine**; if DSH isn't installed on this phone, tap **Install runtime**.
   ```

33. `app/assets/skills/dsh-go-guide/en-05-web.md:3`、`docs/guide/en/05-web.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Use the full DSH Web interface inside the app, and switch back to the native interface anytime. Switching keeps the current host and chat, and the app remembers your choice next time.
   ```

34. `app/assets/skills/dsh-go-guide/en-05-web.md:34`、`docs/guide/en/05-web.md:34`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   In the native interface, opens the current host's DSH Web without changing your interface; **Web** in All features does the same. In Web mode, it takes you back to the current host's Web page.
   ```

35. `app/assets/skills/dsh-go-guide/en-08-plugins.md:19`、`docs/guide/en/08-plugins.md:19`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **DSH official** components can be turned on or off but not uninstalled, and the switch applies to every chat on that host.
   ```

36. `app/assets/skills/dsh-go-guide/en-10-settings.md:16`、`docs/guide/en/10-settings.md:16`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Shows your DeepSeek account or API key and balance; tap it to open your account. The line at the bottom shows this phone's engine; tap it to open the local engine page. If DSH isn't installed on this phone, you're not signed in and you're using a remote host, the card shows that host and opens the remote hosts page.
   ```

37. `app/assets/skills/dsh-go-guide/en-10-settings.md:41`、`docs/guide/en/10-settings.md:41`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Interface**: the **Mode** group at the top sets **Open on launch** (Work or Tavern). Below it, choose whether the app opens to **Native** or **Web**, and DSH Web's options; see [Web mode](05-web.md).
   ```

38. `app/assets/skills/dsh-go-guide/en-11-faq.md:89`、`docs/guide/en/11-faq.md:89`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   If a task stopped midway: turning the screen off, locking the phone, or DSH making no new move for 3 minutes ends it. See [Phone control](04-phone-control.md).
   ```

39. `app/assets/skills/dsh-go-guide/en-11-faq.md:85`、`docs/guide/en/11-faq.md:85`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - DSH isn't installed on this phone: install it first.
   ```

40. `app/assets/skills/dsh-go-guide/en-14-all-features.md:3`、`docs/guide/en/14-all-features.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Everything from DSH Web is on the phone too: open **All features** from the round button at the bottom of the chat list, or type `/features` in a chat.
   ```

41. `app/assets/skills/dsh-go-guide/harmony-README.md:37`、`docs/guide/harmony/README.md:37`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - [All features](en/14-all-features.md): the index of DSH Web features on the phone, current-chat entries, plugin panels, share profiles
   ```

42. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:13`、`docs/guide/harmony/en/03-engine-hosts.md:13`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   You can add DSH to this phone anytime: tap **Install runtime** on the engine page, or tap **This phone** when switching hosts. Stay on that page while it installs; it starts once installed.
   ```

43. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:22`、`docs/guide/harmony/en/03-engine-hosts.md:22`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Start when AI世界手机端 opens**: on by default. As long as DSH is installed on this phone, opening the app starts it, even while you use a remote host. Turn it off if you don't need that.
   ```

44. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:103`、`docs/guide/harmony/en/03-engine-hosts.md:103`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Managed mode refuses to replace a live instance whose start command differs or launch log is missing. A rejected token or refused reused port never authorizes a restart either. Check the settings or use **Attach only** first. If you really intend to replace the app-recorded instance, choose **Restart managed DSH** in the DSH section of Edit host and confirm. This may interrupt other clients and active chats; normal **Test connection** never performs it. Confirmed dead managed processes can still be started automatically.
   ```

45. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:92`、`docs/guide/harmony/en/03-engine-hosts.md:92`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   The host needs SSH enabled and DSH installed (`npm i -g @deepseek-ai/dsh`).
   ```

46. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:97`、`docs/guide/harmony/en/03-engine-hosts.md:97`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   4. **Instance management** defaults to **Managed**: **Start command** defaults to `dsh web`; if you installed DSH with nvm, enter its full path. For an instance you manage yourself, select **Attach only** and enter its **Remote DSH port** and **DSH launch token** from its launch URL. **Working directory (optional)** is where new chats start; use an absolute path in attach-only mode.
   ```

47. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:3`、`docs/guide/harmony/en/03-engine-hosts.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   DSH can run right on this phone (this phone's engine), or on your computer or server with your phone connecting to it. Chats, workspaces and plugins belong to each host.
   ```

48. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:10`、`docs/guide/harmony/en/03-engine-hosts.md:10`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Remote host**: uses DSH on your computer or server, with nothing installed on the phone. Recommended when the phone is short on memory or storage.
   ```

49. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:107`、`docs/guide/harmony/en/03-engine-hosts.md:107`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   To change or delete a host, tap **Edit** next to it to open **Edit host**; **Delete this host** is at the bottom. Deleting removes only the settings, password, key and launch token saved on this phone; DSH and chats on the host stay.
   ```

50. `app/assets/skills/dsh-go-guide/harmony-en-03-engine-hosts.md:101`、`docs/guide/harmony/en/03-engine-hosts.md:101`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   In managed mode, testing starts or reuses DSH on the host, and it keeps running afterwards. **Attach only** opens an SSH tunnel to the specified port on remote `127.0.0.1`. It never discovers instances, starts, stops or restarts DSH, or reads/writes managed state files. Start the instance yourself first and keep it running. If connection fails, check the port and token; the app never restarts it as a repair. The token stays on this phone, like the password and private key.
   ```

51. `app/assets/skills/dsh-go-guide/harmony-en-08-plugins.md:19`、`docs/guide/harmony/en/08-plugins.md:19`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **DSH official** components can be turned on or off but not uninstalled, and the switch applies to every chat on that host.
   ```

52. `app/assets/skills/dsh-go-guide/harmony-en-10-settings.md:16`、`docs/guide/harmony/en/10-settings.md:16`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   Shows your DeepSeek account or API key and balance; tap it to open your account. The line at the bottom shows this phone's engine; tap it to open the local engine page. If DSH isn't installed on this phone, you're not signed in and you're using a remote host, the card shows that host and opens the remote hosts page.
   ```

53. `app/assets/skills/dsh-go-guide/harmony-en-10-settings.md:42`、`docs/guide/harmony/en/10-settings.md:42`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **Interface**: the **Mode** group at the top sets **Open on launch** (Work or Tavern). Below it, choose whether the app opens to **Native** or **Web**, and DSH Web's options; see [Web mode](05-web.md).
   ```

54. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:97`、`docs/guide/harmony/zh/03-engine-hosts.md:97`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   4. **实例管理**默认**托管启动**：**启动命令**默认 `dsh web`；用 nvm 安装的 DSH 可以填完整路径。已有自己管理的实例时选**只连接**，填写**远端 DSH 端口**和该实例启动链接中的 **DSH 登录令牌**。**工作目录（可选）**是新对话的默认目录；只连接模式请用绝对路径。
   ```

55. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:10`、`docs/guide/harmony/zh/03-engine-hosts.md:10`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **远程主机**：连接电脑或服务器上的 DSH，不在手机上安装。手机内存或存储不够时会推荐这一项。
   ```

56. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:101`、`docs/guide/harmony/zh/03-engine-hosts.md:101`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   托管模式的测试连接会启动或复用远端 DSH，测试结束后它继续运行。**只连接**只建立 SSH 隧道到远端 `127.0.0.1` 的指定端口，不自动查找实例，不执行启动、停止或重启，不读写托管状态文件；请先在远端启动实例并保持运行。连接失败时检查端口与令牌，App 不会用重启修复它。令牌和密码、私钥一样，只保存在这台手机上。
   ```

57. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:107`、`docs/guide/harmony/zh/03-engine-hosts.md:107`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   修改或删除：点主机右侧的**编辑**按钮，进入**编辑主机**，底部是**删除这台主机**。删除只移除手机上保存的设置、密码、私钥和登录令牌，远端的 DSH 和对话不受影响。
   ```

58. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:3`、`docs/guide/harmony/zh/03-engine-hosts.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   DSH 可以直接运行在这台手机上（本机引擎），也可以运行在你的电脑或服务器上，由手机远程连接。对话、工作区和插件都属于各自的主机。
   ```

59. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:92`、`docs/guide/harmony/zh/03-engine-hosts.md:92`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   那台主机需要开着 SSH，并装好 DSH（`npm i -g @deepseek-ai/dsh`）。
   ```

60. `app/assets/skills/dsh-go-guide/harmony-zh-03-engine-hosts.md:103`、`docs/guide/harmony/zh/03-engine-hosts.md:103`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   托管模式发现仍活着但启动命令不同、日志丢失的实例时，会明确停止连接而不是自动杀掉它；登录令牌被拒绝、复用端口拒连也不会授权重启。先检查配置或改用**只连接**；确实要替换 App 记录的实例时，在编辑主机的 DSH 区选择**重启托管 DSH**，确认后才停止并重启。此操作可能中断其他客户端和进行中的对话，普通**测试连接**不会执行它。已确认死亡的托管进程仍可自动补启。
   ```

61. `app/assets/skills/dsh-go-guide/harmony-zh-08-plugins.md:12`、`docs/guide/harmony/zh/08-plugins.md:12`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   **已安装**显示当前主机的插件和 **DSH 官方**组件。下拉或点右上角刷新。
   ```

62. `app/assets/skills/dsh-go-guide/harmony-zh-08-plugins.md:19`、`docs/guide/harmony/zh/08-plugins.md:19`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **DSH 官方**组件只能开关，不能卸载，开关对这台主机上的所有对话生效。
   ```

63. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:103`、`docs/guide/zh/03-engine-hosts.md:103`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   4. **实例管理**默认**托管启动**：**启动命令**默认 `dsh web`；用 nvm 安装的 DSH 可以填完整路径。已有自己管理的实例时选**只连接**，填写**远端 DSH 端口**和该实例启动链接中的 **DSH 登录令牌**。**工作目录（可选）**是新对话的默认目录；只连接模式请用绝对路径。
   ```

64. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:35`、`docs/guide/zh/03-engine-hosts.md:35`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **远程主机**：连接电脑或服务器上的 DSH，不在手机上安装。手机内存或存储不够时会推荐这一项。
   ```

65. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:55`、`docs/guide/zh/03-engine-hosts.md:55`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   普通引擎更新只替换 App 管理的引擎组件，不重建现有 Linux 系统；系统里的 gh 等 apt 工具、默认位置的 npm 全局包、Python/pip 包、配置和工作区都会保留。内置 DSH、Node、pnpm、桥接与它们的专用目录仍由 App 更新，不要把自己的软件装进这些目录。Node 版本变化后，第三方原生扩展仍可能需要重新编译，保留文件不代表所有扩展自动兼容。
   ```

66. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:113`、`docs/guide/zh/03-engine-hosts.md:113`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   修改或删除：点主机右侧的**编辑**按钮，进入**编辑主机**，底部是**删除这台主机**。删除只移除手机上保存的设置、密码、私钥和登录令牌，远端的 DSH 和对话不受影响。
   ```

67. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:3`、`docs/guide/zh/03-engine-hosts.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   DSH 可以直接运行在这台手机上（本机引擎），也可以运行在你的电脑或服务器上，由手机远程连接。对话、工作区和插件都属于各自的主机。
   ```

68. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:98`、`docs/guide/zh/03-engine-hosts.md:98`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   那台主机需要开着 SSH，并装好 DSH（`npm i -g @deepseek-ai/dsh`）。
   ```

69. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:109`、`docs/guide/zh/03-engine-hosts.md:109`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   托管模式发现仍活着但启动命令不同、日志丢失的实例时，会明确停止连接而不是自动杀掉它；登录令牌被拒绝、复用端口拒连也不会授权重启。先检查配置或改用**只连接**；确实要替换 App 记录的实例时，在编辑主机的 DSH 区选择**重启托管 DSH**，确认后才停止并重启。此操作可能中断其他客户端和进行中的对话，普通**测试连接**不会执行它。已确认死亡的托管进程仍可自动补启。
   ```

70. `app/assets/skills/dsh-go-guide/zh-03-engine-hosts.md:107`、`docs/guide/zh/03-engine-hosts.md:107`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   托管模式的测试连接会启动或复用远端 DSH，测试结束后它继续运行。**只连接**只建立 SSH 隧道到远端 `127.0.0.1` 的指定端口，不自动查找实例，不执行启动、停止或重启，不读写托管状态文件；请先在远端启动实例并保持运行。连接失败时检查端口与令牌，App 不会用重启修复它。令牌和 SSH 密码、私钥一样，仅保存在手机安全存储中。
   ```

71. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:134`、`docs/guide/zh/04-phone-control.md:134`

   原因：DSH on-device agent performing phone tasks.

   ```
   起草模型会读取你这次的目标原话、DSH 的最终回答、抽象动作清单和已有技能的简短说明。动作清单不含屏幕文字、图像及坐标，输入操作用占位符表示。模型应把具体人名、号码、金额、地址和消息正文写成参数。草稿写入手机前会再检查敏感词，并遮盖引号内的值、成组数字和金额等。
   ```

72. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:37`、`docs/guide/zh/04-phone-control.md:37`

   原因：DSH on-device agent performing phone tasks.

   ```
   4. 点**读一下当前屏幕**，看看 DSH 能读到什么。这次读取不会发给模型。
   ```

73. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:54`、`docs/guide/zh/04-phone-control.md:54`

   原因：DSH on-device agent performing phone tasks.

   ```
   ## 让 DSH 做事
   ```

74. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:132`、`docs/guide/zh/04-phone-control.md:132`

   原因：DSH on-device agent performing phone tasks.

   ```
   手机任务正常结束，且至少有三步操作被手机接受时，DSH 可以用这次任务的模型和服务商单独起草一份做法。学习默认开启。你中途接管、拒绝确认、停止，或这次已经照着一份技能办成时，不会再添一份新草稿。
   ```

75. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:70`、`docs/guide/zh/04-phone-control.md:70`

   原因：DSH on-device agent performing phone tasks.

   ```
   - 胶囊：左边是 DSH 正在操作的应用图标，中间第一行写着它正在做的事，比如「点「发送」」，第二行是应用、第几步和用了多久；DSH 干活时胶囊边上有一道细光绕着走。右边是**暂停**和**回到 AI世界手机端**。**暂停**后按钮变为**继续**，点它让 DSH 接着做；按住暂停键 1 秒直接停止，会先绕着按键画一圈，中途松手就取消。**回到 AI世界手机端** 打开这个任务所在的对话；DSH 正在操作你的屏幕时会先暂停。按住胶囊拖动可以换位置：松手时留在那个高度，靠到左边、中间或右边，下次还在那里；拖出屏幕左右边缘就收成那一侧的小球。放在屏幕上半部时卡片向下展开，下半部时向上展开。
   ```

76. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:68`、`docs/guide/zh/04-phone-control.md:68`

   原因：DSH on-device agent performing phone tasks.

   ```
   手机自己有灵动岛（小米超级岛、ColorOS 流体云、荣耀 MagicOS）并且系统允许 AI世界手机端 使用（通知没被关、打开了**实时活动**、手机自己的灵动岛权限也给了）时，操作进度直接放进系统的灵动岛，不出悬浮条：岛上是正在操作的应用、正在做的事和用时，展开后有**暂停**和**停止手机操控**，点岛回到 AI世界手机端（DSH 正在操作你的屏幕时会先暂停）。想看卡片里的想法和步骤，就在下面的设置里关掉**用系统灵动岛显示**。
   ```

77. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:74`、`docs/guide/zh/04-phone-control.md:74`

   原因：DSH on-device agent performing phone tasks.

   ```
   任务在不打扰模式的后台屏上运行、并且打开了**实时查看后台屏**时，不出悬浮条，屏幕边上改为一块小窗，直接显示后台屏的画面（只能看，不能点），下面是正在做的事、**暂停**（按住停止）和**回到 AI世界手机端**。点画面在大小两档之间切换，拖动可以换到左边或右边，下次还在那里。点画面角上的最小化键，小窗收成贴边的小球（只显示应用图标，不再取预览画面；DSH 操作时照常看屏幕），点小球展开，按住小球 1 秒停止；只有你点了才会收，每个任务开始都是完整的小窗。这时屏幕四周不亮光带，因为你自己的屏幕没有被操作。
   ```

78. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:19`、`docs/guide/zh/04-phone-control.md:19`

   原因：DSH on-device agent performing phone tasks.

   ```
   若结果提示 CoreDevice 输入不可用，停止该动作。增强已经开启时，先让 DSH 再调用一次 screen：它会在尚未派发动作时按可用性和应用规则准备新的 XCTest 观察，不需要重复开启开关；增强未开启时才需要你在前台开启。你也可以自己操作。XCTest 需要匹配且签名安装的 PhoneRunner；出现 Enable UI Automation 时，只在 iPhone 的系统界面输入锁屏密码确认。不会把已经派发或结果不明的动作交给另一条路线重做，旧屏幕编号也不能跨后端使用。
   ```

79. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:71`、`docs/guide/zh/04-phone-control.md:71`

   原因：DSH on-device agent performing phone tasks.

   ```
   - 卡片：点胶囊上的那行字展开，看 DSH 一步步干活：它在对话里说的想法，和最近几步（新的一步会滑进来）；免确认时也写在这里。还能在插话框里告诉 DSH 换个做法；最底下有**收成小球**和**停止**。卡片一直开着，再点那行字收回。
   ```

80. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:3`、`docs/guide/zh/04-phone-control.md:3`

   原因：DSH on-device agent performing phone tasks.

   ```
   让 DSH 看屏幕、帮你点按和输入，在你的手机上完成任务，随时可以暂停或停止。手机操控只在本机引擎可用，安全模式下不加载。
   ```

81. `app/assets/skills/dsh-go-guide/zh-04-phone-control.md:60`、`docs/guide/zh/04-phone-control.md:60`

   原因：DSH on-device agent performing phone tasks.

   ```
   - DSH 连续 3 分钟没有新的操作，任务自动结束。
   ```

82. `app/assets/skills/dsh-go-guide/zh-05-web.md:3`、`docs/guide/zh/05-web.md:3`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   在 App 里使用 DSH 网页版的完整界面，随时切回原生界面。切换时保留当前主机和对话，下次打开 App 沿用你选的界面。
   ```

83. `app/assets/skills/dsh-go-guide/zh-08-plugins.md:12`、`docs/guide/zh/08-plugins.md:12`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   **已安装**显示当前主机的插件和 **DSH 官方**组件。下拉或点右上角刷新。
   ```

84. `app/assets/skills/dsh-go-guide/zh-08-plugins.md:19`、`docs/guide/zh/08-plugins.md:19`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - **DSH 官方**组件只能开关，不能卸载，开关对这台主机上的所有对话生效。
   ```

85. `app/assets/skills/dsh-go-guide/zh-11-faq.md:89`、`docs/guide/zh/11-faq.md:89`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   任务中途停了：熄屏、锁屏，或 DSH 连续 3 分钟没有新的操作，都会结束任务。见 [手机操控](04-phone-control.md)。
   ```

86. `app/assets/skills/dsh-go-plugin/SKILL.md:4`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   description: 给 AI世界手机端 手机 App 写一个本地小插件，在**手机原生界面**里出现：输入框上方的胶囊、回复长按菜单里的操作、状态条、原生面板、工具结果卡片，还能朗读、开口即停、显示字幕；写完用自带的检查器检查，装进当前主机。用户要给 AI世界手机端 App 加需要逻辑或数据的东西时先加载它，比如「输入框上面加个按钮，把剪贴板译成英文」「长按消息加个『存到笔记』」「输入框上方显示今天用了多少」「做个面板看我的待办」「这个工具的结果画成卡片」「加个按钮把回复读出来」。只用于 AI世界手机端 手机原生界面；用户要做 Cordis 插件、改 Harness 网页版 / 桌面端，或明确说的是网页插件时，用官方 cordis-plugin-development 技能，不要用本技能的目录和安装方式。Write a small local DSH plugin that shows up natively in the AI世界手机端 phone app; for Cordis / Harness Web UI plugins use the official skill instead.
   ```

87. `app/assets/skills/dsh-go-plugin/kit-lib-bridge-manifest.js:365`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
    * Pure entry for the SDK check and test hosts (no DSH): what the bridge would publish for one
   ```

88. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:46`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
       noEngines: '没写 engines.dsh：DSH 不检查版本，装到不兼容的 DSH 上会在运行时出错',
   ```

89. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:85`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
       notBundle: 'Not a DSH bundle: package.json lacks dsh.bundle.patch, DSH cannot install it',
   ```

90. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:44`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
       notBundle: '不是 DSH 组合包：package.json 缺 dsh.bundle.patch，DSH 装不上',
   ```

91. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:187`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
    * Let the plugin's `import … from '@deepseek-ai/…'` resolve: from an installed DSH (DSH_DIR,
   ```

92. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:87`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
       noEngines: 'No engines.dsh: DSH does not check versions and an incompatible DSH fails at run time',
   ```

93. `app/assets/skills/dsh-go-plugin/kit-lib-check.js:237`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     // The plugin's code runs here: keep it away from the real DSH home.
   ```

94. `app/assets/skills/dsh-go-plugin/kit-lib-messages.json:281`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     "viewUiDialectNote": "Shown in DSH Web",
   ```

95. `app/assets/skills/dsh-go-plugin/kit-lib-messages.json:270`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     "viewUiDialectInvalid": "This block shows in DSH Web",
   ```

96. `app/assets/skills/dsh-go-plugin/kit-lib-messages.json:282`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     "viewUiDialectWebOnly": "{kind} · View in DSH Web",
   ```

97. `app/assets/skills/dsh-go-plugin/kit-lib-testing.js:1`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   // A stand-in for DSH + the local bridge, for unit tests of a plugin's host
   ```

98. `app/assets/skills/dsh-go-plugin/kit-schema-view.schema.json:4`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     "description": "A native view a DSH plugin hands to the AI世界手机端 phone app: a tree of components from a fixed catalog (the dsh-ui superset), values optionally bound to the view's data model with {\"$\": \"data.path\"}. Used by tool cards (meta[\"dsh-go/view\"]), panels and the composer strip. Strict JSON. Limits JSON Schema cannot express (bytes, node count, depth, children per budget) are listed under x-dsh-go and enforced by the app, which truncates instead of rejecting except for bytes and nesting. Anything the app draws without an issue passes this schema (empty arrays are a legal 'no data yet', long labels are clipped), with three deliberate exceptions where the schema is the stricter author spec: unknown properties (the app ignores them), malformed binding paths (the app shows an em dash) and the alias spellings the app also accepts (success, warning, column, completed, a keyValue 'name'…). Spec: docs/design/native-plugins-views.md.",
   ```

99. `app/assets/skills/dsh-go-plugin/template-lib-index.js:1`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   // A local AI世界手机端 plugin. Runs inside the DSH engine (Node); the AI世界手机端 app draws
   ```

100. `app/assets/skills/dsh-go-support/SKILL.md:103`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - 运行时：<内置版本> / <DSH 版本> / Node <版本>，启动方式 <proot|direct>
   ```

101. `app/assets/skills/dsh-go-support/SKILL.md:56`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
   - 核对 SSH 主机地址、连接方式和主机上的 DSH 实例。需要主机日志时，请用户提供相关片段并遮住凭据。
   ```

102. `app/assets/skills/dsh-go-ui/check.mjs:101`

   原因：DeepSeek Harness engine, engine component or DSH Web on the host.

   ```
     unknownSlot: '当前 DSH 没有这个 slot，先保留',
   ```

103. `app/lib/l10n/app_en.arb:1027 (botsMobileApiMissing)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Not on mobile yet. Use it in DSH Web for now
   ```

104. `app/lib/l10n/app_en.arb:1026 (botsMobileApiRequired)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Use it in DSH Web for now
   ```

105. `app/lib/l10n/app_en.arb:927 (botsPetCodexOneShot)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Where a play-once motion returns to is decided by DSH
   ```

106. `app/lib/l10n/app_en.arb:1120 (catalogAllFeaturesSubtitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web features, all here
   ```

107. `app/lib/l10n/app_en.arb:1116 (catalogWebSummary)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Official DSH interface
   ```

108. `app/lib/l10n/app_en.arb:1209 (chatComposerHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Message DSH…
   ```

109. `app/lib/l10n/app_en.arb:1265 (chatImageOffline)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Not connected to DSH
   ```

110. `app/lib/l10n/app_en.arb:1503 (commonOpenInWeb)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Open in DSH Web
   ```

111. `app/lib/l10n/app_en.arb:1685 (companionModeFullHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH on the host, with tools and phone control
   ```

112. `app/lib/l10n/app_en.arb:2399 (engineAccountBrowserFact)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Sign in with your browser. DSH never sees your password
   ```

113. `app/lib/l10n/app_en.arb:2582 (engineProviderWebConfigured)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Configured in DSH Web. You can view or delete it here
   ```

114. `app/lib/l10n/app_en.arb:2429 (engineSettingsVersionRequired)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Requires DSH 0.2.1 or later
   ```

115. `app/lib/l10n/app_en.arb:3045 (featuresExportRemoteHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Export these logs from DSH Web on the host.
   ```

116. `app/lib/l10n/app_en.arb:2778 (featuresJobOutputSubject)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH job output
   ```

117. `app/lib/l10n/app_en.arb:2763 (featuresPresetCreatorDescription)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Have the agent write plugins to customize DSH
   ```

118. `app/lib/l10n/app_en.arb:3204 (harmonySafeRepairPrompt)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   My DSH has a problem in normal mode ({what}). It's in Safe mode now, on the default configuration that comes with the app, and my own configuration is untouched. Find the cause, and tell me what you'd change before changing it.
   ```

119. `app/lib/l10n/app_en.arb:3350 (hubInterfaceWebHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH's own web app
   ```

120. `app/lib/l10n/app_en.arb:3307 (hubPluginOfficial)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Official DSH
   ```

121. `app/lib/l10n/app_en.arb:3295 (hubPluginRequiresDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Requires DSH
   ```

122. `app/lib/l10n/app_en.arb:3271 (hubSettingsWebPhoneLayoutHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Adapt DSH Web to phone screens
   ```

123. `app/lib/l10n/app_en.arb:3393 (iosPluginsPermissionLocalThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys. They aren’t restricted by the workspace sandbox. Provided by a third party and not reviewed by DSH.
   ```

124. `app/lib/l10n/app_en.arb:3394 (iosPluginsPermissionLocalTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys. They aren’t restricted by the workspace sandbox. Only install plugins you trust.
   ```

125. `app/lib/l10n/app_en.arb:3622 (localEnvChooseTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Where should DSH run?
   ```

126. `app/lib/l10n/app_en.arb:3632 (localEnvInstallMessage)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Run DSH right on this phone
   ```

127. `app/lib/l10n/app_en.arb:3627 (localEnvRemoteDetail)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Use DSH on your computer or server
   ```

128. `app/lib/l10n/app_en.arb:3644 (localEnvSignInNeedsRuntime)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Needs DSH on this phone
   ```

129. `app/lib/l10n/app_en.arb:3628 (localEnvUnavailable)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH can't run on this device yet
   ```

130. `app/lib/l10n/app_en.arb:3887 (modeWorkSubtitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Get things done with DSH
   ```

131. `app/lib/l10n/app_en.arb:4022 (phoneActionLogEmptyHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Every step DSH takes on your phone appears here
   ```

132. `app/lib/l10n/app_en.arb:4045 (phoneAlwaysAllowWarning)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Once on, DSH can send content to these apps without asking. Sent content can’t be taken back.
   ```

133. `app/lib/l10n/app_en.arb:4322 (phoneAppRulesLoosenTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Let DSH operate “{app}”?
   ```

134. `app/lib/l10n/app_en.arb:4176 (phoneControlReadScreenHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   See what DSH reads, without sending it to the model
   ```

135. `app/lib/l10n/app_en.arb:4332 (phoneControlRemoteHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH on “{host}” can’t control this phone. Switch to “This phone” to use it.
   ```

136. `app/lib/l10n/app_en.arb:4205 (phoneDisclosureIntro)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH reads the screen and taps like you do to get things done. Before turning it on, here’s what to know:
   ```

137. `app/lib/l10n/app_en.arb:4368 (phoneEdgeGlowHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Light round the screen while DSH works
   ```

138. `app/lib/l10n/app_en.arb:4264 (phoneFailureCrashedEarly)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH crashed soon after starting
   ```

139. `app/lib/l10n/app_en.arb:4265 (phoneFailureCrashedLate)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH crashed while running
   ```

140. `app/lib/l10n/app_en.arb:4263 (phoneFailureStartup)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH couldn’t start
   ```

141. `app/lib/l10n/app_en.arb:3992 (phoneLogShareTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH engine logs
   ```

142. `app/lib/l10n/app_en.arb:4337 (phoneSafeRestoreAt)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH will restore the working configuration from {when}:
   ```

143. `app/lib/l10n/app_en.arb:4285 (phoneSafeRestoreIntro)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH will restore the last working configuration:
   ```

144. `app/lib/l10n/app_en.arb:4560 (phoneSkillDeleteBody)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH will stop using it.
   ```

145. `app/lib/l10n/app_en.arb:4573 (phoneSkillEditHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Write specific names, numbers and text as <placeholder>; DSH fills them in from each request.
   ```

146. `app/lib/l10n/app_en.arb:4547 (phoneSkillLearnedTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH learned a new way to do this
   ```

147. `app/lib/l10n/app_en.arb:4557 (phoneSkillLegacyHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Templates from the old version. DSH doesn't use them; you can delete them
   ```

148. `app/lib/l10n/app_en.arb:4548 (phoneSkillUpdateTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH wants to improve “{name}”
   ```

149. `app/lib/l10n/app_en.arb:4538 (phoneSkillsEmpty)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   No skills yet. When phone control gets something done, DSH drafts a skill for you to accept.
   ```

150. `app/lib/l10n/app_en.arb:4540 (phoneSkillsFootnote)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   A skill is a how-to note for DSH: next time it does the same kind of thing, it reads the note first. The more it's used, the better DSH gets.
   ```

151. `app/lib/l10n/app_en.arb:4532 (phoneSkillsLearn)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Learn from what DSH does
   ```

152. `app/lib/l10n/app_en.arb:4533 (phoneSkillsLearnHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Tasks that work out become drafts; DSH uses one only after you accept it
   ```

153. `app/lib/l10n/app_en.arb:4529 (phoneSkillsSummaryNone)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   Things DSH gets done become skills here
   ```

154. `app/lib/l10n/app_en.arb:4841 (pluginsBuildScriptWarning)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Scripts run with DSH’s permissions on {host} and can read and write files and access the internet. Only allow this if you trust the plugin.
   ```

155. `app/lib/l10n/app_en.arb:4853 (pluginsCommandAfterInstall)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   After installing, restart DSH on that computer, then refresh here
   ```

156. `app/lib/l10n/app_en.arb:5068 (pluginsDisabledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Disabled. Restart DSH on {host} to apply.
   ```

157. `app/lib/l10n/app_en.arb:4810 (pluginsDshOfficial)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH official
   ```

158. `app/lib/l10n/app_en.arb:5066 (pluginsEnabledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Enabled. Restart DSH on {host} to apply.
   ```

159. `app/lib/l10n/app_en.arb:4886 (pluginsIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Incompatible with this DSH version, not loaded
   ```

160. `app/lib/l10n/app_en.arb:4832 (pluginsInstalledRemoteRestart)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Installed “{name}”. Restart DSH on {host} to apply.
   ```

161. `app/lib/l10n/app_en.arb:4885 (pluginsNotDshPlugin)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Not a DSH plugin, can’t load
   ```

162. `app/lib/l10n/app_en.arb:5070 (pluginsPermissionLocalThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys and phone storage you’ve granted access to. They aren’t restricted by the workspace sandbox. Provided by a third party and not reviewed by DSH.
   ```

163. `app/lib/l10n/app_en.arb:5071 (pluginsPermissionLocalTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys and phone storage you’ve granted access to. They aren’t restricted by the workspace sandbox. Only install plugins you trust.
   ```

164. `app/lib/l10n/app_en.arb:5072 (pluginsPermissionRemoteThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys. They aren’t restricted by the workspace sandbox. Provided by a third party and not reviewed by DSH.
   ```

165. `app/lib/l10n/app_en.arb:5073 (pluginsPermissionRemoteTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Plugins run with DSH’s permissions: they can read and write files, run commands, and read API keys. They aren’t restricted by the workspace sandbox. Only install plugins you trust.
   ```

166. `app/lib/l10n/app_en.arb:4814 (pluginsPluginsDescription)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Add tools, memory, and models to DSH
   ```

167. `app/lib/l10n/app_en.arb:5028 (pluginsRemoteRestartToApply)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Restart DSH on {host} to apply
   ```

168. `app/lib/l10n/app_en.arb:4887 (pluginsRequiresDshVersion)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Requires DSH {requiredVersion}, currently {currentVersion}, not loaded
   ```

169. `app/lib/l10n/app_en.arb:5062 (pluginsUninstalledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Uninstalled “{title}”. Restart DSH on {host} to finish removing it.
   ```

170. `app/lib/l10n/app_en.arb:5164 (plugslotsWebPlacesTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   In DSH Web
   ```

171. `app/lib/l10n/app_en.arb:5223 (remoteAttachOnlyHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Forward only to a fixed port on remote 127.0.0.1. Never start, stop or restart DSH.
   ```

172. `app/lib/l10n/app_en.arb:5227 (remoteAttachWorkingDirectoryHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Existing instances are not probed for a home directory. Use a remote absolute path, or leave empty for DSH’s default.
   ```

173. `app/lib/l10n/app_en.arb:5271 (remoteBootstrapReusePort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Using running DSH (port {port})
   ```

174. `app/lib/l10n/app_en.arb:5272 (remoteBootstrapStarting)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Starting remote DSH…
   ```

175. `app/lib/l10n/app_en.arb:5284 (remoteCheckingDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Checking remote DSH…
   ```

176. `app/lib/l10n/app_en.arb:5514 (remoteDeleteHostBody)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This host’s settings and the password and private key saved on this phone will be deleted. DSH and chats on the host stay.
   ```

177. `app/lib/l10n/app_en.arb:5234 (remoteDshAttached)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Connected to existing DSH
   ```

178. `app/lib/l10n/app_en.arb:5224 (remoteDshPort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH port
   ```

179. `app/lib/l10n/app_en.arb:5286 (remoteDshReused)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Using DSH already running on the host
   ```

180. `app/lib/l10n/app_en.arb:5287 (remoteDshStarted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Started DSH on the host
   ```

181. `app/lib/l10n/app_en.arb:5225 (remoteDshToken)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH launch token
   ```

182. `app/lib/l10n/app_en.arb:5233 (remoteErrAttachSettings)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Enter a valid remote DSH port and launch token
   ```

183. `app/lib/l10n/app_en.arb:5277 (remoteErrDshExited)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH exited right after starting
   ```

184. `app/lib/l10n/app_en.arb:5285 (remoteErrDshPort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Can’t reach the remote DSH port
   ```

185. `app/lib/l10n/app_en.arb:5289 (remoteErrDshSignIn)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t sign in to remote DSH
   ```

186. `app/lib/l10n/app_en.arb:5291 (remoteErrDshSignInExpired)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH sign-in expired
   ```

187. `app/lib/l10n/app_en.arb:5278 (remoteErrDshStart)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t start remote DSH
   ```

188. `app/lib/l10n/app_en.arb:5276 (remoteErrDshStartTimeout)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH took too long to start
   ```

189. `app/lib/l10n/app_en.arb:5292 (remoteErrDshStopped)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH stopped running
   ```

190. `app/lib/l10n/app_en.arb:5288 (remoteErrDshTokenRejected)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote DSH rejected the token; it was not restarted. Check the token, or explicitly restart the managed instance in Edit host.
   ```

191. `app/lib/l10n/app_en.arb:5290 (remoteErrDshTunnel)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t connect to DSH through the tunnel
   ```

192. `app/lib/l10n/app_en.arb:5232 (remoteErrSharedInstance)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Remote managed DSH is still running, but its start command differs or its launch log is missing. To protect shared use, it was not restarted. Check the settings, use Attach only, or explicitly choose Restart managed DSH in Edit host.
   ```

193. `app/lib/l10n/app_en.arb:5259 (remoteErrVersionIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Update DSH or the remote plugin on the host
   ```

194. `app/lib/l10n/app_en.arb:5490 (remoteHostOfflineHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   “{name}” is offline. Open DSH on that computer and try again.
   ```

195. `app/lib/l10n/app_en.arb:5468 (remoteHostsIntro)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Keep using DSH from your computer or server on your phone
   ```

196. `app/lib/l10n/app_en.arb:5222 (remoteManagedHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Start or reuse app-managed DSH. A live instance that cannot be reused is never replaced automatically.
   ```

197. `app/lib/l10n/app_en.arb:5495 (remoteRelaySetupHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Install the remote plugin in the host’s DSH and sign in
   ```

198. `app/lib/l10n/app_en.arb:5497 (remoteRelaySignOutBody)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This phone will be removed from your account. DSH and chats on the host stay. You can sign in again anytime.
   ```

199. `app/lib/l10n/app_en.arb:5230 (remoteRestartManaged)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Restart managed DSH
   ```

200. `app/lib/l10n/app_en.arb:5231 (remoteRestartManagedWarning)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This stops the remote DSH recorded by the app and starts it again. Other clients and active chats may be interrupted. Continue only after checking nobody else is using it. Normal connection tests never do this.
   ```

201. `app/lib/l10n/app_en.arb:5519 (remoteSshHostIntro)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Connect to DSH on your computer or server
   ```

202. `app/lib/l10n/app_en.arb:5632 (remoteSshInstallCommand)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH not installed? Run {command} on the host.
   ```

203. `app/lib/l10n/app_en.arb:5470 (remoteSshRequirements)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Host needs SSH enabled and DSH installed
   ```

204. `app/lib/l10n/app_en.arb:5240 (remoteStepStartDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Start DSH
   ```

205. `app/lib/l10n/app_en.arb:5451 (remoteThisPhoneDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH on this phone
   ```

206. `app/lib/l10n/app_en.arb:5739 (remoteWebFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t open DSH Web
   ```

207. `app/lib/l10n/app_en.arb:5743 (remoteWebHostNotReady)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   The host web page is not ready. Start DSH Web and try again.
   ```

208. `app/lib/l10n/app_en.arb:5738 (remoteWebOpening)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Opening DSH Web…
   ```

209. `app/lib/l10n/app_en.arb:5737 (remoteWebTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web
   ```

210. `app/lib/l10n/app_en.arb:5806 (searchKwEngine)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   engine,runtime,start,stop,restart,DSH
   ```

211. `app/lib/l10n/app_en.arb:6210 (shellConfigUnknownSlot)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This slot isn’t in DSH yet, kept for later
   ```

212. `app/lib/l10n/app_en.arb:6152 (shellSeatWeb)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Open in DSH Web
   ```

213. `app/lib/l10n/app_en.arb:6500 (stateBotTeamBusy)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Another DSH is using this team
   ```

214. `app/lib/l10n/app_en.arb:6595 (stateBundleBuiltIn)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Built into DSH
   ```

215. `app/lib/l10n/app_en.arb:6544 (stateCommandFeaturesDescription)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Access every feature in DSH Web
   ```

216. `app/lib/l10n/app_en.arb:6619 (statePluginIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This plugin doesn’t support the current DSH version.
   ```

217. `app/lib/l10n/app_en.arb:6622 (statePluginIncompatibleTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Incompatible with this DSH
   ```

218. `app/lib/l10n/app_en.arb:6645 (statePluginInvalid)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Not a DSH plugin
   ```

219. `app/lib/l10n/app_en.arb:6760 (statePluginRequiredVersion)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This plugin requires DSH {wanted}. Current version: {current}.
   ```

220. `app/lib/l10n/app_en.arb:6759 (statePluginRuntimeIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This plugin doesn’t support the current DSH version ({version}).
   ```

221. `app/lib/l10n/app_en.arb:6771 (stateSafeRepairPrompt)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   My DSH has a problem in normal mode ({what}). Follow the Safe mode instructions to find the cause. Fix the web configuration using reversible changes, verify startup with dsh-app-plugins trial, then tell me what changed.
   ```

222. `app/lib/l10n/app_en.arb:8429 (viewSharePluginTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH plugin “{value}”
   ```

223. `app/lib/l10n/app_en.arb:8278 (viewTipSwitchHost)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Tap the host name at the sidebar's foot to switch to DSH on your computer
   ```

224. `app/lib/l10n/app_en.arb:8495 (viewUiDialectInvalid)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This block shows in DSH Web
   ```

225. `app/lib/l10n/app_en.arb:8496 (viewUiDialectNote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Shown in DSH Web
   ```

226. `app/lib/l10n/app_en.arb:8484 (viewUiDialectWebOnly)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   {kind} · View in DSH Web
   ```

227. `app/lib/l10n/app_en.arb:8638 (webAttachmentFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t add attachments to DSH Web
   ```

228. `app/lib/l10n/app_en.arb:8636 (webAttachmentTooLarge)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Attachment is too large for DSH Web
   ```

229. `app/lib/l10n/app_en.arb:8657 (webConnectHostFirst)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Connect to “{name}” to open DSH Web
   ```

230. `app/lib/l10n/app_en.arb:8639 (webHostUnavailable)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web isn’t available on this host
   ```

231. `app/lib/l10n/app_en.arb:8619 (webRelayUnavailable)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   This connection cannot open DSH Web. Open it on the host.
   ```

232. `app/lib/l10n/app_en.arb:8628 (webStartToOpen)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Start this phone’s engine to open DSH Web
   ```

233. `app/lib/l10n/app_en.arb:8627 (webStartingSoon)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web will be ready in a moment
   ```

234. `app/lib/l10n/app_en.arb:8655 (webTargetNewChatFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t start a chat. You’re on the DSH Web home page.
   ```

235. `app/lib/l10n/app_en.arb:8650 (webTargetNotLoaded)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web hasn’t finished loading
   ```

236. `app/lib/l10n/app_en.arb:8656 (webTargetPageFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t open this page. You’re on the DSH Web home page.
   ```

237. `app/lib/l10n/app_en.arb:8649 (webTargetSessionMissing)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t find this chat in DSH Web. You’re on the home page.
   ```

238. `app/lib/l10n/app_en.arb:8653 (webTargetSidebarFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   Couldn’t open the sidebar. Open this chat in DSH Web and try again.
   ```

239. `app/lib/l10n/app_en.arb:8617 (webTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web
   ```

240. `app/lib/l10n/app_zh.arb:1868 (botsPetCodexOneShot)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   只播一次的动作，播完回到哪里由 DSH 决定
   ```

241. `app/lib/l10n/app_zh.arb:2241 (catalogWebSummary)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 官方界面
   ```

242. `app/lib/l10n/app_zh.arb:2386 (chatComposerHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   给 DSH 发消息…
   ```

243. `app/lib/l10n/app_zh.arb:2525 (chatImageOffline)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   未连接 DSH
   ```

244. `app/lib/l10n/app_zh.arb:3349 (companionModeFullHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   主机上的 DSH 引擎，带工具和手机操控
   ```

245. `app/lib/l10n/app_zh.arb:4559 (engineAccountBrowserFact)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   在浏览器中登录，密码不经过 DSH
   ```

246. `app/lib/l10n/app_zh.arb:4589 (engineSettingsVersionRequired)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   需要 DSH 0.2.1 或更新版本
   ```

247. `app/lib/l10n/app_zh.arb:5883 (featuresExportRemoteHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   当前连接不支持此处导出；请在主机的 DSH Web 导出。
   ```

248. `app/lib/l10n/app_zh.arb:5384 (featuresJobOutputSubject)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 任务输出
   ```

249. `app/lib/l10n/app_zh.arb:5341 (featuresPresetCreatorDescription)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   让 Agent 写插件，定制 DSH 本身
   ```

250. `app/lib/l10n/app_zh.arb:6269 (harmonySafeRepairPrompt)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   我的 DSH 正常模式出了问题（{what}）。现在是安全模式，用的是随包的默认配置，我原来的配置没有动。请帮我找原因，动手改之前先告诉我要改什么。
   ```

251. `app/lib/l10n/app_zh.arb:6577 (hubInterfaceWebHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 官方网页版
   ```

252. `app/lib/l10n/app_zh.arb:6379 (hubPluginOfficial)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 官方
   ```

253. `app/lib/l10n/app_zh.arb:6367 (hubPluginRequiresDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   需要 DSH
   ```

254. `app/lib/l10n/app_zh.arb:6634 (iosPluginsPermissionLocalThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key，不受工作区沙箱限制。由第三方提供，DSH 官方未审核。
   ```

255. `app/lib/l10n/app_zh.arb:6635 (iosPluginsPermissionLocalTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key，不受工作区沙箱限制。只装你信任的插件。
   ```

256. `app/lib/l10n/app_zh.arb:6922 (localEnvChooseTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 在哪里运行？
   ```

257. `app/lib/l10n/app_zh.arb:6956 (localEnvInstallMessage)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   在这台手机上运行 DSH
   ```

258. `app/lib/l10n/app_zh.arb:6951 (localEnvRemoteDetail)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   连接电脑或服务器上的 DSH
   ```

259. `app/lib/l10n/app_zh.arb:6952 (localEnvUnavailable)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这台设备暂时不能在本机运行 DSH
   ```

260. `app/lib/l10n/app_zh.arb:7426 (modeWorkSubtitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   和 DSH 一起干活
   ```

261. `app/lib/l10n/app_zh.arb:7575 (phoneActionLogEmptyHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 在手机上的每一步都会记在这里
   ```

262. `app/lib/l10n/app_zh.arb:7605 (phoneAlwaysAllowWarning)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   开启后 DSH 可不再询问就把内容发到这些应用，发出后无法撤回。
   ```

263. `app/lib/l10n/app_zh.arb:7920 (phoneAppRulesLoosenTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   让 DSH 操作「{app}」？
   ```

264. `app/lib/l10n/app_zh.arb:7736 (phoneControlReadScreenHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   看看 DSH 读到了什么，不发给模型
   ```

265. `app/lib/l10n/app_zh.arb:8006 (phoneControlRemoteHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   「{host}」上的 DSH 操作不了这台手机，切回「本机」后可用
   ```

266. `app/lib/l10n/app_zh.arb:7765 (phoneDisclosureIntro)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 会像你一样看屏幕、点按，帮你把事办完。开启前，先了解这几点：
   ```

267. `app/lib/l10n/app_zh.arb:7824 (phoneFailureCrashedEarly)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 启动后很快崩溃了
   ```

268. `app/lib/l10n/app_zh.arb:7825 (phoneFailureCrashedLate)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 运行中崩溃了
   ```

269. `app/lib/l10n/app_zh.arb:7823 (phoneFailureStartup)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 启动失败
   ```

270. `app/lib/l10n/app_zh.arb:7545 (phoneLogShareTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 引擎日志
   ```

271. `app/lib/l10n/app_zh.arb:8046 (phoneSafeRestoreAt)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 会回到 {when} 正常运行时的配置：
   ```

272. `app/lib/l10n/app_zh.arb:7845 (phoneSafeRestoreIntro)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 会回到上次正常运行时的配置：
   ```

273. `app/lib/l10n/app_zh.arb:8539 (phoneSkillDeleteBody)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   删了以后 DSH 不再用它做事。
   ```

274. `app/lib/l10n/app_zh.arb:8552 (phoneSkillEditHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   具体的人名、号码、内容写成 <参数>，DSH 做事时会按这次的要求填进去。
   ```

275. `app/lib/l10n/app_zh.arb:8505 (phoneSkillLearnedTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 学会了一个新做法
   ```

276. `app/lib/l10n/app_zh.arb:8529 (phoneSkillLegacyHint)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   旧版存下的模板，DSH 不会用它们，可以删掉
   ```

277. `app/lib/l10n/app_zh.arb:8503 (phoneSkillSourceWritten)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   你让 DSH 写的
   ```

278. `app/lib/l10n/app_zh.arb:8506 (phoneSkillUpdateTitle)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   DSH 想改进「{name}」
   ```

279. `app/lib/l10n/app_zh.arb:8489 (phoneSkillsEmpty)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   还没有学会的技能。手机操控办成一件事后，DSH 会起草一份，等你收下。
   ```

280. `app/lib/l10n/app_zh.arb:8491 (phoneSkillsFootnote)`

   原因：DeepSeek Harness agent performing or learning tasks.

   ```
   技能是给 DSH 看的做事说明：下次做同类的事，它会先读一遍再动手。用得越多，它越熟练。
   ```

281. `app/lib/l10n/app_zh.arb:9037 (pluginsBuildScriptWarning)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   脚本会以 DSH 的权限在{host}上执行，能读写文件、联网。只在你信任这个插件时允许。
   ```

282. `app/lib/l10n/app_zh.arb:9084 (pluginsCommandAfterInstall)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   装好后重启那台电脑上的 DSH，再回来刷新
   ```

283. `app/lib/l10n/app_zh.arb:9567 (pluginsDisabledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已停用，重启{host}上的 DSH 后生效
   ```

284. `app/lib/l10n/app_zh.arb:8937 (pluginsDshOfficial)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 官方
   ```

285. `app/lib/l10n/app_zh.arb:9558 (pluginsEnabledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已启用，重启{host}上的 DSH 后生效
   ```

286. `app/lib/l10n/app_zh.arb:9159 (pluginsIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   与当前 DSH 版本不兼容，未加载
   ```

287. `app/lib/l10n/app_zh.arb:8994 (pluginsInstalledRemoteRestart)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已安装「{name}」，重启{host}上的 DSH 后生效
   ```

288. `app/lib/l10n/app_zh.arb:9158 (pluginsNotDshPlugin)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   不是 DSH 插件，无法加载
   ```

289. `app/lib/l10n/app_zh.arb:9583 (pluginsPermissionLocalThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key 和已授权的手机存储，不受工作区沙箱限制。由第三方提供，DSH 官方未审核。
   ```

290. `app/lib/l10n/app_zh.arb:9584 (pluginsPermissionLocalTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key 和已授权的手机存储，不受工作区沙箱限制。只装你信任的插件。
   ```

291. `app/lib/l10n/app_zh.arb:9585 (pluginsPermissionRemoteThirdParty)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key，不受工作区沙箱限制。由第三方提供，DSH 官方未审核。
   ```

292. `app/lib/l10n/app_zh.arb:9586 (pluginsPermissionRemoteTrusted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件以 DSH 的权限运行：能读写文件、执行命令、读取 API Key，不受工作区沙箱限制。只装你信任的插件。
   ```

293. `app/lib/l10n/app_zh.arb:8941 (pluginsPluginsDescription)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   插件能给 DSH 加工具、记忆和模型
   ```

294. `app/lib/l10n/app_zh.arb:9437 (pluginsRemoteRestartToApply)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   重启{host}上的 DSH 后生效
   ```

295. `app/lib/l10n/app_zh.arb:9160 (pluginsRequiresDshVersion)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   需要 DSH {requiredVersion}，当前 {currentVersion}，未加载
   ```

296. `app/lib/l10n/app_zh.arb:9544 (pluginsUninstalledRestartRemote)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已卸载「{title}」，重启{host}上的 DSH 后完全移除
   ```

297. `app/lib/l10n/app_zh.arb:10075 (remoteAttachOnlyHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   只转发到远端 127.0.0.1 的固定端口；不启动、停止或重启 DSH。
   ```

298. `app/lib/l10n/app_zh.arb:10079 (remoteAttachWorkingDirectoryHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   既有实例不执行目录探测；请填写远端绝对路径，留空使用 DSH 默认目录。
   ```

299. `app/lib/l10n/app_zh.arb:10137 (remoteBootstrapReusePort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   复用已在运行的 DSH（端口 {port}）
   ```

300. `app/lib/l10n/app_zh.arb:10145 (remoteBootstrapStarting)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   正在远端启动 DSH…
   ```

301. `app/lib/l10n/app_zh.arb:10171 (remoteCheckingDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   检查远端的 DSH…
   ```

302. `app/lib/l10n/app_zh.arb:10758 (remoteDeleteHostBody)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这台主机的设置和保存在手机上的密码、私钥都会删除。主机上的 DSH 和对话不受影响。
   ```

303. `app/lib/l10n/app_zh.arb:10086 (remoteDshAttached)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已连接既有 DSH
   ```

304. `app/lib/l10n/app_zh.arb:10076 (remoteDshPort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 端口
   ```

305. `app/lib/l10n/app_zh.arb:10173 (remoteDshReused)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   复用了远端已在运行的 DSH
   ```

306. `app/lib/l10n/app_zh.arb:10174 (remoteDshStarted)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   已在远端启动 DSH
   ```

307. `app/lib/l10n/app_zh.arb:10077 (remoteDshToken)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 登录令牌
   ```

308. `app/lib/l10n/app_zh.arb:10085 (remoteErrAttachSettings)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   请填写有效的远端 DSH 端口和登录令牌
   ```

309. `app/lib/l10n/app_zh.arb:10157 (remoteErrDshExited)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 启动后立即退出
   ```

310. `app/lib/l10n/app_zh.arb:10172 (remoteErrDshPort)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 端口连不上
   ```

311. `app/lib/l10n/app_zh.arb:10176 (remoteErrDshSignIn)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   没能登录远端 DSH
   ```

312. `app/lib/l10n/app_zh.arb:10178 (remoteErrDshSignInExpired)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 登录已失效
   ```

313. `app/lib/l10n/app_zh.arb:10158 (remoteErrDshStart)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   没能在远端启动 DSH
   ```

314. `app/lib/l10n/app_zh.arb:10156 (remoteErrDshStartTimeout)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 启动超时
   ```

315. `app/lib/l10n/app_zh.arb:10179 (remoteErrDshStopped)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 已停止运行
   ```

316. `app/lib/l10n/app_zh.arb:10175 (remoteErrDshTokenRejected)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端 DSH 拒绝了登录令牌，未自动重启；请检查令牌，或在编辑主机中明确重启托管实例
   ```

317. `app/lib/l10n/app_zh.arb:10177 (remoteErrDshTunnel)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   没能通过隧道连接 DSH
   ```

318. `app/lib/l10n/app_zh.arb:10084 (remoteErrSharedInstance)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   远端托管 DSH 仍在运行，但启动命令不同或缺少有效启动日志。为保护共享实例，未自动重启；请检查配置，改用“只连接”，或在编辑主机中明确选择“重启托管 DSH”。
   ```

319. `app/lib/l10n/app_zh.arb:10125 (remoteErrVersionIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   主机上的 DSH 或远程插件需要更新
   ```

320. `app/lib/l10n/app_zh.arb:10713 (remoteHostOfflineHint)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   「{name}」现在不在线。在那台电脑上打开 DSH 后再试
   ```

321. `app/lib/l10n/app_zh.arb:10663 (remoteHostsIntro)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   在手机上接着用电脑或服务器上的 DSH
   ```

322. `app/lib/l10n/app_zh.arb:10074 (remoteManagedHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   自动启动或复用 App 托管的 DSH；不会自动替换存活但无法复用的实例。
   ```

323. `app/lib/l10n/app_zh.arb:10725 (remoteRelaySetupHelp)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   在主机的 DSH 里装好远程插件并登录
   ```

324. `app/lib/l10n/app_zh.arb:10727 (remoteRelaySignOutBody)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这台手机会从账号中移除。主机上的 DSH 和对话不受影响，随时可以重新登录。
   ```

325. `app/lib/l10n/app_zh.arb:10082 (remoteRestartManaged)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   重启托管 DSH
   ```

326. `app/lib/l10n/app_zh.arb:10083 (remoteRestartManagedWarning)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这会停止 App 记录的远端 DSH 并重新启动，可能中断其他客户端和进行中的对话。确认没有其他人在使用后再继续。普通测试连接不会执行此操作。
   ```

327. `app/lib/l10n/app_zh.arb:10770 (remoteSshHostIntro)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   连接你电脑或服务器上的 DSH
   ```

328. `app/lib/l10n/app_zh.arb:11053 (remoteSshInstallCommand)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   还没装 DSH？在主机上运行 {command}
   ```

329. `app/lib/l10n/app_zh.arb:10665 (remoteSshRequirements)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   需要那台主机开着 SSH，并装好 DSH
   ```

330. `app/lib/l10n/app_zh.arb:10092 (remoteStepStartDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   启动 DSH
   ```

331. `app/lib/l10n/app_zh.arb:10639 (remoteThisPhoneDsh)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这台手机上的 DSH
   ```

332. `app/lib/l10n/app_zh.arb:11244 (remoteWebFailed)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   没能打开 DSH Web
   ```

333. `app/lib/l10n/app_zh.arb:11248 (remoteWebHostNotReady)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   主机网页版尚未就绪。请启动 DSH Web 后重试。
   ```

334. `app/lib/l10n/app_zh.arb:11243 (remoteWebOpening)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   正在打开 DSH Web…
   ```

335. `app/lib/l10n/app_zh.arb:11242 (remoteWebTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH Web
   ```

336. `app/lib/l10n/app_zh.arb:11339 (searchKwEngine)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   引擎,运行环境,启动,停止,重启,DSH
   ```

337. `app/lib/l10n/app_zh.arb:12100 (shellConfigUnknownSlot)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   当前 DSH 没有这个 slot，先保留
   ```

338. `app/lib/l10n/app_zh.arb:12544 (stateBotTeamBusy)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   另一个 DSH 正在使用这个团队
   ```

339. `app/lib/l10n/app_zh.arb:12639 (stateBundleBuiltIn)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 内置
   ```

340. `app/lib/l10n/app_zh.arb:12663 (statePluginIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这个插件不支持当前的 DSH 版本。
   ```

341. `app/lib/l10n/app_zh.arb:12666 (statePluginIncompatibleTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   和当前 DSH 不兼容
   ```

342. `app/lib/l10n/app_zh.arb:12689 (statePluginInvalid)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这不是 DSH 插件
   ```

343. `app/lib/l10n/app_zh.arb:13061 (statePluginRequiredVersion)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这个插件要求 DSH {wanted}，当前是 {current}。
   ```

344. `app/lib/l10n/app_zh.arb:13053 (statePluginRuntimeIncompatible)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   这个插件不支持当前的 DSH 版本（{version}）。
   ```

345. `app/lib/l10n/app_zh.arb:13150 (stateSafeRepairPrompt)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   我的 DSH 正常模式出了问题（{what}）。请按「安全模式」说明排查原因，先用可逆的办法修好 web 配置，修完用 dsh-app-plugins trial 试启动验证，再告诉我改了什么。
   ```

346. `app/lib/l10n/app_zh.arb:17008 (viewSharePluginTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 插件「{value}」
   ```

347. `app/lib/l10n/app_zh.arb:16660 (viewTipSwitchHost)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   点侧栏底部的主机名，可以切到电脑上的 DSH
   ```

348. `app/lib/l10n/app_zh.arb:17548 (webTitle)`

   原因：DeepSeek Harness engine, plugin interface or DSH Web on the selected host.

   ```
   DSH 网页版
   ```

## Android Kotlin 字符串（28 条）

1. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneControl.kt:501`

   原因：Internal log of whether the engine reached the socket.

   ```
   [dsh-app] phone control: DSH did not reach the abstract socket
   ```

2. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:565`

   原因：The engine agent performing or declining a phone operation.

   ```
   这会把「%1$s」从你的屏幕挪到后台屏，让 DSH 在那里操作。
   ```

3. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:1285`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在操作 · 按%1$s
   ```

4. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:875`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在看后台屏
   ```

5. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:1182`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在操作 · %1$s
   ```

6. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:617`

   原因：The engine agent performing or declining a phone operation.

   ```
   请先核对原操作是否已完成；如未完成，请自行完成后点「继续」。DSH 不会再次发送原请求。
   ```

7. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:573`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在后台屏打开「%1$s」
   ```

8. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:912`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在滚动读取列表
   ```

9. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:645`、`app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/PhoneCore.kt:875`

   原因：The engine agent performing or declining a phone operation.

   ```
   DSH 正在看屏幕
   ```

10. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/SafetyGate.kt:223`

   原因：The engine agent for whose action the user is asked to give permission.

   ```
   允许 DSH 在本任务中操作「%1$s」？第一步：%2$s
   ```

11. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/SafetyGate.kt:372`

   原因：Protected refusal constant. PhoneCore translates it before returning a tool error.

   ```
   这是 DSH 自己的界面，不读取也不操作。
   ```

12. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/SystemApi.kt:239`

   原因：Stable sourceApplication identifier in the external navigation URI.

   ```
   amapuri://route/plan/?sourceApplication=DSH
   ```

13. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/a11y/MainScreenDriver.kt:1490`

   原因：The engine agent performing or declining a phone operation.

   ```
   提示：用户已允许 DSH 填写密码和验证码，标着「不可代填」的输入框也可以输入。
   ```

14. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/phone/selfcheck/TargetContract.kt:12`

   原因：ASCII self-check fixture shared with the secondary test activity.

   ```
   DSH check 42
   ```

15. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:606`

   原因：Engine process status, exit or engine-provided defaults.

   ```
   [dsh-app] voice input overlay not written; the voice model keeps DSH's defaults
   ```

16. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:1013`

   原因：Engine process status, exit or engine-provided defaults.

   ```
   [dsh-app] DSH has been up for 2 minutes; recorded its plugin set as the last good one
   ```

17. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:1168`

   原因：Engine process status, exit or engine-provided defaults.

   ```
   [dsh-app] DSH exited with code $code
   ```

18. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:1235`

   原因：Engine process status, exit or engine-provided defaults.

   ```
   DSH exited unexpectedly (code $code)
   ```

19. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/RuntimeController.kt:1146`

   原因：Engine process status, exit or engine-provided defaults.

   ```
   [dsh-app] DSH is listening at $baseUrl
   ```

20. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:371`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   - `/root/.dsh/profiles/web/.plugin-manager/logs/`：插件安装日志；`/root/.dsh/logs/`：DSH 的启动诊断。
   ```

21. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:332`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   - DSH 启动诊断：
   ```

22. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:61`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   DSH 连续两次启动失败，已用安全模式启动。你的对话都在。
   ```

23. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:194`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   全局补丁文件：对所有配置（包括安全模式）都生效，可能就是它让 DSH 起不来。
   ```

24. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:298`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   用户的正常配置（profile `web`）出了问题。App 用纯净 profile `$PROFILE` 启动了你：只有 DSH 自带组件，
   ```

25. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:446`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   本机运行环境未能执行 DSH（还未打印登录地址）
   ```

26. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:196`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   设置了  ，DSH 不允许在 .env 里设置这些变量，会拒绝启动。
   ```

27. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:454`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   被系统结束（没有 DSH 的致命错误信息，可能是内存不足或省电策略）
   ```

28. `app/android/app/src/main/kotlin/io/github/ccch1mneyyy/dsh_app/runtime/SafeMode.kt:536`

   原因：Engine startup, configuration, diagnostics or recovery helper.

   ```
   #!/usr/bin/env node
   // dsh-app safe mode helper. AI世界手机端 rewrites this file on every safe start.
   //   list                 plugins of the main profile (web): enabled, third-party, changed since the last good run
   //   disable <pkg>...     drop packages from dsh.profile.bundles (files stay; enable undoes it)
   //   enable <pkg>...      put installed packages back into dsh.profile.bundles
   //   blame [row-id...]    which package inserted / patched each config row (dsh --dump-config)
   //   trial [profile]      boot the original profile on a spare port and report PASS / FAIL
   //   export <output.tar>  preserve raw original conversations outside the original HOME
   'use strict'
   const fs = require('fs')
   const path = require('path')
   const cp = require('child_process')
   const { randomUUID } = require('crypto')

   const HOME = process.env.DSH_APP_ORIGINAL_HOME || process.env.DSH_HOME || '/root/.dsh'
   const SAFE = process.env.DSH_APP_SAFE_DIR || '/var/lib/dsh-app/safe-mode'
   const APP_PATCH = process.env.DSH_APP_PATCH || '/etc/dsh-app/dsh-web.patch.yml'
   const SHIPPED = '@deepseek-ai/'
   const CORE = ['@deepseek-ai/dsh-base', '@deepseek-ai/dsh-web-app']
   const PROFILE = 'web'

   function profileDir () { return path.join(HOME, 'profiles', PROFILE) }
   function manifestPath () { return path.join(profileDir(), 'package.json') }
   function readText (file) { try { return fs.readFileSync(file, 'utf8') } catch (e) { return null } }
   function readJson (file, fallback) {
     const text = readText(file)
     if (text === null) return fallback
     try { return JSON.parse(text) } catch (e) { return fallback }
   }
   function out (line) { process.stdout.write(line + '\n') }
   function when (ms) {
     const d = new Date(ms)
     const p = function (n) { return String(n).padStart(2, '0') }
     return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) + ' ' + p(d.getHours()) + ':' + p(d.getMinutes())
   }
   function die (line) { process.stderr.write(line + '\n'); process.exit(1) }
   function redact (line) { return line.replace(/token=[A-Za-z0-9._~%-]+/g, 'token=***') }
   function sleep (ms) { Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, ms) }
   function alive (pid) {
     try { process.kill(pid, 0); return true } catch (e) { return e.code === 'EPERM' }
   }

   function readManifest () {
     const m = readJson(manifestPath(), null)
     if (!m || typeof m !== 'object') die('读不到 ' + manifestPath() + '（文件不存在或不是合法 JSON）')
     return m
   }
   function bundlesOf (m) {
     const b = m.dsh && m.dsh.profile && m.dsh.profile.bundles
     return Array.isArray(b) ? b.slice() : []
   }
   function depsOf (m) { return m.dependencies && typeof m.dependencies === 'object' ? m.dependencies : {} }
   function installedVersion (name) {
     const pkg = readJson(path.join(profileDir(), 'node_modules', name, 'package.json'), null)
     return pkg && typeof pkg.version === 'string' ? pkg.version : null
   }

   // Match DSH's installation-first package lookup without requiring a package
   // to export package.json. Resolve metadata only; enabling does not boot code.
   function requireInstalledBundle (name) {
     if (!/^(@[^/\\]+\/)?[^/\\]+$/.test(name) || name.split('/').some(function (part) { return part === '.' || part === '..' })) {
       throw new Error('不是有效的包名：' + name)
     }
     const createRequire = require('module').createRequire
     const anchors = ['/opt/dsh/node_modules/@deepseek-ai/dsh/package.json', manifestPath()]
     for (const anchor of anchors) {
       const paths = createRequire(anchor).resolve.paths(name) || []
       for (const directory of paths) {
         const file = path.join(directory, name, 'package.json')
         try {
           fs.statSync(file)
         } catch (e) {
           if (e.code === 'ENOENT' || e.code === 'ENOTDIR') continue
           throw e
         }
         // A broken installation copy must not silently select a profile copy.
         const pkg = JSON.parse(fs.readFileSync(file, 'utf8'))
         const bundle = pkg && pkg.dsh && pkg.dsh.bundle
         if (!bundle || typeof bundle !== 'object' || Array.isArray(bundle)) {
           throw new Error(name + ' 的 package.json 没有有效的 dsh.bundle，不能启用')
         }
         // Reuse the installed runtime's read-only patch dialect (including !!js
         // data and ordered/empty arrays). Never boot plugins or rewrite layers.
         // Keep this import lazy: a damaged runtime must not break list/disable.
         const boot = createRequire(anchors[0])('@deepseek-ai/dsh-app-boot')
         for (const patch of boot.bundlePatchFiles(bundle)) {
           boot.loadOverlayPatches('dsh-app-plugins', path.join(path.dirname(file), patch))
         }
         return
       }
     }
     throw new Error(name + ' 在 DSH 安装和 web profile 中都无法解析，不能启用')
   }

   // Publish a complete pid record at <file>.lock; the other writers follow symlinks.
   // Dead-pid takeover stays the same, and new manifest content still lands by rename.
   function withLock (file, fn) {
     const lock = file + '.lock'
     const deadline = Date.now() + 5000
     const owner = path.join(path.dirname(file), '.dsh-helper-lock-' + randomUUID() + '.pid')
     const fd = fs.openSync(owner, 'wx', 0o600)
     let published = false
     try {
       try { fs.writeFileSync(fd, process.pid + '\n') } finally { fs.closeSync(fd) }
       for (;;) {
         try {
           fs.symlinkSync(path.basename(owner), lock)
           published = true
           break
         } catch (e) {
           if (e.code !== 'EEXIST') throw e
           const pid = parseInt(String(readText(lock) || '').trim(), 10)
           if (pid > 0 && !alive(pid)) {
             fs.rmSync(lock, { force: true })
             continue
           }
           if (Date.now() > deadline) break
           sleep(100)
         }
       }
       if (published) return fn()
     } finally {
       // If unlink fails, keep the owner so the remaining lock is still readable.
       if (published) fs.rmSync(lock, { force: true })
       fs.rmSync(owner, { force: true })
     }
     die('package.json 正被别的进程修改（锁文件 ' + lock + '），稍后再试')
   }
   function writeAtomic (file, text) {
     const tmp = file + '.' + process.pid + '.' + Date.now() + '.tmp'
     try {
       fs.writeFileSync(tmp, text)
       fs.renameSync(tmp, file)
     } finally {
       fs.rmSync(tmp, { force: true })
     }
   }
   function updateBundles (change) {
     const file = manifestPath()
     return withLock(file, function () {
       const m = readManifest()
       const before = bundlesOf(m)
       const after = change(before, depsOf(m))
       if (JSON.stringify(before) === JSON.stringify(after)) return false
       if (!m.dsh || typeof m.dsh !== 'object') m.dsh = {}
       if (!m.dsh.profile || typeof m.dsh.profile !== 'object') m.dsh.profile = {}
       m.dsh.profile.bundles = after
       writeAtomic(file, JSON.stringify(m, null, 2) + '\n')
       return true
     })
   }

   function lastGood () {
     const lkg = readJson(path.join(SAFE, 'lkg.json'), null)
     return lkg && Array.isArray(lkg.bundles) ? lkg : null
   }

   function list () {
     const m = readManifest()
     const bundles = bundlesOf(m)
     const deps = depsOf(m)
     const lkg = lastGood()
     const names = bundles.concat(Object.keys(deps).filter(function (n) { return bundles.indexOf(n) < 0 }))
     out('web 的组合包（' + manifestPath() + '，dsh.profile.bundles 按顺序叠加）：')
     for (const name of names) {
       const enabled = bundles.indexOf(name) >= 0
       const thirdParty = Object.prototype.hasOwnProperty.call(deps, name) || name.indexOf(SHIPPED) !== 0
       const version = installedVersion(name) || deps[name] || ''
       const notes = []
       if (!thirdParty) notes.push('DSH 自带')
       if (thirdParty && !Object.prototype.hasOwnProperty.call(deps, name)) notes.push('启用了但没安装')
       if (lkg) {
         const was = lkg.bundles.indexOf(name) >= 0
         const lkgVersion = lkg.versions && lkg.versions[name]
         if (enabled && !was) notes.push('上次正常运行后新启用')
         if (enabled && was && lkgVersion && version && lkgVersion !== version) notes.push('上次正常时是 ' + lkgVersion)
         if (!enabled && was) notes.push('上次正常时是启用的')
       }
       out((enabled ? '  [启用] ' : '  [停用] ') + name + (version ? '@' + version : '') + (notes.length ? '  — ' + notes.join('；') : ''))
     }
     if (!names.length) out('  （空）')
     out(lkg ? '上次正常运行的配置记录于 ' + when(lkg.at) + '。' : '没有上次正常运行的配置记录。')
   }

   function disable (names) {
     if (!names.length) die('用法：dsh-app-plugins disable <包名>...')
     for (const name of names) if (CORE.indexOf(name) >= 0) die(name + ' 是 DSH 的核心组件，不能停用')
     const notEnabled = []
     const changed = updateBundles(function (bundles) {
       for (const name of names) if (bundles.indexOf(name) < 0) notEnabled.push(name)
       return bundles.filter(function (b) { return names.indexOf(b) < 0 })
     })
     for (const name of notEnabled) out(name + ' 本来就没有启用')
     if (changed) out('已停用：' + names.filter(function (n) { return notEnabled.indexOf(n) < 0 }).join('、') + '。文件没有删除，可以用 enable 撤销；重启到正常模式后生效。')
   }

   function enable (names) {
     if (!names.length) die('用法：dsh-app-plugins enable <包名>...')
     let changed
     try {
       changed = updateBundles(function (bundles, deps) {
         for (const name of names) {
           if (!Object.prototype.hasOwnProperty.call(deps, name) && name.indexOf(SHIPPED) !== 0) throw new Error(name + ' 没有安装在 web 里（不在 dependencies 中），不能启用')
           requireInstalledBundle(name)
         }
         const next = bundles.slice()
         for (const name of names) if (next.indexOf(name) < 0) next.push(name)
         return next
       })
     } catch (e) {
       die(e.message)
     }
     out(changed ? '已启用：' + names.join('、') + '。重启到正常模式后生效。' : '这些包本来就是启用的')
   }

   // A raw rescue copy, independent of session parsing and model credentials.
   function exportOriginal (args) {
     if (args.length !== 1 || !args[0]) die('用法：dsh-app-plugins export <output.tar>')
     let output
     let fd
     try {
       const home = fs.realpathSync(HOME)
       const requested = path.resolve(args[0])
       output = path.join(fs.realpathSync(path.dirname(requested)), path.basename(requested))
       const relative = path.relative(home, output)
       if (!relative || (relative !== '..' && !relative.startsWith('..' + path.sep) && !path.isAbsolute(relative))) {
         throw new Error('输出文件必须位于原 DSH_HOME 之外')
       }
       const sessions = fs.lstatSync(path.join(home, 'sessions'))
       if (!sessions.isDirectory()) throw new Error('原 sessions 必须是真实目录，不能是符号链接')
       const entries = ['sessions']
       function optional (name, directory) {
         let info
         try { info = fs.lstatSync(path.join(home, name)) } catch (e) {
           if (e.code === 'ENOENT') return
           throw e
         }
         if (info.isSymbolicLink()) throw new Error('不读取符号链接：' + name)
         if (directory ? !info.isDirectory() : !info.isFile()) throw new Error('不支持的文件类型：' + name)
         entries.push(name)
       }
       optional('attachments', true)
       let storage
       try { storage = fs.lstatSync(path.join(home, 'storages')) } catch (e) {
         if (e.code !== 'ENOENT') throw e
       }
       if (storage) {
         if (!storage.isDirectory()) throw new Error('原 storages 必须是真实目录，不能是符号链接')
         optional('storages/workspace.json', false)
         optional('storages/workspace', true)
       }
       fd = fs.openSync(output, 'wx', 0o600)
       const env = Object.assign({}, process.env)
       delete env.TAR_OPTIONS
       const result = cp.spawnSync('tar', ['--create', '--file', '-', '--directory', home, '--'].concat(entries), {
         env: env, stdio: ['ignore', fd, 'pipe'], encoding: 'utf8'
       })
       if (result.error) throw result.error
       if (result.status !== 0) throw new Error('tar 导出失败：' + (result.stderr || result.signal || result.status))
       fs.fsyncSync(fd)
       fs.closeSync(fd)
       fd = undefined
       out('已导出原始对话备份：' + output)
       out('包含：' + entries.join('、') + '。不含完整工作区、插件、凭据和诊断日志；符号链接不读取目标。')
     } catch (e) {
       if (fd !== undefined) {
         try { fs.closeSync(fd) } catch (_) {}
         try { fs.unlinkSync(output) } catch (_) {}
       }
       die('导出失败：' + e.message)
     }
   }

   function cleanEnv () {
     const env = Object.assign({}, process.env)
     delete env.DSH_AGENTS_HOME
     delete env.DSH_APP_SAFE_MODE
     delete env.DSH_APP_ORIGINAL_HOME
     env.DSH_HOME = HOME
     return env
   }
   function patchArgs () { return fs.existsSync(APP_PATCH) ? ['--patch', APP_PATCH] : [] }

   function describeSource (src) {
     if (src === path.join(profileDir(), 'cordis.patch.yml')) return 'web 的设置层（' + src + '）'
     if (src === path.join(HOME, 'cordis.patch.yml')) return '全局补丁（' + src + '，对所有 profile 生效）'
     return src
   }
   function isOwnSource (src) { return src.indexOf(SHIPPED) === 0 || src === APP_PATCH }

   function blame (ids) {
     if (!ids.length) {
       const failure = readJson(path.join(SAFE, 'failure.json'), null)
       if (failure && Array.isArray(failure.requiredRows)) ids = failure.requiredRows
     }
     const r = cp.spawnSync('dsh', ['--profile', PROFILE].concat(patchArgs(), ['--dump-config']), {
       encoding: 'utf8', env: cleanEnv(), maxBuffer: 64 * 1024 * 1024
     })
     if (r.error) die('运行 dsh 失败：' + r.error.message)
     if (r.status !== 0) {
       out('dsh --dump-config 失败（退出码 ' + r.status + '），主配置的补丁层本身可能有语法错误：')
       out(redact(String(r.stderr || '').split('\n').slice(-30).join('\n')))
       process.exit(1)
     }
     const rows = []
     let header = null // one header covers every row up to the next one
     for (const line of String(r.stdout).split('\n')) {
       if (line.indexOf('# == ') === 0) { header = line.slice(5).trim(); continue }
       if (line.indexOf('- id: ') === 0) {
         const id = line.slice(6).trim().replace(/['"]/g, '')
         const parts = (header || '').split(', patched by ')
         const by = parts.length > 1 ? parts.slice(1).join(', patched by ').split(', ') : []
         rows.push({ id: id, inserted: parts[0] || '?', patched: by })
       }
     }
     const describe = function (row) {
       let text = row.id + '：由 ' + describeSource(row.inserted) + ' 加入'
       if (row.patched.length) text += '，被 ' + row.patched.map(describeSource).join('、') + ' 改过'
       const suspects = [row.inserted].concat(row.patched).filter(function (s) { return !isOwnSource(s) })
       if (suspects.length) text += ' → 可疑：' + suspects.map(describeSource).join('、')
       return text
     }
     if (ids.length) {
       for (const id of ids) {
         const row = rows.find(function (x) { return x.id === id })
         out(row ? describe(row) : id + '：当前 web 配置里没有这一行')
       }
       return
     }
     const touched = rows.filter(function (row) {
       return [row.inserted].concat(row.patched).some(function (s) { return !isOwnSource(s) })
     })
     out('被第三方插件、设置层或全局补丁加入 / 改过的配置行（共 ' + rows.length + ' 行）：')
     for (const row of touched) out('  ' + describe(row))
     if (!touched.length) out('  （没有，web 的配置行都来自 DSH 自带组件）')
   }

   function trial (args) {
     const profile = args[0] || PROFILE
     const hold = parseInt(process.env.TRIAL_HOLD || '30', 10)
     const limit = parseInt(process.env.TRIAL_LIMIT || '240', 10)
     const started = Date.now()
     const tail = []
     let upAt = 0
     let passed = false
     let finished = false
     const child = cp.spawn('dsh', ['--profile', profile].concat(patchArgs(), ['--host', '127.0.0.1', '--port', '0', '--no-open']), {
       env: cleanEnv(), stdio: ['ignore', 'pipe', 'pipe']
     })
     const seconds = function (ms) { return Math.round(ms / 1000) }
     const capture = function (stream) {
       let pending = ''
       let line = ''
       const saveLine = function () {
         if (line) {
           const text = line.length > 2000 ? line.slice(0, 2000).replace(/[\uD800-\uDBFF]$/, '') + '…' : line
           tail.push(redact(text))
           if (tail.length > 60) tail.shift()
         }
         line = ''
       }
       stream.setEncoding('utf8')
       stream.on('data', function (chunk) {
         const text = pending + String(chunk)
         if (!upAt && text.indexOf('token=') >= 0) upAt = Date.now()
         // A pipe can split the six-byte marker anywhere; streams stay separate.
         pending = text.slice(-5)
         const lines = String(chunk).split('\n')
         for (let i = 0; i < lines.length; i++) {
           // One extra character records truncation without retaining an unbounded line.
           line += lines[i].slice(0, 2001 - line.length)
           if (i + 1 < lines.length) saveLine()
         }
       })
       return saveLine
     }
     const flushOutput = [capture(child.stdout), capture(child.stderr)]
     const finish = function (code, text, showTail) {
       if (finished) return
       finished = true
       clearInterval(timer)
       flushOutput.forEach(function (flush) { flush() })
       out(text)
       if (showTail) out(tail.slice(-40).join('\n'))
       else {
         const warnings = tail.filter(function (l) { return /warning|skipping/i.test(l) })
         if (warnings.length) out(warnings.slice(0, 20).join('\n'))
       }
       process.exit(code)
     }
     child.on('error', function (e) { finish(1, 'FAIL: 无法运行 dsh：' + e.message, false) })
     child.on('exit', function (code, signal) {
       if (passed) return finish(0, 'PASS: ' + profile + ' 在 ' + seconds(upAt - started) + ' 秒内启动，并稳定运行了 ' + hold + ' 秒', false)
       finish(1, 'FAIL: ' + profile + ' 在 ' + seconds(Date.now() - started) + ' 秒时退出（' + (signal ? '信号 ' + signal : '退出码 ' + code) + '）' +
         (upAt ? '，它在 ' + seconds(upAt - started) + ' 秒时已经打印了登录地址' : '，没打印登录地址') + '。最后的输出：', true)
     })
     const stop = function () {
       child.kill('SIGTERM')
       setTimeout(function () { try { child.kill('SIGKILL') } catch (e) {} }, 5000).unref()
     }
     const timer = setInterval(function () {
       if (upAt && Date.now() - upAt >= hold * 1000 && !passed) { passed = true; stop() }
       if (!upAt && Date.now() - started >= limit * 1000 && !finished) {
         child.kill('SIGKILL')
         finish(1, 'FAIL: ' + profile + ' 在 ' + limit + ' 秒内没有打印登录地址（可能卡住了）。最后的输出：', true)
       }
     }, 500)
   }

   const argv = process.argv.slice(2)
   const command = argv[0]
   const rest = argv.slice(1)
   if (command === 'list') list()
   else if (command === 'disable') disable(rest)
   else if (command === 'enable') enable(rest)
   else if (command === 'blame') blame(rest)
   else if (command === 'trial') trial(rest)
   else if (command === 'export') exportOriginal(rest)
   else {
     out('用法：dsh-app-plugins list | disable <包名>... | enable <包名>... | blame [配置行 id...] | trial [profile] | export <output.tar>')
     process.exit(command ? 1 : 0)
   }
   ```

## Dart 字符串（7 条）

1. `app/lib/diagnostics/diagnostics_markdown.dart:131`

   原因：Reports the installed DeepSeek Harness engine version beside the Node version.

   ```
   '- 版本：内置 ${_short(st.bundledVersion)} · 已装 ${_short(st.installedVersion)} · DSH ${st.dshVersion ?? '—'} · Node ${st.nodeVersion ?? '—'}'
   ```

2. `app/lib/remote/ssh/ssh_link.dart:549`

   原因：Attach-only SSH hosts cannot restart the host’s DeepSeek Harness engine process.

   ```
   'attach-only cannot restart DSH'
   ```

3. `app/lib/ui/engine/engine_screen.dart:123`

   原因：Labels the DeepSeek Harness engine version in engine settings.

   ```
   'DSH'
   ```

4. `app/lib/ui/engine/engine_status.dart:112`

   原因：Recognizes a native diagnostic prefix for the engine process exiting.

   ```
   'DSH exited unexpectedly'
   ```

5. `app/lib/ui/remote/ssh_host_form.dart:643`

   原因：Labels the host engine installation and launch-mode settings.

   ```
   'DSH'
   ```

6. `app/lib/ui/settings/diagnostics_page.dart:124`

   原因：Labels the DeepSeek Harness engine version in runtime diagnostics.

   ```
   'DSH'
   ```

7. `app/lib/ui/settings/settings_screen.dart:479`

   原因：Shows the DeepSeek Harness engine version in the engine settings footer.

   ```
   'DSH $dsh'
   ```

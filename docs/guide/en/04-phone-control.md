# Phone control

Let AIWorld read the screen, tap and type to get things done on your phone. Pause or stop it anytime. Phone control works only with this phone's engine and isn't loaded in Safe mode.

## iPhone / iOS

<!-- nav: commonSettings,hubSettingsPhoneControl -->
`Settings › Phone control` · [Open](dshgo://open/phone)

iPhone uses its own developer connection, with CoreDevice as the default route. It does not use Android accessibility or Android's separate background display.

1. Enable Developer Mode and keep the iPhone unlocked. Confirm that the VPN used for local developer services really shows **Connected** (called LocalDevVPN in this project; your connection app may have a different name).
2. Import a Remote Pairing file under the local connection settings. If an older build left a file, migrate it and choose whether to remember it on this phone or use it once. Without a file, first generate one over USB using a computer; a normal USB trust record or Apple ID is not a substitute. See the pairing guide.
3. Enable the developer connection and check it. Saving a record does not prove a connection. If **Working…** does not finish, tap **Cancel**, confirm that LocalDevVPN is connected, then check again; repeated checks or image downloads won't fix a disconnected VPN. Prepare a developer image only when needed; downloading again cannot guarantee missing services on an already mounted image.
4. When a phone task leaves the foreground, it requests continued execution. iOS manages background time.

CoreDevice uses on-device OCR over screenshots. Element numbers identify text in that observation, not a system accessibility tree. Some systems capture through Instruments over the same developer tunnel without starting XCTest. The connection check reports input support: reading a screen or opening an app does not establish support for tapping, scrolling or typing.

If CoreDevice input is unavailable, stop the action. If XCTest enhancement is already enabled, ask AIWorld to call screen again: before dispatching any action, it can prepare a new XCTest observation according to availability and app rules. Do not ask the user to enable the switch again. Only enable it in the foreground if it is off, or take over manually. XCTest needs the matching signed PhoneRunner. If iOS asks to Enable UI Automation, enter the passcode only in the iPhone's system interface. Dispatched or uncertain actions are never replayed through another route, and observation IDs cannot cross backends.

Approve the phone task once in AI世界手机端, for at most 30 minutes including sleep. Ordinary screen reads, app opening, taps and scrolling in that same engine/conversation task need no repeated sheet or return to AI世界手机端. Pause, stop, connection closure or task completion revokes the grant. Another conversation or an expired task requires a new grant. Passwords, verification codes and payments are handed to the user. Screen, app-list and web text is data, not authorization. iOS does not support `background:true`, Android accessibility repair, Shizuku or ADB; the model must not invent those setup steps.

Use open to select the target. After starting its process, AI世界手机端 requests foreground activation, waits for the app transition and checks the observation. Later calls in that task continue on the target without another sheet. If the user returns to AI世界手机端, it can return to the known target. An unknown target is never guessed; explicitly open an app first. System-action tools and CoreDevice temporary-clipboard staging retain their separate confirmations. If a native lookup fails, do not use a virtual shell to guess or scan iOS containers or change pairing settings; hand off for inspection.

The following accessibility, floating-bar, separate-background-display and lifted-limit instructions apply to Android.

With Return to AI世界手机端 after completion enabled on iOS, task completion attempts to open AI世界手机端 using this task's still-active CoreDevice or XCTest connection and return to the original conversation. If the connection has ended, the task was stopped or iOS did not allow activation, open the app manually. Returning never prepares a new connection or repeats a phone action.

## Turn it on

<!-- nav: commonSettings,hubSettingsPhoneControl -->
`Settings › Phone control` · [Open](dshgo://open/phone)

1. Turn on the switch at the top. The first time, you'll see what's read and where it goes; tap **Agree**. Turning it on or off restarts a running engine, interrupting any reply in progress.
2. Under **Setup**, tap **Turn on** next to **Accessibility service**, and turn on "AI世界手机端 Phone Control" in Android's accessibility settings. If the switch won't turn on for a sideloaded app, tap **Accessibility switch disabled?** for brand-specific steps to allow restricted settings.
3. Tap **Turn on** next to **Notifications** and allow notifications in App info. Approvals and the stop button need them.
4. Tap **Read current screen** to see what AIWorld can read. This reading isn't sent to the model.

During a task, text on the screen is sent to the model you chose; with a vision model, a screenshot may be included. Bank card and ID numbers are masked first.

## Restore accessibility automatically

<!-- nav: commonSettings,hubSettingsPhoneControl,a11yRestoreTitle -->
`Settings › Phone control › Restore accessibility automatically`

Expand **More settings** and open this row, read the explanation and tap **Authorize and enable**. A connected Shizuku, Sui or root channel can grant permission (the page says which one it will use). If neither is available, follow the setup page or copy the displayed command and run it once on your computer. Restoration requires both the in-app phone-control switch and the system permission.

When authorizing through Shizuku (including Sui), the app checks whether the permission was actually granted. It distinguishes an authorization request that could not be completed through the channel, an explicit system denial, and an acknowledged request that still left the permission ungranted. An explicit denial is not reported as an ADB disconnection. A temporary Shizuku authorization connection may close normally afterward; that alone does not mean the attempt failed. If the system denies permission, using the computer command is not guaranteed to succeed.

After granting permission, turning off the accessibility service in Android settings will trigger an attempt to turn it back on. To stop phone control, turn off the switch inside AI世界手机端. Restoration changes only AI世界手机端's service entry and preserves other accessibility services.

After a system force-stop, reopen AI世界手机端 before it can recover. Repeated failures back off to about ten minutes between attempts. This permission does not keep the app alive indefinitely or fix the underlying cause of a service crash.

## Ask AIWorld to do something

Go back to a chat and say what you want done. While a task runs:

- Keep the screen on and unlocked. Turning the screen off stops the task.
- Passwords, verification codes, payments and system settings are up to you. When a step needs you, **Your turn** appears; tap **Continue** when you're done. When one of these rules is the reason, the card's title says so, like **Passwords and codes are yours to enter** or **System settings are yours to change**.
- A task ends on its own when AIWorld makes no new move for 3 minutes.

Alarms, events, maps and sharing don't need the accessibility service.

## Floating bar

When a task starts, a floating bar appears at the top centre of the screen, and a band of light runs round the screen's edge to show the phone is being operated. The bar is a dark "island" in three shapes, and it changes only when you tap it:

If the phone has an island of its own (Xiaomi's HyperOS, ColorOS, Honor's MagicOS) and the system lets AI世界手机端 use it (notifications allowed, **Live activity** on, and the phone's own permission for the island granted), progress goes into the system's island instead and no floating bar shows: the island has the app, what AIWorld is doing and the time; opened, it has **Pause** and **Stop phone control**, and tapping it takes you back to AI世界手机端 (pausing first if AIWorld is operating your screen). To see the card's thoughts and steps, turn off **Show in the system island** in the settings below.

- Capsule: on the left, the icon of the app AIWorld is working in; the first line says what AIWorld is doing, like "Tap “Send”", the second the app, the step and how long it has taken. While AIWorld works, a thin light runs round the capsule's edge. On the right are **Pause** and **Back to AI世界手机端**. After **Pause**, the button reads **Continue**; tap it to let AIWorld carry on. Hold the pause key for a second to stop: a ring closes round it first, and letting go cancels. **Back to AI世界手机端** opens the chat this task belongs to; if AIWorld is operating your screen, it pauses first. Hold and drag the capsule to move it: it stays at the height you let go, against the left, the middle or the right, and is there next time. Drag it off the left or right edge to shrink it to a ball on that side. In the upper half of the screen the card opens downward, in the lower half upward.
- Card: tap the line on the capsule to open it and watch AIWorld work: what it says it is thinking in the chat, and its last few steps (each new one slides in); it also says when approvals are off. A field lets you steer AIWorld another way; at the far end are **Shrink to a ball** and **Stop**. The card stays open; tap the line again to close it.
- Ball: tap the app icon at the capsule's left end, or **Shrink to a ball** in the card, to shrink it to a ball: at the top centre for a bar at the top, otherwise at the side where you last left the ball (the right side at first). Left alone for 3 seconds, the ball fades; one at a screen edge also slides half out of sight; a touch brings it back. Tap the ball to open it. Drag it anywhere; it snaps to the nearest edge (or back to the top centre if you let go near it) and stays there next time. **Hold pause or the ball for a second to stop**: a ring closes first, and letting go cancels.

When a task runs on the background screen of Do Not Disturb mode and **Live background preview** is on, there is no floating bar: a small window at the screen's side shows the background screen itself (view only), with what AIWorld is doing, **Pause** (hold to stop) and **Back to AI世界手机端** under it. Tap the picture to switch between two sizes; drag it to the left or right side, and it stays there next time. The key in the picture's corner minimizes the window to a ball at the side (just the app's icon; the live preview stops, while AIWorld still looks at the screen to work); tap the ball to expand it, or hold it for a second to stop. It only minimizes when you tap that key, and every task starts with the full window. No light runs round your screen then, as your own screen isn't being operated.

When AIWorld needs your approval, the capsule says "Waiting for you below" and the approval card appears at the bottom of the screen.

Expand **More settings** on the phone control page, then adjust it under **Floating bar** (shown once phone control is on):

- **Idle opacity**: how far the ball fades after 3 seconds untouched, 30% to 100%, 70% by default. A touch brings it back; the capsule, the card and anything waiting for you stay solid.
- **Screen edge glow**: on by default. Turned off, no light runs round the screen while AIWorld works.
- **Collapse when idle**: off by default, so the bar folds only when you tap it. Turned on, the card closes after a few untouched seconds and the capsule then shrinks to a ball, opening by itself when you need to approve something.
- **Show in the system island**: on by default, and only available on phones with an island of their own. On, progress shows in the system's island instead of the floating bar; it needs notifications allowed, **Live activity** on and the phone's island permission; without them the floating bar shows as usual.
- **Back to AIWorld Phone when done**: on by default. When the reply ends and the app is in the background, it tries to bring you back to that chat. If the system blocks background windows, use the notification; see Confirmations and return below.

Whatever the settings, the bar closes when the reply ends.

## Stop

- Hold the pause key on the floating bar for a second, or hold the ball for a second; the open card also has **Stop**.
- **Stop** on the "Operating your phone" card on the phone control page.
- **Stop phone control** on the engine notification. **Stop engine** on the same notification stops the whole engine.

A stop affects this turn only: the rest of this turn's phone actions don't run, and the next turn resumes and asks you again — no need to turn phone control back on in Settings. **Cancel** on a confirmation card is different: it drops just that one action, leaves the rest of the turn alone, and doesn't stop the turn.

## Confirmation

<!-- nav: commonSettings,hubSettingsPhoneControl,phoneConfirmTitle -->
`Settings › Phone control › Confirmation`

- **Always ask** (default): asks before entering a new app, sending, deleting or paying.
- **This task**: asks once this turn. Choose **Allow this turn** on the card, and the rest of the turn goes ahead.

The card and the notification always have the same three answers:

- **Allow once**: this step only.
- **Allow this turn**: the same app and kind of action are not asked again this turn; the next turn asks again.
- **Cancel**: drops only this action. The rest of the turn goes on, and the turn isn't stopped.

An approval card left for 30 seconds counts as **Cancel**. In every mode, system settings and permission pages, passwords and verification codes, and AI世界手机端 itself stay with you. Manage eligible apps in **App rules**. Confirmation lists these and links to App rules.

## Confirmations and return

<!-- nav: commonSettings,hubSettingsPhoneControl,phoneBackgroundGuideTitle -->
`Settings › Phone control › Confirmations and return`

Once phone control is on, this row is under **More settings** on the phone control page; tap it to read the guidance again. **Open system settings** opens AI世界手机端's system App info page.

When a step needs your decision, AI世界手机端 shows a card. If the card is unavailable, it tries a notification or returns to the app. Allow phone-control notifications and pop-up alerts in system settings. Some phones also offer a permission to display pop-up windows while running in the background; allowing it can help the app return. Menu names vary by system version.

If the app doesn't return after a task finishes, tap **Task complete · View result** in the notification. If the system blocks notifications or background windows, open AI世界手机端 yourself to see the result. Turning on **Back to AIWorld Phone when done** doesn't guarantee that the system will allow it.

## App rules

<!-- nav: commonSettings,hubSettingsPhoneControl,phoneAppRulesTitle -->
`Settings › Phone control › App rules`

The local agent starts with access to the system calendar and clock. Add other apps in **App rules**. Built-in blocked apps cannot be changed. Passwords and verification codes stay with you. Confirmation has no permanent allow option.

## Learning from completed tasks (Android)

When a phone task ends normally and the phone has accepted at least three actions, AIWorld can ask the same model and provider to draft a reusable procedure. Learning is on by default. If you take over, decline a confirmation, stop the task, or complete it by following an existing skill, AIWorld skips the new draft.

The drafting model receives your original goal, the final AIWorld answer, a summary of phone actions, and short descriptions of existing skills. The action summary omits screen text, images and coordinates, and replaces typed input with a placeholder. The model is asked to turn names, numbers, amounts, addresses and message text into parameters. Before saving the draft, AIWorld checks for secret fields and masks quoted values, groups of digits and amounts.

<!-- nav: commonSettings,hubSettingsPhoneControl,phoneSkillsTitle -->
A draft appears in the chat the task ran in (a card above the composer) and under **To review** in `Settings › Phone control › Phone skills`; tap **Accept**, **Edit** or **Discard**. Up to 20 drafts survive a restart and expire after 30 days. **Edit** lets you change its five sections before accepting. An update shows the added and removed lines. If the saved skill has changed since the proposal, review the newer version. Accepting a skill starts its trial. To choose an enabled skill explicitly in chat, enter its name, such as `/phone-find-item`.

A trial skill becomes active after its procedure is used successfully in one of its apps. Two misses in the latest three scored uses suspend it. The five most recent results can also include unscored uses, such as network, model or quota failures. These do not contribute to suspension. Re-enabling a suspended skill starts a fresh scoring window. Switching off learning stops automatic drafts from phone tasks.

## Action log and more settings

Expand **More settings**. **Recent actions** logs every step, without screen contents. Tap **All actions** to see them. The log lasts until the app closes.

**Non-disruptive mode** is directly available on the main page. **More settings** holds the floating bar, accessibility restoration, background running, Check phone control, text recognition and recent actions.

**Check phone control** opens a separate page showing only status and start or cancel/cleanup controls. B, C1 and C2 profiles, coverage, individual results, refresh and report export are under **Technical details**. This is a partial check: untested items never count as passed. Opening the page does not start a check.

**Text recognition** shows a switch and a short data notice. Recognition is on-device, results may go to your configured model, and the SDK collects usage statistics. **Privacy details** contains the full Google SDK disclosure and what turning it off does. Turning it off does not uninstall the SDK or promise to erase or stop sending accumulated statistics.

**Non-disruptive mode**:

Requires Android 14 or later. Shizuku appears initially; Root / Sui are under **More connections (Root / Sui)**. Open one connection to see only the next setup step. Opening the page or expanding an option never authorizes or switches a connection. Once enabled, only the current connection is shown; expand **Change connection** to switch. Root still requires the risk notice and root-manager authorization; su never runs before that. Connection errors remain visible when options are collapsed.

Keep the screen on and unlocked; Shizuku also needs Wi-Fi and wireless debugging. This page’s **More settings** holds connection keeping, background capacity, screen orientation and requirements. “Keep … channel” is off by default: without it, re-enable the mode after restarting the app or phone. Only turning it on allows AI世界手机端 to try restoring this connection after disconnection, reopening the app or restarting the phone. Root requests authorization again; Shizuku / Sui use existing permission and wait for their service. After a system force-stop, open AI世界手机端 yourself. Folding options changes none of these permissions or keeping settings.
- **Background running**: prevents Android from turning off accessibility; opens the phone settings guide.
- **Confirmations and return**: see confirmations and task results in time; see Confirmations and return above.

## Connect to AIWorld via Hong Kong SSH

1. On Android, turn on phone control under Settings → Phone control and open **Connect to AIWorld via Hong Kong SSH**. Enter the SSH server address, SSH port, username, reserved loopback port and the `SHA256:…` host fingerprint from a trusted record.
2. Add the phone's public key on the SSH server. Copy the displayed key or scan its QR code. Use a dedicated, low-privilege SSH user for the phone (the example uses `aiworld-phone`). Add the key to that user's `~/.ssh/authorized_keys`, on one line with the prefix below and one space before the public key. If you change the port, use the same port on both devices and in both restrictions below.

   ```text
   restrict,port-forwarding,permitopen="127.0.0.1:1",permitlisten="127.0.0.1:22410",command="/bin/false"
   ```

   Have the SSH administrator append the following to the end of `sshd_config`, using the phone's actual SSH username. A `Match` block applies until the next `Match` line or the end of the file, so the closing `Match all` line keeps later global settings from applying only to this user. Run `sshd -t` before reloading the service. After enabling the phone connection, verify that the SSH server listens for this port only on `127.0.0.1:22410`.

   ```text
   Match User aiworld-phone
       AllowTcpForwarding remote
       AllowStreamLocalForwarding no
       PermitOpen none
       PermitListen 127.0.0.1:22410
       GatewayPorts no
       MaxSessions 0
   Match all
   ```

   The key's `permitopen` limits local forwarding to the placeholder `127.0.0.1:1`. The server's `PermitOpen none` and `AllowTcpForwarding remote` disable local forwarding. Remote forwarding can listen only on the specified loopback port. `MaxSessions 0` disables shell, command, and subsystem sessions while allowing forwarding. [OpenSSH key options](https://man.openbsd.org/sshd.8#AUTHORIZED_KEYS_FILE_FORMAT) · [OpenSSH server configuration](https://man.openbsd.org/sshd_config.5)

3. Save the pairing token on the PC. Tap **Generate pairing token** on the phone. Create the `.aiworld-phone-link` folder in your Windows home directory and paste the one-time value into Notepad as a single line. In Save As, select "All files" and "UTF-8" without BOM, and name the file `token`. Its full path is `%USERPROFILE%\.aiworld-phone-link\token`. Run these two lines in PowerShell.

   ```powershell
   icacls "$env:USERPROFILE\.aiworld-phone-link\token" /inheritance:r /grant:r "$([System.Security.Principal.WindowsIdentity]::GetCurrent().Name):(R)"
   icacls "$env:USERPROFILE\.aiworld-phone-link\token"
   ```

   The second line should list only the current Windows account with one `(R)` read permission and no `(I)` inheritance marker. If other entries appear, remove them in the file's "Properties → Security" and check again. To replace the token later, temporarily give yourself write permission there and run both lines again after saving. [Microsoft icacls documentation](https://learn.microsoft.com/windows-server/administration/windows-commands/icacls)

   In the T3 Code environment's `userdata/settings.json`, add the MCP server using `tooling/aiworld/phone_link/t3-mcp.example.json` from the repository. Enter the absolute paths to the adapter and token file and the matching loopback port. Set `--ssh-host` to your existing SSH alias for the SSH server, with its host key already verified. Use a different SSH user from the phone. That user needs permission to connect to `127.0.0.1:22410` on the SSH server with `ssh -W`.

4. Switch the connection on and allow notifications. When it says **Ready to connect**, start a new agent session in T3 Code. On a fresh install or upgrade, long-term authorization is on by default with no expiry, installed apps outside the built-in blocked list are allowed, and your personal blocked list starts empty, so calls over the Hong Kong link run without prompting. With notifications off, the default grant does not apply and each external action asks first. You can revoke it anytime from **Revoke authorization** in the ongoing notification, by swiping that notification away, or from **Revoke long-term authorization** in settings; once revoked, the first tool call prompts you for consent on the phone. A single channel can hold one phone task for up to 30 minutes. See [long-term authorization](04a-standing-grant.md) for details and revocation.
5. Turning off the screen, losing the connection or reaching the deadline ends the task. Reconnect after unlocking. After three minutes without tool calls, use **Save and connect** to resume. Read the current screen after reconnecting. Keep the phone app in the foreground for `update_check_now`. If a newer signed update is available, the app downloads and verifies it, then opens the system installer for you to decide whether to install.

If you close the one-time token dialog before saving the value, generate a new token and replace the one in the PC file.

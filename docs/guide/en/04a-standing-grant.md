# AIWorld long-term authorization

On Android, open **Settings** → **Phone control** → **Connect to AIWorld via Hong Kong SSH**. Turn on **AIWorld long-term authorization**, pick no automatic expiry or 1, 7, or 30 days, and confirm on the phone. The switch is off by default and requires notifications. The selected expiry stays in effect after a reboot.

After the link validates its pairing token, AIWorld can start tasks without the per-task prompt. The next call after the 30-minute limit starts a fresh task. Ordinary actions, screenshot taps on recognized targets, and moves to an already configured background display skip ordinary prompts.

In **Connect to AIWorld via Hong Kong SSH**, open **Confirm app scope**, review both lists, and tap **Confirm list and open access**. Until you confirm, the link can use the system calendar and clock. After confirmation, it can use installed apps outside the lists. To block store management apps or any other app, open **Blocked apps** before or after confirming, select them, and tap **Save**; the block applies at once. You can also confirm with no apps selected; then only the built-in blocks apply, and this app, home screens and system screens stay blocked. If you change an app from **Hands off** in **App rules**, come back here and confirm the scope again. With long-term authorization off, the first ordinary action in a newly available app still asks for approval. For apps set to **Every step**, AIWorld still asks before each action.

The blocked-app list and the separate controls for payment, transfers, orders, passwords, codes, sensitive system settings and unknown targets still apply. Android Shell is unavailable through the link and keeps its per-command approval on the local engine. Updates still use the Android installer for you to approve.

Tap **Turn off authorization** in the ongoing notification or turn off the switch in settings. Any action already dispatched may have taken effect. The stopped task will not replay it. The settings page shows the latest 200 allowances. Typed content appears as ••••.

Tapping **Stop** on the phone also turns off long-term authorization. Later tasks ask again until you turn it back on from the phone.

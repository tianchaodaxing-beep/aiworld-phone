# AIWorld long-term authorization

On Android, open **Settings** → **Phone control** → **Connect to AIWorld via Hong Kong SSH**. Turn on **AIWorld long-term authorization**, pick no automatic expiry or 1, 7, or 30 days, and confirm on the phone. The switch is off by default and requires notifications. The selected expiry stays in effect after a reboot.

After the link validates its pairing token, AIWorld can start tasks without the per-task prompt. The next call after the 30-minute limit starts a fresh task. Ordinary actions in permitted apps, verified screenshot taps, and moves to an already configured background display skip their ordinary prompts. The link's allowed apps remain the system calendar and clock, subject to your phone's App rules.

The blocked-app list and the separate controls for payment, transfers, orders, passwords, codes, sensitive system settings and unknown targets still apply. Android Shell is unavailable through the link and keeps its per-command approval on the local engine. Updates still use the Android installer for you to approve.

Tap **Turn off authorization** in the ongoing notification or turn off the switch in settings. Any action already dispatched may have taken effect. The stopped task will not replay it. The settings page shows the latest 200 allowances. Typed content appears as ••••.

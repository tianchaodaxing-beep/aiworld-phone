# Plugins

Enable, configure or uninstall plugins on the current host. Plugins with a native UI can appear above the composer, in the message menu and in panels.

The Plugins page shows the selected host’s plugins.

## Plugins page

<!-- nav: commonSettings,hubPlugins -->
`Settings › Plugins` · [Open](dshgo://open/plugins)

**Installed** shows the host’s plugins and official components. Pull down or tap refresh at the top right.

## Turn on or off, settings, update and uninstall

- **Enable**: use the switch in the Installed list, or in the plugin's details. Some plugins need an engine restart.
- **Settings**: if a plugin has settings, open them from its details once it's enabled; see Edit plugin settings in the app below. Some plugins also add rows under Plugins on the Settings page.
- **Uninstall**: in the details, tap **Uninstall** and confirm; you can tap **Undo** on the notice within 4 seconds, and leaving the app uninstalls it at once. The plugin is removed from the host; its data and settings are kept. Sometimes an engine restart is needed to remove it fully.
- **Upstream official** components can be turned on or off but not uninstalled, and the switch applies to every chat on that host.


## Edit plugin settings in the app

Enable the plugin, then open **Settings** in its details. When the plugin supplies supported settings, the app shows switches, choices, text or number inputs directly, without switching to the web. Some changes take effect at once. If the page shows **Unsaved**, tap **Save** at the bottom and wait for **Applied**. For fields that need typing, tap **Done** in the sheet, then check whether the page still shows **Unsaved**. These changes apply to the plugin on the current host.

Some items can only be edited on the web. Their rows say **Edit this item on the web**; tap one to open the plugin's web settings. Other supported items on the same page remain editable in the app. If the plugin has no usable native settings page, follow its entry to the web interface.

Locked settings, read-only hosts and disconnected hosts can't be edited. If a save fails, check the reason shown on the page and try again.

## Native UI

Plugins with a native UI can appear in these places:

- **Composer buttons**: capsules above the composer. Tapping one fills in the composer or runs an action; it never sends on its own.
- **Status line**: a live line above the capsules; several plugins take turns. Tap it to open the plugin's panel or run its action.
- **Message menu**: touch and hold an AI reply; plugin actions are below, grouped by plugin.
- **Panels**: on the **Plugins** tab of chat details, and in the Plugins group of All features.
- **Plus panel tools**: a plugin's tools in the composer's plus panel.
- **Chat actions**: actions on this chat in the side panel's **Info**, with the plugin's name on the right.
- **Turn notes**: a few words at the end of a reply's footnote.

Turn off any of these places in the plugin's details. To turn off the whole plugin, use **Enable**. Tap **Native UI** to see how it's running and any problems.

The first time a plugin reads your draft, clipboard or a reply, it asks first. It reads only after you tap **Allow**, and only when you tap it. Once allowed, it can't be revoked separately; turn off that place or the plugin instead.

The native UI needs the AI世界手机端 bridge on the host: this phone's engine has it built in, remote hosts usually don't.

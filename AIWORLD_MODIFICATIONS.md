# AI世界手机端 modifications

AI世界手机端 is a modified version of DSH Go v1.4.1 by ccch1mneyyy.
Upstream source is [DSH Go](https://github.com/ccch1mneyyy/dsh-go).
This fork began on 2026-11-29. Phase one changes the product name, application ID,
and branding, disables selected upstream services, requires a signed update
manifest, and restricts phone automation. See the original LICENSE and
THIRD_PARTY_NOTICES.md for the terms and credits.

The Android and Flutter product icon is derived from the existing AI世界
application icon. Original upstream artwork is excluded from this product.

## Phase 8: our own look (AGPL-3.0 section 5(a) notice)

This phase (2026-12-07) makes the app look like AI世界 rather than the upstream
product. The source files carry the changes in git history on the
`phase8/own-brand` branch. It changes the following:

- Names and wording: the upstream product name, engine name and slogans in
  user-visible text (localisation files, Android string resources, strings
  written in Dart and Kotlin, bundled skill documents and injected web text)
  are replaced with AI世界手机端 / AIWorld Phone and AI世界 engine. DeepSeek is
  still named in plain text where the app really talks to that service (login,
  top-up, API key, voice recognition, model names, the unofficial-app notice).
- Colours: the default accent is no longer the upstream brand blue. A new
  "AI世界" accent preset, taken from the app icon (steel blue `#316DA2` in
  light, sky blue `#8AB7E3` in dark, with a soft coral glow from the icon's
  red), is the default for people who never picked a theme. A theme a person
  already chose is kept as saved, the former default 雾蓝 included; the colour
  picker lists 雾蓝 only to the people using it. The thinking row, the
  voice-call sea swatch, the default accent that plugin views assume (in the
  app and in `sdk/plugin-kit`) and the `deepseek` bot colour use the icon's
  blues instead of `#4D6BFE` / `#7A98FB`. The glass feature tiles are turned
  from the palette they were painted in to the current one, so they follow the
  new default too.
- Pictures: the three desktop-widget images, which showed the upstream mascot,
  are replaced with the AI世界 mark. The new-chat page, the star prompt and the
  theme preview use the AI世界 mark. The running indicator is a plain spinner
  in the theme colour.
- Companion and desktop pets: switched off for everyone by one constant in
  `app/lib/state/product_features.dart` (read as `ProductFeatures.companion`
  and `ProductFeatures.pets`). While it is off it wins over a companion
  start-up mode or a pet saved earlier; the code is kept and nothing saved is
  deleted. The default companion persona no longer describes the upstream
  mascot.
- About page: the AGPL-3.0 notice, the original author (ccch1mneyyy) and the
  DeepSeek Harness licence stay. The upstream repository
  (https://github.com/ccch1mneyyy/dsh-go) is linked next to the author, and the
  licence page carries the AGPL-3.0 notice and that link under the app name.
- Tooling: `tooling/aiworld/brand_scan.py` scans the user-visible text for the
  retired names and colours.

The upstream name and artwork are not covered by the AGPL-3.0 grant (see
ASSETS.md); this modified version does not ship them. LICENSE and
THIRD_PARTY_NOTICES.md are unchanged.

## Phase 9: the PC's AIWorld as the home (AGPL-3.0 section 5(a) notice)

This phase (2026-12-08) makes the app open straight into the PC's AIWorld. The
source files carry the changes in git history on the `phase9/pc-home` branch.

- Home: on Android every launch opens 电脑 AI世界, whatever home was stored
  (`app/lib/state/ui_mode_state.dart`). A phone without complete relay settings
  gets a two-step setup guide in its place (`app/lib/ui/phone/pc_setup_guide.dart`)
  and switches to the PC page as soon as the settings are saved. The switch back
  to the phone interface is gone from the page; 设置 › 界面 keeps the native and
  web homes in a closed fold as a fallback that lasts until the app is closed.
  The background pieces (update check, phone link, app links, share sheet,
  notification taps) keep running under it. Shared text goes to the clipboard
  with a note; shared files are declined with a note.
- Start and reconnect (`app/lib/ui/phone/pc_view_page.dart`,
  `app/lib/phone/pc_view/pc_view_link.dart`): a placeholder with its step and
  progress covers the page until it has loaded. The relay out of reach, the PC
  side down and AIWorld's redirect to its pairing page each have their own
  message; the first two retry on their own (the PC side is checked again with
  a growing interval), and only the third asks for a new scan. A page that was
  shown stays while the link retries and is destroyed once the link closes. A
  return within 15 minutes keeps the page and tells it it is visible again, so
  AIWorld resubscribes from where it left off.
- Tooling: `tooling/aiworld/render_goldens.py` also draws goldens listed under
  a "新截图" heading that have no baseline yet.

No server code, credential handling, package name, signing, update address or
key, relay address or phone-control safe list changed in this phase.

## Phase 10: opening an app while another app is in front (AGPL-3.0 section 5(a) notice)

This phase (2026-12-09) makes the phone link's opens reach the front while
another app is in front. The source files carry the changes in git history on
the `phase10/open-from-window` branch.

- Start (`app/android/.../phone/SystemActions.kt`, `OpenRoute.kt`,
  `OpenRelayActivity.kt`): while one of the accessibility service's small windows
  is on screen and the app itself is not, a start goes out from that window's
  Context through a relay activity that is not exported and uses
  `Theme.NoDisplay` (no window of its own), and the relay makes the start from
  in front. When the relay does not come within 1 s it starts nothing later,
  and the start is made from the application Context at once, so no open or
  system intent is dropped. Otherwise the start is made as before.
- Re-send (`app/android/.../phone/PhoneCore.kt`): when the screen read 1.2 s
  after an app open shows another app in front, the same open is sent once more
  by the other way, through the same stop and app-rule checks; never for system
  intents, never after a start that asked for a manual check, never when the
  first start already fell back from the relay to the application Context, and
  never when a system page (a launch or permission prompt) is in front.
- Record (`app/android/.../phone/OpenFailRecord.kt`): the open-fail line also
  writes the way of the first start (`via`), whether the relay activity ran
  (`trampoline`) and the way of the re-send (`resend`); an `open-resent` line
  says when the re-send brought the app forward.
  Both keep package names and fixed tokens only.

No server code, credential handling, package name, signing, update address or
key, relay address, standing grant, pairing token or phone-control safe list
changed in this phase.

## Phase 11: default all-app access on the Hong Kong phone link (AGPL-3.0 section 5(a) notice)

This phase (2026-12-09) makes the Hong Kong SSH phone link default to all-app
long-term authorization with no expiry so authenticated external calls run
without per-task prompts or pulling the app to the foreground. The source files
carry the changes in git history on the `phase11/default-allow` branch.

- Standing grant (`app/android/.../phone/StandingGrant.kt`,
  `StandingGrantDevice.kt`, `PhoneLinkPlugin.kt`): a fresh install or upgrade
  with no saved grant or revocation record starts with a non-expiring standing
  grant (`expiresAt = Long.MAX_VALUE`). Revoking from the ongoing notification,
  settings, or phone stop button persists an explicit owner revocation
  (`revoked = true`) so the grant never auto-enables again until re-enabled in
  settings. Existing timed grants, pause state, and legacy revocation records
  (`expires = 0`) from older versions are preserved on upgrade. The notification
  channel is created automatically when checking notification availability, and
  disabled notifications hide the active grant without persisting an owner
  revocation.
- Link app scope (`app/android/.../phone/SafetyGate.kt`, `PhoneControl.kt`):
  `PhonePolicies.linkScopeConfirmed` defaults to `true` with an empty personal
  deny list for the Hong Kong phone link only. Legacy stored policies without a
  Phase 11 scope version upgrade to the open link scope while keeping any saved
  personal deny list; Phase 11 closures (`linkScopeVersion = 2`) stay closed.
  The on-device local engine's authorization rules are unchanged.
- UI, localization and guide (`app/lib/phone/link/phone_link.dart`,
  `app/lib/ui/phone/phone_link_settings.dart`, `app/lib/l10n/`,
  `app/android/.../res/values*/standing_grant_strings.xml`,
  `docs/guide/{zh,en}/04-phone-control.md`, `04a-standing-grant.md`, and the
  synced `app/assets/skills/dsh-go-guide/` files): settings and the ongoing
  notification show "默认全部应用允许，不过期" / "All apps allowed by default,
  no expiry" with an immediate revoke action, and the Chinese and English guides
  describe the new default and revocation steps.

- Review fixes (2026-12-10):
  - Settings states (`PhoneLinkPlugin.kt`, `StandingGrant.kt`,
    `StandingGrantDevice.kt`, `phone_link.dart`, `phone_link_settings.dart`,
    `app/lib/l10n/parts/phone_link_{zh,en}.arb`): `standingStatus` and
    `standingChanged` keep `active` and `noExpiry` and add `paused`,
    `notificationsOff`, `revoked`, `expired` and `expiresAt`. Settings tells
    apart the default grant, a timed grant with its end time, a paused link with
    a **Resume** button that uses the notification's resume path, notifications
    off with a **Turn on notifications** button, and revoked or expired grants.
  - Timed grant expiry (`StandingGrant.kt`, `StandingGrantDevice.kt`): a timed
    grant saved before Phase 11 (no `revoked` key; kept as `legacyTimed`)
    returns to the default non-expiring grant at its deadline, keeping a saved
    pause. A 1, 7 or 30 day grant chosen in settings is saved as `expired` at its
    deadline and stays off until the owner turns it on again. The notification's
    delete intent now carries the timed deadline, so the system removing a
    timed notification at its deadline is treated as expiry; a swipe, the
    notification's revoke action and the phone stop button still revoke.
  - Overlay badge (`app/android/.../phone/a11y/ControlOverlay.kt`,
    `PhoneControl.kt`): the "long-term authorization" badge shows only for tasks
    admitted from the Hong Kong phone link, not for on-device engine tasks.
  - Guides (`docs/guide/{zh,en}/04-phone-control.md`, `04a-standing-grant.md`
    and the synced `app/assets/skills/dsh-go-guide/` copies): notifications are
    required for the default grant, swiping the notification revokes, how to
    resume after a pause, and what happens when a timed grant ends.

No server code, pairing token handshake, SSH host fingerprint pinning, loopback
binding, `SafetyRules.FIXED_DENY_PACKAGES`, password/code field refusal,
sensitive-word confirmation, package name, signing, update address or key, or
local-engine authorization logic changed in this phase.

## Release build: retained Ubuntu packages (2026-12-10)

- `.github/workflows/release.yml`: before `runtime/build-runtime.sh`, a step
  seeds `runtime/.cache/ubuntu/debs/` with the packages pinned in
  `runtime/locks/ubuntu-noble-arm64.json`, read from the
  `runtime-inputs-noble` prerelease of this repository, where each file is
  named `sha256-<hash>`. Each seeded file is checked against the lock's sha256
  before it is kept, and `build-runtime.sh` checks it again before use. A file
  missing from the store falls back to the normal mirror and Launchpad path.
  The v1.4.7 tag build failed three times because 18 of the 27 pinned noble
  packages had left the mirrors and Launchpad answered GitHub runners with
  502/503.
- `runtime/locks/ubuntu-noble-arm64.json`: re-resolved the way
  `UPDATE_DEB_LOCK=1` does (Ubuntu Base keyring, gpgv-checked InRelease of
  noble, noble-updates and noble-security, Packages.xz hash, then
  `rtbuild.py resolve-debs`). Same 27 packages; 19 move to their current noble
  security or stable updates (ca-certificates, git, git-man, libbrotli1,
  libexpat1, the four krb5 libraries, libnghttp2-14, the perl packages,
  libsasl2, libssh-4, openssl, tzdata). The amd64 lock is unchanged.
  `runtimeVersion` changes with it, so an installed phone replaces only the
  app-owned engine paths on upgrade; its Linux system and home are kept.

`build-runtime.sh`, the signing and update steps, and the update address and
key are unchanged.

## Phase 12: allow-listed base upgrades from v1.4.6 and earlier (AGPL-3.0 section 5(a) notice)

This phase (2026-12-10) unblocks engine-only upgrades on phones that installed
v1.4.6 or earlier before v1.4.8 refreshed `runtime/locks/ubuntu-noble-arm64.json`.
The source files carry the changes in git history on the
`phase12/upgrade-from-v146` branch.

- Checked-in allow-list (`runtime/locks/upgrade-from.json`,
  `runtime/lib/rtbuild.py`, `runtime/build-runtime.sh`): records previous
  published base identities per ABI and `ubuntuVersion` (starting with the
  published arm64-v8a `baseId` shared by v1.0.0 through v1.4.6, read directly
  from the published release APKs). `rtbuild.py assemble` strictly validates
  the file and writes the matching `acceptsBaseIds` list into `upgrade` in both
  `etc/dsh-app/runtime.json` and `build-report.json` (and therefore
  `assets/runtime/manifest.json`), failing the build on any malformed entry.
  `build-runtime.sh` hashes `runtime/locks/upgrade-from.json` into
  `runtimeVersion` and passes `--upgrade-from` explicitly.
- Android upgrade compatibility (`app/android/.../runtime/EngineUpgrade.kt`,
  `RuntimeUpgradeCompatibility.kt`): `EngineUpgradeSpec` validates and compares
  `acceptsBaseIds` between `manifest.json` and the staged
  `etc/dsh-app/runtime.json` (any mismatch or malformed list blocks with
  `runtime_upgrade_blocked:manifest`). When an installed system's `baseId`
  differs from the new engine's `baseId`, it is allowed only if listed in
  `acceptsBaseIds` and `abi`, `os-release` (`ID`/`VERSION_ID`),
  `ubuntuVersion`, and Python (`python3Sha256` or `samePython`) all match;
  otherwise it still blocks with `runtime_upgrade_blocked:base`. Only
  `ENGINE_PATHS` are replaced; `/usr`, dpkg, Python/pip packages, and `/root`
  stay untouched.

No Phase 11 safety code (`SafetyRules.FIXED_DENY_PACKAGES`, password/OTP field
refusal, sensitive-word confirmation, pairing token, SSH host key pinning,
loopback binding), signing, update feed, or release workflow changed in this
phase.

## Release build: Flutter engine artifacts from Flutter storage only (2026-12-10)

- Android build (`app/android/build.gradle.kts`): the `io.flutter` group is
  resolved only from Flutter's storage (`$FLUTTER_STORAGE_BASE_URL`, default
  `https://storage.googleapis.com`, path `download.flutter.io`) through
  `exclusiveContent`. Gradle no longer asks Google Maven, Maven Central, JitPack or the
  optional Aliyun mirrors for
  engine artifacts, so a 429 from Maven Central cannot fail the release build
  before the Flutter repository is reached. No other dependency source changed.

## Phase 13: setup-failure update entry and reliable phone-link resume (AGPL-3.0 section 5(a) notice)

This phase (2026-12-10) gives users stuck on the runtime-install failure screen a direct way to
check for updates and fixes silent resume failures when the Hong Kong phone link is paused. The
source files carry the changes in git history on the `phase13/update-entry-and-resume` branch.

- Setup failure update entry (`app/lib/ui/onboarding/runtime_setup_page.dart`,
  `app/lib/ui/onboarding/setup_progress.dart`): adds a "检查更新" / "Check for updates" button
  (`l10n.updateCheck`) to both the full-screen setup failure view and the setup-status failure
  sheet (`_FailedActions`), wired to the existing `checkForUpdates(context, ref)` flow. The action
  is hidden on iOS, when no signed update feed is configured, or while updates are not checkable;
  existing buttons keep their behaviour.
- Phone-link standing-grant resume (`app/android/.../phone/StandingGrant.kt`,
  `StandingGrantDevice.kt`, `PhoneLinkPlugin.kt`,
  `app/android/.../res/values*/standing_grant_strings.xml`,
  `app/lib/phone/link/phone_link.dart`, `app/lib/ui/phone/phone_link_settings.dart`,
  `app/lib/l10n/parts/phone_link_{zh,en}.arb`): extracts `StandingGrantResumeController` so an
  owner-initiated resume on the phone (from either the ongoing notification action or Settings)
  persists `StandingGrant.setPaused(false)` directly before unpausing any tracked task instead of
  returning early on `pauseTask(...)`. Every failed resume now returns a structured reason
  (`locked`, `save_failed`, `notifications_off`, `not_active`) and reports it to the user via a
  SnackBar in Settings or a Toast and notification message from the notification action, rather
  than failing silently. Resuming remains strictly owner-only on the phone; remote sessions cannot
  lift a pause.

No built-in deny list (`SafetyRules.FIXED_DENY_PACKAGES`), password/OTP field refusal,
sensitive-word confirmation, pairing token handshake, SSH host key pinning, loopback-only binding,
locked/screen-off refusal of AI sessions, `runtime/locks/upgrade-from.json`, upgrade compatibility
checks, signing, or update feed changed in this phase.

Follow-up after independent review (same phase): the notification's resume action requires an
unlock on Android 12+, so its broadcast can arrive while the keyguard is still going away and the
phone still reports locked. On Android 12+ only, `StandingGrantResumeController.resumeFromOwnerWhenUnlocked`
repeats the owner resume after 0.3, 0.5, 0.7, 1.0 and 1.5 s (inside the receiver's `goAsync`
window) while the phone reports locked, and reports one final outcome. Older Android versions send
the action without an unlock, so they keep the single attempt: a tap on a locked phone is refused
and is not completed by a later unlock. A pause is still never cleared while locked.
The notification drops a stale "unlock first" line once the phone is unlocked, and Settings no longer
reports a resume that worked as failed when the status reload after it throws.

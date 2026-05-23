# ScriptureBlocker

An iOS app that blocks distracting apps and gates them behind typing a Bible verse or walking N steps. Built on Apple's Screen Time / Family Controls API.

## What it does

- Pick apps to block via Apple's system app picker (Instagram, TikTok, Safari, whatever).
- Two ways to trigger blocks:
  - **Schedules** — recurring time windows (e.g. 9am–5pm weekdays).
  - **Focus sessions** — quick "block X for 30 min" timer.
- Three friction options for unlocking, configurable per schedule/session:
  - **Type a verse** — must reproduce a verse (fuzzy match, ≥95% similarity).
  - **Walk N steps** — uses CoreMotion's pedometer.
  - **Either** — choose at unlock time.
- Optional timed delay (0/15/30/60s) and daily unlock cap per app.
- User-editable verse list with ~30 bundled defaults.

## Repo layout

```
ScriptureBlocker/         Main app (SwiftUI)
ShieldConfig/             Customizes the system "block" screen
ShieldAction/             Handles taps on the block screen
DeviceActivityMonitor/    Wakes on schedule boundaries to apply/clear shields
Shared/                   Models + helpers shared by every target
project.yml               XcodeGen spec (run `xcodegen` on macOS to produce .xcodeproj)
```

## How to build it (on your Mac)

1. Install **XcodeGen** (one-time):
   ```sh
   brew install xcodegen
   ```
2. Generate the Xcode project:
   ```sh
   cd ScriptureBlocker-repo-root
   xcodegen
   ```
   This creates `ScriptureBlocker.xcodeproj` with all four targets wired up.
3. Open the project in Xcode and, for each of the four targets:
   - Signing & Capabilities → select your **team** (your Apple Developer account).
   - Verify **Family Controls** capability is on (already in entitlements).
   - Verify **App Groups** is on with `group.com.scriptureblocker.shared` (already in entitlements).
   - Bundle IDs may need to be adjusted to match your team's prefix — change them everywhere consistently in `project.yml` if so, then re-run `xcodegen`.
4. Plug in your iPhone, select it as the run destination.
5. Build & run on the device. (The Simulator won't work — Family Controls is device-only.)

> **Don't have XcodeGen?** You can also create the targets manually in Xcode: one App, three App Extensions (Shield Configuration, Shield Action, Device Activity Monitor). Drag the source folders in, set the same entitlements/Info.plists. XcodeGen is just the fast path.

## First-run checklist on the device

1. Open the app → tap **Enable Screen Time access** → iOS shows the system consent sheet → tap Allow.
2. Schedules tab → **+** → name it, set days/times, **Choose apps to block** (Apple's picker), pick a friction policy, save.
3. Open a blocked app within the window → you should see the custom shield with a verse preview and an "Unlock with a verse" button.
4. Tap unlock → ScriptureBlocker opens → type the verse (or walk the steps) → blocked app reopens for the release window (default 5 min).

## Known limitations / things to verify on first run

- `DeviceActivityMonitor` scheduling can lag up to ~15 minutes around interval boundaries — for testing, use a window starting "now" and also re-launch the main app to force an immediate apply.
- Step counting requires the user to grant the Motion & Fitness permission prompt the first time you use a `walk` policy.
- Opening the main app from the shield action uses the responder-chain trick to invoke `UIApplication.open`; if Apple changes this between iOS versions, the fallback is to set a flag in App Group + show a notification.
- Family Controls authorization is per-device (and per-Apple-ID for child accounts). Adult/personal account uses `.individual`.

## Architecture (quick)

- Main app owns the UI + writes shield state via `ManagedSettingsStore` named per-schedule and `quick_session`.
- `DeviceActivityMonitor` extension is invoked by the OS on interval boundaries; reads shared state from the App Group and applies/clears the same stores. Also handles "release expired" events.
- `ShieldConfiguration` extension renders the block screen (verse preview).
- `ShieldAction` extension opens the main app via a `scriptureblocker://unlock?store=…&token=…` deep link when the user taps the primary button.
- All four targets share the App Group `group.com.scriptureblocker.shared` for `UserDefaults` keys (schedules, ledger, quick session) and the verses + releases JSON files.

## License

Personal use. Not yet App Store distributable — that requires Apple's approval of the Family Controls entitlement.

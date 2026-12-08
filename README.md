# Mu 無

A dumb phone for your iPhone, in the spirit of the Light Phone. Your home screen becomes a list of words — Phone, Messages, Alarm, Notes, Music, Directions, Camera — and everything else stays locked until you use a physical key.

## How it works

- **Home widget.** A large widget shows the clock and the tools list as plain text. Put it alone on your home screen with Mu in the dock and a plain wallpaper.
- **Dumb mode.** "Go dumb" shields the apps, categories and websites you choose (Screen Time API).
- **Keys.** Dumb mode only switches off with a key:
  - an **NFC tag** (any blank NTAG sticker, fob or card; Mu stores its serial number), or
  - a **printed QR card** Mu makes for you. Cards can carry a rule, like "works after 6 PM".
- **Strict mode.** An optional 5/10/30-minute wait after using a key.
- **Lost key.** A 30-minute wait unlocks without a key, so you can never get stuck.
- **Shortcuts.** "Go dumb" is available to Shortcuts (e.g. an NFC automation on your key, or bedtime). There is no shortcut to switch it off.

## Build

- SwiftUI app + WidgetKit widget + Screen Time shield extension, generated with XcodeGen (`project.yml`). iOS 17+.
- Every push to `main` compiles the app on GitHub Actions, including app blocking.
- A commit message containing `[testflight]`, or running the workflow by hand, uploads to TestFlight when these repository secrets exist: `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_PRIVATE_KEY`, `APPLE_TEAM_ID`, plus `MU_FONT_KEY` for the licensed fonts.
- **App blocking** needs Apple's approval of the Family Controls (Distribution) entitlement. Until then, TestFlight builds leave it out. Once approved, set the repository variable `MU_BLOCKING` to `true` (`scripts/enable_blocking.py` adds the shield extension and entitlement).
- Fonts (Magmatic, TayKari, TAYBirdie) are licensed and kept encrypted in `fonts.enc`; they are decrypted only during the build. The Magmatic files are Occupant's trial versions — swap in the purchased ones before release.

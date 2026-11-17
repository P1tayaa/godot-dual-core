# How far Godot goes on Android and iOS

Notes from a brainstorm (2026-11-17), written from memory and not checked against the current docs yet. Check each
point before building on it.

## The pattern

Godot draws the screens and runs the game. Anything else the system offers goes through a **plugin**:

| Layer | Who does it |
|---|---|
| Screens, UI, game logic, saves | GDScript |
| Normal permissions, vibration, sensors, network | Godot itself (export preset, `OS`, `Input`) |
| Special permissions, background services, widgets, other apps' data, a second display | an Android plugin (Kotlin, built as an AAR) |
| Work while the app is closed | Kotlin only: the Godot engine is not running then |
| The same on iOS | an iOS plugin (Swift / Objective-C) |

GDScript calls a plugin through `Engine.get_singleton("Name").call(...)` and gets signals back. The addon's
`DualScreenPlugin.kt` (second display) is an example. In C terms: Godot is the game loop and renderer, a plugin is a
library linked in to reach the OS.

Costs compared with a native app: the APK starts around 30 MB, cold start takes a second or two, the UI does not look
like Android's own widgets.

**Rule of thumb:** Godot is worth it when the app is mostly a game-like screen. A utility whose value is in background
services and system integration is simpler as a plain Android (Kotlin) project.

## Permissions on Android

- The Android export preset has a checkbox per normal permission, plus a list for custom ones (Table Link turns on
  `INTERNET`, `ACCESS_NETWORK_STATE`, `ACCESS_WIFI_STATE` this way).
- Dangerous permissions (camera, location...) are asked at runtime with `OS.request_permissions()`.
- **Special permissions** cannot be ticked or asked in a pop-up. The user switches them on in a Settings screen, and
  the code that uses them is Kotlin:

| Permission | Gives | Granted in |
|---|---|---|
| `PACKAGE_USAGE_STATS` (`UsageStatsManager`) | time spent in each app per day | Settings > Usage access |
| Accessibility service | which app is in front, events in other apps | Settings > Accessibility |
| `SYSTEM_ALERT_WINDOW` | draw over other apps | Settings > Display over other apps |
| Foreground service | keep running in the background (with a permanent notification) | normal permission |

## Idea parked: quest gate (an app blocker)

Games and social apps stay locked until the day's quests are done: a box ticked by hand, 20 minutes in Duolingo, 20
Anki cards. Like ScreenZen, one sec or Opal.

- Time in another app: `UsageStatsManager`. Noticing a locked app opening: an accessibility service. Blocking: an
  overlay, or sending the user to the quest screen.
- AnkiDroid has a public API (a content provider with its own permission), so "cards reviewed today" is possible
  instead of time. Duolingo has no API: time only.
- The blocking must work while the app is closed, so the core is a Kotlin service. Godot would only be the front end.
- Google Play restricts accessibility services and asks for a declaration; sideloading has no hurdle.
- iOS: the Screen Time API (FamilyControls, DeviceActivity, ManagedSettings) can block apps and fire "selected apps
  used for 20 minutes", but needs an entitlement Apple must approve, Swift app extensions and a paid account. Other
  apps' data (Anki) is not reachable.

**Decision:** parked. It is a background-service app, so a plain Android project fits it better than Godot.

## Home screen widgets

- Godot cannot run inside a widget: the launcher draws widgets from a few view types (text, images, buttons, lists),
  without OpenGL.
- What works: the widget is Kotlin in the plugin (`AppWidgetProvider` and its XML files, or Jetpack Glance). The game
  sends it data, or a picture it rendered (`viewport.get_texture().get_image()`, saved as PNG). That gives custom
  pixel-art widgets in the game's look.
- When the game is closed, Kotlin updates the widget alone (text, switching between pre-made pictures). Updates at most
  every 30 minutes unless something pushes them (WorkManager, a service). No real animation.
- Tapping opens the app (possibly on a given scene through an intent extra) or runs a Kotlin action without opening it.
- iOS: WidgetKit, SwiftUI only, as an app extension. Godot can only supply pictures or data.

The first widget experiment is planned in [GAME_IDEAS.md](GAME_IDEAS.md#home-screen-widgets-experiment).

## iOS export

- Godot exports an **Xcode project**. Building and signing it needs **Xcode, so a Mac** (or a cloud Mac, such as a
  GitHub Actions macOS runner with fastlane for TestFlight).
- A free Apple ID installs on your own iPhone; the app expires after 7 days. TestFlight, the App Store and apps that
  don't expire need the paid developer account (99 USD a year).
- What carries over: GDScript, scenes, touch, gyroscope (`Input.get_gyroscope()`), gamepads. What doesn't: Android
  plugins (rewrite them for iOS) and anything dual-screen.

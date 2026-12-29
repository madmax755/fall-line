# Fall Line

Flutter app (Dart package `skitracker`, UI imports `package:material_ui/material_ui.dart`)
plus a small Node friend server in `server/` (one file, no npm dependencies).
README.md describes the app; docs/detection.md how runs and lifts are found.

## Toolchain

- **Local T3 host:** Flutter 3.50.4 (`~/sdks/flutter`), JDK 21 (`~/sdks/java`), and Android SDK (`~/sdks/android`). If `java`, `ANDROID_HOME`, or `flutter` are missing from `PATH`, run `source ~/sdks/env.sh`.
- **Cloud environment:** Flutter 3.50.2 is on `PATH` (`/opt/flutter`). If `flutter` is missing there:
  `git clone --depth 1 --branch 3.50.2 https://github.com/flutter/flutter.git /opt/flutter`
  and add `/opt/flutter/bin` to `PATH`.
- **Signed phone builds:** Xcode is unavailable on Linux, and official signed Android/iOS releases are built by the GitHub **Build** workflow (started by hand by the owner). Local debug/test checks are fine; do not try to sign release builds locally.

## Commands

| What | Command |
|---|---|
| Analyze | `flutter analyze` |
| All app tests (about 4 min) | `flutter test` |
| One file | `flutter test test/<file>_test.dart` |
| Server tests | `node --test server/test/*.test.js` |
| Render screens to PNG | `tool/shots.sh <out-dir> [test/shots/<file>]` |
| Inspect a recording | `dart run tool/analyze_gpx.dart <file.gpx>` |

Screens are checked by rendering them (`test/shots/`, helpers in
`test/shots/support.dart`): these tests are skipped unless `SHOT_DIR` is set,
which `tool/shots.sh` does. Look at the PNG before calling a UI change done.

## Rules that have cost time before

- Real recorded days live on users' phones. Never change storage keys or file
  formats incompatibly; only add. Stored days are raw fixes and their
  summaries are recomputed when `lib/core/analysis_version.dart` is bumped:
  bump it whenever classification or statistics change.
- Old app versions are on friends' phones: server changes must be additive.
  New abilities are announced in `FEATURES` in `server/server.js`.
- Leave `android/` and `ios/` alone unless the task needs them.
- No secrets, tokens or client ids in the repo. Recordings (GPX) from users
  are private: never add one to the repo without being asked.
- Tests never touch the network: Overpass, the friend server and tiles are
  faked.

## Getting work to users

- Work on the branch the session names (in a dedicated git worktree). A green **Tests** run on a
  `claude/**` branch merges it into `main` through a pull request the
  workflow opens itself, and deploys the server if `server/` changed.
- That merge is skipped, not forced, when the branch conflicts with `main`.
  "Pushed" is not "on main": after pushing, check
  `git merge-base --is-ancestor HEAD origin/main` once Tests is green, and
  merge `origin/main` into the branch if it has moved.
- A phone build needs the owner to run Actions → Build on `main`.

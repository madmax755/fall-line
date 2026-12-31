# App Store Connect forms

iOS is live on the App Store (`https://apps.apple.com/app/id6847429282`). Keep these answers in sync
when submitting updates; lines marked `OWNER:` are facts or decisions only the account holder can
confirm before submitting an update that enables optional accounts or changes store declarations.

## App Privacy ("nutrition label")

Data collected: **Yes.** Tracking: **No.**

| Data type | Linked to the user | Purpose |
|---|---|---|
| Contact Info: Email Address | Yes (only with an account: it is the sign-in) | App Functionality |
| Precise Location | Yes (with an account, the full recorded track of each ski day is stored against it. In a friend group without an account it is not linked: a group code and a chosen name) | App Functionality |
| Coarse Location | No | App Functionality |
| Name | No (the name chosen for a group; groups do not use the account) | App Functionality |
| Other User Content (status messages, meet-up points) | No | App Functionality |
| Health & Fitness: Health | Not collected (heart rate stays on the device and is not included in account backups; it leaves the phone only inside a day the user uploads to Strava) | — |
| Health & Fitness: Fitness | OWNER: decide, see below | App Functionality |

Apple's label has one answer per data type, so a type that is linked to the user in any case is
answered Yes. None of it is used for tracking: nothing is combined with data from other companies,
and there is no advertising and no analytics.

Workouts and distance written to Apple Health stay on the device. Heart rate read from it is not
part of an account backup and leaves the device only inside a day the user chooses to upload to
Strava.

OWNER: Fitness. The answer so far was "not collected". A backed-up ski day is a record of exercise
held on the server, so "collected, linked, App Functionality" is the cautious answer; leaving it out
treats the day as location only.

Heart rate / HealthKit: heart rate is **not** included in account backups (`lib/core/gpx.dart` and
`lib/services/account_service.dart` omit heart rate; only user-initiated Strava export in
`lib/core/strava_file.dart` includes it), so HealthKit data is not collected on Fall Line's servers.

The device label stored with each sign-in is only the word "Android" or "iPhone" (`lib/services/app.dart`),
not an identifier of the device, so "Identifiers: Device ID" is not collected.

## Account deletion

Apple requires an app that lets users create an account to let them delete it from inside the app.
"Delete account" in the app does that: it removes the account, its email address and every
backed-up day from the server at once. The days on the phone stay.

In the app it is under Settings → Account (shown when signed in) → Delete account, with a question to
confirm. Say so in the review notes.

## Capabilities and purpose strings
HealthKit (read heart rate; write workouts and distance), background mode "Location updates", and
In-App Purchase. The purpose strings are in `ios/Runner/Info.plist`; read them once on a device for sense.

OWNER: create three consumable products in App Store Connect, ids `tip_small`, `tip_medium` and
`tip_large` (about £2, £5 and £10). Enable the In-App Purchase capability on the App ID. Until those
products are approved the app shows that tips are unavailable; nothing else changes.

## Review notes (paste into "Notes")

Fall Line: Ski Tracker records a ski day by GPS and tells runs from lifts.

- No account or login is needed. An account is optional and only backs up recorded days to the
  app's server: sign in with an email address and the six-digit code sent to it, no password. With
  an account, each finished ski day is uploaded and comes back on a new phone. "Delete account" in
  the app removes the account and everything stored for it at once.
- Background location: recording continues with the screen off for the whole day; this is the core
  feature. Start it with the START button on the Track tab; an explanation of location use is shown
  before the system prompt.
- HealthKit: heart rate is read to show it along recorded runs; each ski day is written as a workout.
  Heart rate is not included in account backups and leaves the device only inside a day the user
  taps Upload on to send to Strava. It is never used for advertising. Switch: Settings → Health.
- Friends (optional): Friends tab → Join with a code → `4XXD-1VFT` shows a demo group.
- Away from a ski area the map shows no pistes; to see them, open Map and move to Val Thorens,
  France (45.297, 6.580), or use Settings → Map → Offline maps.
- Live lift status covers the Three Valleys (France) only and is labelled unofficial.
- Optional tips: Settings → About → Support Fall Line. Three consumable products (`tip_small`,
  `tip_medium`, `tip_large`). A tip unlocks nothing. There is no external payment link.

OWNER (not for pasting): App Review normally wants a way into anything behind a sign-in. There is
no password to give them. Either say in the notes that any email address works and the code arrives
by email (the server must be sending codes during review), or give a reviewer address and code if
the server offers one.

OWNER (not for pasting): if accounts are still switched off on the default server during review, the
app shows no account feature. Say so in the notes, or switch them on first.

## Age rating
4+ (no objectionable content). "Unrestricted web access": No.

## Export compliance
Uses only standard HTTPS: exempt (`ITSAppUsesNonExemptEncryption = NO`).

# Publishing checklist

What is ready in the repository, and what only the account holder can do. Text marked
`[LIKE THIS]` needs filling in. Lines marked `OWNER:` in the two forms files are facts or decisions
only you have.

## Ready in the repository

- **Play app bundle.** The Android build job produces `ski-tracker-<version>.aab` (artifact
  `ski-tracker-play-bundle`) when the upload key secrets are present. Upload that to Play Console.
- **Location disclosure.** Before the system is first asked for location (and before "Allow all the
  time"), the app shows what is collected, that it continues with the app closed, and who sees it.
  This is the "prominent disclosure" Google asks for; show it in the declaration video. With an
  account the recorded track is also stored on the server; check that the disclosure and "What
  leaves this phone" say so before recording the video.
- **Optional account and backup.** Sign-in by email address and a one-time code, no password. A
  signed-in phone uploads each finished ski day to the server; "Delete account" in the app removes
  the account and every stored day. It only appears when the server has accounts switched on. The
  privacy policy, the listing and the forms describe it.
- **Privacy policy text:** [`../privacy-policy.md`](../privacy-policy.md). It must be reachable at a
  public URL (see below).
- **Store listing text:** [`listing.md`](listing.md).
- **Form answers:** [`google-play-forms.md`](google-play-forms.md) and
  [`apple-app-store-forms.md`](apple-app-store-forms.md).
- In the app, Settings → "What leaves this phone" lists every server and what it is told.

- **Reviewer demo group.** Join code `4XXD-1VFT` (invite: https://falllineapp.co.uk/j/4XXD-1VFT),
  group name "Review demo", members Max, Alex, Sam and Jules around Les Menuires. Positions go stale
  after 2 hours and the group itself after 14 days without activity; re-seed if a review is later.
- **Store assets** (icon, feature graphic, screenshots): [`assets/`](assets/) and
  `/workspace/ski-tracker-dist/store/` on the build machine.


## Only you can do

1. **Privacy policy.** Hosted at https://falllineapp.co.uk/privacy/ (contact:
   support@falllineapp.co.uk). The Markdown source is [`../privacy-policy.md`](../privacy-policy.md);
   the public page is [`../privacy/index.html`](../privacy/index.html), published with
   `tool/publish-privacy.sh`.
2. **Google Play:** [public listing](https://play.google.com/store/apps/details?id=com.maxkendall.skitracker).
   Keep the forms in `google-play-forms.md` current for releases and when enabling optional accounts.
3. **Apple:** live on the App Store (`https://apps.apple.com/app/id6847429282`). Keep the App Privacy
   answers and review notes in `apple-app-store-forms.md` in sync with app updates (for example,
   when optional accounts are enabled on the default server).
4. **Screenshots and icon** in the sizes each store asks for.
5. **Permissions you rely on from others** (kept as they are at your decision): live lift status is
   read from the Three Valleys website, which can be cut off or objected to once the app is public.
   Map tiles no longer depend on anybody's permission: they are drawn on our own server from
   OpenStreetMap data (see `server/tiles/README.md`).
6. **The friend server** must stay up and reachable for reviewers; give them a group code in the
   review notes.
7. **Accounts.** Choose the email provider that sends the sign-in codes and switch accounts on on
   the server; without that the app shows no account feature. Republish the privacy page
   (`tool/publish-privacy.sh`) whenever `docs/privacy-policy.md` or `docs/privacy/index.html`
   changes. Settle the remaining `OWNER:` lines in the forms files before submitting an update
   with accounts enabled: confirm the account-deletion anchor
   (`https://falllineapp.co.uk/privacy/#deleting-your-data`) is live, decide how reviewers sign in
   when the code goes by email, and confirm the Fitness answer (heart rate is excluded from account
   backups and only leaves the device on user-initiated Strava upload). The server must be sending
   codes while the app is in review.

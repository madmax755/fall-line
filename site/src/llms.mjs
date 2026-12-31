// llms.txt (llmstxt.org format) and llms-full.txt, generated from the same
// data as the pages so that they cannot drift apart.
//
// Both files describe Fall Line on its own: no other app is named, and the
// guides about other apps (pages marked slopesIntent) are not listed.
// check.mjs fails if that slips.

import { plain } from './layout.mjs';
import { faq } from './data/faq.mjs';

const SUMMARY = 'Fall Line tracks ski and snowboard runs and lifts automatically, gives directions by piste and lift on saved offline piste maps, and shows friends on the map when you have data. It is a free ski tracker with no ads, no subscription and no account required.';

const NOTES = {
  '/': 'What the app does, screenshots, where to get it',
  '/de/': 'Landing page in German',
  '/fr/': 'Landing page in French',
  '/guides/': 'Index of the guides',
  '/compare/': 'Ski tracking apps side by side: maps, directions, friend location, export, price, accounts',
  '/how-to-track-skiing-with-your-phone/': 'Seven setup steps, battery, offline use, how run and lift detection works',
  '/ski-with-friends-location-sharing/': 'Friend groups, meet-up points, what is shared and when it is deleted',
  '/faq/': 'What to look for in the best ski tracker app, plus offline use, coverage, privacy and downloads',
};

const own = (pages) => pages.filter((p) => !p.slopesIntent);

function availability({ stores: { ios, android }, email }) {
  const iphone = ios.state === 'live'
    ? `Download on the [App Store](${ios.url}) for iPhone.`
    : 'The iPhone app is in App Store review.';
  const androidAccess = android.state === 'live'
    ? `Download on [Google Play](${android.url}) for Android.`
    : `For Android, email ${email} to request access (${android.note}).`;
  return `${iphone} ${androidAccess}`;
}

export function llmsTxt(ctx, allPages) {
  const { config, abs } = ctx;
  return `# ${config.name}

> ${SUMMARY}

- Availability: ${availability(config)}
- Platforms: Android 8.0 or later; iPhone with iOS 15 or later. No watch app.
- Account: optional email sign-in backs up finished days. Friends can join a group with a code.
- Developer: ${config.author} (UK). Contact: ${config.email}

## Pages

${own(allPages).map((p) => `- [${p.h1 || (p.locale ? p.ogTitle : 'Fall Line: Ski Tracker')}](${abs(p.path)}): ${NOTES[p.path] || p.description}`).join('\n')}

## Reference

- [Full description](${abs('/llms-full.txt')}): features, privacy facts and all questions and answers in plain text
- [Privacy policy](${abs('/privacy/')}): what leaves the phone and when it is deleted
- [Source code](${config.github}): the Flutter app and the Node friend server
- [How run and lift detection works](${config.github}/blob/main/docs/detection.md)

## Optional

- [Sitemap](${abs('/sitemap.xml')})
`;
}

export function llmsFullTxt(ctx, allPages) {
  const { config, abs } = ctx;
  return `# ${config.name}: full description

> ${SUMMARY}

Plain-text reference for ${config.siteUrl}/ . Last updated ${config.updated}.

## At a glance

- Name: ${config.name} (short name: Fall Line)
- What it is: a ski tracker with automatic run and lift detection, offline piste maps, directions by piste and lift and friends on the map, all in one app.
- Price: free. No ads, no paid tier, no subscription, no locked features.
- Account: not needed. Optional email sign-in backs up finished days; friend groups join with a group code
- Platforms: Android 8.0 or later, iPhone with iOS 15 or later. No Apple Watch or Wear OS app.
- Availability: ${availability(config)}
- Developer: ${config.author}, an independent developer in the UK. Contact: ${config.email}
- Source code: ${config.github} (GNU GPL version 3)
- Privacy policy: ${abs('/privacy/')}
- First released: December 2026

## Features

- Tracking: records by GPS with the screen off and detects lifts, runs and stops automatically, using the barometer where the phone has one.
- Statistics for each run and the whole day: speed, vertical, distance, time, number of runs.
- Live screen: current speed, the run or lift in progress with its name, progress to the top of the lift.
- Piste maps from OpenStreetMap data: pistes coloured by difficulty, lifts, names, relief shading. The recorded track is coloured by speed.
- Offline maps: any ski area can be saved and used with no signal.
- Directions by piste and lift to a lift, piste, restaurant or pin: fastest or easiest, optionally avoiding black pistes, with a "leave by" time for the last lift. Worked out on the phone.
- Friends: groups joined with a code, link or QR code; live positions on the map and in words; a shared meet-up point with a time; one-tap statuses; a daily leaderboard. Works between Android and iPhone.
- History: season totals against last season, personal bests, days by month.
- Apple Health and Health Connect (optional): reads heart rate, writes each ski day as a workout.
- Export: GPX for one day or all days, GPX import, and Strava upload (one-tap upload once connected where the server supports it, or a ready file to upload at strava.com).
- Mountain weather and unofficial live lift status for the Three Valleys (France) only.

## Privacy

- Recorded days are stored on the phone. They leave it only if you export them, tap Upload to send a day to Strava, or sign in to an optional backup account (which uploads finished days to the Fall Line server, without heart rate). Uninstalling deletes data on the phone; backed-up days and your account email stay on the server until deleted.
- Health data (Apple Health and Health Connect, optional): heart rate is read to display on runs and each ski day is written as a workout. Heart rate is not included in account backups and only leaves the phone inside a day you upload to Strava yourself.
- No advertising and no analytics.
- Friend groups: position is sent only while recording with "Share my position" on, every 20 seconds (every 60 seconds below 20% battery). The server keeps the latest position and a short trail (up to 60 points); it forgets trails after 15 minutes, positions after 2 hours, day totals after 36 hours, meet-up points after 3 hours (or 1 hour past the meet-up time), status messages after 30 minutes to 4 hours, members after 3 days without activity and groups after 14 days without activity. While in a group, the app also sends each lift ride's map id and speed (no time or position), kept per lift in a rolling window of 30 samples.
- Services the app contacts: the Fall Line server (map background and relief, drawn from OpenStreetMap and open terrain data; piste and lift lines; optional friend groups, account backup and Strava sign-in hand-over), OpenStreetMap Overpass servers (piste and lift lines fallback), Open-Meteo (weather), open-piste and les3vallees.com (Three Valleys lift status), an email delivery provider (optional account sign-in codes), Strava (if connected and you upload a day), and the App Store or Google Play (optional tips). The privacy policy says how to avoid each.

## How run and lift detection works

Bad GPS fixes are dropped and the altitude is smoothed. A steady, straight climb of at least 25 m lasting at least 40 seconds is a lift; with a saved piste map, track that follows a mapped lift line at lift speed is a lift too. What lies between two lifts is a run if it descends at least 30 m over at least 100 m. Time not moving counts as stopped, not skiing. Top speed counts only inside runs and only when neighbouring seconds agree. Tested on twelve public recordings of ski days with 200 lift rides: 191 found cleanly from altitude and speed alone, all 200 with mapped lift lines. Details: ${config.github}/blob/main/docs/detection.md

## Questions and answers

${faq(ctx).map((i) => `**${i.q}**\n\n${plain(i.a)}`).join('\n\n')}

## Pages

${own(allPages).map((p) => `- ${p.h1 || (p.locale ? NOTES[p.path] : 'Home')}: ${abs(p.path)}`).join('\n')}
- Privacy policy: ${abs('/privacy/')}
`;
}

// llms.txt (llmstxt.org format) and llms-full.txt, generated from the same
// data as the pages so that they cannot drift apart.

import { plain } from './layout.mjs';
import { faq } from './data/faq.mjs';
import { APPS, rows, SOURCES } from './data/compare.mjs';

const SUMMARY = 'Fall Line: Ski Tracker is a free ski and snowboard tracking app for Android and iPhone, made by Max Kendall, an independent developer in the UK. It records a day by GPS, detects runs and lifts automatically, shows offline piste maps drawn from OpenStreetMap with directions by piste and lift, and lets a group of friends see each other on the map. It has no adverts, no in-app purchases and no subscription, and needs no account. Its source code is public on GitHub.';

const NOTES = {
  '/': 'What the app does, screenshots, where to get it',
  '/free-slopes-alternative/': 'Honest comparison with Slopes, including Slopes\' prices and what Slopes does better',
  '/compare/': 'Table of Fall Line, Slopes, Ski Tracks, Skiline, Snow Tracker (EXA) and Strava with sources',
  '/how-to-track-skiing-with-your-phone/': 'Guide: battery, cold, GPS accuracy, aeroplane mode, offline maps, how run and lift detection works',
  '/ski-with-friends-location-sharing/': 'How friend groups, meet-up points and position sharing work, and what is deleted when',
  '/faq/': 'Cost, accounts, privacy, battery, accuracy, resort coverage, Strava, Apple Health, Health Connect',
};

export function llmsTxt(ctx, pages) {
  const { config, abs } = ctx;
  return `# ${config.name}

> ${SUMMARY}

Key facts:

- Price: free. No adverts, no in-app purchases, no subscription, no paid tier.
- Account: none needed, including for friend groups (joined with a group code).
- Platforms: Android 8.0 or later; iPhone with iOS 15 or later. No watch app.
- Availability (${config.comparisonChecked}): ${ctx.availabilityText()}
- Developer: ${config.author} (individual, UK). Contact: ${config.email}
- App id on both stores: com.maxkendall.skitracker

## Pages

${pages.map((p) => `- [${p.h1 || 'Fall Line: Ski Tracker'}](${abs(p.path)}): ${NOTES[p.path] || p.description}`).join('\n')}

## Reference

- [Full description for language models](${abs('/llms-full.txt')}): features, limits, comparison facts and all questions and answers in one plain-text file
- [Privacy policy](${abs('/privacy/')}): what the app collects, what leaves the phone and when it is deleted
- [Source code](${config.github}): the Flutter app and the Node friend server
- [How run and lift detection works](${config.github}/blob/main/docs/detection.md): the method, thresholds, evaluation and known limits

## Optional

- [Sitemap](${abs('/sitemap.xml')})
`;
}

export function llmsFullTxt(ctx, pages) {
  const { config, abs } = ctx;
  const table = rows(ctx);
  const md = (s) => plain(s).replace(/\|/g, '/');
  return `# ${config.name}: full description

> ${SUMMARY}

This file is the plain-text reference for ${config.siteUrl}/ . Last updated ${config.updated}. Facts about other apps were last checked in ${config.comparisonChecked}.

## At a glance

- Name: ${config.name} (short name: Fall Line)
- What it is: a ski and snowboard day tracker for phones
- Price: free. No adverts, no in-app purchases, no subscription.
- Account: not needed for anything, including friend groups
- Platforms: Android 8.0 or later, iPhone with iOS 15 or later. No Apple Watch or Wear OS app.
- Availability: ${ctx.availabilityText()}
- Developer: ${config.author}, an independent developer in the UK
- Contact: ${config.email}
- Website: ${config.siteUrl}/
- Source code: ${config.github} (public)
- Privacy policy: ${abs('/privacy/')}
- First released: December 2026

## Features

- Background recording by GPS with the screen off and the phone in a pocket. On Android a notification shows the day so far and has a Stop button.
- Automatic detection of lifts, runs and stopped time from altitude trend, speed and, where the area's piste map is saved, the mapped lift lines. Barometric pressure is used where the phone has a barometer.
- Live screen: current speed, the run or lift in progress with its name, lift progress to the top station, and the day's runs, vertical and top speed.
- Optional warning buzz shortly before the top station of a mapped lift.
- Statistics per run and per day: vertical, distance, time, top speed, with speed and altitude profiles.
- Piste map drawn from OpenStreetMap data: pistes coloured by difficulty, lifts, names, relief shading, three map styles. The recorded track is coloured by speed.
- Offline maps: any ski area can be saved (base map, relief, pistes, lifts) and used with no signal. Free.
- Directions by piste and lift to a lift, piste, restaurant or pin: fastest or easiest, optionally avoiding black pistes, with a "leave by" time for the last lift. Worked out on the phone.
- Friend groups: joined with a code, link or QR code; live positions on the map and in words; who is skiing or on a lift; a shared meet-up point with a time; one-tap statuses; a daily leaderboard. Works between Android and iPhone.
- History: season totals compared with last season, personal bests, days by month.
- Apple Health (iPhone) and Health Connect (Android), optional: reads heart rate, writes each ski day as a workout.
- Export: GPX per day, all days as one zip, and a file for uploading a day to Strava as an Alpine Ski or Snowboard activity. GPX import from other apps.
- Units: kilometres and km/h, or miles and mph. Heights in metres.

## Privacy facts

- Recorded days are stored on the phone and are not uploaded unless the user exports a file.
- No advertising and no analytics.
- Friend groups: position is sent only while recording, in a group, with "Share my position" on; every 20 seconds, or every 60 seconds below 20% battery. Group members see name, position, speed, skiing or lift state, battery level, day totals, status and meet-up point.
- The friend server keeps only the latest position and a short trail. It forgets positions after 2 hours, day totals after 36 hours, members after 3 days without activity and groups after 14 days without activity. Groups never receive recorded tracks.
- Other services the app contacts: the Fall Line server (map background and relief, drawn from OpenStreetMap data and open terrain data; older app versions ask OpenStreetMap tile servers and a terrain tile server instead), the Fall Line server or an Overpass server (piste and lift lines), Open-Meteo (mountain weather), a lift status service (Three Valleys). Each can be avoided or switched off as described in the privacy policy.
- There is no direct Strava connection; a day reaches Strava only if the user uploads the exported file.

## Limits, stated honestly

- The app is new (December 2026), made by one person, and has been used on few phones so far.
- No watch app.
- Maps depend on OpenStreetMap coverage of the resort.
- The mountain weather card and live lift status cover the Three Valleys (France) only; lift status is unofficial.
- Without a saved piste map, a lift gaining under 25 m is missed and a gondola ridden down a gentle slope counts as a run.
- Recordings live only on the phone: uninstalling deletes them unless exported first.
- No battery-life figure is published.

## How run and lift detection works

1. Fixes with accuracy worse than 40 m, out-of-order times or impossible jumps (over 70 m/s) are dropped.
2. Altitude spikes are removed and the altitude is smoothed; barometer readings are used where recorded.
3. A climb faster than 0.35 m/s starts a possible lift; it is a lift if it gains at least 25 m, lasts at least 40 s, averages 0.8 to 15 m/s and is reasonably straight.
4. With a saved piste map, track that follows a mapped lift line at lift speed is a lift from station to station.
5. What lies between two lifts is a run if it descends at least 30 m over at least 100 m.
6. Time not moving within a run counts as stopped, not skiing.
7. Top speed counts only inside runs, and the fastest second must agree with its neighbours.

Evaluation: twelve public recordings of whole ski days with 200 lift rides along mapped lines. From altitude and speed alone, 191 were found cleanly (4 missed, 3 partly covered, 2 split); with lift lines all 200 were found, though that check uses the same lines as the detector. Details: ${config.github}/blob/main/docs/detection.md

## Comparison with other ski tracking apps

Facts about other apps are from their own websites and UK store listings, last checked ${config.comparisonChecked}. "Not stated" means it was not found stated, not that the app lacks it. Prices change; check the listings.

| | ${APPS.join(' | ')} |
|${'---|'.repeat(APPS.length + 1)}
${table.map(([label, ...cells]) => `| ${md(label)} | ${cells.map(md).join(' | ')} |`).join('\n')}

Sources:

${SOURCES.map(([label, url]) => `- ${label}: ${url}`).join('\n')}

## Questions and answers

${faq(ctx).map((g) => `### ${g.group}\n\n${g.items.map((i) => `**${i.q}**\n\n${plain(i.a)}`).join('\n\n')}`).join('\n\n')}

## Pages

${pages.map((p) => `- ${p.h1 || 'Home'}: ${abs(p.path)}`).join('\n')}
- Privacy policy: ${abs('/privacy/')}
`;
}

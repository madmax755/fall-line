import { articleNode } from '../layout.mjs';
import { byline, disclosure, fallLineStatus, faqNode, faqSection, related, sourcesSection, src } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is Fall Line better than Slopes?',
    `<p>Neither is better for everyone. Slopes is the more established app, with an Apple Watch app, curated resort maps, 3D replays and a direct Strava connection. Fall Line is new and smaller, and its case is that offline piste maps, directions and run-by-run statistics are free and that nothing needs an account.</p>`],
  ['Can I use Slopes and Fall Line at the same time?',
    `<p>Yes. Both record from the phone's GPS in the background, so they can run side by side for a day, at some cost in battery. It is a fair way to compare what each makes of the same runs.</p>`],
  ['Can I move my Slopes days into Fall Line?',
    `<p>Slopes can export recordings as GPX files, per its help pages, and Fall Line imports GPX files (History → Import GPX). Runs, lifts and totals are worked out afresh from the track, so they can differ a little from what Slopes showed.</p>`],
  ['Does Fall Line have an Apple Watch app like Slopes?',
    `<p>No. Fall Line runs on the phone only. It can read heart rate from Apple Health or Health Connect if you wear a watch that writes it there, and saves each ski day as a workout.</p>`],
];

const ROWS = [
  ['Platforms and devices'],
  ['iPhone', 'iOS 15 or later', 'iOS 18.0 or later, per the App Store'],
  ['Android', 'Android 8.0 or later', 'Yes; minimum version not stated on the pages we read'],
  ['Apple Watch', 'No', 'Yes (watchOS 11.0 or later)'],
  ['Wear OS', 'No', 'No app; Wear OS is not among the platforms on its website'],
  ['Track record', 'First released December 2026; one developer; few users so far', 'Developed for many years by Breakpoint Studio'],
  ['Recording'],
  ['Automatic lifts and runs, phone in pocket', 'Yes', 'Yes'],
  ['Day totals: vertical, distance, top speed, lift and run time', 'Free', 'Free'],
  ['Statistics for each run', 'Free', 'Plus'],
  ['Season history', 'Free; totals against last season, personal bests', 'Free; season and lifetime overviews'],
  ['Heart rate', 'From Apple Health or Health Connect', 'Apple Watch, Apple Health; Health Connect on Android'],
  ['3D or AR replays', 'No', 'Plus'],
  ['Maps and finding your way'],
  ['Piste map', 'Free; drawn from OpenStreetMap for any ski area mapped there', 'Plus; maps made by Slopes for “2000+ resorts”, in 2D and 3D'],
  ['Offline map', 'Free; save any area', 'Plus (resort maps); custom areas in Explore'],
  ['Directions by piste and lift', 'Free; worked out on the phone, fastest or easiest', 'Not stated. Explore has a route planner for drawing routes (marked iOS)'],
  ['Live lift and piste status', 'Unofficial lift status for the Three Valleys only', 'Plus; “at 60+ resorts”'],
  ['Friends'],
  ['Friends\' live location', 'Free; anyone with the group code', 'Free; opt-in, for Slopes friends recording at the same resort'],
  ['Shared meet-up point with a time', 'Yes', 'Not stated'],
  ['Leaderboards', 'Today\'s, within the group', 'Season-long, among friends, on 8 statistics'],
  ['Trip planning', 'No', 'Yes'],
  ['Data and privacy'],
  ['Account', 'None exists', 'Optional'],
  ['Adverts', 'None', 'None'],
  ['Where recordings live', 'On the phone only; no cloud copy', 'Not compared here; see its privacy pages'],
  ['Export', 'GPX, one day or all', 'GPX, KMZ and a backup file'],
  ['Strava', 'A file you upload yourself', 'Direct connection, automatic upload'],
  ['Source code', 'Public (GPL-3.0)', 'Not published, as far as we could find'],
  ['Cost'],
  ['Price', 'Free; nothing to buy', 'Free version; Plus £29.99 a year; Explore £79.99 a year; day pass £3.99 (UK)'],
];

export default {
  path: '/slopes-vs-fall-line/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes vs Fall Line',
  title: 'Slopes vs Fall Line: two ski trackers compared feature by feature',
  h1: 'Slopes vs Fall Line',
  description: 'Slopes and Fall Line head to head: platforms and watch support, recording, piste maps, directions, friends, privacy and cost, and who each ski tracker suits.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx) => {
    const { cta, figure } = ctx;
    return `
<article class="article">
<div class="narrow">
<h1>Slopes vs Fall Line</h1>
${byline(ctx)}
<p class="lead">Both apps record a ski or snowboard day from the phone in your pocket and tell lifts from runs by themselves. They differ in almost everything around that: which devices they run on, where their maps come from, what is free, and how much they know about you.</p>
${disclosure(ctx)}
</div>

<div class="wrap">
<div class="table-wrap" tabindex="0" role="region" aria-label="Slopes and Fall Line feature by feature; scroll sideways if needed">
<table>
<caption>Slopes and Fall Line, feature by feature. Checked ${ctx.config.comparisonChecked}.</caption>
<thead><tr><th scope="col">&nbsp;</th><th scope="col">Fall Line</th><th scope="col">Slopes</th></tr></thead>
<tbody>
${ROWS.map((r) => r.length === 1
    ? `<tr><th scope="colgroup" colspan="3">${r[0]}</th></tr>`
    : `<tr><th scope="row">${r[0]}</th><td>${r[1]}</td><td>${r[2]}</td></tr>`).join('\n')}
</tbody>
</table>
</div>
</div>

<div class="narrow">
<p class="small dim">“Plus” and “Explore” are Slopes' paid tiers; what they cost is on the <a href="/slopes-free-version-and-prices/">prices page</a>. The Slopes column is from its ${src('site', 'website')}, ${src('plans', 'plans page')}, help pages and ${src('appStoreUk', 'App Store')} and ${src('play', 'Google Play')} listings.</p>

<h2>Platforms and watches</h2>
<p>This is the clearest difference. Slopes has an Apple Watch app, which its website says earns workout credit, and that website lists Android, iOS and Apple Watch. Fall Line is a phone app and nothing else. Neither has a Wear OS app: in a reply on its Google Play listing, read in ${ctx.config.comparisonChecked}, Slopes' developer said there were no immediate plans for one and pointed to Health Connect for data from Android wearables.</p>
<p>On older iPhones the position reverses. The App Store listing says Slopes requires iOS 18.0 or later; Fall Line runs on iOS 15 or later and on Android 8.0 or later.</p>
<p>Where Fall Line stands today: ${fallLineStatus(ctx).replace(/^On Android it is/, "on Android it is")}</p>

<h2>Two different kinds of map</h2>
<p>Slopes draws its own resort maps. Its plans page describes them as made and kept current by its mapmakers, in 2D and 3D, for “2000+ resorts” per the App Store listing. They are part of Slopes Plus, as is saving them for offline use.</p>
<p>Fall Line has no resort list. It draws pistes and lifts from OpenStreetMap, the map that volunteers edit, with difficulty colours, names and relief shading. Any ski area mapped there appears, including small ones, and any area can be saved for offline use, free. The other side of that is quality that varies: where OpenStreetMap is thin, Fall Line's map has gaps, and a curated map would serve you better.</p>
${figure('directions', 'Fall Line works out directions by piste and lift on the phone, from the same OpenStreetMap data as its map.')}
<p>Because Fall Line holds the pistes and lifts as a network, it can give directions: the fastest or easiest way to a lift, piste, restaurant or pin, optionally avoiding black pistes, with a time to leave for the last lift. We did not find piste-and-lift directions described on Slopes' pages; its Explore tier has a route planner for drawing a route and seeing slope angle, which is a different tool aimed at touring.</p>

<h2>What is free in each</h2>
<p>Recording, day totals, season history and friend location are free in both, and neither shows adverts. Slopes charges for the detail of each run, its maps, replays and live resort status. Fall Line charges for nothing, because it has nothing to sell: there is no paid tier.</p>

<h2>Friends</h2>
<p>Both show friends on the mountain free of charge. In Slopes you add friends inside the app and see those who are recording at the same resort on the same day. In Fall Line a group is a code: anyone who has it joins under a name they type, with no account, and the group gets a shared meet-up point and one-tap statuses. <a href="/slopes-friends-location-free/">The friend location guide</a> covers both in detail.</p>

<h2>Who each one suits</h2>
<h3>Slopes is the better fit if</h3>
<ul>
<li>you record from an Apple Watch, or want workout credit there;</li>
<li>you want polished resort maps, 3D replays or live lift and grooming status, and are content to pay for them;</li>
<li>you want days to arrive in Strava by themselves;</li>
<li>you want an app with years of use behind it.</li>
</ul>
<h3>Fall Line is the better fit if</h3>
<ul>
<li>you want an offline piste map and directions without paying;</li>
<li>your group will not all create accounts;</li>
<li>you want your recordings to stay on your phone, and to be able to read the source code of what you run;</li>
<li>your iPhone cannot run iOS 18;</li>
<li>you ski somewhere small that is mapped in OpenStreetMap.</li>
</ul>
<p>Slopes' free version costs nothing to try and neither does Fall Line, so the honest advice is to run both for a morning and keep the one you prefer.</p>

${faqSection(QUESTIONS)}

${related('/slopes-vs-fall-line/')}

${sourcesSection(ctx, ['site', 'plans', 'appStoreUk', 'play', 'helpPremium', 'helpLocation', 'helpExport', 'strava'])}
${cta('Try Fall Line')}
</div>
</article>
`;
  },
};

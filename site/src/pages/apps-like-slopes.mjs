import { articleNode } from '../layout.mjs';
import { byline, disclosure, fallLineStatus, faqNode, faqSection, related, sourcesSection } from '../data/slopes.mjs';
import { SOURCES } from '../data/compare.mjs';

const QUESTIONS = [
  ['What is the best free app like Slopes?',
    `<p>It depends on what you want from it. Slopes' own free version already records without limits. Of the others here, Fall Line is free throughout, with offline maps and no account; Skiline is free where your resort takes part; Snow Tracker is free with adverts; and Strava records skiing with a free account but keeps some detail for subscribers.</p>`],
  ['Which apps like Slopes work on Android?',
    `<p>All five on this page have Android versions: Ski Tracks, Skiline, Snow Tracker, Strava and Fall Line. Slopes itself is on Android too.</p>`],
  ['Which ski tracking apps have an Apple Watch app?',
    `<p>Of the apps on this page, Ski Tracks and Strava, as well as Slopes itself. Fall Line and Skiline do not; Snow Tracker's Play listing mentions Wear OS support in beta.</p>`],
  ['Is there a ski tracker that does not use GPS?',
    `<p>Skiline works from ski pass scans at the lift gates of partner resorts, per its Play listing, so the phone does not need to record at all.</p>`],
];

export default {
  path: '/apps-like-slopes/',
  guide: true,
  slopesIntent: true,
  crumb: 'Apps like Slopes',
  title: 'Apps like Slopes: five ski tracking apps and who each one suits',
  h1: 'Apps like Slopes: five other ski trackers',
  description: 'Five ski tracking apps like Slopes for the 2026/27 season: Ski Tracks, Skiline, Snow Tracker, Strava and Fall Line. What each costs and does, with sources.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx) => {
    const { cta, config } = ctx;
    const others = SOURCES.filter(([label]) => !label.startsWith('Slopes'));
    return `
<article class="article narrow">
<h1>Apps like Slopes: five other ski trackers</h1>
${byline(ctx)}
<p class="lead">Slopes is one of the best-known apps for recording a day's skiing or snowboarding. If you are looking around, for a different price, a different platform or simply out of curiosity, these are five others that do a similar job, with what their makers say about them.</p>
<div class="note"><p><strong>Who is writing.</strong> This page is written by the maker of Fall Line, which is one of the five. To keep it fair, the others are described only from their own websites and store listings, read in ${config.comparisonChecked}, and Fall Line's limits are listed as plainly as its strengths. “Not stated” means we did not find it stated. Fall Line is not affiliated with any of the other apps.</p></div>

<h2>What “like Slopes” means here</h2>
<p>Slopes records from the phone (or an Apple Watch), detects lifts and runs automatically, and shows the day's statistics, with a free version and paid tiers that add resort maps, per-run detail and replays. The apps below all record ski days and tell lifts from runs; they differ in price, in whether they need an account, and in what they do with maps and friends. For Slopes' own tiers, see <a href="/slopes-free-version-and-prices/">Slopes prices and the free version</a>.</p>

<h2>At a glance</h2>
<div class="table-wrap">
<table>
<thead><tr><th scope="col">App</th><th scope="col">Price</th><th scope="col">Account</th><th scope="col">Stands out for</th></tr></thead>
<tbody>
<tr><th scope="row">Ski Tracks</th><td>Free download; premium £4.99 a week or £49.99 a year (UK)</td><td>Offered for backup</td><td>Long-established; Apple Watch app</td></tr>
<tr><th scope="row">Skiline</th><td>Free</td><td>Required</td><td>No GPS: reads your ski pass</td></tr>
<tr><th scope="row">Snow Tracker (EXA)</th><td>Free with adverts; small purchases</td><td>None mentioned</td><td>Low cost; simple</td></tr>
<tr><th scope="row">Strava</th><td>Free account; subscription for some features</td><td>Required</td><td>All your sports in one place</td></tr>
<tr><th scope="row">Fall Line</th><td>Free; nothing to buy</td><td>None</td><td>Free offline piste maps and directions</td></tr>
</tbody>
</table>
</div>
<p class="small dim">The full table, with more rows and with Slopes alongside, is on the <a href="/compare/">comparison page</a>.</p>

<h2>Ski Tracks</h2>
<p>Ski Tracks is among the oldest ski trackers and records from the phone's GPS, with an Apple Watch app. It runs on iPhone and Android. According to its App Store version history it was relaunched with a subscription in December 2026: the UK App Store lists premium at £4.99 a week or £49.99 a year. Its listing mentions resort runs and lifts, offline maps and opt-in live location of friends, but does not say which features need the subscription, so we cannot tell you what remains free. Sign-in is offered for backup; whether it is required is not stated.</p>
<p><strong>Suits:</strong> people who have used it for years and want to keep their history, and Apple Watch users.</p>

<h2>Skiline</h2>
<p>Skiline, from Alturos Destinations, works in a different way from every other app here. Per its Google Play listing it uses the scans of your ski pass at the lift gates of partner resorts, not GPS, to record the lifts you rode. The phone does not have to record anything during the day, but it only works where the resort takes part, and it needs an account. Piste maps and offline maps are not stated. It has a friends feed and competitions; live location of friends is not mentioned. No in-app purchases are listed.</p>
<p><strong>Suits:</strong> skiers at partner resorts who want a record with no effort at all.</p>

<h2>Snow Tracker by EXA</h2>
<p>EXA's app is titled “Snow Tracker” on Google Play and “Ski Tracks - Snow tracking” on the App Store, which makes it easy to confuse with the app above; they are different products. It records by GPS on Android, iPhone and iPad, times skiing, lifts and rest separately, and its Play listing mentions Wear OS support in beta. It is free with adverts; the UK App Store lists in-app purchases from £0.49 to £1.99, including one that removes the adverts. Resort piste maps and friend location are not mentioned in its listing.</p>
<p><strong>Suits:</strong> someone who wants basic statistics for little or nothing and does not mind adverts.</p>

<h2>Strava</h2>
<p>Strava is a general sports platform and not a ski app, but it lists alpine skiing and snowboarding among its sport types and has Apple Watch and Wear OS apps. Press coverage of its November 2025 winter update describes ski runs and lifts on the map and automatic separation of runs, with the run-by-run breakdown for subscribers. It needs an account; the UK App Store lists yearly subscriptions at £54.99 and £59.99. Offline resort maps and friends' live location for skiing are not stated.</p>
<p><strong>Suits:</strong> people who already keep their running and cycling in Strava and want ski days beside them. Several ski trackers, Slopes included, can also send days to Strava.</p>

<h2>Fall Line</h2>
<p>Fall Line is the app this website is about, so read this section knowing that. It records by GPS with the screen off, detects lifts and runs, and gives statistics for each run and the day. What sets it apart in this list is that nothing in it is paid for: offline piste maps drawn from OpenStreetMap, directions by piste and lift worked out on the phone, and friend groups with live positions and a meet-up point are all free, with no adverts and no account. Recorded days stay on the phone, and the source code is public under the GPL-3.0 licence.</p>
<p>Its limits: it was first released in December 2026 by one developer and has been used on few phones so far. It has no watch app, no 3D replays and no direct Strava connection (it writes a file for you to upload). Its maps are only as complete as OpenStreetMap is for your resort, and recordings exist only on your phone unless you export them. ${fallLineStatus(ctx)}</p>
<p><strong>Suits:</strong> people who want an offline piste map and directions without a subscription, groups who will not all sign up for something, and anyone who prefers their data to stay on the phone.</p>

<h2>How to choose</h2>
<ul>
<li><strong>Start with the watch.</strong> If you record from an Apple Watch, the choice is Slopes, Ski Tracks or Strava.</li>
<li><strong>Then the map.</strong> If you want a piste map that works with no signal, check what it costs: it is a paid feature in Slopes, free in Fall Line, and not clearly stated for the others.</li>
<li><strong>Then your friends.</strong> Friend location only helps if everyone runs the same app, so pick the one your group will actually install.</li>
<li><strong>Then your history.</strong> If you may switch later, favour an app with GPX export.</li>
</ul>
<p>Most of these cost nothing to try, and two trackers can record the same day side by side. A morning with each tells you more than any table.</p>
<p>Left out: SNOCRU, which we could not find on the App Store in ${config.comparisonChecked}, and resort apps such as iSKI, which also track by GPS but were not checked in detail.</p>

${faqSection(QUESTIONS)}

${related('/apps-like-slopes/')}

<h2 id="sources">Sources</h2>
<p>Checked ${config.comparisonChecked}: every page below was read on 15 December 2026. Prices and tiers change, so treat each listing as the final word, and please <a href="mailto:${config.email}?subject=Website%20correction">send a correction</a> if something here is out of date. Slopes' own sources are listed on the <a href="/compare/#sources">comparison page</a>.</p>
<ul class="sources">
${others.map(([label, url]) => `<li>${label}: <a href="${url}" rel="noopener nofollow">${url.replace(/^https:\/\//, '')}</a></li>`).join('\n')}
<li>Fall Line: <a href="${config.github}" rel="noopener">source code and documentation</a> and the <a href="/privacy/">privacy policy</a></li>
</ul>
${cta('Try Fall Line')}
</article>
`;
  },
};

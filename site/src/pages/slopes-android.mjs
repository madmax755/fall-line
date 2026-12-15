import { articleNode } from '../layout.mjs';
import { byline, disclosure, fallLineStatus, faqNode, faqSection, related, sourcesSection, src } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is Slopes available on Android?',
    `<p>Yes. Slopes is on Google Play, published by Breakpoint Studio LLC, and its website lists Android beside iOS and Apple Watch. The listing was last updated on 14 December 2026.</p>`],
  ['Is Slopes free on Android?',
    `<p>The Google Play listing says the free version is “ad-free and truly free” and includes finding friends, unlimited tracking, key statistics and summaries, snow conditions, season and lifetime overviews and Health Connect. Resort maps, run-by-run statistics and offline maps are paid.</p>`],
  ['Does Slopes work with Wear OS or a Galaxy Watch?',
    `<p>There is no Wear OS app. In a reply on the Google Play listing, read in December 2026, the developer said there were no immediate plans for one, and suggested Health Connect so that fitness data from Android wearables reaches Slopes.</p>`],
  ['Is Slopes Explore available on Android?',
    `<p>In December 2026 the features of the Explore tier were marked iOS only on Slopes' plans page. The features of Slopes Plus were marked for both iOS and Android.</p>`],
  ['What is a free ski tracker for Android with offline maps?',
    `<p>Fall Line is one: a free Android and iPhone ski tracker whose offline piste maps, directions and friend groups cost nothing and need no account. It is new, and its maps depend on OpenStreetMap's coverage of your resort.</p>`],
];

export default {
  path: '/slopes-for-android/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes on Android',
  title: 'Slopes for Android: what you get, Wear OS, and a free option',
  h1: 'Slopes on Android',
  description: 'Is Slopes on Android? What the Android app includes free and paid, which features are iOS only, where Wear OS stands, and Fall Line as a free Android option.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx) => {
    const { cta, figure } = ctx;
    return `
<article class="article narrow">
<h1>Slopes on Android</h1>
${byline(ctx)}
<p class="lead">Slopes began on the iPhone, and people with Android phones often ask whether it exists for them and whether it is the same app. It does exist, and most of it is the same. This page lists what Slopes' own pages say about the Android version, and describes Fall Line as a free alternative for Android.</p>
${disclosure(ctx)}

<h2>In brief</h2>
<ul>
<li><strong>Slopes is on Google Play</strong> and is actively updated: its listing showed an update on 14 December 2026.</li>
<li><strong>The free version on Android</strong> covers unlimited tracking, key statistics, friends, snow conditions and Health Connect, with no adverts.</li>
<li><strong>Slopes Plus works on Android.</strong> The Explore tier's features were marked iOS only in December 2026.</li>
<li><strong>There is no Wear OS app.</strong> Slopes' watch app is for Apple Watch.</li>
<li><strong>Purchases carry across.</strong> Slopes' help pages say what you buy works on both platforms.</li>
</ul>

<h2>What the Android app does</h2>
<p>The ${src('play', 'Google Play listing')} describes the same core as on iPhone. You press record and leave the phone in your pocket; lifts and runs are detected automatically. You get speed, vertical, run times and distance, season-over-season statistics, private leaderboards with friends on 8 statistics, and live location sharing with friends at the same resort.</p>
<p>The listing says of accounts: “In Slopes accounts are optional, and Sign-in with Google is supported when you create one.”</p>
<p>${src('androidNotes', 'Slopes\' Android release notes')} show steady work. In the weeks before this page was checked they list a redesigned, map-first interface with a conditions and forecast section (v2026.17, 10 November 2026), a Guide tab for your own places and routes with layouts for foldable phones (v2026.19, 3 December 2026), and offline map downloads with size estimates and clearer progress (v2026.20, 11 December 2026).</p>

<h2>Free and paid on Android</h2>
<p>Per the Google Play listing, the free version includes: find your friends, unlimited tracking, key statistics and summaries, snow conditions, season and lifetime overviews, and Health Connect. The same listing gives these as paid (“Slopes Premium”):</p>
<ul>
<li>live recording on interactive trail maps;</li>
<li>estimated statistics for every run in real time, and a full timeline of the day with speed heatmaps;</li>
<li>comparing sets of runs with friends or with your own;</li>
<li>fitness insights when heart-rate data is available through Google's health APIs;</li>
<li>saving the app's resort trail maps for offline use.</li>
</ul>
<p>The listing says of the interactive trail maps that you can record on them “at over 200 resorts”, and separately that trail maps and resort information exist for “thousands of resorts worldwide”. The App Store listing for iPhone says interactive resort maps are available for “2000+ resorts”. We report both figures as written and do not know which the Android app matches today.</p>
<p>We could not read a list of prices on the Google Play listing, so Android prices are not stated here; the App Store's are on the <a href="/slopes-free-version-and-prices/">Slopes prices page</a>. For Google Play purchases under 48 hours old, Slopes' ${src('helpBilling', 'billing help page')} points to Google Play's refund request.</p>

<h2>What is different from the iPhone version</h2>
<ul>
<li><strong>Explore.</strong> ${src('plans', 'Slopes\' plans page')} marks every Plus feature (3D resort maps, replays and analytics, live resort status, offline resort maps) for iOS and Android. The Explore features (terrain overlays, personal heatmap, route planner, custom offline maps) carried only the iOS mark in December 2026.</li>
<li><strong>Watches.</strong> The website's platform list is “Android, iOS, and Apple Watch”. Wear OS is not on it. In a reply to a request on the Google Play listing, the developer wrote that there were no immediate plans for a Wear OS app because the team is small, that demand was being tracked, and that Health Connect can bring in fitness data from Android wearables in the meantime.</li>
<li><strong>Health data.</strong> Health Connect on Android, where the iPhone version uses Apple Health.</li>
<li><strong>Minimum Android version.</strong> Not stated on the pages we could read; Google Play shows it for your own device.</li>
</ul>
<p>Other differences may exist that Slopes' pages do not spell out. Its help centre has separate Android and iOS articles for most topics, which is the place to check a particular feature.</p>

<h2>Fall Line: a free ski tracker for Android</h2>
<p>Fall Line is a separate app, made by one developer in the UK, for Android 8.0 or later and for iPhone. Everything in it is free, without adverts, purchases or an account. ${fallLineStatus(ctx)}</p>
${figure('lift', 'Fall Line on a lift: the lift\'s name, progress to the top station and the last run\'s statistics.')}
<p>On Android in particular:</p>
<ul>
<li><strong>Recording carries on with the screen off.</strong> A notification shows the day's runs and vertical and has a Stop button.</li>
<li><strong>A background-recording checklist</strong> walks through the battery settings that some Android makers use to stop apps, for your make of phone.</li>
<li><strong>Offline piste maps</strong> drawn from OpenStreetMap: save any ski area on Wi-Fi and use it with no signal, at no charge.</li>
<li><strong>Directions by piste and lift</strong>, worked out on the phone.</li>
<li><strong>Health Connect</strong> (optional): heart rate along your runs, and each ski day written as a workout.</li>
<li><strong>Friend groups</strong> that work between Android and iPhone and are joined with a code.</li>
<li><strong>The barometer is used</strong> where the phone has one, for steadier altitude.</li>
</ul>
<p>What it lacks next to Slopes: there is no watch app of any kind, no 3D replay, no curated resort maps and no direct Strava connection (it writes a file you upload yourself). It is also new, first released in December 2026, and has been used on few phones so far. The <a href="/slopes-vs-fall-line/">head-to-head page</a> sets the two side by side.</p>

${faqSection(QUESTIONS)}

${related('/slopes-for-android/')}

${sourcesSection(ctx, ['play', 'androidNotes', 'site', 'plans', 'appStoreUk', 'helpBilling'])}
${cta('Try Fall Line')}
</article>
`;
  },
};

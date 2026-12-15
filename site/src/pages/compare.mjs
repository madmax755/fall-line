import { articleNode } from '../layout.mjs';
import { APPS, rows, SOURCES } from '../data/compare.mjs';

export default {
  path: '/compare/',
  guide: true,
  otherApps: true,
  crumb: 'Ski tracking apps compared',
  title: 'Ski tracking apps compared: Fall Line, Slopes, Ski Tracks, Skiline',
  h1: 'Ski tracking apps compared',
  description: 'Fall Line, Slopes, Ski Tracks, Skiline, Snow Tracker and Strava side by side: price, accounts, offline maps, friend location, export. Checked December 2026.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx) => {
    const { config, cta } = ctx;
    return `
<article class="article">
<div class="narrow">
<h1>Ski tracking apps compared</h1>
<p class="meta">By ${config.author}, developer of Fall Line. Last checked ${config.comparisonChecked}.</p>
<p class="lead">A side-by-side look at six apps that record a day's skiing or snowboarding: what each costs, whether it needs an account, and what it does with maps, friends and your data.</p>
<div class="note"><p><strong>Read this first.</strong> This page is written by the maker of one of the apps. To keep it fair, the cells about other apps say only what their own websites and store listings said in ${config.comparisonChecked}, with the sources listed at the bottom. “Not stated” means we did not find it stated; it does not mean the app cannot do it. Prices are UK App Store prices unless marked, and change often. If something here is wrong or out of date, please <a href="mailto:${config.email}?subject=Comparison%20page%20correction">send a correction</a>.</p></div>
</div>
<div class="wrap">
<div class="table-wrap" tabindex="0" role="region" aria-label="Comparison table; scroll sideways to see every app">
<table class="compare">
<caption>Ski tracking apps, as described by their makers. Last checked ${config.comparisonChecked}.</caption>
<thead><tr><th scope="col">&nbsp;</th>${APPS.map((a) => `<th scope="col">${a}</th>`).join('')}</tr></thead>
<tbody>
${rows(ctx).map(([label, ...cells]) => `<tr><th scope="row">${label}</th>${cells.map((c) => `<td>${c}</td>`).join('')}</tr>`).join('\n')}
</tbody>
</table>
</div>
</div>
<div class="narrow">

<h2>The short version</h2>
<ul>
<li><strong>Fall Line</strong> is the one where nothing costs anything: tracking, offline piste maps, directions and friend location are all free, with no adverts and no account. It is new, has no watch app, and its maps are only as complete as OpenStreetMap is for your resort.</li>
<li><strong>Slopes</strong> has a free tier with unlimited tracking and friend finding, and paid tiers that add resort trail maps, offline maps, replays and more. It has an Apple Watch app and a direct Strava connection.</li>
<li><strong>Ski Tracks</strong> is a long-established tracker that was relaunched with a subscription in December 2026, per its App Store version history. Its listing does not say which features need the subscription.</li>
<li><strong>Skiline</strong> works differently: it reads your ski pass's lift-gate data at partner resorts, so it needs no GPS and little battery, but it needs an account and only works where the resort takes part.</li>
<li><strong>Snow Tracker</strong> by EXA (earlier called Ski Tracker) is free with adverts, with low-cost purchases to remove them.</li>
<li><strong>Strava</strong> is a general sports platform that can record alpine skiing and snowboarding. It suits people who already keep everything there; it needs an account.</li>
</ul>

<h2>Which one should you use?</h2>
<p>They are all capable of recording a ski day, and several can be tried for free, so the honest answer is to pick by what matters to you.</p>
<ul>
<li><strong>You want everything free and no sign-up:</strong> Fall Line.</li>
<li><strong>You want to record from an Apple Watch:</strong> Slopes or Ski Tracks. Fall Line has no watch app.</li>
<li><strong>You want polished resort maps, 3D replays and live resort status:</strong> Slopes' paid tiers offer these, per its website.</li>
<li><strong>You do not want to run GPS at all:</strong> Skiline, if your resort is a partner.</li>
<li><strong>You want your ski days beside your runs and rides:</strong> Strava, or any tracker that exports to it. Fall Line exports a file you upload to Strava yourself.</li>
<li><strong>You want to see what the app does with your data:</strong> Fall Line's source code is public.</li>
</ul>

<h2>Notes on the comparison</h2>
<h3>About Fall Line's own column</h3>
<p>Fall Line is made by one person and was first released in December 2026. Its run and lift detection has been evaluated against twelve public recordings of ski days, but the app itself has been used on few phones so far. Its weather card and live lift status cover the Three Valleys only. These limits are described on the <a href="/faq/">questions page</a> and in the <a href="${config.github}" rel="noopener">repository</a>.</p>
<h3>Names that are easy to confuse</h3>
<p>“Ski Tracks” (publisher shown as Fitness &amp; Sports apps SRL) and EXA's app are different products. EXA's app is titled “Snow Tracker” on Google Play and “Ski Tracks - Snow tracking” on the App Store. “Fall Line: Ski Tracker” is unrelated to either.</p>
<h3>Apps not in the table</h3>
<p>SNOCRU is left out: in ${config.comparisonChecked} we could not find it on the App Store and its website no longer showed the app. Regional resort apps such as iSKI also offer GPS tracking but were not checked in detail.</p>

<h2 id="sources">Sources</h2>
<p>All pages were read on 15 December 2026.</p>
<ul class="sources">
${SOURCES.map(([label, url]) => `<li>${label}: <a href="${url}" rel="noopener nofollow">${url.replace(/^https:\/\//, '')}</a></li>`).join('\n')}
<li>Fall Line: <a href="${config.github}" rel="noopener">source code and documentation</a> and the <a href="/privacy/">privacy policy</a></li>
</ul>

<p>See also: <a href="/apps-like-slopes/">apps like Slopes</a>, <a href="/slopes-vs-fall-line/">Slopes vs Fall Line</a>, <a href="/slopes-free-version-and-prices/">Slopes prices and the free version</a>, <a href="/slopes-for-android/">Slopes on Android</a>, <a href="/slopes-friends-location-free/">Slopes friend location sharing</a>, <a href="/free-slopes-alternative/">Fall Line as a free alternative to Slopes</a> and <a href="/guides/">all guides</a>.</p>
${cta('Try Fall Line')}
</div>
</article>
`;
  },
};

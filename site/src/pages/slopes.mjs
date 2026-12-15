import { articleNode, pageHead } from '../layout.mjs';
import { related, sources, vsTable } from '../data/slopes.mjs';

const ROWS = [
  ['Tracking, runs and lifts', 'Free', 'Free'],
  ['Stats for every run', 'Free', 'Slopes Plus'],
  ['Piste maps', 'Free', 'Slopes Plus'],
  ['Offline maps', 'Free', 'Slopes Plus'],
  ['Directions by piste and lift', 'Free', ''],
  ['Friends on the map', 'Free, no account', 'Free'],
  ['Ads', 'None', 'None'],
  ['Price a year (UK)', '£0', 'Plus £29.99, Explore £79.99'],
];

export default {
  path: '/free-slopes-alternative/',
  guide: true,
  slopesIntent: true,
  crumb: 'Free alternative to Slopes',
  title: 'A free alternative to Slopes: Fall Line ski tracker',
  h1: 'A free alternative to Slopes',
  description: 'Looking for a free Slopes alternative? Fall Line is a free ski tracker with offline piste maps, directions and friend location. No subscription, no account.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx, page) => `
${pageHead(page, '<strong>Fall Line has no paid tier.</strong> Offline piste maps, directions and stats for every run are free, with no ads, no account and no subscription.')}
<article class="narrow prose">
<h2>What you stop paying for</h2>
${vsTable(ROWS)}
${ctx.cta('Ski for free')}

<h2>Stay with Slopes for</h2>
<ul class="ticks">
<li>Recording from an Apple Watch.</li>
<li>3D replays and live resort status.</li>
<li>Automatic upload to Strava.</li>
</ul>

<h2>Bring your history</h2>
<p>Export your days from Slopes as GPX, then use History → Import GPX in Fall Line. Runs and lifts are worked out again from each track.</p>

${related(page.path)}
${sources(['plans', 'appStoreUk', 'play', 'helpPremium', 'helpExport', 'strava'])}
</article>
`,
};

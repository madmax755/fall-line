import { articleNode, pageHead } from '../layout.mjs';
import { related, sources, vsTable } from '../data/slopes.mjs';

const ROWS = [
  ['Tracking, runs and lifts', 'Free', 'Free'],
  ['Stats for every run', 'Free', 'Slopes Plus'],
  ['Piste maps', 'Free', 'Slopes Plus'],
  ['Offline maps', 'Free', 'Slopes Plus'],
  ['Directions by piste and lift', 'Free', ''],
  ['Friends on the map', 'Free, no account needed', 'Free'],
  ['Ads', 'None', 'None'],
  ['Price a year (UK)', '£0', 'Plus £29.99, Explore £79.99'],
];

export default {
  path: '/free-slopes-alternative/',
  guide: true,
  slopesIntent: true,
  crumb: 'Alternative to Slopes',
  title: 'A better alternative to Slopes, and free: Fall Line ski tracker',
  h1: 'A better alternative to Slopes. And it\'s free.',
  description: 'Looking for a Slopes alternative? Fall Line includes offline piste maps, directions by piste and lift and friends on the map. And it is free, no account needed.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx, page) => `
${pageHead(page, '<strong>Fall Line includes offline piste maps, stats for every run, directions by piste and lift and friends on the map.</strong> Slopes charges for maps and run stats. Fall Line has no paid tier, no ads and no account needed.')}
<article class="narrow prose">
<h2>More included</h2>
${vsTable(ROWS)}
${ctx.cta('Get more. Pay nothing.')}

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

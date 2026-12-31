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
  crumb: 'Free features in Fall Line and Slopes',
  title: 'Fall Line and Slopes: free ski tracking features compared',
  h1: 'What do Fall Line and Slopes include for free?',
  description: 'Compare what Fall Line and Slopes include for free: run and lift tracking, offline piste maps, run stats and friend location sharing.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx, page) => `
${pageHead(page, 'Both apps track runs and lifts and show friends on the map for free. <strong>Fall Line also includes offline piste maps, stats for each run and directions by piste and lift.</strong> Slopes includes offline maps and run stats in Plus.')}
<article class="narrow prose">
<h2>Free features and paid plans</h2>
${vsTable(ROWS)}
${ctx.cta()}

<h2>Other features in Slopes</h2>
<ul class="ticks">
<li>Recording from an Apple Watch.</li>
<li>3D replays and live resort status.</li>
<li>Automatic upload to Strava (Fall Line offers file upload, or one-tap upload when connected).</li>
</ul>

<h2>Bring your history</h2>
<p>Export your days from Slopes as GPX, then use History → Import GPX in Fall Line. Runs and lifts are worked out again from each track.</p>

${related(page.path)}
${sources(['plans', 'appStoreUk', 'play', 'helpPremium', 'helpExport', 'strava'])}
</article>
`,
};

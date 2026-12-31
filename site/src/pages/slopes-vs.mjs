import { articleNode, faqNode, pageHead, qaList } from '../layout.mjs';
import { related, sources, vsTable } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Can I move my Slopes days into Fall Line?',
    `<p>Yes. Export them from Slopes as GPX, then use History → Import GPX in Fall Line.</p>`],
  ['Can I use Slopes and Fall Line at the same time?',
    `<p>Yes. Both record in the background, so run them side by side for a day and compare.</p>`],
];

const ROWS = [
  ['Stats for every run', 'Free', 'Plus'],
  ['Piste map', 'Free, from OpenStreetMap', 'Plus; 2,000+ resorts'],
  ['Offline map', 'Free', 'Plus'],
  ['Directions by piste and lift', 'Free', ''],
  ['Friends on the map', 'Free, by group code', 'Free, at the same resort'],
  ['Price', 'Free', 'Free version; Plus £29.99 a year (UK)'],
  ['Account', 'Optional', 'Optional'],
  ['Apple Watch app', 'No', 'Yes'],
  ['3D replays', 'No', 'Plus'],
  ['Strava', 'File upload, or optional one-tap upload', 'Direct connection'],
  ['iPhone', 'iOS 15 or later', 'iOS 18 or later'],
];

export default {
  path: '/slopes-vs-fall-line/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes vs Fall Line',
  title: 'Slopes vs Fall Line: ski trackers compared side by side',
  h1: 'Slopes vs Fall Line',
  description: 'Compare Slopes and Fall Line side by side on piste maps, directions, friend location, Apple Watch support, Strava export and price.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, 'Both track runs and lifts from your pocket. <strong>Fall Line includes offline piste maps, run-by-run stats, directions by piste and lift and friends on the map.</strong> Slopes has an Apple Watch app and includes offline maps and run stats in Plus.')}
<article class="narrow prose">
<h2>Feature by feature</h2>
${vsTable(ROWS)}
${ctx.cta()}

<h2>Which one?</h2>
<div class="two">
<div><h3>Pick Fall Line for</h3>
<ul class="ticks">
<li>Offline piste maps and directions by piste and lift, included.</li>
<li>Friends on the map with one group code and no sign-up.</li>
<li>An iPhone that cannot run iOS 18.</li>
</ul></div>
<div><h3>Pick Slopes for</h3>
<ul class="ticks">
<li>Recording from an Apple Watch.</li>
<li>3D replays and live resort status.</li>
<li>Automatic upload to Strava (Fall Line offers file upload, or one-tap upload when connected).</li>
</ul></div>
</div>

<h2>Quick answers</h2>
${qaList(QUESTIONS)}

${related(page.path)}
${sources(['site', 'plans', 'appStoreUk', 'play', 'helpPremium', 'helpLocation', 'helpExport', 'strava'])}
</article>
`,
};

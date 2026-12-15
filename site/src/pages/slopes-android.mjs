import { articleNode, faqNode, pageHead, qaList } from '../layout.mjs';
import { related, sources, vsTable } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is Slopes free on Android?',
    `<p>The free version has unlimited tracking, day totals, friends, snow conditions and Health Connect, with no ads. Resort maps, stats for every run and offline maps are paid.</p>`],
  ['Does Slopes work with Wear OS or a Galaxy Watch?',
    `<p>No. Its watch app is for Apple Watch. Health Connect brings fitness data from Android wearables into Slopes.</p>`],
];

const ROWS = [
  ['Offline piste maps', 'Free', 'Slopes Plus'],
  ['Stats for every run', 'Free', 'Slopes Plus'],
  ['Directions by piste and lift', 'Free', ''],
  ['Friends on the map', 'Free', 'Free'],
  ['Price', 'Free', 'Free version; paid tiers'],
  ['Health Connect', 'Yes', 'Yes'],
  ['Wear OS app', 'No', 'No'],
  ['Account', 'Optional', 'Optional'],
];

export default {
  path: '/slopes-for-android/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes on Android',
  title: 'Slopes for Android: what you get, Wear OS, and a better pick',
  h1: 'Slopes on Android',
  description: 'Is Slopes on Android? What the Android app includes free and paid, which features are iPhone only, where Wear OS stands, and the better Android pick.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, '<strong>Yes, Slopes is on Google Play.</strong> Slopes Plus works on Android; the Explore tier is iPhone only, and there is no Wear OS app.')}
<article class="narrow prose">
<h2>Two Android ski trackers</h2>
${vsTable(ROWS)}

<h2>The better pick on Android</h2>
<ul class="ticks">
<li><strong>Offline piste maps and directions by piste and lift</strong>, included.</li>
<li><strong>Records with the screen off.</strong> A notification shows the day so far.</li>
<li><strong>A checklist for your make of phone</strong>, so background recording keeps going.</li>
<li><strong>Friend groups work with iPhones too.</strong></li>
<li><strong>Android 8.0 or later.</strong></li>
</ul>
${ctx.cta('Get Fall Line on Android')}

<h2>Quick answers</h2>
${qaList(QUESTIONS)}

${related(page.path)}
${sources(['play', 'androidNotes', 'site', 'plans', 'helpBilling'])}
</article>
`,
};

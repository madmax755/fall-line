import { articleNode, faqNode, pageHead, qaList } from '../layout.mjs';
import { priceTable, related, sources } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is the Slopes app free?',
    `<p>Yes, there is a free version with unlimited tracking and no ads. Resort maps, stats for every run, replays and offline maps are paid.</p>`],
  ['Is there a monthly Slopes subscription?',
    `<p>None is listed. Slopes sells yearly plans, family plans and day passes.</p>`],
  ['Do Slopes day passes expire?',
    `<p>Not while unused, even across seasons. A pass is used on a day you start recording.</p>`],
];

export default {
  path: '/slopes-free-version-and-prices/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes prices',
  title: 'Slopes app prices: free version, Plus, Explore and day passes',
  h1: 'Slopes prices, and what is free',
  description: 'What the free version of the Slopes ski app includes, and what Slopes Plus, Explore, family plans and day passes cost in the UK and US. Checked December 2026.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, '<strong>Recording with Slopes is free.</strong> Maps, stats for every run and offline maps need Slopes Plus: £29.99 a year in the UK, $34.99 in the US.')}
<article class="narrow prose">
<h2>The price list</h2>
${priceTable()}
<p class="dim">App Store prices, after a 7-day free trial on Plus and Explore.</p>

<h2>What each tier includes</h2>
<ul class="ticks">
<li><strong>Free:</strong> unlimited tracking, day totals, friends, snow conditions and season overviews.</li>
<li><strong>Plus:</strong> resort maps, stats for every run, replays, live resort status and offline maps.</li>
<li><strong>Explore:</strong> terrain overlays, a personal heatmap, a route planner and custom offline maps. iPhone only.</li>
</ul>

<h2>The better pick</h2>
<p>Fall Line includes offline piste maps, directions by piste and lift, stats for every run and friends on the map. No tiers. Free.</p>
${ctx.cta('Get it all, free')}

<h2>Quick answers</h2>
${qaList(QUESTIONS)}

${related(page.path)}
${sources(['plans', 'appStoreUk', 'appStoreUs', 'helpPremium', 'helpBilling'])}
</article>
`,
};

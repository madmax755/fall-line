import { articleNode, cmpTable, pageHead } from '../layout.mjs';
import { APPS, ROWS, sourcesNote } from '../data/compare.mjs';
import { CHECKED, related } from '../data/slopes.mjs';

export default {
  path: '/compare/',
  guide: true,
  otherApps: true,
  crumb: 'Ski tracking apps compared',
  title: 'Ski tracking apps compared: Fall Line, Slopes, Ski Tracks, Skiline',
  h1: 'Ski tracking apps compared',
  description: 'Fall Line, Slopes, Ski Tracks, Skiline, Snow Tracker and Strava side by side: offline maps, directions, friend location, price, accounts. Checked December 2026.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx, page) => `
${pageHead(page, 'Six ski trackers, side by side. <strong>Fall Line includes offline piste maps, directions by piste and lift and friends on the map</strong>, and is the only one with no ads, no account needed and nothing to buy.', `UK App Store prices, checked ${CHECKED}`)}
<article class="prose">
<div class="wrap">
${cmpTable(APPS, ROWS, { cls: 'cols wide' })}
</div>
<div class="narrow">
<h2>Which one?</h2>
<ul class="ticks">
<li><strong>Offline maps, directions and friends in one app, all included:</strong> Fall Line.</li>
<li><strong>Recording from an Apple Watch:</strong> Slopes, Ski Tracks or Strava.</li>
<li><strong>3D replays and live resort status:</strong> Slopes' paid tiers.</li>
<li><strong>No GPS at all:</strong> Skiline, at partner resorts.</li>
<li><strong>Ski days beside your runs and rides:</strong> Strava.</li>
</ul>
${ctx.cta('Try Fall Line')}

${related(page.path)}
${sourcesNote(CHECKED)}
</div>
</article>
`,
};

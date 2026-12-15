import { articleNode, cmpTable, faqNode, pageHead, qaList } from '../layout.mjs';
import { CHECKED, related } from '../data/slopes.mjs';
import { sourcesNote } from '../data/compare.mjs';

const QUESTIONS = [
  ['Which apps like Slopes work on Android?',
    `<p>All five, and Slopes itself.</p>`],
  ['Is there a ski tracker that does not use GPS?',
    `<p>Skiline. It reads your ski pass at the lift gates of partner resorts.</p>`],
];

// [app, price (UK App Store), account, best for]
const APPS = [
  ['Fall Line', 'Free. Nothing to buy', 'None', 'Offline piste maps, directions and friends, all included'],
  ['Ski Tracks', 'Free download; premium £4.99 a week or £49.99 a year', 'Sign-in offered for backup', 'Apple Watch users'],
  ['Skiline', 'Free', 'Required', 'No GPS: it reads your ski pass at partner resorts'],
  ['Snow Tracker', 'Free with ads; purchases from £0.49', '', 'Simple statistics'],
  ['Strava', 'Free account; subscription from £54.99 a year', 'Required', 'All your sports in one place'],
];

export default {
  path: '/apps-like-slopes/',
  guide: true,
  slopesIntent: true,
  crumb: 'Apps like Slopes',
  title: 'Apps like Slopes: five ski tracking apps and who each one suits',
  h1: 'Apps like Slopes',
  description: 'Five ski tracking apps like Slopes for the 2026/27 season: Fall Line, Ski Tracks, Skiline, Snow Tracker and Strava. What each does best and what it costs.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, 'Five ski trackers worth a look. <strong>Fall Line is our pick: offline piste maps, directions by piste and lift and friends on the map, all included.</strong> It is also the only one with no ads, no account needed and nothing to buy.')}
<article class="narrow prose">
<h2>The five</h2>
${cmpTable(['Price', 'Account', 'Best for'], APPS, { cls: 'rows', corner: 'App' })}
${ctx.cta('Start with our pick')}

<h2>How to choose</h2>
<ul class="ticks">
<li><strong>You record from an Apple Watch:</strong> Slopes, Ski Tracks or Strava.</li>
<li><strong>You want offline piste maps and directions by piste and lift, included:</strong> Fall Line.</li>
<li><strong>You want to find your friends:</strong> whichever app the whole group will install. Fall Line needs only a code.</li>
</ul>

<h2>Quick answers</h2>
${qaList(QUESTIONS)}

${related(page.path)}
${sourcesNote(CHECKED, ['Slopes'])}
</article>
`,
};

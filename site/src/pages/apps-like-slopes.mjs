import { articleNode, cmpTable, faqNode, pageHead, qaList } from '../layout.mjs';
import { CHECKED, related } from '../data/slopes.mjs';
import { sourcesNote } from '../data/compare.mjs';

const QUESTIONS = [
  ['Which of these ski trackers work on Android?',
    `<p>All five, and Slopes itself.</p>`],
  ['Is there a ski tracker that does not use GPS?',
    `<p>Skiline. It reads your ski pass at the lift gates of partner resorts.</p>`],
];

// [app, price (UK App Store), account, feature]
const APPS = [
  ['Fall Line', 'Free', 'Optional', 'Offline piste maps, directions and friends, all included'],
  ['Ski Tracks', 'Free download; premium £4.99 a week or £49.99 a year', 'Sign-in offered for backup', 'Apple Watch users'],
  ['Skiline', 'Free', 'Required', 'No GPS: it reads your ski pass at partner resorts'],
  ['Snow Tracker', 'Free with ads; purchases from £0.49', '', 'Simple statistics'],
  ['Strava', 'Free account; subscription from £54.99 a year', 'Required', 'All your sports in one place'],
];

export default {
  path: '/apps-like-slopes/',
  guide: true,
  slopesIntent: true,
  crumb: 'Five ski trackers to compare with Slopes',
  title: 'Five ski tracking apps to compare with Slopes',
  h1: 'Five ski trackers to compare with Slopes',
  description: 'Compare Fall Line, Ski Tracks, Skiline, Snow Tracker and Strava by features, price and whether you need an account.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, 'Five apps for tracking your ski days. <strong>Fall Line includes offline piste maps, directions by piste and lift and friends on the map.</strong> It is free, with no ads and no account required.')}
<article class="narrow prose">
<h2>The five</h2>
${cmpTable(['Price', 'Account', 'Features'], APPS, { cls: 'rows', corner: 'App' })}
${ctx.cta()}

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

import { faq } from '../data/faq.mjs';
import { plain } from '../layout.mjs';

const slug = (s) => s.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '');

export default {
  path: '/faq/',
  crumb: 'Questions and answers',
  title: 'Fall Line FAQ: battery, offline use, privacy, accuracy, Strava',
  h1: 'Questions and answers',
  description: 'Answers about the Fall Line ski tracker: cost, accounts, privacy, battery, offline maps, accuracy, resort coverage, Strava export and health apps.',
  jsonld: (ctx) => [{
    '@type': 'FAQPage',
    '@id': `${ctx.config.siteUrl}/faq/#faq`,
    url: `${ctx.config.siteUrl}/faq/`,
    inLanguage: 'en-GB',
    dateModified: ctx.config.updated,
    about: { '@id': `${ctx.config.siteUrl}/#app` },
    mainEntity: faq(ctx).flatMap((g) => g.items).map((i) => ({
      '@type': 'Question', name: i.q, acceptedAnswer: { '@type': 'Answer', text: plain(i.a) },
    })),
  }],
  body: (ctx) => {
    const groups = faq(ctx);
    return `
<article class="article narrow faq">
<h1>Questions and answers</h1>
<p class="lead">Short, factual answers about Fall Line: Ski Tracker. If yours is not here, write to <!--email_off--><a href="mailto:${ctx.config.email}">${ctx.config.email}</a><!--/email_off-->.</p>
<nav aria-label="Sections on this page"><ul>
${groups.map((g) => `<li><a href="#${slug(g.group)}">${g.group}</a></li>`).join('\n')}
</ul></nav>
${groups.map((g) => `<section aria-labelledby="${slug(g.group)}">
<h2 id="${slug(g.group)}">${g.group}</h2>
${g.items.map((i) => `<h3 id="${slug(i.q)}">${i.q}</h3>\n${i.a}`).join('\n')}
</section>`).join('\n')}
<p style="margin-top:2.5rem">Related: <a href="/how-to-track-skiing-with-your-phone/">how to track skiing with your phone</a>, <a href="/ski-with-friends-location-sharing/">sharing location with friends</a>, <a href="/compare/">ski tracking apps compared</a>.</p>
${ctx.cta()}
</article>
`;
  },
};

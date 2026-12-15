import { faq } from '../data/faq.mjs';
import { pageHead, plain, qaList } from '../layout.mjs';

export default {
  path: '/faq/',
  crumb: 'FAQ',
  title: 'Fall Line FAQ: price, offline use, battery, privacy, Strava',
  h1: 'Questions and answers',
  description: 'Short answers about the Fall Line ski tracker: what it costs (nothing), accounts, offline maps, battery, resort coverage, privacy, Strava and health apps.',
  jsonld: (ctx) => [{
    '@type': 'FAQPage',
    '@id': `${ctx.config.siteUrl}/faq/#faq`,
    url: `${ctx.config.siteUrl}/faq/`,
    inLanguage: 'en-GB',
    dateModified: ctx.config.updated,
    about: { '@id': `${ctx.config.siteUrl}/#app` },
    mainEntity: faq(ctx).map((i) => ({
      '@type': 'Question', name: i.q, acceptedAnswer: { '@type': 'Answer', text: plain(i.a) },
    })),
  }],
  body: (ctx, page) => `
${pageHead(page, `The short version: Fall Line is free, needs no account and works offline.`)}
<div class="narrow prose">
${qaList(faq(ctx).map((i) => [i.q, i.a]))}
<p style="margin-top:1.5rem">Something else? <!--email_off--><a href="mailto:${ctx.config.email}">Email Max</a><!--/email_off-->.</p>
</div>
`,
};

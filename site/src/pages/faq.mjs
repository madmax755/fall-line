import { faq } from '../data/faq.mjs';
import { faqNode, pageHead, qaList } from '../layout.mjs';

const questions = (ctx) => faq(ctx).map(({ q, a }) => [q, a]);

export default {
  path: '/faq/',
  crumb: 'FAQ',
  title: 'Fall Line FAQ: ski tracking, offline maps and privacy',
  h1: 'Questions and answers',
  description: 'How Fall Line tracks runs and lifts, which maps work offline, what friends can see and how to download the free ski tracker.',
  jsonld: (ctx, page) => [{
    ...faqNode(ctx, page, questions(ctx)),
    about: { '@id': `${ctx.config.siteUrl}/#app` },
  }],
  body: (ctx, page) => `
${pageHead(page, `The short version: Fall Line tracks every run and lift, works offline and puts your friends on the map. And it's free.`)}
<div class="narrow prose">
${qaList(questions(ctx))}
<p style="margin-top:1.5rem">Something else? <!--email_off--><a href="mailto:${ctx.config.email}">Email Max</a><!--/email_off-->.</p>
</div>
`,
};

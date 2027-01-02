// The guides index: the one place that links the guides written for people
// searching for another app (pages marked slopesIntent).

import { pageHead } from '../layout.mjs';

const GROUPS = [
  ['Using Fall Line', [
    ['/how-to-track-skiing-with-your-phone/', 'How to track skiing with your phone', 'Setup, battery, offline use.'],
    ['/ski-with-friends-location-sharing/', 'Find your friends on the mountain', 'Groups and meet-up points.'],
    ['/faq/', 'Fall Line FAQ', 'Offline maps, resort coverage, privacy and downloads.'],
  ]],
  ['Choosing a ski tracker', [
    ['/best-free-ski-tracker-app/', 'Best free ski tracker app', 'What to look for in tracking, offline maps, friend sharing and privacy.'],
    ['/ski-tracker-app-for-android/', 'Free ski tracker app for Android', 'Set up background recording, download piste maps and ski with friends on either platform.'],
    ['/compare/', 'Ski tracking apps compared', 'Six apps, one table.'],
    ['/apps-like-slopes/', 'Five ski trackers to compare with Slopes', 'Features, prices and accounts.'],
    ['/slopes-vs-fall-line/', 'Slopes vs Fall Line', 'Side-by-side features, watch support and export.'],
  ]],
  ['About Slopes', [
    ['/slopes-free-version-and-prices/', 'Slopes prices', 'Free, Plus, Explore, day passes.'],
    ['/slopes-for-android/', 'Slopes on Android', 'What works, what is iPhone only.'],
    ['/slopes-friends-location-free/', 'Slopes friend location', 'Is it free?'],
  ]],
];

export default {
  path: '/guides/',
  otherApps: true,
  crumb: 'Guides',
  title: 'Fall Line guides: ski tracking, friends and app comparisons',
  h1: 'Guides',
  description: 'Short guides from the maker of Fall Line: tracking skiing with a phone, finding friends on the mountain, and how ski tracking apps compare.',
  jsonld: (ctx, page) => [{
    '@type': 'CollectionPage',
    '@id': `${ctx.config.siteUrl}${page.path}#page`,
    url: `${ctx.config.siteUrl}${page.path}`,
    name: 'Fall Line guides',
    description: page.description,
    inLanguage: 'en-GB',
    dateModified: ctx.config.updated,
    isPartOf: { '@id': `${ctx.config.siteUrl}/#website` },
    hasPart: GROUPS.flatMap(([, items]) => items).map(([href, name]) => ({ '@type': 'WebPage', name, url: `${ctx.config.siteUrl}${href}` })),
  }],
  body: (ctx, page) => `
${pageHead(page, 'Short, practical pages. No waffle.')}
<div class="narrow prose">
${GROUPS.map(([heading, items]) => `<h2>${heading}</h2>
<ul class="guide-list">
${items.map(([href, name, about]) => `<li><a href="${href}">${name}<span>${about}</span></a></li>`).join('\n')}
</ul>`).join('\n')}
</div>
`,
};

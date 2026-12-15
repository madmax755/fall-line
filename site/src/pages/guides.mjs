// The guides index. Together with /compare/ and the guides marked
// slopesIntent, this is the only page that may name another app.

const GROUPS = [
  ['Using Fall Line on the mountain', [
    ['/how-to-track-skiing-with-your-phone/', 'How to track skiing with your phone', 'Battery and cold, GPS accuracy, aeroplane mode, offline maps, and how runs and lifts are told apart.'],
    ['/ski-with-friends-location-sharing/', 'Sharing location with friends on the mountain', 'Group codes, meet-up points, what is shared and when the server forgets it.'],
    ['/faq/', 'Questions and answers', 'Cost, accounts, privacy, accuracy, resort coverage, health apps and export.'],
  ]],
  ['Choosing a ski tracking app', [
    ['/compare/', 'Ski tracking apps compared', 'Six apps in one table: price, account, maps, friends and export, with sources.'],
    ['/apps-like-slopes/', 'Apps like Slopes', 'Five other ski trackers, what each costs and who each suits.'],
  ]],
  ['Slopes guides', [
    ['/slopes-free-version-and-prices/', 'Slopes prices explained', 'What the free version includes, and what Plus, Explore, family plans and day passes cost.'],
    ['/slopes-vs-fall-line/', 'Slopes vs Fall Line', 'The two apps feature by feature, and who each one suits.'],
    ['/slopes-for-android/', 'Slopes on Android', 'What the Android version includes, what is iOS only, and where Wear OS stands.'],
    ['/slopes-friends-location-free/', 'Slopes friend location sharing', 'How it works, whether it is free, and how Fall Line\'s friend groups differ.'],
    ['/free-slopes-alternative/', 'A free alternative to Slopes', 'Where Fall Line is the better choice, and where Slopes is.'],
  ]],
];

export default {
  path: '/guides/',
  otherApps: true,
  crumb: 'Guides',
  title: 'Guides: ski tracking, friends on the mountain and choosing an app',
  h1: 'Guides',
  description: 'Guides from the maker of Fall Line: tracking skiing with a phone, sharing location with friends, and how ski tracking apps compare on price and features.',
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
  body: (ctx) => `
<article class="article narrow">
<h1>Guides</h1>
<p class="lead">Practical pages about recording ski days with a phone, finding your friends on the mountain, and choosing between ski tracking apps. Where a guide describes another app, it says only what that app's own pages say, with the sources listed.</p>
${GROUPS.map(([heading, items]) => `<h2>${heading}</h2>
<ul class="guide-list">
${items.map(([href, name, about]) => `<li><a href="${href}">${name}</a><br><span class="dim">${about}</span></li>`).join('\n')}
</ul>`).join('\n')}
${ctx.cta()}
</article>
`,
};

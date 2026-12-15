// Shared page shell and helpers. Pure functions of (page, ctx); no I/O here.

export const esc = (s) => String(s)
  .replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;').replace(/"/g, '&quot;');

/** HTML to plain text (for JSON-LD answers and llms-full.txt). */
export const plain = (html) => String(html)
  .replace(/<a [^>]*href="([^"]+)"[^>]*>(.*?)<\/a>/g, '$2')
  .replace(/<\/(p|li|h\d)>/g, ' ')
  .replace(/<[^>]+>/g, '')
  .replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"')
  .replace(/&nbsp;/g, ' ').replace(/\s+/g, ' ').trim();

export const NAV = [
  ['/#features', 'Features'],
  ['/how-to-track-skiing-with-your-phone/', 'Tracking guide'],
  ['/ski-with-friends-location-sharing/', 'Friends'],
  ['/guides/', 'Guides'],
  ['/faq/', 'FAQ'],
];

export const SHOTS = {
  track: 'Fall Line Track screen while skiing: live speed, the current run with its piste name, and today\'s runs and vertical',
  lift: 'Fall Line Track screen on a lift: lift name, progress to the top station and the last run\'s statistics',
  map: 'Fall Line piste map with the recorded track coloured by speed and friends shown on the map',
  friends: 'Fall Line Friends screen: a meet-up point with time and distance, status buttons and where each friend is',
  day: 'Fall Line day summary: vertical, runs, distance, top speed and time split between skiing, lifts and stops',
  directions: 'Fall Line directions by piste and lift with step-by-step instructions and arrival time',
  history: 'Fall Line History screen: season totals, a chart against last season and days by month',
};

// Pages with `guide: true` get the breadcrumb Fall Line › Guides › page.
// Pages with `slopesIntent` or `otherApps` are the only ones that may name
// another app; nothing in this shared shell may do so.

/** Builds the helpers every page gets. `asset` maps a source asset to its hashed URL. */
export function makeCtx(config, asset) {
  const abs = (path) => config.siteUrl + path;
  const { ios, android } = config.stores;

  const shot = (name, { eager = false, sizes = '(min-width: 52rem) 300px, 80vw', cls = 'phone' } = {}) => {
    const a = asset(`img/${name}-360.webp`), b = asset(`img/${name}-720.webp`);
    return `<span class="${cls}"><img src="${a}" srcset="${a} 360w, ${b} 720w" sizes="${sizes}" width="360" height="782" alt="${esc(SHOTS[name])}"${eager ? ' fetchpriority="high"' : ' loading="lazy" decoding="async"'}></span>`;
  };

  const figure = (name, caption) =>
    `<figure class="inline">${shot(name, { sizes: '280px' })}<figcaption>${caption}</figcaption></figure>`;

  const iosButton = () => ios.state === 'live'
    ? `<a class="btn btn-primary" href="${esc(ios.url)}" rel="noopener"><small>iPhone</small>Download on the App Store</a>`
    : `<span class="btn btn-soon"><small>iPhone</small>Coming soon to the App Store</span>`;
  const androidButton = () => android.state === 'live'
    ? `<a class="btn btn-primary" href="${esc(android.url)}" rel="noopener"><small>Android</small>Get it on Google Play</a>`
    : `<a class="btn btn-primary" href="${esc(android.testingUrl)}" rel="noopener"><small>Android</small>Join the beta on Google Play</a>`;

  const storeNotes = () => {
    const notes = [];
    if (android.state !== 'live') {
      notes.push(`<p><strong>Android:</strong> ${esc(android.note)} The beta is a closed test: if Google Play says it is not available for your account, <a href="mailto:${config.email}?subject=Fall%20Line%20Android%20beta">email to be added</a>.</p>`);
    }
    if (ios.state !== 'live') notes.push(`<p><strong>iPhone:</strong> ${esc(ios.note)}</p>`);
    return notes.length ? `<div class="store-notes">${notes.join('')}</div>` : '';
  };

  const storeButtons = () =>
    `<ul class="stores" aria-label="Get the app"><li>${androidButton()}</li><li>${iosButton()}</li></ul>${storeNotes()}`;

  /** One sentence on availability, for prose, llms.txt and FAQ answers. */
  const availabilityText = () => {
    const a = android.state === 'live'
      ? `On Android it is on Google Play (${android.url}).`
      : `On Android it is in closed testing on Google Play, with the public release expected around early January 2027 (beta opt-in: ${android.testingUrl}).`;
    const i = ios.state === 'live'
      ? `On iPhone it is on the App Store (${ios.url}).`
      : `On iPhone it was submitted to the App Store on 15 December 2026 and is awaiting Apple's review; it is not yet available to download there.`;
    return `${a} ${i}`;
  };

  const cta = (heading = 'Get Fall Line') =>
    `<aside class="cta" aria-label="Get the app"><h2>${heading}</h2><p>Free, with no adverts, no in-app purchases and no account.</p>${storeButtons()}</aside>`;

  return { config, asset, abs, shot, figure, storeButtons, availabilityText, cta, esc, plain };
}

// ---- JSON-LD -------------------------------------------------------------

export function personNode(config) {
  return {
    '@type': 'Person',
    '@id': `${config.siteUrl}/#max-kendall`,
    name: config.author,
    url: `${config.siteUrl}/`,
    email: `mailto:${config.email}`,
    sameAs: ['https://github.com/madmax755'],
    address: { '@type': 'PostalAddress', addressCountry: 'GB' },
  };
}

export function appNode(config, ctx) {
  const { ios, android } = config.stores;
  const live = [];
  if (android.state === 'live') live.push(android.url);
  if (ios.state === 'live') live.push(ios.url);
  const availability = live.length
    ? 'https://schema.org/InStock'
    : (android.state === 'testing' ? 'https://schema.org/LimitedAvailability' : 'https://schema.org/PreOrder');
  const status = [];
  if (android.state !== 'live') status.push('Android: closed testing on Google Play');
  if (ios.state !== 'live') status.push('iOS: submitted to the App Store, awaiting review');
  const node = {
    '@type': 'MobileApplication',
    '@id': `${config.siteUrl}/#app`,
    name: config.name,
    alternateName: ['Fall Line', 'Fall Line Ski Tracker'],
    url: `${config.siteUrl}/`,
    description: 'Free ski tracking app for Android and iPhone. Records ski days by GPS, detects runs and lifts automatically, shows offline OpenStreetMap piste maps with directions, and lets a group of friends see each other on the mountain. No adverts, no in-app purchases, no account.',
    applicationCategory: 'SportsApplication',
    applicationSubCategory: 'Ski tracker',
    operatingSystem: 'Android, iOS',
    inLanguage: 'en',
    isAccessibleForFree: true,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'GBP', availability },
    author: { '@id': `${config.siteUrl}/#max-kendall` },
    publisher: { '@id': `${config.siteUrl}/#max-kendall` },
    sameAs: [config.github],
    image: `${config.siteUrl}/icon-512.png`,
    screenshot: ['track', 'lift', 'map', 'friends', 'day', 'directions', 'history'].map((n) => ({
      '@type': 'ImageObject', url: ctx.abs(ctx.asset(`img/${n}-720.webp`)), width: 720, height: 1564, caption: SHOTS[n],
    })),
    featureList: [
      'Automatic run and lift detection from GPS and barometer',
      'Speed, vertical, distance and time for each run and the whole day',
      'Offline piste and lift maps from OpenStreetMap',
      'On-device directions by piste and lift',
      'Friend groups with live positions, meet-up points and statuses',
      'Season history and personal bests',
      'Apple Health and Health Connect (heart rate, workouts)',
      'GPX export and import',
    ],
  };
  if (live.length) node.downloadUrl = live.length === 1 ? live[0] : live;
  if (status.length) node.releaseNotes = `Availability in ${config.comparisonChecked}: ${status.join('; ')}.`;
  return node;
}

function breadcrumbNode(page, config) {
  return {
    '@type': 'BreadcrumbList',
    '@id': `${config.siteUrl}${page.path}#breadcrumb`,
    itemListElement: [
      ['Fall Line', '/'],
      ...(page.guide ? [['Guides', '/guides/']] : []),
      [page.crumb, page.path],
    ].map(([name, path], i) => ({ '@type': 'ListItem', position: i + 1, name, item: `${config.siteUrl}${path}` })),
  };
}

export function articleNode(page, config) {
  const url = `${config.siteUrl}${page.path}`;
  return {
    '@type': 'Article',
    '@id': `${url}#article`,
    headline: page.h1 || page.title,
    description: page.description,
    url,
    mainEntityOfPage: url,
    inLanguage: 'en-GB',
    datePublished: page.published || config.published,
    dateModified: page.updated || config.updated,
    image: `${config.siteUrl}/og.png`,
    author: { '@type': 'Person', '@id': `${config.siteUrl}/#max-kendall`, name: config.author, url: `${config.siteUrl}/` },
    publisher: { '@type': 'Person', '@id': `${config.siteUrl}/#max-kendall`, name: config.author, url: `${config.siteUrl}/` },
    about: { '@type': 'MobileApplication', '@id': `${config.siteUrl}/#app`, name: config.name, url: `${config.siteUrl}/` },
  };
}

// ---- Page shell ----------------------------------------------------------

export function renderPage(page, ctx, cssHref) {
  const { config, asset, abs } = ctx;
  const isHome = page.path === '/';
  const is404 = page.path === '/404.html';
  const canonical = abs(page.path);
  const graph = [];
  if (!is404) {
    graph.push({
      '@type': 'WebSite', '@id': `${config.siteUrl}/#website`, url: `${config.siteUrl}/`, name: config.name,
      alternateName: 'Fall Line', inLanguage: 'en-GB', publisher: { '@id': `${config.siteUrl}/#max-kendall` },
    });
    graph.push(personNode(config));
    if (!isHome) graph.push(breadcrumbNode(page, config));
    for (const n of (page.jsonld ? page.jsonld(ctx, page) : [])) graph.push(n);
  }
  const jsonld = graph.length
    ? `<script type="application/ld+json">${JSON.stringify({ '@context': 'https://schema.org', '@graph': graph }).replace(/</g, '\\u003c')}</script>`
    : '';
  const icon = asset('img/icon-96.png');
  const nav = NAV.map(([href, label]) =>
    `<li><a href="${href}"${href === page.path || (href === '/guides/' && page.guide && !NAV.some(([h]) => h === page.path)) ? ' aria-current="page"' : ''}>${label}</a></li>`).join('');
  const crumbs = (!isHome && !is404)
    ? `<nav class="crumbs narrow" aria-label="Breadcrumb"><ol><li><a href="/">Fall Line</a></li>${page.guide ? '<li><a href="/guides/">Guides</a></li>' : ''}<li aria-current="page">${esc(page.crumb)}</li></ol></nav>`
    : '';
  const preload = page.preloadShot
    ? `<link rel="preload" as="image" type="image/webp" href="${asset(`img/${page.preloadShot}-360.webp`)}" imagesrcset="${asset(`img/${page.preloadShot}-360.webp`)} 360w, ${asset(`img/${page.preloadShot}-720.webp`)} 720w" imagesizes="(min-width: 52rem) 300px, 80vw" fetchpriority="high">`
    : '';
  const ogType = isHome ? 'website' : 'article';

  return `<!doctype html>
<html lang="en-GB">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(page.title)}</title>
<meta name="description" content="${esc(page.description)}">
${is404 ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${canonical}">`}
<meta name="author" content="${esc(config.author)}">
<meta name="theme-color" content="#093458">
<meta property="og:type" content="${ogType}">
<meta property="og:site_name" content="${esc(config.name)}">
<meta property="og:locale" content="en_GB">
<meta property="og:title" content="${esc(page.ogTitle || page.title)}">
<meta property="og:description" content="${esc(page.description)}">
<meta property="og:url" content="${canonical}">
<meta property="og:image" content="${config.siteUrl}/og.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Fall Line: Ski Tracker. Free ski tracking for Android and iPhone, shown on two phone screens.">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="${esc(page.ogTitle || page.title)}">
<meta name="twitter:description" content="${esc(page.description)}">
<meta name="twitter:image" content="${config.siteUrl}/og.png">
<link rel="icon" href="/favicon.ico" sizes="48x48">
<link rel="icon" href="/favicon.svg" type="image/svg+xml">
<link rel="apple-touch-icon" href="/apple-touch-icon.png">
<link rel="manifest" href="/site.webmanifest">
<link rel="alternate" type="text/plain" href="/llms.txt" title="Summary for language models">
${preload}
<link rel="stylesheet" href="${cssHref}">
${jsonld}
</head>
<body>
<a class="skip" href="#main">Skip to content</a>
<header class="site-header">
<div class="wrap">
<a class="brand" href="/"${isHome ? ' aria-current="page"' : ''}><img src="${icon}" width="32" height="32" alt=""> Fall Line</a>
<nav class="site-nav" aria-label="Main"><ul>${nav}</ul></nav>
</div>
</header>
<main id="main">
${crumbs}
${page.body(ctx)}
</main>
<footer class="site-footer">
<div class="wrap">
<div class="cols">
<div><h2>Fall Line</h2><ul>
<li><a href="/">Home</a></li>
<li><a href="/faq/">Questions and answers</a></li>
<li><a href="/privacy/">Privacy policy</a></li>
</ul></div>
<div><h2>Guides</h2><ul>
<li><a href="/how-to-track-skiing-with-your-phone/">How to track skiing with your phone</a></li>
<li><a href="/ski-with-friends-location-sharing/">Sharing location with friends on the mountain</a></li>
<li><a href="/compare/">Ski tracking apps compared</a></li>
<li><a href="/guides/">All guides</a></li>
</ul></div>
<div><h2>Contact</h2><ul>
<li><a href="${config.github}" rel="noopener">Source code on GitHub</a></li>
<li><!--email_off--><a href="mailto:${config.email}">${config.email}</a><!--/email_off--></li>
</ul></div>
</div>
<p class="legal">Made by ${esc(config.author)}, an independent developer in the UK. Map data © <a href="https://www.openstreetmap.org/copyright" rel="noopener">OpenStreetMap</a> contributors.${page.slopesIntent || page.otherApps ? ' Other app names are trademarks of their owners; Fall Line is not affiliated with them.' : ''}</p>
</div>
</footer>
</body>
</html>
`;
}

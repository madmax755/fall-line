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

// Nothing in this shared shell may name another app (check.mjs enforces it).
export const NAV = [
  ['/#features', 'Features'],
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

// Small line icons, drawn on a 24 px grid with the current text colour.
const ICONS = {
  play: '<path d="M6 3.5v17l14-8.5z" fill="currentColor" stroke="none"/>',
  phone: '<rect x="6.5" y="2.5" width="11" height="19" rx="2.5"/><path d="M10.5 18.5h3"/>',
  check: '<path d="M5 12.5l4.5 4.5L19 7.5"/>',
  arrow: '<path d="M5 12h14M13 6l6 6-6 6"/>',
  menu: '<path d="M4 7h16M4 12h16M4 17h16"/>',
  tag: '<path d="M3.5 12.5V4.5h8l9 9-8 8z"/><circle cx="8" cy="9" r="1.3"/>',
  noads: '<circle cx="12" cy="12" r="8.5"/><path d="M6 6l12 12"/>',
  nouser: '<circle cx="10" cy="8" r="3.5"/><path d="M3.5 20c.6-3.6 3.2-5.5 6.5-5.5 1.2 0 2.3.3 3.3.7M16 15l5 5M21 15l-5 5"/>',
  chart: '<path d="M5 20V11M12 20V4M19 20v-6"/>',
  heart: '<path d="M12 20s-7.5-4.6-7.5-10A4.2 4.2 0 0 1 12 7.5 4.2 4.2 0 0 1 19.5 10c0 5.4-7.5 10-7.5 10z"/>',
  export: '<path d="M12 15V3.5M7.5 8L12 3.5 16.5 8M5 13v6.5h14V13"/>',
  code: '<path d="M8.5 7l-5 5 5 5M15.5 7l5 5-5 5"/>',
};
export const icon = (name, size = 24) =>
  `<svg class="ic" width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" aria-hidden="true">${ICONS[name]}</svg>`;

/** Builds the helpers every page gets. `asset` maps a source asset to its hashed URL. */
export function makeCtx(config, asset) {
  const abs = (path) => config.siteUrl + path;
  const { ios, android } = config.stores;

  /** A real screenshot in a CSS phone frame. */
  const shot = (name, { eager = false, sizes = '(min-width: 48rem) 280px, 64vw' } = {}) => {
    const a = asset(`img/${name}-360.webp`), b = asset(`img/${name}-720.webp`);
    return `<span class="phone"><img src="${a}" srcset="${a} 360w, ${b} 720w" sizes="${sizes}" width="360" height="782" alt="${esc(SHOTS[name])}"${eager ? ' fetchpriority="high"' : ' loading="lazy" decoding="async"'}></span>`;
  };

  /** A screenshot on its gradient stage, for guides. */
  const figure = (name) => `<figure class="stage">${shot(name)}</figure>`;

  const btn = (cls, href, glyph, small, big) => href
    ? `<a class="btn ${cls}" href="${esc(href)}" rel="noopener">${icon(glyph, 22)}<span><small>${small}</small>${big}</span></a>`
    : `<span class="btn ${cls}">${icon(glyph, 22)}<span><small>${small}</small>${big}</span></span>`;
  const androidButton = () => android.state === 'live'
    ? btn('btn-store', android.url, 'play', 'Get it on', 'Google Play')
    : btn('btn-store', android.testingUrl, 'play', 'Join the beta on', 'Google Play');
  const iosButton = () => ios.state === 'live'
    ? btn('btn-store', ios.url, 'phone', 'Download on the', 'App Store')
    : btn('btn-soon', null, 'phone', 'Coming soon on the', 'App Store');

  /** One small line on where the stores stand; empty when both are live. */
  const storeStatus = () => {
    const notes = [];
    if (android.state !== 'live') notes.push(`Android: ${esc(android.note)}, <a href="mailto:${config.email}?subject=Fall%20Line%20Android%20beta">ask to join</a>.`);
    if (ios.state !== 'live') notes.push(`iPhone: ${esc(ios.note)}.`);
    return notes.length ? `<p class="status">${notes.join(' ')}</p>` : '';
  };

  const storeButtons = () =>
    `<ul class="stores" aria-label="Get the app"><li>${androidButton()}</li><li>${iosButton()}</li></ul>${storeStatus()}`;

  /** One sentence on availability, for llms.txt and FAQ answers. */
  const availabilityText = () => {
    const a = android.state === 'live'
      ? `On Android it is on Google Play (${android.url}).`
      : `On Android it is in closed beta on Google Play, with the public release expected in early January 2027 (beta: ${android.testingUrl}).`;
    const i = ios.state === 'live'
      ? `On iPhone it is on the App Store (${ios.url}).`
      : `On iPhone it is in App Store review and cannot be downloaded yet.`;
    return `${a} ${i}`;
  };

  /** The call to action: one per page, the target of every "Get the app" link. */
  const cta = (heading = 'Get Fall Line') =>
    `<aside class="cta" id="get" aria-label="Get the app"><img src="${asset('img/icon-96.png')}" width="56" height="56" alt="" loading="lazy"><h2>${heading}</h2><p>Tracking, offline piste maps, directions and friends. Free, with no ads and no account needed.</p>${storeButtons()}</aside>`;

  return { config, asset, abs, shot, figure, storeButtons, availabilityText, cta, esc, plain };
}

// ---- Page parts ------------------------------------------------------------

/** The coloured top of every page but the home page: breadcrumb, H1, quick answer. */
export const pageHead = (page, lead, meta = '') => `<header class="page-head">
<div class="narrow">
<nav class="crumbs" aria-label="Breadcrumb"><ol><li><a href="/">Fall Line</a></li>${page.guide ? '<li><a href="/guides/">Guides</a></li>' : ''}<li aria-current="page">${esc(page.crumb)}</li></ol></nav>
<h1>${page.h1}</h1>
<p class="lead">${lead}</p>${meta ? `\n<p class="meta">${meta}</p>` : ''}
</div>
</header>`;

/**
 * A comparison that is a table on wide screens and stacked cards on phones.
 * `cols` are the column headings after the row label; a row is
 * [label, ...cells], and an empty cell is left out on phones.
 */
export const cmpTable = (cols, rows, { cls = '', caption = '', corner = '' } = {}) => `<table class="cmp ${cls}">${caption ? `<caption>${caption}</caption>` : ''}
<thead><tr><th scope="col">${corner}</th>${cols.map((c) => `<th scope="col">${c}</th>`).join('')}</tr></thead>
<tbody>
${rows.map(([label, ...cells]) => `<tr><th scope="row">${label}</th>${cells.map((c, i) => `<td data-label="${esc(plain(cols[i]))}">${c || ''}</td>`).join('')}</tr>`).join('\n')}
</tbody>
</table>`;

// ---- JSON-LD ---------------------------------------------------------------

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
  if (android.state !== 'live') status.push('Android: closed beta on Google Play');
  if (ios.state !== 'live') status.push('iOS: in App Store review');
  const node = {
    '@type': 'MobileApplication',
    '@id': `${config.siteUrl}/#app`,
    name: config.name,
    alternateName: ['Fall Line', 'Fall Line Ski Tracker'],
    url: `${config.siteUrl}/`,
    description: 'The ski tracking app for Android and iPhone that does it all: detects runs and lifts automatically, shows offline OpenStreetMap piste maps with directions by piste and lift, and puts your friends on the map. Free, with no ads, no account needed and no subscription.',
    applicationCategory: 'SportsApplication',
    applicationSubCategory: 'Ski tracker',
    operatingSystem: 'Android, iOS',
    inLanguage: 'en',
    isAccessibleForFree: true,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'GBP', availability },
    author: { '@id': `${config.siteUrl}/#max-kendall` },
    publisher: { '@id': `${config.siteUrl}/#max-kendall` },
    license: 'https://www.gnu.org/licenses/gpl-3.0.html',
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
      'Free: no ads, no account needed, no subscription, no paid tier, no locked features',
      'Season history and personal bests',
      'Apple Health and Health Connect (heart rate, workouts)',
      'GPX export and import',
      'Open source (GPL-3.0)',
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
    headline: plain(page.h1 || page.title),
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

/** FAQPage for [question, answer-html] pairs shown on the page as H3s. */
export function faqNode(ctx, page, items) {
  const url = `${ctx.config.siteUrl}${page.path}`;
  return {
    '@type': 'FAQPage',
    '@id': `${url}#faq`,
    url,
    inLanguage: 'en-GB',
    dateModified: page.updated || ctx.config.updated,
    mainEntity: items.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: plain(a) } })),
  };
}

/** Questions as cards (check.mjs wants each JSON-LD question visible as an H3). */
export const qaList = (items) =>
  `<div class="qa">\n${items.map(([q, a]) => `<div><h3>${q}</h3>\n${a}</div>`).join('\n')}\n</div>`;

// ---- Page shell ------------------------------------------------------------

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
  const brandIcon = asset('img/icon-96.png');
  const current = (href) => (href === page.path || (href === '/guides/' && page.guide)) ? ' aria-current="page"' : '';
  const links = NAV.map(([href, label]) => `<li><a href="${href}"${current(href)}>${label}</a></li>`).join('');
  const preload = page.preloadShot
    ? `<link rel="preload" as="image" type="image/webp" href="${asset(`img/${page.preloadShot}-360.webp`)}" imagesrcset="${asset(`img/${page.preloadShot}-360.webp`)} 360w, ${asset(`img/${page.preloadShot}-720.webp`)} 720w" imagesizes="(min-width: 48rem) 280px, 64vw" fetchpriority="high">`
    : '';
  const ogType = isHome ? 'website' : 'article';
  const body = page.body(ctx, page);
  // Every page has exactly one call to action (id="get"); pages that do not
  // place their own get it above the footer.
  const closing = body.includes('id="get"') ? '' : `<div class="closing"><div class="narrow">${ctx.cta()}</div></div>`;
  const trademark = page.slopesIntent || page.path === '/guides/'
    ? ' Slopes is a trademark of its owner; Fall Line is not affiliated.'
    : (page.otherApps ? ' App names are trademarks of their owners; Fall Line is not affiliated.' : '');

  return `<!doctype html>
<html lang="en-GB">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${esc(page.title)}</title>
<meta name="description" content="${esc(page.description)}">
${is404 ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${canonical}">`}
<meta name="author" content="${esc(config.author)}">
<meta name="theme-color" content="#082c4c">
<meta property="og:type" content="${ogType}">
<meta property="og:site_name" content="${esc(config.name)}">
<meta property="og:locale" content="en_GB">
<meta property="og:title" content="${esc(page.ogTitle || page.title)}">
<meta property="og:description" content="${esc(page.description)}">
<meta property="og:url" content="${canonical}">
<meta property="og:image" content="${config.siteUrl}/og.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="Fall Line: Ski Tracker. The best ski tracker for Android and iPhone, and it's free, shown on two phone screens.">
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
<a class="brand" href="/"${isHome ? ' aria-current="page"' : ''}><img src="${brandIcon}" width="32" height="32" alt=""> Fall Line</a>
<nav class="nav-wide" aria-label="Main"><ul>${links}</ul></nav>
<a class="get" href="#get">Get the app</a>
<details class="nav-menu"><summary aria-label="Menu">${icon('menu')}</summary><nav aria-label="Menu"><ul>${links}</ul></nav></details>
</div>
</header>
<main id="main">
${body}
</main>
${closing}
<footer class="site-footer">
<div class="wrap">
<ul class="foot-links">
<li><a href="/">Home</a></li>
<li><a href="/how-to-track-skiing-with-your-phone/">Tracking guide</a></li>
<li><a href="/ski-with-friends-location-sharing/">Friends guide</a></li>
<li><a href="/compare/">Compare ski trackers</a></li>
<li><a href="/guides/">All guides</a></li>
<li><a href="/faq/">FAQ</a></li>
<li><a href="/privacy/">Privacy</a></li>
<li><a href="${config.github}" rel="noopener">GitHub</a></li>
<li><a href="${esc(config.donate)}" target="_blank" rel="noopener noreferrer">Support Fall Line</a></li>
<li><!--email_off--><a href="mailto:${config.email}">Contact</a><!--/email_off--></li>
</ul>
<p class="legal">Made by ${esc(config.author)} in the UK. Map data © <a href="https://www.openstreetmap.org/copyright" rel="noopener">OpenStreetMap</a> contributors.${trademark}</p>
</div>
</footer>
</body>
</html>
`;
}

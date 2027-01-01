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

const HOME_LANGUAGES = [
  ['/', 'en-GB', 'English'],
  ['/de/', 'de-DE', 'Deutsch'],
  ['/fr/', 'fr-FR', 'Français'],
];

const ENGLISH_FOOTER_LINKS = [
  ['/', 'Home'],
  ['/how-to-track-skiing-with-your-phone/', 'Tracking guide'],
  ['/ski-with-friends-location-sharing/', 'Friends guide'],
  ['/compare/', 'Compare ski trackers'],
  ['/guides/', 'All guides'],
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

const STORE_LABELS = {
  iosLive: ['Download on the', 'App Store'],
  iosSoon: ['Coming soon on the', 'App Store'],
  androidLive: ['Get it on', 'Google Play'],
  androidBeta: ['Android closed beta', 'Request Android beta'],
  note: (platform, status) => `${platform}: ${status}.`,
};

/** Builds the helpers every page gets. `asset` maps a source asset to its hashed URL. */
export function makeCtx(config, asset, locale) {
  const abs = (path) => config.siteUrl + path;
  const { ios, android } = config.stores;
  const shots = locale?.shots || SHOTS;
  const stores = locale?.stores || STORE_LABELS;
  const getApp = locale?.getApp || 'Get the app';

  /** A real screenshot in a CSS phone frame. */
  const shot = (name, { eager = false, sizes = '(min-width: 48rem) 280px, 64vw' } = {}) => {
    const a = asset(`img/${name}-360.webp`), b = asset(`img/${name}-720.webp`);
    return `<span class="phone"><img src="${a}" srcset="${a} 360w, ${b} 720w" sizes="${sizes}" width="360" height="782" alt="${esc(shots[name])}"${eager ? ' fetchpriority="high"' : ' loading="lazy" decoding="async"'}></span>`;
  };

  /** A screenshot on its gradient stage, for guides. */
  const figure = (name) => `<figure class="stage">${shot(name)}</figure>`;

  const btn = (cls, href, glyph, small, big) => href
    ? `<a class="btn ${cls}" href="${esc(href)}" rel="noopener">${icon(glyph, 22)}<span><small>${esc(small)}</small>${esc(big)}</span></a>`
    : `<span class="btn ${cls}">${icon(glyph, 22)}<span><small>${esc(small)}</small>${esc(big)}</span></span>`;
  const androidButton = () => android.state === 'live'
    ? btn('btn-store', android.url, 'play', ...stores.androidLive)
    : `<!--email_off-->${btn('btn-secondary', android.betaRequestUrl, 'play', ...stores.androidBeta)}<!--/email_off-->`;
  const iosButton = () => ios.state === 'live'
    ? btn('btn-store', ios.url, 'phone', ...stores.iosLive)
    : btn('btn-soon', null, 'phone', ...stores.iosSoon);

  const storeNotes = () => {
    const notes = [];
    if (android.state !== 'live') notes.push(stores.note('Android', android.notes?.[locale?.lang] || android.note));
    if (ios.state !== 'live') notes.push(stores.note('iPhone', ios.notes?.[locale?.lang] || ios.note));
    return notes.join(' ');
  };

  const storeButtons = () => {
    const status = storeNotes();
    return `<ul class="stores" aria-label="${esc(getApp)}"><li>${iosButton()}</li><li>${androidButton()}</li></ul>${status ? `<p class="status">${esc(status)}</p>` : ''}`;
  };

  /** The call to action: one per page, the target of every "Get the app" link. */
  const cta = (heading = locale?.cta.heading || 'Get Fall Line') =>
    `<aside class="cta" id="get" aria-label="${esc(getApp)}"><img src="${asset('img/icon-96.png')}" width="56" height="56" alt="" loading="lazy"><h2>${heading}</h2><p>${locale?.cta.text || 'Tracking, offline piste maps, directions and friends. Free, with no ads and no account needed.'}</p>${storeButtons()}</aside>`;

  return { config, asset, abs, shot, shots, figure, storeButtons, storeNotes, cta, esc, plain };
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

export function appNode(config, ctx, page) {
  const { locale } = page;
  const { ios, android } = config.stores;
  const live = [];
  if (ios.state === 'live') live.push(ios.url);
  if (android.state === 'live') live.push(android.url);
  const availability = live.length
    ? 'https://schema.org/InStock'
    : (android.state === 'testing' ? 'https://schema.org/LimitedAvailability' : 'https://schema.org/PreOrder');
  const status = [];
  if (android.state !== 'live') status.push('Android: closed beta, request access by email');
  if (ios.state !== 'live') status.push('iOS: in App Store review');
  const node = {
    '@type': 'MobileApplication',
    '@id': `${config.siteUrl}/#app`,
    name: config.name,
    alternateName: ['Fall Line', 'Fall Line Ski Tracker'],
    url: `${config.siteUrl}/`,
    description: locale ? page.description : 'The ski tracking app for Android and iPhone that does it all: detects runs and lifts automatically, shows offline OpenStreetMap piste maps with directions by piste and lift, and puts your friends on the map. Free, with no ads, no account needed and no subscription.',
    applicationCategory: 'SportsApplication',
    applicationSubCategory: locale?.appCategory || 'Ski tracker',
    operatingSystem: 'Android, iOS',
    inLanguage: locale?.lang || 'en-GB',
    isAccessibleForFree: true,
    offers: { '@type': 'Offer', price: '0', priceCurrency: 'GBP', availability },
    author: { '@id': `${config.siteUrl}/#max-kendall` },
    publisher: { '@id': `${config.siteUrl}/#max-kendall` },
    license: 'https://www.gnu.org/licenses/gpl-3.0.html',
    sameAs: [config.github],
    image: `${config.siteUrl}/icon-512.png`,
    screenshot: ['track', 'lift', 'map', 'friends', 'day', 'directions', 'history'].map((n) => ({
      '@type': 'ImageObject', url: ctx.abs(ctx.asset(`img/${n}-720.webp`)), width: 720, height: 1564, caption: ctx.shots[n],
    })),
    featureList: locale?.appFeatures || [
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
  if (status.length) node.releaseNotes = locale ? ctx.storeNotes() : `Availability in ${config.comparisonChecked}: ${status.join('; ')}.`;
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

/** FAQPage for [question, answer-html] pairs visible on the page. */
export function faqNode(ctx, page, items) {
  const url = `${ctx.config.siteUrl}${page.path}`;
  return {
    '@type': 'FAQPage',
    '@id': `${url}#faq`,
    url,
    inLanguage: page.locale?.lang || 'en-GB',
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
  const { locale } = page;
  const isHome = HOME_LANGUAGES.some(([path]) => path === page.path);
  const lang = locale?.lang || 'en-GB';
  const is404 = page.path === '/404.html';
  const canonical = abs(page.path);
  const graph = [];
  if (!is404) {
    graph.push({
      '@type': 'WebSite', '@id': `${config.siteUrl}/#website`, url: `${config.siteUrl}/`, name: config.name,
      alternateName: 'Fall Line', inLanguage: lang, publisher: { '@id': `${config.siteUrl}/#max-kendall` },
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
  const links = (locale?.nav || NAV).map(([href, label]) => `<li><a href="${href}"${current(href)}>${esc(label)}</a></li>`).join('');
  const alternates = isHome ? [...HOME_LANGUAGES, ['/', 'x-default']]
    : page.selfHreflang ? [[page.path, lang]] : [];
  const alternateLinks = alternates.map(([path, language]) =>
    `<link rel="alternate" hreflang="${language}" href="${abs(path)}">\n`).join('');
  const languageSwitcher = isHome
    ? `<nav class="language-switcher" aria-label="${esc(locale?.languageNav || 'Language')}">${HOME_LANGUAGES.map(([path, language, label]) =>
      `<a href="${path}" lang="${language}" hreflang="${language}"${current(path)}>${label}</a>`).join(' <span aria-hidden="true">·</span> ')}</nav>\n`
    : '';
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
  const mapLink = '<a href="https://www.openstreetmap.org/copyright" rel="noopener">OpenStreetMap</a>';
  const author = esc(config.author);
  const legal = locale ? locale.legal(author, mapLink) : `© 2026 ${author}. Made in the UK. Map data © ${mapLink} contributors.`;
  const menu = locale?.menu || 'Menu';
  const footerLinks = locale ? '' : ENGLISH_FOOTER_LINKS.map(([href, label]) =>
    `<li><a href="${href}">${label}</a></li>\n`).join('');

  return `<!doctype html>
<html lang="${lang}">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">
<title>${esc(page.title)}</title>
<meta name="description" content="${esc(page.description)}">
${is404 ? '<meta name="robots" content="noindex">' : `<link rel="canonical" href="${canonical}">`}
${alternateLinks}<meta name="author" content="${author}">
<meta name="theme-color" content="#082c4c">
<meta property="og:type" content="${ogType}">
<meta property="og:site_name" content="${esc(config.name)}">
<meta property="og:locale" content="${lang.replace('-', '_')}">
<meta property="og:title" content="${esc(page.ogTitle || page.title)}">
<meta property="og:description" content="${esc(page.description)}">
${is404 ? '' : `<meta property="og:url" content="${canonical}">\n`}<meta property="og:image" content="${config.siteUrl}/og.png">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="${esc(locale?.ogImageAlt || "Fall Line: Ski Tracker. The best ski tracker for Android and iPhone, and it's free, shown on two phone screens.")}">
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
<a class="skip" href="#main">${esc(locale?.skip || 'Skip to content')}</a>
<header class="site-header">
<div class="wrap">
<a class="brand" href="${isHome ? page.path : '/'}"${isHome ? ' aria-current="page"' : ''}><img src="${brandIcon}" width="32" height="32" alt=""> Fall Line</a>
<nav class="nav-wide" aria-label="${esc(locale?.mainNav || 'Main')}"><ul>${links}</ul></nav>
<a class="get" href="#get">${esc(locale?.getApp || 'Get the app')}</a>
<details class="nav-menu"><summary aria-label="${esc(menu)}">${icon('menu')}</summary><nav aria-label="${esc(menu)}"><ul>${links}</ul></nav></details>
</div>
</header>
<main id="main">
${body}
</main>
${closing}
<footer class="site-footer">
<div class="wrap">
${languageSwitcher}<ul class="foot-links">
${footerLinks}<li><a href="/privacy/">${esc(locale?.privacy || 'Privacy')}</a></li>
<li><a href="${config.github}" rel="noopener">GitHub</a></li>
<li><a href="${esc(config.donate)}" target="_blank" rel="noopener noreferrer">${esc(locale?.support || 'Support Fall Line')}</a></li>
<li><!--email_off--><a href="mailto:${config.email}">${esc(locale?.contact || 'Contact')}</a><!--/email_off--></li>
</ul>
<p class="legal">${legal}${trademark}</p>
<p class="legal more-apps">${esc(locale?.moreApps || 'More free apps by Max')}: <a href="https://simmer.maxkendall.com/">Simmer</a> · <a href="https://speakercast.maxkendall.com/">Speakercast</a> · <a href="https://daybreak.maxkendall.com/">Daybreak</a> · <a href="https://cadence.maxkendall.com/">Cadence</a> · <a href="https://taskbounty.maxkendall.com/">TaskBounty</a> · <a href="https://github.com/madmax755/openring">OpenRing</a></p>
</div>
</footer>
</body>
</html>
`;
}

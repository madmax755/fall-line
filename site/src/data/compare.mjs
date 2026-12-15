// Used only by /compare/ and /apps-like-slopes/: the rest of the site, and the
// llms files, present Fall Line on its own and name no other app.
//
// Facts about other ski tracking apps, as published by their makers or their
// store listings. Checked on 15 December 2026; prices are UK App Store prices.
// When re-checking, update the cells, SOURCES and "comparisonChecked" in
// config.json together.
//
// Say only what a source says. Where a source says nothing, the cell is ''
// and is left out of the page: never guess, and never write a "no" that no
// source gives.

export const APPS = ['Fall Line', 'Slopes', 'Ski Tracks', 'Skiline', 'Snow Tracker', 'Strava'];

/** Rows of the comparison table: [label, ...one cell per app in APPS order]. */
export const ROWS = [
  ['Price',
    'Free. Nothing to buy',
    'Free version; Plus £29.99 a year',
    'Free download; premium £49.99 a year',
    'Free',
    'Free with ads; purchases from £0.49',
    'Free account; subscription from £54.99 a year'],
  ['Ads', 'None', 'None', 'None listed', 'None listed', 'Yes, in the free version', ''],
  ['Account', 'Optional', 'Optional', 'Sign-in offered for backup', 'Required', '', 'Required'],
  ['Runs on',
    'Android, iPhone',
    'iPhone, Android, Apple Watch',
    'iPhone, Android, Apple Watch',
    'iPhone, Android, web',
    'Android, iPhone, iPad',
    'iPhone, Android, Apple Watch, Wear OS'],
  ['Records by',
    'Phone GPS and barometer',
    'Phone GPS or Apple Watch',
    'Phone GPS or Apple Watch',
    'Ski pass scans at partner resorts',
    'Phone GPS',
    'Phone GPS or watch'],
  ['Piste maps',
    'Free, from OpenStreetMap',
    'Paid tiers; 2,000+ resorts',
    'Resort runs and lifts',
    '',
    '',
    'Runs and lifts on the map'],
  ['Offline maps', 'Free, any ski area', 'Paid tiers', 'Yes', '', '', ''],
  ['Directions by piste and lift', 'Free, worked out on the phone', 'Route drawing in Explore (iPhone)', '', '', '', ''],
  ['Friends\' live location', 'Free, by group code', 'Free, at the same resort', 'Yes, opt-in', '', '', ''],
  ['GPX', 'Export and import', 'Export', 'Import', '', 'Import', ''],
];

/** Sources by app: [app, [short label, URL]...]. */
export const SOURCES = [
  ['Slopes', ['website', 'https://getslopes.com/'], ['plans', 'https://getslopes.com/premium'],
    ['location sharing', 'https://slopes.helpscoutdocs.com/article/185-how-to-use-location-sharing'],
    ['export', 'https://slopes.helpscoutdocs.com/article/13-can-i-export-my-data'],
    ['App Store', 'https://apps.apple.com/gb/app/slopes/id643351983'],
    ['Google Play', 'https://play.google.com/store/apps/details?id=com.consumedbycode.slopes']],
  ['Ski Tracks', ['website', 'https://www.skitracks.com/'],
    ['App Store', 'https://apps.apple.com/gb/app/ski-tracks/id365724094'],
    ['Google Play', 'https://play.google.com/store/apps/details?id=com.corecoders.skitracks']],
  ['Skiline', ['web app', 'https://app.skiline.cc/'],
    ['App Store', 'https://apps.apple.com/gb/app/skiline/id406479148'],
    ['Google Play', 'https://play.google.com/store/apps/details?id=cc.skiline.android']],
  ['Snow Tracker', ['App Store', 'https://apps.apple.com/gb/app/ski-tracks-snow-tracking/id1196252184'],
    ['Google Play', 'https://play.google.com/store/apps/details?id=com.exatools.skitracker']],
  ['Strava', ['sport types', 'https://support.strava.com/hc/en-us/articles/216919407-Supported-Sport-Types-on-Strava'],
    ['App Store', 'https://apps.apple.com/gb/app/strava-run-bike-walk/id426826309'],
    ['Google Play', 'https://play.google.com/store/apps/details?id=com.strava'],
    ['T3 on the November 2025 update', 'https://www.t3.com/active/strava-winter-sport-updates-nov-2025']],
];

/** The footnote: small links grouped by app. `skip` leaves apps out. */
export const sourcesNote = (checked, skip = []) =>
  `<p class="sources" id="sources">Sources, read ${checked}. ${SOURCES.filter(([app]) => !skip.includes(app)).map(([app, ...links]) =>
    `${app}: ${links.map(([label, url]) => `<a href="${url}" rel="noopener nofollow">${label}</a>`).join(', ')}.`).join(' ')}</p>`;

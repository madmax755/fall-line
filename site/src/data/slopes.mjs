// Facts about the Slopes app (Breakpoint Studio) used by the Slopes guides,
// each with its source. Everything here was read on 15 December 2026.
// When re-checking, update PRICES, the cells and sentences in the pages that
// quote them, CHECKED below and "comparisonChecked" in config.json together.
//
// Say only what a source says. Where a source says nothing, leave the cell or
// the sentence out: an empty cell is dropped from the page.
//
// These pages, /compare/ and /guides/ are the only places on the site where
// another app may be named (check.mjs enforces it).

import { cmpTable } from '../layout.mjs';

export const CHECKED = '15 December 2026';

/** In-app purchases as listed on the UK and US App Store pages. */
export const PRICES = [
  ['Slopes Plus, a year', '£29.99', '$34.99'],
  ['Slopes Explore, a year', '£79.99', '$79.99'],
  ['Day pass', '£3.99', '$3.99'],
  ['Seven day passes', '£11.99', '$11.99'],
  ['Plus, family, a year', '£49.99', '$59.99'],
  ['Explore, family, a year', '£129.00', '$139.00'],
];

/** Sources: [short label for the footnote, URL]. */
export const SRC = {
  plans: ['Slopes plans', 'https://getslopes.com/premium'],
  site: ['Slopes website', 'https://getslopes.com/'],
  appStoreUk: ['App Store (UK)', 'https://apps.apple.com/gb/app/slopes/id643351983'],
  appStoreUs: ['App Store (US)', 'https://apps.apple.com/us/app/slopes/id643351983'],
  play: ['Google Play', 'https://play.google.com/store/apps/details?id=com.consumedbycode.slopes'],
  androidNotes: ['Android release notes', 'https://getslopes.com/whatsnew_android'],
  helpPremium: ['Slopes help: Premium', 'https://slopes.helpscoutdocs.com/article/19-what-is-slopes-premium'],
  helpBilling: ['Slopes help: billing', 'https://slopes.helpscoutdocs.com/article/151-pricing-faq'],
  helpLocation: ['Slopes help: location sharing', 'https://slopes.helpscoutdocs.com/article/188-sharing-your-location-with-friends'],
  helpLocationHow: ['Slopes help: using location sharing', 'https://slopes.helpscoutdocs.com/article/185-how-to-use-location-sharing'],
  helpFriends: ['Slopes help: adding friends', 'https://slopes.helpscoutdocs.com/article/90-adding-friends-android'],
  helpExport: ['Slopes help: export', 'https://slopes.helpscoutdocs.com/article/13-can-i-export-my-data'],
  strava: ['Slopes and Strava', 'https://getslopes.com/partners/strava'],
};

export const priceTable = () => cmpTable(['UK', 'US'], PRICES, { cls: 'vs', corner: 'Slopes purchase' });

/** Fall Line and Slopes side by side: rows are [label, Fall Line, Slopes]. */
export const vsTable = (rows) => cmpTable(['Fall Line', 'Slopes'], rows, { cls: 'vs cols' });

/** The footnote every Slopes guide ends with: small links, no prose. */
export const footnote = (links) =>
  `<p class="sources" id="sources">Sources, read ${CHECKED}: ${links.map(([label, url]) => `<a href="${url}" rel="noopener nofollow">${label}</a>`).join(' · ')}.</p>`;
export const sources = (keys) => footnote(keys.map((k) => SRC[k]));

const RELATED = [
  ['/free-slopes-alternative/', 'Free features in Fall Line and Slopes'],
  ['/slopes-vs-fall-line/', 'Slopes vs Fall Line'],
  ['/slopes-free-version-and-prices/', 'Slopes prices'],
  ['/slopes-for-android/', 'Slopes on Android'],
  ['/slopes-friends-location-free/', 'Slopes friend location'],
  ['/apps-like-slopes/', 'Five ski trackers to compare with Slopes'],
  ['/compare/', 'Six apps compared'],
  ['/guides/', 'All guides'],
];

/** Links to the other guides about choosing an app. */
export const related = (path) => `<h2>More guides</h2>
<ul class="chips">
${RELATED.filter(([href]) => href !== path).map(([href, text]) => `<li><a href="${href}">${text}</a></li>`).join('\n')}
</ul>`;

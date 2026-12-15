// Facts about the Slopes app (Breakpoint Studio) used by the Slopes-intent
// guides, each with its source. Everything here was read on 15 December 2026.
// When re-checking, update PRICES, the sentences in the pages that quote
// them, and "comparisonChecked" in config.json together.
//
// Wording rules are those of compare.mjs: say only what a source says, write
// "not stated" where nothing was found, and make no judgements.
//
// These pages, /compare/ and /guides/ are the only places on the site where
// another app may be named (check.mjs enforces it).

import { plain } from '../layout.mjs';

/** In-app purchases as listed on the UK and US App Store pages. */
export const PRICES = [
  ['Slopes Plus (a year)', '£29.99', '$34.99'],
  ['Slopes Plus, family (a year)', '£49.99', '$59.99'],
  ['Slopes Explore (a year)', '£79.99', '$79.99'],
  ['Slopes Explore, family (a year)', '£129.00', '$139.00'],
  ['Single day pass', '£3.99', '$3.99'],
  ['Bundle of seven day passes', '£11.99', '$11.99'],
];

export const SRC = {
  plans: ['Slopes: plans, what each tier adds, and US prices', 'https://getslopes.com/premium'],
  site: ['Slopes: website', 'https://getslopes.com/'],
  appStoreUk: ['Slopes: App Store listing (UK), description and in-app purchases', 'https://apps.apple.com/gb/app/slopes/id643351983'],
  appStoreUs: ['Slopes: App Store listing (US), in-app purchases', 'https://apps.apple.com/us/app/slopes/id643351983'],
  play: ['Slopes: Google Play listing, description and developer replies', 'https://play.google.com/store/apps/details?id=com.consumedbycode.slopes'],
  androidNotes: ['Slopes: Android release notes', 'https://getslopes.com/whatsnew_android'],
  helpPremium: ['Slopes help: “What is Slopes Premium?”', 'https://slopes.helpscoutdocs.com/article/19-what-is-slopes-premium'],
  helpBilling: ['Slopes help: “Billing &amp; Purchases” (day passes, refunds, cross-platform purchases)', 'https://slopes.helpscoutdocs.com/article/151-pricing-faq'],
  helpLocation: ['Slopes help: “Sharing your location with friends”', 'https://slopes.helpscoutdocs.com/article/188-sharing-your-location-with-friends'],
  helpLocationHow: ['Slopes help: “How to use location sharing”', 'https://slopes.helpscoutdocs.com/article/185-how-to-use-location-sharing'],
  helpFriends: ['Slopes help: “Adding friends” (Android)', 'https://slopes.helpscoutdocs.com/article/90-adding-friends-android'],
  helpExport: ['Slopes help: “Can I export my data?”', 'https://slopes.helpscoutdocs.com/article/13-can-i-export-my-data'],
  strava: ['Slopes: Strava connection', 'https://getslopes.com/partners/strava'],
};

const link = (url, text) => `<a href="${url}" rel="noopener nofollow">${text}</a>`;

/** An inline link to one of the sources, e.g. src('plans', 'its plans page'). */
export const src = (key, text) => link(SRC[key][1], text);

export function priceTable() {
  return `<div class="table-wrap">
<table>
<thead><tr><th scope="col">Slopes purchase</th><th scope="col">UK App Store</th><th scope="col">US App Store</th></tr></thead>
<tbody>
${PRICES.map(([name, uk, us]) => `<tr><th scope="row">${name}</th><td>${uk}</td><td>${us}</td></tr>`).join('\n')}
</tbody>
</table>
</div>
<p class="small dim">Read on 15 December 2026 from the ${src('appStoreUk', 'UK')} and ${src('appStoreUs', 'US')} App Store listings. Prices vary by country and change; the listing shows today's.</p>`;
}

/** The "Sources" section that every Slopes-intent page ends with. */
export function sourcesSection(ctx, keys) {
  const { config } = ctx;
  return `<h2 id="sources">Sources</h2>
<p>Checked ${config.comparisonChecked}: every page below was read on 15 December 2026. Apps change, so treat the listing or the app itself as the final word, and please <a href="mailto:${config.email}?subject=Website%20correction">send a correction</a> if something here is out of date.</p>
<ul class="sources">
${keys.map((k) => `<li>${SRC[k][0]}: ${link(SRC[k][1], SRC[k][1].replace(/^https:\/\//, ''))}</li>`).join('\n')}
<li>Fall Line: <a href="${config.github}" rel="noopener">source code and documentation</a> and the <a href="/privacy/">privacy policy</a></li>
</ul>`;
}

/** Who wrote the page and why that matters; shown under each H1. */
export const byline = (ctx) =>
  `<p class="meta">By ${ctx.config.author}, developer of Fall Line. Slopes details checked ${ctx.config.comparisonChecked}.</p>`;

export const disclosure = (ctx) =>
  `<div class="note"><p><strong>Who is writing.</strong> This page is written by the maker of Fall Line, a different ski tracking app. Fall Line is not affiliated with Slopes or its maker, Breakpoint Studio. What is said about Slopes here comes from its own website, help pages and store listings, read in ${ctx.config.comparisonChecked} and listed under <a href="#sources">Sources</a>. “Not stated” means we did not find it stated, not that the app cannot do it.</p></div>`;

const RELATED = [
  ['/slopes-free-version-and-prices/', 'Slopes prices and the free version explained'],
  ['/slopes-vs-fall-line/', 'Slopes vs Fall Line, feature by feature'],
  ['/slopes-for-android/', 'Slopes on Android'],
  ['/slopes-friends-location-free/', 'Slopes friend location sharing'],
  ['/apps-like-slopes/', 'Apps like Slopes'],
  ['/free-slopes-alternative/', 'Fall Line as a free alternative to Slopes'],
  ['/compare/', 'Ski tracking apps compared in one table'],
];

/** Links to the other Slopes-intent guides and the comparison table. */
export function related(path) {
  return `<h2>Related guides</h2>
<ul>
${RELATED.filter(([href]) => href !== path).map(([href, text]) => `<li><a href="${href}">${text}</a></li>`).join('\n')}
<li><a href="/guides/">All guides</a></li>
</ul>`;
}

/** Questions as H3s (check.mjs wants each JSON-LD question visible like this). */
export const faqSection = (items, heading = 'Common questions') =>
  `<h2 id="questions">${heading}</h2>\n${items.map(([q, a]) => `<h3>${q}</h3>\n${a}`).join('\n')}`;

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

/** Where Fall Line can be had today, as a sentence of HTML. */
export function fallLineStatus(ctx) {
  const { ios, android } = ctx.config.stores;
  const a = android.state === 'live'
    ? `On Android it is <a href="${android.url}" rel="noopener">on Google Play</a>.`
    : `On Android it is in closed testing on Google Play, with the public release expected around early January 2027; you can <a href="${android.testingUrl}" rel="noopener">join the beta</a>.`;
  const i = ios.state === 'live'
    ? `On iPhone it is <a href="${ios.url}" rel="noopener">on the App Store</a>.`
    : `On iPhone it was submitted to the App Store on 15 December 2026 and is awaiting Apple's review, so it cannot be downloaded there yet.`;
  return `${a} ${i}`;
}

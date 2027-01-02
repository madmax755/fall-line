import { appNode, esc, faqNode, icon } from '../layout.mjs';
import { faq } from '../data/faq.mjs';

// All three landing pages show the same features, in this order, before price.
const FEATURE_SHOTS = ['day', 'map', 'directions', 'friends'];
const FREE_ICONS = ['tag', 'noads', 'nouser'];
const MORE_ICONS = ['chart', 'heart', 'export', 'code'];

export function makeHomePage(page, copy) {
  const englishLink = page.locale ? ' hreflang="en-GB"' : '';
  const quickAnswers = (ctx) => copy.questions || faq(ctx).filter(({ home }) => home).map(({ q, a }) => [q, a]);
  return {
    ...page,
    preloadShot: 'track',
    jsonld: (ctx) => [appNode(ctx.config, ctx, page), faqNode(ctx, page, quickAnswers(ctx))],
    body: (ctx) => {
      const { shot, storeButtons, config } = ctx;
      const cards = (items, icons) => items.map(([title, body], i) =>
        `<li>${icon(icons[i])}<h3>${title}</h3><p>${body.replace('{github}', esc(config.github))}</p></li>`).join('\n');
      return `
<section class="hero">
<div class="wrap">
<div>
<h1>${copy.h1}</h1>
<p class="lede">${copy.lede}</p>
<p class="free-badge"><strong>${copy.freeTitle}</strong> ${copy.badge}</p>
${storeButtons()}
</div>
<div class="hero-shot">${shot('track', { eager: true })}</div>
</div>
</section>

<section class="section" id="features">
<div class="wrap features">
${copy.features.map(([eyebrow, title, body], i) => `<div class="feature">
<div>
<p class="eyebrow">${eyebrow}</p>
<h2>${title}</h2>
<p>${body}</p>${i === 0 ? `\n<ul class="pills">${copy.pills.map((x) => `<li>${x}</li>`).join('')}</ul>` : ''}
${i === 0 && copy.androidGuideLink ? `<p><a class="more" href="/ski-tracker-app-for-android/">${copy.androidGuideLink} ${icon('arrow')}</a></p>` : ''}${i === 3 ? `<p><a class="more" href="/ski-with-friends-location-sharing/"${englishLink}>${copy.friendsLink} ${icon('arrow')}</a></p>` : ''}
</div>
<div class="stage">${shot(FEATURE_SHOTS[i])}</div>
</div>`).join('\n')}
</div>
</section>

<section class="section band" id="free">
<div class="wrap">
<div class="section-head">
<p class="eyebrow">${copy.priceLabel}</p>
<h2>${copy.freeTitle}</h2>
<p>${copy.freeIntro}</p>
</div>
<ul class="trio">
${cards(copy.freeCards, FREE_ICONS)}
</ul>
</div>
</section>

<section class="section" id="support">
<div class="wrap">
<div class="support">
<div>
<p class="eyebrow">${copy.supportLabel}</p>
<h2>${copy.supportTitle}</h2>
<p>${copy.supportText}</p>
</div>
<a class="btn btn-support" href="${esc(config.donate)}" target="_blank" rel="noopener noreferrer">${icon('heart', 22)} ${copy.supportTitle}</a>
</div>
</div>
</section>

<section class="section" id="more">
<div class="wrap">
<div class="section-head">
<p class="eyebrow">${copy.moreLabel}</p>
<h2>${copy.moreTitle}</h2>
</div>
<ul class="cards">
${cards(copy.moreCards, MORE_ICONS)}
</ul>
</div>
</section>

<section class="section band" id="questions">
<div class="narrow">
<div class="section-head">
<p class="eyebrow">${copy.questionsLabel}</p>
<h2>${copy.questionsTitle}</h2>
</div>
<div class="faq-teaser" id="faq">
${quickAnswers(ctx).map(([q, a]) => `<details><summary>${q}</summary>${a}</details>`).join('\n')}
</div>
<p><a class="more" href="/faq/"${englishLink}>${copy.faqLink} ${icon('arrow')}</a> &nbsp; <a class="more" href="/how-to-track-skiing-with-your-phone/"${englishLink}>${copy.trackingLink} ${icon('arrow')}</a></p>
</div>
</section>
`;
    },
  };
}

export default makeHomePage({
  path: '/',
  title: 'Fall Line | The best ski tracker app, and it’s free',
  description: 'Automatic run and lift tracking, offline piste maps, directions and friends on the map. Fall Line is a free ski tracker. No ads, no sign-up needed.',
}, {
  h1: 'The <em>best</em> ski tracker app.',
  lede: 'Accurate automatic run and lift tracking. Offline piste maps for resorts worldwide. Directions by piste and lift. Your friends on the map.',
  freeTitle: "And it's free.",
  badge: 'No ads, no account needed.',
  androidGuideLink: 'How to track skiing on Android',
  features: [
    ['Tracking', 'Press start. Ski.',
      'Fall Line records from your pocket and finds every run and lift by itself, accurately. No buttons on the chairlift.'],
    ['Offline maps', 'Piste maps that work with no signal',
      'Pistes and lifts for any resort mapped in OpenStreetMap, coloured by difficulty. Save your ski area on Wi-Fi and use it offline.'],
    ['Directions', 'Directions by piste and lift',
      'The fastest or easiest way to any lift, piste or restaurant, step by step. It works offline and knows when to leave for the last lift.'],
    ['Friends', 'See your friends on the map',
      'Share a group code and everyone appears on the piste map, Android and iPhone alike. Set a meet-up point and get directions to it.'],
  ],
  pills: ['Speed', 'Vertical', 'Distance', 'Runs'],
  friendsLink: 'How ski location sharing works',
  priceLabel: 'The price',
  freeIntro: 'A free ski tracker with every feature included.',
  freeCards: [
    ['No subscription', 'No paid tier, no subscriptions, and no locked features.'],
    ['No ads', 'No adverts and no analytics.'],
    ['No account needed', 'Install it and press start.'],
  ],
  supportLabel: 'Optional',
  supportTitle: 'Support Fall Line',
  supportText: 'Fall Line is 100% free: no paywalls, no subscriptions, no locked features. Tips are optional. £5 suggested, if you fancy it. It helps cover map tiles, servers and ongoing development.',
  moreLabel: 'Also included',
  moreTitle: 'And the rest',
  moreCards: [
    ['Seasons and history', 'Season totals, personal bests and every day you have skied.'],
    ['Apple Health and Health Connect', 'Heart rate along your runs. Each ski day saved as a workout.'],
    ['GPX export', 'Your days stay on your phone. Export one or all of them.'],
    ['Open source', 'GPL-3.0, with the app and its server <a href="{github}" rel="noopener">on GitHub</a>.'],
  ],
  questionsLabel: 'Questions',
  questionsTitle: 'Quick answers',
  faqLink: 'Fall Line FAQ',
  trackingLink: 'How to track skiing with your phone',
});

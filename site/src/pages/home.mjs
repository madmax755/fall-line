import { appNode, esc, faqNode, icon } from '../layout.mjs';
import { faq } from '../data/faq.mjs';

const quickAnswers = (ctx) => faq(ctx).filter(({ home }) => home).map(({ q, a }) => [q, a]);

// What we sell, in this order: tracking, offline maps, directions, friends.
// Free comes after them, as the bonus.
const FEATURES = [
  ['day', 'Tracking', 'Press start. Ski.',
    'Fall Line records from your pocket and finds every run and lift by itself, accurately. No buttons on the chairlift.',
    ['Speed', 'Vertical', 'Distance', 'Runs']],
  ['map', 'Offline maps', 'Piste maps that work with no signal',
    'Pistes and lifts for any resort mapped in OpenStreetMap, coloured by difficulty. Save your ski area on Wi-Fi and use it offline.'],
  ['directions', 'Directions', 'Directions by piste and lift',
    'The fastest or easiest way to any lift, piste or restaurant, step by step. It works offline and knows when to leave for the last lift.'],
  ['friends', 'Friends', 'See your friends on the map',
    'Share a group code and everyone appears on the piste map, Android and iPhone alike. Set a meet-up point and get directions to it.'],
];

export default {
  path: '/',
  title: 'Fall Line | The best ski tracker app, and it’s free',
  description: 'Automatic run and lift tracking, offline piste maps, directions and friends on the map. Fall Line is a free ski tracker. No ads, no sign-up needed.',
  preloadShot: 'track',
  jsonld: (ctx, page) => [appNode(ctx.config, ctx), faqNode(ctx, page, quickAnswers(ctx))],
  body: (ctx) => {
    const { shot, storeButtons, config } = ctx;
    return `
<section class="hero">
<div class="wrap">
<div>
<h1>The <em>best</em> ski tracker app.</h1>
<p class="lede">Accurate automatic run and lift tracking. Offline piste maps for resorts worldwide. Directions by piste and lift. Your friends on the map.</p>
<p class="free-badge"><strong>And it's free.</strong> No ads, no account needed.</p>
${storeButtons()}
</div>
<div class="hero-shot">${shot('track', { eager: true })}</div>
</div>
</section>

<section class="section" id="features">
<div class="wrap features">
${FEATURES.map(([img, eyebrow, h, p, pills]) => `<div class="feature">
<div>
<p class="eyebrow">${eyebrow}</p>
<h2>${h}</h2>
<p>${p}</p>${pills ? `\n<ul class="pills">${pills.map((x) => `<li>${x}</li>`).join('')}</ul>` : ''}${img === 'friends' ? '\n<p><a class="more" href="/ski-with-friends-location-sharing/">How ski location sharing works ' + icon('arrow') + '</a></p>' : ''}
</div>
<div class="stage">${shot(img)}</div>
</div>`).join('\n')}
</div>
</section>

<section class="section band" id="free">
<div class="wrap">
<div class="section-head">
<p class="eyebrow">The price</p>
<h2>And it's free.</h2>
<p>A free ski tracker with every feature included.</p>
</div>
<ul class="trio">
<li>${icon('tag')}<h3>No subscription</h3><p>No paid tier, no subscriptions, and no locked features.</p></li>
<li>${icon('noads')}<h3>No ads</h3><p>No adverts and no analytics.</p></li>
<li>${icon('nouser')}<h3>No account needed</h3><p>Install it and press start.</p></li>
</ul>
</div>
</section>

<section class="section" id="support">
<div class="wrap">
<div class="support">
<div>
<p class="eyebrow">Optional</p>
<h2>Support Fall Line</h2>
<p>Fall Line is 100% free: no paywalls, no subscriptions, no locked features. Tips are optional. £5 suggested, if you fancy it. It helps cover map tiles, servers and ongoing development.</p>
</div>
<a class="btn btn-support" href="${esc(config.donate)}" target="_blank" rel="noopener noreferrer">${icon('heart', 22)} Support Fall Line</a>
</div>
</div>
</section>

<section class="section" id="more">
<div class="wrap">
<div class="section-head">
<p class="eyebrow">Also included</p>
<h2>And the rest</h2>
</div>
<ul class="cards">
<li>${icon('chart')}<h3>Seasons and history</h3><p>Season totals, personal bests and every day you have skied.</p></li>
<li>${icon('heart')}<h3>Apple Health and Health Connect</h3><p>Heart rate along your runs. Each ski day saved as a workout.</p></li>
<li>${icon('export')}<h3>GPX export</h3><p>Your days stay on your phone. Export one or all of them.</p></li>
<li>${icon('code')}<h3>Open source</h3><p>GPL-3.0, with the app and its server <a href="${config.github}" rel="noopener">on GitHub</a>.</p></li>
</ul>
</div>
</section>

<section class="section band" id="questions">
<div class="narrow">
<div class="section-head">
<p class="eyebrow">Questions</p>
<h2>Quick answers</h2>
</div>
<div class="faq-teaser" id="faq">
${quickAnswers(ctx).map(([q, a]) => `<details><summary>${q}</summary>${a}</details>`).join('\n')}
</div>
<p><a class="more" href="/faq/">Fall Line FAQ ${icon('arrow')}</a> &nbsp; <a class="more" href="/how-to-track-skiing-with-your-phone/">How to track skiing with your phone ${icon('arrow')}</a></p>
</div>
</section>
`;
  },
};

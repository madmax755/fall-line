import { appNode } from '../layout.mjs';
import { faq } from '../data/faq.mjs';

export default {
  path: '/',
  title: 'Fall Line: Ski Tracker | Free ski tracking app for Android and iPhone',
  ogTitle: 'Fall Line: a free ski tracking app for Android and iPhone',
  description: 'Fall Line is a free ski tracker for Android and iPhone: automatic run and lift detection, offline piste maps, live friend locations. No ads, no account.',
  preloadShot: 'track',
  jsonld: (ctx) => [appNode(ctx.config, ctx)],
  body: (ctx) => {
    const { shot, storeButtons, config } = ctx;
    const teaser = faq(ctx).flatMap((g) => g.items).filter((i) => i.home);
    const gallery = [
      ['track', 'Live speed, the current run and today\'s totals'],
      ['lift', 'On a lift: how far to the top'],
      ['map', 'Piste map with your track and friends'],
      ['day', 'The day afterwards, run by run'],
      ['directions', 'Directions by piste and lift'],
      ['friends', 'Your group and the meet-up point'],
      ['history', 'Season totals and personal bests'],
    ];
    return `
<section class="hero">
<div class="wrap">
<div>
<h1>Fall Line <span>Ski Tracker</span></h1>
<p class="lede">A free ski tracking app for Android and iPhone. It records your day by GPS, tells runs from lifts by itself, and shows your friends on a piste map that works without signal.</p>
<ul class="facts"><li>Free</li><li>No adverts</li><li>No account</li><li>Works offline</li></ul>
${storeButtons()}
</div>
<div class="hero-shot">${shot('track', { eager: true })}</div>
</div>
</section>

<section class="section" id="features">
<div class="wrap">
<p class="eyebrow">What it does</p>
<h2>Press start, put the phone away, ski</h2>
<p class="lead">Fall Line records in your pocket with the screen off. At the end of the day every run and every lift is there, with nothing to start, stop or tag by hand.</p>
<ul class="grid">
<li class="card"><h3>Automatic runs and lifts</h3><p>Lifts, runs and stops are worked out from your GPS track, using the barometer where the phone has one. Queues and lunch are kept out of your skiing time.</p></li>
<li class="card"><h3>Speed, vertical and distance</h3><p>Live speed and the run in progress with its piste name; top speed, vertical, distance and time for each run and for the whole day.</p></li>
<li class="card"><h3>Offline piste maps</h3><p>Pistes and lifts drawn from OpenStreetMap with difficulty colours and names. Save any ski area before you travel and use it with no signal.</p></li>
<li class="card"><h3>Directions by piste and lift</h3><p>The fastest or easiest way to any lift, piste, restaurant or pin, step by step, worked out on the phone. It can avoid black pistes and tells you when to leave for the last lift.</p></li>
<li class="card"><h3>Friends on the map</h3><p>See where your group is and who is on a lift, set a meet-up point, send a one-tap status. Join with a group code; nobody needs an account.</p></li>
<li class="card"><h3>History and seasons</h3><p>Season totals charted against last season, personal bests, days by month, and each day with an altitude profile you can scrub through.</p></li>
<li class="card"><h3>Health and heart rate</h3><p>Optional Apple Health and Health Connect: heart rate shown along your runs, and each ski day saved as a workout.</p></li>
<li class="card"><h3>Your data, exportable</h3><p>GPX export for any day or for everything at once, GPX import from other apps, and a ready-made file for uploading a day to Strava.</p></li>
</ul>
</div>
</section>

<section class="section alt" aria-labelledby="screens-h">
<div class="wrap">
<p class="eyebrow">Screens</p>
<h2 id="screens-h">What it looks like</h2>
<p class="lead">A dark, high-contrast display with large numbers, made to be read in bright snow and used with gloves.</p>
<ul class="shots" tabindex="0" aria-label="Screenshots of the app">
${gallery.map(([n, c]) => `<li><figure>${shot(n, { sizes: '240px' })}<figcaption>${c}</figcaption></figure></li>`).join('\n')}
</ul>
</div>
</section>

<section class="section" id="friends">
<div class="wrap split">
<div>
<p class="eyebrow">Friends</p>
<h2>Find each other on the mountain</h2>
<p>Create a group and share its code, link or QR code. Everyone who joins appears on the piste map and in a list that says where they are in words, such as “Skiing Jerusalem (red)” or “On Masse 1”, with how far away and in which direction.</p>
<ul class="ticks">
<li>A shared meet-up point with a time, and a countdown for everyone</li>
<li>One-tap statuses such as “Lunch” and “Last run”</li>
<li>Today's leaderboard for runs, vertical and top speed</li>
<li>Works between Android and iPhone, and copes with patchy signal</li>
<li>Positions are shared only while you record, and the server forgets them after 2 hours</li>
</ul>
<p><a class="more" href="/ski-with-friends-location-sharing/">How location sharing with friends works</a></p>
</div>
${shot('friends')}
</div>
</section>

<section class="section alt" id="privacy">
<div class="wrap split flip">
<div>
<p class="eyebrow">Privacy</p>
<h2>No account, no adverts, no analytics</h2>
<p>Fall Line does not ask you to sign up, and it is not paid for with your data. Your recorded days are stored on your phone and stay there unless you export them yourself.</p>
<ul class="ticks">
<li>No sign-in for recording, maps, history or friend groups</li>
<li>No advertising and no analytics in the app</li>
<li>Directions are worked out on the phone</li>
<li>A screen in Settings lists every server the app talks to and what it is told</li>
<li>The <a href="${config.github}" rel="noopener">source code is public on GitHub</a>, so these claims can be checked</li>
</ul>
<p><a class="more" href="/privacy/">Read the privacy policy</a></p>
</div>
${shot('day')}
</div>
</section>

<section class="section" id="different">
<div class="wrap">
<p class="eyebrow">Why Fall Line</p>
<h2>What makes Fall Line different</h2>
<p class="lead">Fall Line is made by one skier and sells nothing. That shapes what it is.</p>
<ul class="grid">
<li class="card"><h3>All of it is free</h3><p>No subscription, no day passes, no in-app purchases, no paid tier. Offline maps, directions, run-by-run statistics and friend groups are simply part of the app.</p></li>
<li class="card"><h3>No adverts, no analytics</h3><p>Nothing in the app shows adverts or measures what you do. It earns nothing, so there is nothing to sell you and nobody to sell you to.</p></li>
<li class="card"><h3>No account, anywhere</h3><p>There is no sign-up screen. Recording, history, maps and directions work straight away, and a friend group is joined with a code.</p></li>
<li class="card"><h3>Maps for any mapped ski area</h3><p>Pistes and lifts come from OpenStreetMap, so there is no resort list to be on. Save an area on Wi-Fi and the map works with no signal.</p></li>
<li class="card"><h3>Directions worked out on the phone</h3><p>Routes by piste and lift are calculated on your phone from the saved map, so they work offline and nobody learns where you are going.</p></li>
<li class="card"><h3>Your days stay on your phone</h3><p>Recordings are not uploaded anywhere. Export them as GPX whenever you like; friend positions are forgotten by the server after 2 hours.</p></li>
<li class="card"><h3>Open source</h3><p>The app and its server are free software under the GPL-3.0 licence, with the <a href="${config.github}" rel="noopener">source code on GitHub</a>, so every claim here can be checked.</p></li>
<li class="card"><h3>Honest about its limits</h3><p>Fall Line is new, has no watch app, and its maps are as complete as OpenStreetMap is for your resort. The <a href="/faq/">questions page</a> says what it cannot do.</p></li>
</ul>
</div>
</section>

<section class="section alt" id="questions">
<div class="narrow">
<p class="eyebrow">Questions</p>
<h2>Common questions</h2>
<div class="faq-teaser">
${teaser.map((i) => `<details><summary>${i.q}</summary>${i.a}</details>`).join('\n')}
</div>
<p style="margin-top:1.2rem"><a class="more" href="/faq/">All questions and answers</a></p>
</div>
</section>

<section class="section" id="guides" aria-labelledby="guides-h">
<div class="narrow">
<p class="eyebrow">Guides</p>
<h2 id="guides-h">Before you go</h2>
<ul class="guide-list">
<li><a href="/how-to-track-skiing-with-your-phone/">How to track skiing with your phone</a><br><span class="dim">Battery and cold, GPS accuracy, aeroplane mode and offline maps.</span></li>
<li><a href="/ski-with-friends-location-sharing/">Sharing location with friends on the mountain</a><br><span class="dim">Group codes, meet-up points, and what is shared and deleted.</span></li>
<li><a href="/compare/">Ski tracking apps compared</a><br><span class="dim">Price, accounts, maps and export, side by side, with sources.</span></li>
</ul>
<p><a class="more" href="/guides/">All guides</a></p>
</div>
</section>

<section class="section alt">
<div class="narrow">
<h2>Get Fall Line</h2>
<p>Free, with no adverts, no in-app purchases and no account. Made by ${config.author}, an independent developer in the UK. Questions and bug reports are welcome at <!--email_off--><a href="mailto:${config.email}">${config.email}</a><!--/email_off--> or on <a href="${config.github}" rel="noopener">GitHub</a>.</p>
${storeButtons()}
</div>
</section>
`;
  },
};

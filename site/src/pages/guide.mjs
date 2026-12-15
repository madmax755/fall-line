import { articleNode } from '../layout.mjs';

const STEPS = [
  ['Download the ski area before you travel', 'On Wi-Fi, open Settings → Offline maps, frame your resort (or let the app find ski areas near the view) and save it. Check that the saved area lists pistes and lifts. The map then works with no signal, and lift detection can use the mapped lift lines.'],
  ['Allow recording in the background', 'On Android, open Settings → Background recording and work through the checklist until it says Ready. On iPhone, allow location “Always” with Precise on. Without this, recording can stop when the screen locks.'],
  ['Do a short test at home', 'Start a recording, lock the phone, and walk for 20 minutes. If the track is complete afterwards, the phone is set up correctly.'],
  ['Press start outside, once, in the morning', 'Start the recording outdoors with a clear view of the sky and give the GPS a moment to settle. You do not need to touch it again until you finish.'],
  ['Keep the phone warm and zipped away', 'An inside jacket pocket is best: body heat protects the battery, and GPS reception through clothing is fine.'],
  ['Leave it running through lifts, queues and lunch', 'Do not pause. Lifts, stops and runs are told apart automatically, and stopped time is not counted as skiing.'],
  ['Hold to stop at the end of the day', 'Stop the recording when you take your skis off, then look through the day run by run. Export a GPX file if you want a copy elsewhere.'],
];

export default {
  path: '/how-to-track-skiing-with-your-phone/',
  guide: true,
  crumb: 'How to track skiing with your phone',
  title: 'How to track skiing with your phone: GPS, battery and offline maps',
  h1: 'How to track skiing with your phone',
  description: 'A practical guide to recording ski days on a phone: battery and cold, GPS accuracy, aeroplane mode, offline maps, and how run and lift detection works.',
  jsonld: (ctx, page) => [
    articleNode(page, ctx.config),
    {
      '@type': 'HowTo',
      '@id': `${ctx.config.siteUrl}${page.path}#howto`,
      name: 'How to track a day of skiing with your phone',
      description: 'Set a phone up to record a full ski day by GPS with the screen off, using the free Fall Line app.',
      inLanguage: 'en-GB',
      tool: [{ '@type': 'HowToTool', name: 'A smartphone with GPS (Android 8.0 or later, or iPhone with iOS 15 or later)' }, { '@type': 'HowToTool', name: 'Fall Line: Ski Tracker (free)' }],
      step: STEPS.map(([name, text], i) => ({ '@type': 'HowToStep', position: i + 1, name, text, url: `${ctx.config.siteUrl}${page.path}#step-${i + 1}` })),
    },
  ],
  body: (ctx) => {
    const { config, cta, figure } = ctx;
    return `
<article class="article narrow">
<h1>How to track skiing with your phone</h1>
<p class="meta">By ${config.author}, developer of Fall Line. Updated 15 December 2026.</p>
<p class="lead">A modern phone can record a whole ski day from your pocket: every run and lift, your speed, vertical and distance. This guide covers how to set it up so that it lasts the day and gives numbers you can trust. The examples use Fall Line, a free ski tracker, but most of the advice applies to any tracking app.</p>

<nav aria-label="On this page"><ul>
<li><a href="#steps">The short version: seven steps</a></li>
<li><a href="#gps">GPS: what it measures well and what it does not</a></li>
<li><a href="#battery">Battery and the cold</a></li>
<li><a href="#offline">Aeroplane mode, roaming and offline maps</a></li>
<li><a href="#placement">Where to carry the phone</a></li>
<li><a href="#background">Keeping the recording alive in the background</a></li>
<li><a href="#detection">How run and lift detection works</a></li>
<li><a href="#after">After the day</a></li>
</ul></nav>

<h2 id="steps">The short version: seven steps</h2>
<ol>
${STEPS.map(([name, text], i) => `<li id="step-${i + 1}"><strong>${name}.</strong> ${text}</li>`).join('\n')}
</ol>

${figure('track', 'Recording a run: live speed, the piste being skied and the day so far.')}

<h2 id="gps">GPS: what it measures well and what it does not</h2>
<p>A phone works out where it is from satellite signals about once a second. On an open mountainside the position is usually right to within a few metres, and speed, which the receiver measures directly from the signals' Doppler shift, is good.</p>
<p>Altitude is the weak point. GPS height wanders by around ten metres and sometimes jumps by 50 to 100 metres. A ski tracker has to deal with this, or the wander adds up to vertical you never skied. Fall Line discards fixes with poor accuracy (worse than 40 m) and impossible jumps, removes altitude spikes, and smooths what is left. On phones with a barometer it records air pressure with each fix and uses it for a steadier altitude, held to the GPS so that changing weather does not drift it.</p>
<p>Things that make GPS worse: deep, narrow valleys; dense trees; cabins and tunnels with no view of the sky; and the first minute after starting. A gondola with a metal roof may leave a hole in the recording. A good tracker bridges it: Fall Line judges a hole by the climb and speed across it, so a gondola ride still counts as one lift.</p>
<p><strong>About top speed.</strong> A single bad fix can produce an absurd speed. Fall Line only accepts the fastest second of a run if the seconds either side agree with it, and it rejects speeds that the height you lost could not have produced. It shows speed along the slope, not over the map, which on a 20° pitch is about 6% more. Whatever app you use, treat a top speed that is far above your others with suspicion.</p>

<h2 id="battery">Battery and the cold</h2>
<p>Recording keeps the GPS receiver on all day, which uses power steadily. The screen uses far more, so the main rule is simple: start the recording and leave the screen off.</p>
<ul>
<li><strong>Start with a full charge</strong> and carry a small power bank and cable on long days, especially with an older battery.</li>
<li><strong>Keep the phone warm.</strong> Lithium batteries lose capacity quickly in the cold and a phone can shut down at a charge level that would be fine indoors. An inside pocket close to your body makes a real difference; an outer pocket or a rucksack lid is the coldest place.</li>
<li><strong>Do not take it out on every lift.</strong> Each look costs screen time and cools the phone. Fall Line shows lift progress and can buzz shortly before the top station of a mapped lift, so you do not need to check.</li>
<li><strong>Use battery saver with care.</strong> Power-saving modes on some Android phones stop background apps, which ends the recording. If you need to save power, test at home that recording survives it.</li>
<li><strong>Switch off what you do not need</strong>: Bluetooth if you have nothing paired, mobile data or roaming if you are not sharing your position, and unused background apps.</li>
<li><strong>Sharing your position costs a little.</strong> In a Fall Line friend group the phone sends an update every 20 seconds while you record, and slows to every 60 seconds below 20% battery.</li>
</ul>
<p>We do not quote a battery figure, because it differs so much between phones, battery ages and temperatures. A 20-minute test tells you little about battery; the first ski day will.</p>

<h2 id="offline">Aeroplane mode, roaming and offline maps</h2>
<p>GPS does not need a mobile signal or a data plan. The satellites only transmit; your phone only listens. On current iPhones and most Android phones, GPS keeps working in aeroplane mode, so you can record a full day abroad with roaming off and pay nothing. The first position of the day may take longer without a network, because the phone cannot download the satellite almanac; stand in the open for a minute.</p>
<p>What does need data is everything that comes from a server: map backgrounds you have not saved, friends' positions, weather and live lift status. So before the trip:</p>
<ul>
<li><strong>Download the ski area on Wi-Fi.</strong> In Fall Line, Settings → Offline maps saves the base map, relief shading, pistes and lifts for the area you frame. It is free and there is no resort list: any area mapped in OpenStreetMap can be saved.</li>
<li><strong>Turn on “use saved maps only”</strong> if you have data but want to be sure nothing is downloaded while roaming.</li>
<li><strong>Directions work offline too.</strong> Fall Line routes by piste and lift on the phone itself.</li>
</ul>
<p>If you want friends to see where you are, you need data during the day. Updates are small; a patchy signal is fine, because positions are queued and sent when the signal returns.</p>

${figure('map', 'A saved piste map in use offline, with the day\'s track coloured by speed.')}

<h2 id="placement">Where to carry the phone</h2>
<ul>
<li><strong>Best: an inside chest pocket</strong>, zipped. It is warm, the phone is unlikely to be landed on, and the signal passes through fabric without trouble.</li>
<li><strong>Fine: a trouser or outer jacket pocket</strong>, though colder and more exposed in a fall.</li>
<li><strong>Avoid: the bottom of a rucksack under a metal flask or shovel</strong>, which can weaken reception.</li>
<li><strong>Lock the screen</strong> before you put it away, so that nothing is pressed by accident. Fall Line's stop button has to be held, not tapped, for the same reason.</li>
</ul>

<h2 id="background">Keeping the recording alive in the background</h2>
<p>The most common reason a ski recording is incomplete is not GPS: it is the phone's operating system closing the app to save power.</p>
<p><strong>Android.</strong> Fall Line records from a foreground service with a permanent notification showing the day so far and a Stop button, and carries on if the app is swiped away. Some makes (OnePlus, Oppo, Realme, Xiaomi, Samsung, Huawei, Honor) add their own battery rules on top. The app's background checklist tests what it can and lists the settings to change by hand on your make of phone, such as “Allow background activity” and “Don't optimise”. A force stop or an extreme power-saving mode will still end a recording.</p>
<p><strong>iPhone.</strong> Choose “Allow While Using App” when first asked, keep Precise on, then change location access to “Always” when iOS offers it (or in Settings → Fall Line → Location). Do not force-quit the app from the app switcher while recording.</p>
<p>If a recording is interrupted, reopening the app within six hours continues the same recording, with a gap.</p>

<h2 id="detection">How run and lift detection works</h2>
<p>Automatic detection means you never tell the app “I am on a lift now”. It works the day out from the track. Fall Line's method is published in full in its <a href="${config.github}/blob/main/docs/detection.md" rel="noopener">detection notes</a>; in outline:</p>
<ol>
<li><strong>Clean the fixes.</strong> Fixes with accuracy worse than 40 m, timestamps out of order and “teleports” (an implied speed above 70 m/s) are dropped.</li>
<li><strong>Smooth the altitude.</strong> Spikes are replaced by the median of the surrounding seconds, then a short moving fit smooths the rest. Barometer readings are used where recorded.</li>
<li><strong>Find lifts by their climb.</strong> A climb faster than 0.35 m/s starts a possible lift. It becomes a lift if it gains at least 25 m, lasts at least 40 seconds, averages between 0.8 and 15 m/s and is reasonably straight. Skating uphill or zig-zagging on foot fails the straightness test. Pauses at a mid-station or when the lift stops are bridged.</li>
<li><strong>Find lifts by their line on the map.</strong> If the area's piste map is saved, a stretch of track that follows a mapped lift line at lift speed is a lift from station to station, even if it barely climbs. This catches flat drag lifts and gondolas ridden down, and names the lift.</li>
<li><strong>Runs are what lies between lifts.</strong> A stretch counts as a run if it descends at least 30 m over at least 100 m. So a run is “top of one lift to the bottom of the next”, including cat tracks and short uphill sections.</li>
<li><strong>Stops.</strong> Within a run, time when you are not moving (lunch, waiting for friends, the lift queue) is counted as stopped, not skiing, and altitude drift while stopped is not counted as descent.</li>
</ol>
<p>Skiing a piste that runs under a chairlift is not mistaken for riding it: going downhill, a track only becomes a lift ride if it follows the whole line, stays laterally still as a cabin does, and is slow enough.</p>
<p><strong>Known limits</strong>, stated plainly: without a saved map, a lift that gains less than 25 m is missed and a gondola ridden down a gentle slope is counted as a run; very short lifts such as magic carpets (under 150 m) are not found by their line; and skiing down, hiking up and skiing again without a lift is one run. Saving the area's map before you ski removes most of these.</p>

${figure('lift', 'On a mapped lift the app names it and shows progress to the top station.')}

<h2 id="after">After the day</h2>
<ul>
<li><strong>Review it run by run.</strong> Each run has its speed and altitude profile and the pistes it followed; the day has a timeline you can scrub while the map follows.</li>
<li><strong>Keep a copy.</strong> Recordings live on your phone. Export a day as GPX, or everything as one zip, and store it somewhere else from time to time.</li>
<li><strong>Send it elsewhere if you like.</strong> Fall Line makes a file you can upload to Strava as an Alpine Ski or Snowboard activity, and can write the day to Apple Health or Health Connect as a workout.</li>
</ul>

<p>Related: <a href="/ski-with-friends-location-sharing/">sharing location with friends on the mountain</a>, <a href="/faq/">questions and answers</a>, and <a href="/compare/">how ski tracking apps compare</a>.</p>
${cta()}
</article>
`;
  },
};

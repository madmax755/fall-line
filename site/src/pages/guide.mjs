import { articleNode, pageHead } from '../layout.mjs';

const STEPS = [
  ['Save the ski area on Wi-Fi', 'Settings → Offline maps. The map then works with no signal, and lifts get their names.'],
  ['Allow background recording', 'Android: Settings → Background recording, until it says Ready. iPhone: location “Always”, with Precise on.'],
  ['Test at home', 'Record a 20-minute walk with the phone locked and check the track is complete.'],
  ['Press start outside', 'Once, in the morning, with a clear view of the sky.'],
  ['Keep the phone warm', 'An inside jacket pocket, zipped. GPS works fine through clothing.'],
  ['Never pause', 'Lifts, queues and lunch are detected and kept out of your skiing time.'],
  ['Hold to stop', 'When your skis come off. Then look through the day run by run.'],
];

export default {
  path: '/how-to-track-skiing-with-your-phone/',
  guide: true,
  crumb: 'Tracking guide',
  title: 'How to track skiing with your phone: GPS and offline maps',
  h1: 'How to track skiing with your phone',
  description: 'Seven steps to record a full ski day from your pocket, with short tips on battery and cold, aeroplane mode, offline maps and how runs and lifts are detected.',
  jsonld: (ctx, page) => [
    articleNode(page, ctx.config),
    {
      '@type': 'HowTo',
      '@id': `${ctx.config.siteUrl}${page.path}#howto`,
      name: 'How to track a day of skiing with your phone',
      description: 'Set a phone up to record a full ski day by GPS with the screen off, using Fall Line, which finds every run and lift by itself. The app is free.',
      inLanguage: 'en-GB',
      tool: [{ '@type': 'HowToTool', name: 'A smartphone with GPS (Android 8.0 or later, or iPhone with iOS 15 or later)' }, { '@type': 'HowToTool', name: 'Fall Line: Ski Tracker (free)' }],
      step: STEPS.map(([name, text], i) => ({ '@type': 'HowToStep', position: i + 1, name, text, url: `${ctx.config.siteUrl}${page.path}#step-${i + 1}` })),
    },
  ],
  body: (ctx, page) => `
${pageHead(page, 'Seven steps to a full day recorded from your pocket, every run and lift found for you. Then battery, signal and accuracy.', 'Updated 15 December 2026')}
<article class="narrow prose">
<h2 id="steps">Seven steps</h2>
<ol class="steps">
${STEPS.map(([name, text], i) => `<li id="step-${i + 1}"><strong>${name}</strong> ${text}</li>`).join('\n')}
</ol>

${ctx.figure('track')}

<h2 id="battery">Battery and the cold</h2>
<ul class="ticks">
<li><strong>Leave the screen off.</strong> It uses far more power than GPS.</li>
<li><strong>Keep the phone warm.</strong> Cold batteries shut down early.</li>
<li><strong>Carry a small power bank</strong> on long days.</li>
<li><strong>Test battery saver at home.</strong> On some Android phones it stops the recording.</li>
</ul>

<h2 id="offline">No signal, no problem</h2>
<ul class="ticks">
<li><strong>GPS needs no signal and no data.</strong> It works in aeroplane mode on current iPhones and most Android phones.</li>
<li><strong>Saved maps and directions work offline.</strong></li>
<li><strong>Live friend positions, weather and lift status need data.</strong></li>
</ul>

<h2 id="background">If a recording stops early</h2>
<ul class="ticks">
<li><strong>Android:</strong> some makes close apps to save power. The app's background checklist lists the settings to change on yours.</li>
<li><strong>iPhone:</strong> set location to “Always” and do not swipe the app away.</li>
<li><strong>Reopen the app within six hours</strong> and the same recording carries on.</li>
</ul>
<p>For the notification controls and battery settings specific to Android, see the <a href="/ski-tracker-app-for-android/">Android ski tracking guide</a>.</p>

<h2 id="detection">How runs and lifts are found</h2>
<ol>
<li>Bad GPS fixes are dropped and the altitude is smoothed, with the barometer where the phone has one.</li>
<li>A steady, straight climb of at least 25 m is a lift.</li>
<li>With the map saved, track that follows a mapped lift line is a lift too, even a flat one.</li>
<li>The descent between two lifts is a run if it drops at least 30 m.</li>
<li>Standing still counts as stopped time, not skiing.</li>
</ol>
<p>Top speed counts only when the seconds either side agree, so one bad fix cannot set your record. The full method is in the <a href="${ctx.config.github}/blob/main/docs/detection.md" rel="noopener">detection notes</a>.</p>

<p><a class="more" href="/ski-with-friends-location-sharing/">Next: find your friends on the mountain</a></p>
</article>
`,
};

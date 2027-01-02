import { articleNode, faqNode, pageHead, qaList } from '../layout.mjs';

const QUESTIONS = [
  ['Which Android phones can run Fall Line?', '<p>Fall Line is available on Google Play for phones running Android 8.0 or later. Health Connect is optional and depends on whether it’s available on your phone.</p>'],
  ['Can I track skiing with mobile data turned off?', '<p>Yes. Leave location on and Fall Line can record by GPS. Download your ski area over Wi-Fi to see pistes and lifts offline. Live friend positions need a data connection.</p>'],
  ['Is Fall Line free on Android?', '<p>Yes. Recording, offline maps and friend groups are free, with no ads, subscription or sign-in required. Optional cloud backup uses an account.</p>'],
];

export default {
  path: '/ski-tracker-app-for-android/',
  guide: true,
  selfHreflang: true,
  crumb: 'Android ski tracking guide',
  title: 'Free ski tracker app for Android (2027) | Fall Line',
  h1: 'Free ski tracker app for Android',
  description: 'Track skiing on Android with Fall Line. Set up screen-off GPS recording, download offline piste maps, find friends on iPhone and Android, and export GPX.',
  published: '2027-01-02',
  updated: '2027-01-02',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, 'Fall Line records skiing and snowboarding with your Android phone locked, then sorts the day into runs, lifts and stops. Before your first lift, check that your phone keeps recording with the screen off and save your resort map on Wi-Fi.')}
<article class="narrow prose">
${ctx.cta('Get Fall Line for Android', { androidFirst: true })}

<h2 id="recording">Record with the screen locked</h2>
<ol class="steps">
<li><strong>Set up permissions.</strong> In Fall Line, open Settings → Background recording. Allow precise location and notifications, then follow the checklist for your phone.</li>
<li><strong>Start recording outdoors.</strong> Fall Line runs a foreground service and shows an ongoing notification. Pull down the notification shade to check the day’s progress or tap Stop when you’re done.</li>
<li><strong>Test it before your trip.</strong> Record a walk with the screen locked for around 20 minutes. Check that the notification is still there and that the route in History covers the whole walk.</li>
</ol>

<h2 id="battery">Check battery settings before you ski</h2>
<p>Android battery optimisation, including <a href="https://developer.android.com/training/monitoring-device-state/doze-standby">Doze when the phone is idle</a>, can restrict background activity. Use the checklist to turn off optimisation for Fall Line. Follow any extra steps it shows for your phone, such as allowing background activity on OnePlus. Skip extreme battery saver while recording, and leave the screen off in a warm inside pocket.</p>

<h2 id="offline">Download piste maps to save mobile data</h2>
<p>In <strong>Settings → Offline maps</strong>, save your ski area on Wi-Fi. The download includes the base map and pistes and lifts mapped in OpenStreetMap. Check the area before leaving. Switch on <strong>Use saved maps only</strong> in the map settings to avoid fetching tiles while you browse.</p>

<h2 id="friends">Find friends on Android and iPhone</h2>
<p>Create a group in the Friends tab and share its code, invite link or QR code. Friends on either platform can join the same group and set a meet-up point. Live positions need data, and Fall Line shares your location only while you record with sharing on. Read <a href="/ski-with-friends-location-sharing/">how friend sharing works</a>.</p>

<h2 id="health">Add heart rate with Health Connect</h2>
<p>Switch on <strong>Health Connect</strong> in Fall Line’s Settings and grant permission. Once your watch’s own app syncs heart rate to Health Connect, Fall Line can show it alongside your runs. It can also save the ski day as a workout.</p>

<h2 id="gpx">Export, import or upload a ski day</h2>
<p>Open a finished day and use its menu to save or share a GPX file. Use <strong>Import GPX files</strong> in History to bring in tracks. For Strava, choose <strong>Send to Strava → Save the file</strong> on a finished day, then upload the GPX on <a href="https://www.strava.com/upload/select">Strava’s website</a>.</p>

<h2>Android ski tracking FAQ</h2>
${qaList(QUESTIONS)}
</article>
`,
};

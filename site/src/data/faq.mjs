// Questions and answers. Used by /faq/ (page and FAQPage JSON-LD), the home
// page (items with home: true) and llms-full.txt. Answers are HTML, one to
// three sentences, and must be true of the app as it is in the repository.

export function faq(ctx) {
  const { config } = ctx;
  const { ios, android } = config.stores;
  const where = [
    android.state === 'live'
      ? `On Android, <a href="${android.url}" rel="noopener">from Google Play</a>.`
      : `On Android, <a href="${android.testingUrl}" rel="noopener">join the beta on Google Play</a>; it is a closed beta until the public release in early January 2027, so <a href="mailto:${config.email}?subject=Fall%20Line%20Android%20beta">email to be added</a> if Play says it is not available.`,
    ios.state === 'live'
      ? `On iPhone, <a href="${ios.url}" rel="noopener">from the App Store</a>.`
      : `On iPhone it is in App Store review and coming soon.`,
  ].join(' ');

  return [
    { q: 'What makes Fall Line the best ski tracker?',
      a: `<p>It does the lot in one app: accurate automatic run and lift tracking, piste maps that work offline, directions by piste and lift, and your friends on the map. And every feature is free.</p>` },
    { home: true, q: 'Is Fall Line really free?',
      a: `<p>Yes. No subscription, no paid tier and no ads. Every feature is included, offline maps, directions and friend groups too. Optional tips in Settings unlock nothing.</p>` },
    { q: 'Where can I get it?', a: `<p>${where}</p>` },
    { q: 'Which phones does it work on?',
      a: `<p>Android 8.0 or later and iPhones with iOS 15 or later. There is no watch app.</p>` },
    { home: true, q: 'Do I need an account?',
      a: `<p>No. Install it and press start. An optional account backs up your finished days if you change phone. Friends join with a group code, not an account.</p>` },
    { home: true, q: 'Does it work without mobile signal?',
      a: `<p>Yes. Recording, statistics, saved maps and directions all work offline, in aeroplane mode too. Save your ski area on Wi-Fi first. Only friends' positions, weather and lift status need data.</p>` },
    { home: true, q: 'Which resorts are covered?',
      a: `<p>Any ski area mapped in OpenStreetMap, which includes most resorts in the Alps and many elsewhere. Recording and statistics work everywhere, mapped or not.</p>` },
    { q: 'How does it know a run from a lift?',
      a: `<p>From your GPS track: a steady, straight climb is a lift, and the descent between two lifts is a run. With the area's map saved it also matches your track to the mapped lift lines. It works the same on a snowboard.</p>` },
    { q: 'How much battery does it use?',
      a: `<p>Recording uses GPS all day with the screen off. Start with a full charge and keep the phone warm in an inside pocket. <a href="/how-to-track-skiing-with-your-phone/#battery">Battery tips</a>.</p>` },
    { q: 'What data leaves my phone?',
      a: `<p>Your recorded days stay on your phone, and there are no ads or analytics. Maps come from the Fall Line server, and your position goes to your friend group only while you record with sharing on. The <a href="/privacy/">privacy policy</a> lists everything.</p>` },
    { q: 'What can my friends see?',
      a: `<p>Members of your group see your name, position, speed, battery and the day's totals, only while you record with “Share my position” on. The server forgets positions after 2 hours.</p>` },
    { q: 'Can I export my days or send them to Strava?',
      a: `<p>Yes. Export any day, or all of them, as GPX, and import GPX from other apps. For Strava the app makes a file that you upload at strava.com.</p>` },
    { q: 'Does it work with Apple Health and Health Connect?',
      a: `<p>Yes, if you switch it on. It reads heart rate to show along your runs and saves each ski day as a workout.</p>` },
  ];
}

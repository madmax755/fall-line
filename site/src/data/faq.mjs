// Questions and answers for /faq/, the home page (items with home: true),
// their FAQPage JSON-LD and llms-full.txt. Answers are HTML, one to three
// sentences, and must be true of the app as it is in the repository.

export function faq(ctx) {
  const { config, esc } = ctx;
  const { ios, android } = config.stores;
  const where = [
    ios.state === 'live'
      ? `On iPhone, <a href="${esc(ios.url)}" rel="noopener">from the App Store</a>.`
      : `On iPhone it is in App Store review and coming soon.`,
    android.state === 'live'
      ? `On Android, <a href="${esc(android.url)}" rel="noopener">from Google Play</a>.`
      : `On Android, <!--email_off--><a href="${esc(android.betaRequestUrl)}">email ${esc(config.email)}</a><!--/email_off--> to request access (${esc(android.note)}).`,
  ].join(' ');

  return [
    { q: 'What should the best ski tracker app include?',
      a: `<p>Fall Line detects runs and lifts automatically, gives directions by piste and lift on saved offline maps, and shows friends on the map when you have data. It’s a free ski tracker with no ads, no subscription and no account required.</p>` },
    { home: true, q: 'Is Fall Line really free?',
      a: `<p>Yes. No paid tier, no subscriptions, no locked features and no ads. Every feature is included, offline maps, directions and friend groups too.</p>` },
    { q: 'Where can I get it?', a: `<p>${where}</p>` },
    { q: 'Which phones does it work on?',
      a: `<p>Android 8.0 or later and iPhones with iOS 15 or later. There is no watch app.</p>` },
    { home: true, q: 'Do I need an account?',
      a: `<p>No. Install it and press start. An optional account backs up your finished days if you change phone. Friends join with a group code, not an account.</p>` },
    { home: true, q: 'Does it work without mobile signal?',
      a: `<p>Yes. Recording, statistics, saved maps and directions all work offline, in aeroplane mode too. Save your ski area on Wi-Fi first. Live friend positions, weather and lift status need data.</p>` },
    { home: true, q: 'Which resorts are covered?',
      a: `<p>Any ski area mapped in OpenStreetMap, which includes most resorts in the Alps and many elsewhere. Recording and statistics work everywhere, mapped or not.</p>` },
    { q: 'How does it know a run from a lift?',
      a: `<p>From your GPS track: a steady, straight climb is a lift, and the descent between two lifts is a run. With the area's map saved it also matches your track to the mapped lift lines. It works the same on a snowboard.</p>` },
    { q: 'How much battery does it use?',
      a: `<p>Recording uses GPS all day with the screen off. Start with a full charge and keep the phone warm in an inside pocket. <a href="/how-to-track-skiing-with-your-phone/#battery">Battery tips</a>.</p>` },
    { q: 'What data leaves my phone?',
      a: `<p>Recorded days are stored on your phone, with optional account backup. Your position is shared with your friend group only while you record with sharing on. The <a href="/privacy/">privacy policy</a> lists what the app sends.</p>` },
    { q: 'What can my friends see?',
      a: `<p>Members of your group see your name, position, speed, battery and the day's totals, only while you record with “Share my position” on. The server forgets positions after 2 hours. See <a href="/ski-with-friends-location-sharing/">how ski location sharing works</a>.</p>` },
    { q: 'Can I export my days or send them to Strava?',
      a: `<p>Yes. Export any day, or all of them, as GPX, and import GPX from other apps. For Strava, you can connect your account for one-tap upload where the server supports it, or save a ready file to upload at strava.com.</p>` },
    { q: 'Does it work with Apple Health and Health Connect?',
      a: `<p>Yes, if you switch it on. It reads heart rate to show along your runs and saves each ski day as a workout.</p>` },
  ];
}

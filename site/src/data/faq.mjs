// Questions and answers. Used by /faq/ (page and FAQPage JSON-LD), the home
// page teaser (items with home: true) and llms-full.txt. Answers are HTML.
// Every answer must be true of the app as it is in the repository.

export function faq(ctx) {
  const { config } = ctx;
  const { ios, android } = config.stores;
  const where = [
    android.state === 'live'
      ? `On Android, <a href="${android.url}" rel="noopener">from Google Play</a>.`
      : `On Android the app is in closed testing on Google Play, with the public release expected around early January 2027. You can <a href="${android.testingUrl}" rel="noopener">join the beta on Google Play</a>; if Play says it is not available for your account, <a href="mailto:${config.email}">email</a> to be added.`,
    ios.state === 'live'
      ? `On iPhone, <a href="${ios.url}" rel="noopener">from the App Store</a>.`
      : `On iPhone it was submitted to the App Store on 15 December 2026 and is waiting for Apple's review, so it cannot be downloaded there yet.`,
  ].join(' ');

  return [
    {
      group: 'Cost and availability',
      items: [
        { home: true, q: 'Is Fall Line really free?',
          a: `<p>Yes. Fall Line: Ski Tracker is free to download and use. There is no subscription, no in-app purchase, no paid tier and no advertising. Every feature, including offline piste maps, directions and friend groups, is included.</p>` },
        { q: 'Where can I get it?', a: `<p>${where}</p>` },
        { q: 'Which phones does it work on?',
          a: `<p>Android phones running Android 8.0 or later, and iPhones running iOS 15 or later. There is no Apple Watch or Wear OS app. A barometer improves altitude where the phone has one, but is not needed.</p>` },
        { q: 'Who makes it, and how is it paid for?',
          a: `<p>Fall Line is made by Max Kendall, an independent developer in the UK, as a personal project. It earns nothing: no adverts, no sales, no data sold. The <a href="${config.github}" rel="noopener">source code is public on GitHub</a>.</p>` },
        { q: 'Does it work for snowboarding?',
          a: `<p>Yes. Runs and lifts are detected from where and how fast you move, so it makes no difference what is on your feet. A day can be exported for Strava as either an Alpine Ski or a Snowboard activity.</p>` },
      ],
    },
    {
      group: 'Accounts and privacy',
      items: [
        { home: true, q: 'Do I need an account?',
          a: `<p>No. You install the app and press start. Recording, history, maps, directions and friend groups all work without signing in to anything. Friend groups are joined with a group code, not an account.</p>` },
        { home: true, q: 'What data leaves my phone?',
          a: `<p>Your recorded days stay on your phone. The app has no analytics and no advertising. It contacts a small number of services to do its job: the Fall Line server for the map background and relief (it draws the map from OpenStreetMap data; older versions of the app ask OpenStreetMap's tile servers and a terrain tile server instead), the Fall Line server or an OpenStreetMap Overpass server for piste and lift lines, Open-Meteo for mountain weather and a lift status service for the Three Valleys. If you join a friend group and share your position, the Fall Line server receives it while you record. The <a href="/privacy/">privacy policy</a> lists each one, what it is sent and how to switch it off, and so does the app under Settings → About → “What leaves this phone”.</p>` },
        { q: 'Where are my recordings stored?',
          a: `<p>In the app's own storage on your phone, as the raw GPS fixes of each day. Statistics are worked out from them on the phone. Nothing is uploaded unless you export a file yourself. A deleted day is kept under Recently deleted for 30 days so that it can be restored.</p><p>Because the days live only on the phone, uninstalling the app deletes them. Use Settings → Export all days from time to time and keep the zip file somewhere else; Import GPX brings the days back.</p>` },
        { q: 'What can my friends see, and for how long?',
          a: `<p>Only members of a group you have joined, and only while you are recording with “Share my position” on. They see the name you chose, your position, speed, whether you are skiing or on a lift, your battery level, the day's totals and any status or meet-up point you set. The server keeps the latest position and a short trail, and forgets positions after 2 hours, the day's totals after 36 hours, members after 3 days without activity and groups after 14 days without activity. Your recorded tracks are never sent to a group. More in the <a href="/ski-with-friends-location-sharing/">guide to sharing location with friends</a>.</p>` },
        { q: 'Can I see the source code?',
          a: `<p>Yes. The full source code of the app and its server is public at <a href="${config.github}" rel="noopener">github.com/madmax755/ski-tracker</a>, so anyone can read exactly what it does and build it themselves. It is free software under the GNU General Public License, version 3.</p>` },
      ],
    },
    {
      group: 'Recording and accuracy',
      items: [
        { home: true, q: 'How does it know a run from a lift?',
          a: `<p>From your GPS track. A steady, fairly straight climb is a lift; what lies between two lifts is a run if it really descends (at least 30 m over at least 100 m); standing still within a run counts as stopped time, not skiing. Where the area's piste map is saved on the phone, the app also matches your track to the mapped lift lines, which catches flat lifts and gondolas ridden down. The <a href="/how-to-track-skiing-with-your-phone/#detection">tracking guide</a> explains the steps.</p>` },
        { q: 'How accurate is it?',
          a: `<p>It depends on the phone's GPS. Positions outdoors on a mountain are usually good to a few metres; GPS altitude is noisier, so the app removes spikes and smooths it, and uses the barometer where the phone has one. Top speed ignores isolated wild readings: the fastest second of a run only counts if the seconds either side agree with it.</p><p>Detection was checked against twelve public recordings of whole ski days containing 200 lift rides along mapped lift lines. From altitude and speed alone it found 191 of them cleanly (4 missed, 3 partly covered, 2 split in two); with the map's lift lines it found all 200, though that second check uses the same map lines as the detector, which flatters it a little. Known limits are listed openly, for example that without a saved piste map a lift gaining under 25 m is missed. The app is new and has been used on few phones so far, so treat the numbers as a good record of your day and not as a measuring instrument.</p>` },
        { q: 'How much battery does it use?',
          a: `<p>Recording uses GPS continuously, which is the main cost; the screen can stay off all day. We have not published a measured figure because it varies a great deal between phones and with the cold. Sharing your position with friends adds a small upload every 20 seconds, slowed to every 60 seconds when the battery falls below 20%. Practical advice is in the <a href="/how-to-track-skiing-with-your-phone/#battery">battery section of the tracking guide</a>.</p>` },
        { q: 'Does it record with the screen off and the phone in my pocket?',
          a: `<p>Yes, that is how it is meant to be used. On Android a notification shows the recording with the day's runs and vertical and a Stop button. Some Android phones stop background apps aggressively, so the app has a background-recording checklist with the settings to change for your make of phone. On iPhone, location permission must be set to Always for recording with the phone locked.</p>` },
        { q: 'Can I pause or forget to stop?',
          a: `<p>You do not need to pause for lifts, lunch or queues: they are detected and kept out of your skiing time. Do stop the recording when you finish, so that the journey home is not added to your last run.</p>` },
      ],
    },
    {
      group: 'Maps and offline use',
      items: [
        { home: true, q: 'Does it work without mobile signal?',
          a: `<p>Yes. Recording, run and lift detection, statistics, history, saved maps and directions all work with no signal at all, including in aeroplane mode on phones that keep GPS on in that mode. Download your ski area over Wi-Fi before the trip. Only friends' positions, the weather forecast, live lift status and fetching new map data need a connection.</p>` },
        { q: 'Which resorts are covered?',
          a: `<p>Any ski area whose pistes and lifts are mapped in OpenStreetMap, which includes most resorts in the Alps and many elsewhere. There is no fixed resort list: you frame an area on the map, or let the app find ski areas near the view, and save it. Map quality is as good as the local OpenStreetMap data; if a piste is missing, anyone can add it at openstreetmap.org. Recording and statistics work everywhere, mapped or not.</p><p>Two extras cover the Three Valleys in France only at present: the mountain weather card and unofficial live lift and piste status.</p>` },
        { q: 'What do the directions do?',
          a: `<p>They give a route by piste and lift to any lift, piste, restaurant or pin on the map, step by step, choosing the fastest or the easiest way, and can leave out black pistes. They also say when to leave to make the last lift home. Routes are worked out on the phone; where you are and where you are going are not sent anywhere. Times are estimates: always follow resort signs and closures.</p>` },
      ],
    },
    {
      group: 'Export, Strava and health apps',
      items: [
        { home: true, q: 'Can I send my ski days to Strava?',
          a: `<p>Yes, by file. From a day's menu the app makes a file of the day as one Alpine Ski or Snowboard activity, which you upload at strava.com/upload/select. There is no direct Strava connection in the app, so nothing is sent to Strava unless you upload the file yourself.</p>` },
        { q: 'Can I export my data?',
          a: `<p>Yes. Each day can be exported as a GPX file, and Settings → Export all days makes one zip of everything. GPX is a standard format that most mapping and fitness tools read. Import GPX brings in days recorded with other apps, or this app's own export after a reinstall.</p>` },
        { q: 'Does it work with Apple Health and Health Connect?',
          a: `<p>Yes, if you switch it on. On iPhone it uses Apple Health and on Android Health Connect. The app reads your heart rate (for example from a watch) to show it on your days and runs, and writes each ski day as a workout. It is off by default, and health data is not shared with friends.</p>` },
        { q: 'Can I move my history from another app?',
          a: `<p>If the other app can export GPX files, yes: use History → Import GPX. Each imported day is analysed the same way as a day recorded by Fall Line.</p>` },
      ],
    },
  ];
}

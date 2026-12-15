import { articleNode } from '../layout.mjs';

export default {
  path: '/ski-with-friends-location-sharing/',
  crumb: 'Sharing location with friends',
  title: 'Share your location with friends while skiing: free and no account',
  h1: 'Sharing location with friends on the mountain',
  description: 'See where your friends are on the ski slopes with Fall Line: group codes, live positions, meet-up points, and what is shared and deleted after 2 hours.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx) => {
    const { config, cta, figure } = ctx;
    return `
<article class="article narrow">
<h1>Sharing location with friends on the mountain</h1>
<p class="meta">By ${config.author}, developer of Fall Line. Updated 15 December 2026.</p>
<p class="lead">Groups split up on a ski day: different speeds, different lifts, one person stopping for coffee. Fall Line's friend groups show everyone on the piste map and give the group one shared meet-up point. It is free, works between Android and iPhone, and nobody has to create an account.</p>

<h2>How a friend group works</h2>
<ol>
<li><strong>One person creates a group.</strong> In the Friends tab, choose Create a group. The app gives a code such as <code>7KQ2-M4XD</code>, an invite link and a QR code.</li>
<li><strong>Everyone else joins.</strong> Tap the link, scan the QR code, or choose Join with a code and type it in. You pick the name your friends will see. There is no sign-up and no password; the code is the key to the group.</li>
<li><strong>Start recording.</strong> Your position is shared only while you are recording a day, are in a group, and have “Share my position” switched on. Stop recording, or switch it off, and sharing stops.</li>
</ol>
<p>Anyone who has the code can join, so share it privately, for example in your group chat, and not in public.</p>

${figure('friends', 'The Friends tab: the meet-up point, your sharing switch, quick statuses and where each person is.')}

<h2>What you see</h2>
<ul>
<li><strong>Where each friend is, in words.</strong> With the area's piste map saved, the list says things like “Skiing Jerusalem (red)” or “On Masse 1”, with distance, direction, height difference and how long ago they were seen.</li>
<li><strong>Everyone on the piste map</strong>, with a short trail showing where they have just come from.</li>
<li><strong>Who is skiing and who is on a lift</strong>, and each person's battery level, so that you know why someone has gone quiet.</li>
<li><strong>Today's leaderboard</strong>: runs, vertical, distance and top speed for each member.</li>
<li><strong>Statuses.</strong> One tap tells the group “Lunch”, “Heading down”, “At the top” or “Last run”.</li>
</ul>

<h2>Meet-up points</h2>
<p>Anyone in the group can set a meet-up point: where they are standing, a lift or piste chosen by name, or a pin dropped on the map, with an optional time. Everyone then sees the same point with their own distance, direction and a countdown, and can ask for directions to it by piste and lift. The app also estimates when you need to leave to arrive on time. Those times are estimates; allow for queues.</p>

<h2>What is shared, and what is deleted</h2>
<p>Location sharing deserves precise answers, so here they are. They match the <a href="/privacy/">privacy policy</a> and the server's <a href="${config.github}/tree/main/server" rel="noopener">published source code</a>.</p>
<div class="table-wrap">
<table>
<thead><tr><th scope="col">Question</th><th scope="col">Answer</th></tr></thead>
<tbody>
<tr><th scope="row">Who can see me?</th><td>Only members of a group you have joined.</td></tr>
<tr><th scope="row">When is my position sent?</th><td>Only while you are recording with “Share my position” on: one update every 20 seconds, or every 60 seconds when your battery is below 20%.</td></tr>
<tr><th scope="row">What is sent?</th><td>The name you chose, your position, speed, whether you are skiing or on a lift, battery level, the day's totals so far, and any status or meet-up point you set.</td></tr>
<tr><th scope="row">What does the server keep?</th><td>Each member's latest position and a short trail, the day's totals, a status and the group's meet-up point. Not a history of your movements.</td></tr>
<tr><th scope="row">When is it deleted?</th><td>Positions after 2 hours. The day's totals after 36 hours. A member after 3 days without activity. A group after 14 days without activity.</td></tr>
<tr><th scope="row">Do friends get my recorded tracks?</th><td>No. A group never receives your recorded days; those stay on your phone.</td></tr>
<tr><th scope="row">How do I stop?</th><td>Switch off “Share my position”, stop recording, or leave the group, which removes you from it on the server.</td></tr>
<tr><th scope="row">Is there an account?</th><td>No. A group is a code, and you are a name you typed in.</td></tr>
</tbody>
</table>
</div>
<p>While you are in a group the app also reports how fast the lifts you rode were running: the lift's map id and a speed, with no time and no position. The server keeps these per lift, not per person, so that everyone's direction times are truer.</p>

<h2>Signal on the mountain</h2>
<p>Mobile coverage in the mountains comes and goes. When an update cannot be sent, the app stores it in a small queue on the phone and retries, waiting longer between attempts. When the signal returns it sends only the newest few positions and drops the rest, so friends see where you are now, not a replay. The Friends tab and the map say when the list is out of date, and each friend shows how long ago they were last seen.</p>
<p>Friends' positions need mobile data, so this is the one feature that does not work in aeroplane mode. Recording, maps and directions carry on without it.</p>

<h2>Tips for groups</h2>
<ul>
<li><strong>Set the group up the evening before</strong>, on Wi-Fi, and have everyone save the ski area's offline map at the same time. The map is what turns a dot into “on the Masse 1 gondola”.</li>
<li><strong>Agree a fallback</strong> that does not depend on phones: a place and a time for lunch, and what to do if someone does not appear. Batteries fail and valleys have no signal.</li>
<li><strong>Check “last seen” before you worry.</strong> A position several minutes old usually means a lift cabin or a dead spot, not a problem.</li>
<li><strong>Use a meet-up point instead of a chain of messages.</strong> One person sets it; everyone sees distance and time.</li>
<li><strong>Keep phones warm.</strong> A phone that has shut down in the cold shares nothing. See the <a href="/how-to-track-skiing-with-your-phone/#battery">battery advice in the tracking guide</a>.</li>
<li><strong>Abroad, check your roaming plan.</strong> Updates are small, but they do need data.</li>
<li><strong>It is not a safety device.</strong> Friend location is for finding each other on the pistes. It is no substitute for an avalanche transceiver off piste, or for calling the piste patrol or the emergency number in an emergency.</li>
</ul>

<h2>How it compares</h2>
<p>Other ski apps have friend location too. Slopes, for example, includes opt-in location sharing in its free tier for friends recording at the same resort, per its help pages. What is different about Fall Line is that a group needs no accounts at all, and that offline piste maps and directions to the meet-up point are free as well. The <a href="/compare/">comparison page</a> has the details and sources.</p>

<p>Related: <a href="/how-to-track-skiing-with-your-phone/">how to track skiing with your phone</a> and <a href="/faq/">questions and answers</a>.</p>
${cta()}
</article>
`;
  },
};

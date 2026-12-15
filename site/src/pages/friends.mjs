import { articleNode, cmpTable, pageHead } from '../layout.mjs';

const PRIVACY = [
  ['Who sees me?', 'Only members of your group.'],
  ['When is my position sent?', 'Only while you record with “Share my position” on, every 20 seconds.'],
  ['What does the server keep?', 'Your latest position and a short trail. Never your recorded days.'],
  ['When is it deleted?', 'Positions after 2 hours, day totals after 36 hours, an idle group after 14 days.'],
  ['How do I stop?', 'Switch off “Share my position”, stop recording or leave the group.'],
];

export default {
  path: '/ski-with-friends-location-sharing/',
  guide: true,
  crumb: 'Friends guide',
  title: 'Share your location with friends while skiing: free and no account',
  h1: 'Find your friends on the mountain',
  description: 'See where your friends are on the mountain with Fall Line: group codes, live positions, meet-up points, and what is shared and deleted after 2 hours.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config)],
  body: (ctx, page) => `
${pageHead(page, 'Create a group, share the code, and everyone is on the piste map. Free, with no accounts, on Android and iPhone together.', 'Updated 15 December 2026')}
<article class="narrow prose">
<h2>Three steps</h2>
<ol class="steps">
<li><strong>Create a group</strong> In the Friends tab. You get a code such as <code>7KQ2-M4XD</code>, a link and a QR code.</li>
<li><strong>Share it</strong> Friends tap the link, scan the QR code or type the code, then pick a name. Anyone with the code can join, so keep it private.</li>
<li><strong>Start recording</strong> Your position is shared only while you record.</li>
</ol>

${ctx.figure('friends')}

<h2>What you see</h2>
<ul class="ticks">
<li><strong>Where each friend is, in words:</strong> “Skiing Jerusalem (red)” or “On Masse 1”, with distance and direction.</li>
<li><strong>Everyone on the piste map</strong>, and who is on a lift.</li>
<li><strong>One-tap statuses</strong> such as “Lunch” and “Last run”.</li>
<li><strong>Today's leaderboard:</strong> runs, vertical, distance and top speed.</li>
</ul>

<h2>Meet-up points</h2>
<p>Set a meet-up point at a lift, a piste or a pin, with a time. Everyone sees the same point, a countdown and directions to it by piste and lift.</p>

<h2 id="privacy">What is shared</h2>
${cmpTable([''], PRIVACY, { cls: 'vs', corner: 'Question' })}
<p class="dim">The same answers are in the <a href="/privacy/">privacy policy</a> and the server's <a href="${ctx.config.github}/tree/main/server" rel="noopener">source code</a>.</p>

<h2>Tips</h2>
<ul class="ticks">
<li><strong>Set up the evening before</strong>, on Wi-Fi, and save the offline map together.</li>
<li><strong>Friends' positions need mobile data.</strong> Recording, maps and directions do not.</li>
<li><strong>A position a few minutes old</strong> usually means a gondola or a dead spot.</li>
<li><strong>It is not a safety device.</strong> In an emergency, call the piste patrol.</li>
</ul>

<p><a class="more" href="/how-to-track-skiing-with-your-phone/">Also: how to track skiing with your phone</a></p>
</article>
`,
};

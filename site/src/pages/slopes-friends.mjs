import { articleNode, faqNode, pageHead, qaList } from '../layout.mjs';
import { related, sources, vsTable } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Why can I not see my friend in Slopes?',
    `<p>You must be friends in Slopes, both recording, both sharing, and at the same resort on the same day.</p>`],
  ['Does location sharing work between iPhone and Android?',
    `<p>Yes, in both apps.</p>`],
];

const ROWS = [
  ['Cost', 'Free', 'Free'],
  ['Who sees you', 'Your group', 'Slopes friends at the same resort, the same day'],
  ['How people join', 'A group code, link or QR code', 'A friend link or QR code, then a confirmation'],
  ['Account', 'Optional', ''],
  ['Works on', 'Android, iPhone', 'Android, iPhone, Apple Watch'],
  ['Meet-up point', 'Yes, with a time and directions', ''],
  ['Link for someone at home', 'No', 'Yes, while you record'],
];

export default {
  path: '/slopes-friends-location-free/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes friend location',
  title: 'Is Slopes friend location sharing free? How it works',
  h1: 'Is Slopes friend location free?',
  description: 'Finding friends is free in the Slopes ski app. Who can see you and when, how to add friends, and how Fall Line\'s group codes and meet-up points compare.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx, page) => `
${pageHead(page, '<strong>Yes. Finding friends is in Slopes\' free version.</strong> You see each other when you are friends in Slopes, both recording with sharing on, at the same resort.')}
<article class="narrow prose">
<h2>Two ways to find your friends</h2>
${vsTable(ROWS)}

<h2>How Fall Line friend groups work</h2>
<ul class="ticks">
<li><strong>One code for the whole group.</strong> Paste it in the group chat and nobody signs up.</li>
<li><strong>A shared meet-up point</strong>, with a countdown and directions by piste and lift.</li>
<li><strong>One-tap statuses</strong> such as “Lunch” and “Last run”.</li>
<li><strong>Positions are forgotten after 2 hours.</strong></li>
</ul>
<p><a class="more" href="/ski-with-friends-location-sharing/">Set up a group and share your location</a></p>
${ctx.cta('Find your friends with Fall Line')}

<h2>Quick answers</h2>
${qaList(QUESTIONS)}

${related(page.path)}
${sources(['helpLocation', 'helpLocationHow', 'helpFriends', 'play', 'appStoreUk'])}
</article>
`,
};

import { articleNode } from '../layout.mjs';
import { byline, disclosure, faqNode, faqSection, related, sourcesSection, src } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is friend location sharing free in Slopes?',
    `<p>Yes, as far as its listings say. Both store listings name “find your friends” among the features of the free version, and neither the listings nor the help pages mention a paid tier for location sharing. Seeing friends on Slopes' interactive resort maps involves those maps, which are a paid feature.</p>`],
  ['Why can I not see my friend in Slopes?',
    `<p>Per Slopes' help pages, you see each other only when you are friends in Slopes, are both recording, have both switched location sharing on, and are at the same resort on the same day. Slopes has a help article for this case; start with those four conditions.</p>`],
  ['Can someone at home follow me in Slopes?',
    `<p>Slopes' help page describes “Share Outside of Slopes”, which sends a link while you record. It says the link works only while you are recording and stops when you finish.</p>`],
  ['Does location sharing work between iPhone and Android?',
    `<p>In both apps, yes. Slopes' help page says its sharing works across Android, iPhone and Apple Watch. Fall Line groups work between Android and iPhone.</p>`],
  ['Do my friends need an account?',
    `<p>For Fall Line, no: a group is joined with a code and a name you type. For Slopes, the listings say accounts are optional in general, but the help pages we read do not say whether adding friends needs one, so we mark that “not stated”.</p>`],
];

const ROWS = [
  ['Cost', 'Free', 'Free'],
  ['Who sees you', 'People you have added as friends in Slopes, or who are on the same trip, and who are recording at the same resort on the same day', 'Members of a group you have joined'],
  ['How people are added', 'A friend link or QR code from the Friends tab, which the other person confirms', 'A group code, invite link or QR code; no confirmation step, so keep the code private'],
  ['Account', 'Not stated for friends; accounts are described as optional in general', 'None exists'],
  ['When your position is sent', 'While recording, with sharing switched on', 'While recording, in a group, with “Share my position” on'],
  ['How often', 'Not stated', 'Every 20 seconds; every 60 seconds below 20% battery'],
  ['How long the server keeps it', 'Not stated on the pages we read', 'Positions for 2 hours; day totals for 36 hours'],
  ['Devices', 'Android, iPhone and Apple Watch', 'Android and iPhone'],
  ['Shared meet-up point', 'Not stated', 'Yes, with a time and directions to it'],
  ['Sharing with someone not skiing', 'A link that works while you record', 'No'],
];

export default {
  path: '/slopes-friends-location-free/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes friend location sharing',
  title: 'Is Slopes friend location sharing free? How it works',
  h1: 'Slopes friend location sharing: how it works and whether it is free',
  description: 'How finding friends works in the Slopes ski app, whether live location is free, who can see you and when, and how Fall Line\'s no-account friend groups compare.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx) => {
    const { cta, figure, config } = ctx;
    return `
<article class="article narrow">
<h1>Slopes friend location sharing: how it works and whether it is free</h1>
${byline(ctx)}
<p class="lead">Slopes can show you where your friends are on the mountain, and according to its store listings that is part of the free version. This page explains the conditions under which it works, what Slopes' pages leave unsaid, and how the friend groups in Fall Line go about the same job.</p>
${disclosure(ctx)}

<h2>The short answer</h2>
<p>Yes: Slopes' App Store and Google Play listings both list “find your friends” among the core features of the free version. Location sharing is opt-in. The ${src('play', 'Google Play listing')} sums it up: “It's only for your friends, if you ride at the same time, same resort.”</p>

<h2>When friends can see each other in Slopes</h2>
<p>Slopes' help page ${src('helpLocation', '“Sharing your location with friends”')} says that while you record, Slopes can privately share your location with your friends, on Android, iPhone or Apple Watch, and that it works across those platforms. According to that page and ${src('helpLocationHow', '“How to use location sharing”')}, all of these must be true:</p>
<ol>
<li>You are friends with each other in Slopes.</li>
<li>Each of you is recording.</li>
<li>Each of you has switched location sharing on.</li>
<li>You are at the same resort on the same day.</li>
</ol>
<p>The help page is explicit about the limit: only people you have friended in Slopes who are recording at the same resort on the same day can see your location. A friend at another resort, or at home, does not see you.</p>

<h2>Turning it on</h2>
<p>Per the help pages, there are two ways:</p>
<ul>
<li><strong>Before recording:</strong> open the gear beside the record button and switch on “Share Location with Nearby Friends”, then start recording.</li>
<li><strong>While recording:</strong> tap Friends and choose to share while you record. You can choose whether to be notified.</li>
</ul>
<p>The listings say sharing can be turned on and off at any time. Menu names change between versions, so follow the app if it differs from this.</p>

<h2>Adding friends, and trips</h2>
<p>Friends are added from the Friends tab: you send a link, or show a QR code, and the other person opens it in Slopes and confirms the request, per ${src('helpFriends', 'the “Adding friends” help page')}. The listing describes friend leaderboards as “100% private”.</p>
<p>Slopes also has trips, which you plan in the app and invite people to. The App Store listing says that on the mountain, location sharing works automatically with everyone on the trip, including participants who are not on your friend list.</p>

<h2>Sharing with someone who is not skiing</h2>
<p>The help page describes “Share Outside of Slopes”: during a recording you can send a link to anyone. It says the link “only works while you're recording”, and access ends when you finish.</p>

<h2>What Slopes' pages do not say</h2>
<ul>
<li><strong>How often positions update:</strong> not stated.</li>
<li><strong>How long positions are kept on Slopes' servers:</strong> not stated on the help pages we read; its privacy policy is the place to look.</li>
<li><strong>Whether adding friends needs an account:</strong> not stated in the articles we read. The listings say accounts are optional in general.</li>
<li><strong>Battery cost:</strong> Slopes has a help article on it, which we did not read; no figure is given here.</li>
</ul>
<p>One thing is tied to the paid tier. The App Store listing puts “see which run you or your friends are on” under interactive resort maps, which are a premium feature. Finding friends is free; the detailed resort map to find them on is part of Plus.</p>

<h2>How Fall Line's friend groups work</h2>
<p>Fall Line, the app this site is about, takes a different approach: there are no friend lists and no accounts. One person creates a group and gets a code, a link and a QR code. Everyone who joins picks the name the others will see, and that is all there is to it.</p>
${figure('friends', 'Fall Line\'s Friends tab: the meet-up point, quick statuses and where each person is, in words.')}
<ul>
<li><strong>Everyone is on the piste map and in a list that describes where they are</strong>, such as “Skiing Jerusalem (red)” or “On Masse 1”, with distance and direction.</li>
<li><strong>A shared meet-up point</strong> with an optional time, a countdown, and directions to it by piste and lift.</li>
<li><strong>One-tap statuses</strong> such as “Lunch” and “Last run”, and a leaderboard for the day.</li>
<li><strong>It is free</strong>, as is the offline piste map that the positions are shown on.</li>
<li><strong>Stated retention.</strong> Your position is sent only while you record with sharing on, every 20 seconds. The server keeps the latest position and a short trail and forgets positions after 2 hours. Its <a href="${config.github}/tree/main/server" rel="noopener">source code is public</a>.</li>
</ul>
<p>The trade-offs are real. Anyone holding the code can join, so it must be shared privately. Groups are not limited to one resort, which helps a party spread across a valley but means there is no automatic “nearby only” rule. There is no watch app and no link for someone at home. The full description is in <a href="/ski-with-friends-location-sharing/">sharing location with friends on the mountain</a>.</p>

<h2>Side by side</h2>
<div class="table-wrap">
<table>
<thead><tr><th scope="col">&nbsp;</th><th scope="col">Slopes</th><th scope="col">Fall Line</th></tr></thead>
<tbody>
${ROWS.map(([label, a, b]) => `<tr><th scope="row">${label}</th><td>${a}</td><td>${b}</td></tr>`).join('\n')}
</tbody>
</table>
</div>
<p>If your whole group already uses Slopes, its sharing is free and built in, and there is no reason to change. If the group is mixed, or some people will not install and set up an app with friend requests, a code that everybody pastes from the group chat is less to ask. Neither is a safety device: for an emergency, call the piste patrol or the emergency number.</p>

${faqSection(QUESTIONS)}

${related('/slopes-friends-location-free/')}

${sourcesSection(ctx, ['helpLocation', 'helpLocationHow', 'helpFriends', 'play', 'appStoreUk'])}
${cta('Try Fall Line')}
</article>
`;
  },
};

import { articleNode } from '../layout.mjs';
import { byline, disclosure, faqNode, faqSection, priceTable, related, sourcesSection, src } from '../data/slopes.mjs';

const QUESTIONS = [
  ['Is the Slopes app free?',
    `<p>Yes, there is a free version. Slopes' store listings describe it as “ad-free and truly free”, with unlimited tracking, key statistics and summaries, finding friends, snow conditions, and season and lifetime overviews. Resort maps, run-by-run statistics, replays and offline maps are in the paid tiers.</p>`],
  ['How much does Slopes Plus cost?',
    `<p>On 15 December 2026 the App Store listed Slopes Plus at £29.99 a year in the UK and $34.99 a year in the US, after a 7-day free trial. Prices differ by country.</p>`],
  ['Is there a monthly Slopes subscription?',
    `<p>We did not find one. Slopes' plans page and the App Store listings show yearly plans, family plans and day passes, but no monthly price.</p>`],
  ['Do Slopes day passes expire?',
    `<p>Not while they are unused: Slopes' billing help page says day passes “never expire while they are unused, even across seasons”. A pass is used automatically on a day you start recording.</p>`],
  ['Does a Slopes purchase work on both iPhone and Android?',
    `<p>Slopes' billing help page says “Everything you buy here works cross-platform”. The features of the Explore tier, though, were marked iOS only on the plans page in December 2026.</p>`],
];

export default {
  path: '/slopes-free-version-and-prices/',
  guide: true,
  slopesIntent: true,
  crumb: 'Slopes prices and free version',
  title: 'Slopes app prices: free version, Plus, Explore and day passes',
  h1: 'Slopes prices, and what the free version includes',
  description: 'What the free version of the Slopes ski app includes, and what Slopes Plus, Explore, family plans and day passes cost in the UK and US. Checked December 2026.',
  jsonld: (ctx, page) => [articleNode(page, ctx.config), faqNode(ctx, page, QUESTIONS)],
  body: (ctx) => {
    const { cta } = ctx;
    return `
<article class="article narrow">
<h1>Slopes prices, and what the free version includes</h1>
${byline(ctx)}
<p class="lead">Slopes can be used free of charge, and it sells two yearly tiers, family versions of both, and day passes. This page sets out what each one includes and costs, taken from Slopes' own pages, so that you can work out whether you need to pay at all.</p>
${disclosure(ctx)}

<h2>In brief</h2>
<ul>
<li><strong>The free version records without limits.</strong> Tracking, key statistics, friends and their location, snow conditions and season overviews are free, with no adverts.</li>
<li><strong>Slopes Plus</strong> costs £29.99 a year in the UK ($34.99 in the US) and adds resort maps, run-by-run statistics and replays, live resort status and offline resort maps.</li>
<li><strong>Slopes Explore</strong> costs £79.99 a year ($79.99) and adds terrain overlays, a personal heatmap, a route planner and custom offline maps. Its features were marked iOS only in December 2026.</li>
<li><strong>Day passes</strong> cost £3.99 each ($3.99), or £11.99 for seven ($11.99).</li>
<li><strong>Family plans</strong> cost £49.99 (Plus) or £129.00 (Explore) a year in the UK.</li>
</ul>

<h2>What the free version of Slopes includes</h2>
<p>Slopes' App Store and Google Play listings both say: “Slopes free version is ad-free and truly free”. The list of free features that follows in those listings is: finding your friends, unlimited tracking, key statistics and summaries, snow conditions, and season and lifetime overviews. The Google Play listing adds Health Connect to that list.</p>
<p>Slopes' help page ${src('helpPremium', '“What is Slopes Premium?”')} puts it this way: Slopes is free to record your days, and without a pass you get high-level summaries such as lift time against run time, top speed and total vertical. Lifts and runs are detected automatically in the free version too, and both listings say that accounts are optional.</p>
<p>So the free version is a complete tracker for someone who wants the day's totals. What it leaves out is the detail of each run and the resort maps.</p>

<h2>What Slopes Plus adds</h2>
<p>${src('plans', 'Slopes\' plans page')} lists these for Plus, each marked for both iOS and Android:</p>
<ul>
<li><strong>3D resort maps</strong>, described as topographic maps made and kept current by Slopes' own mapmakers. The App Store listing says interactive 2D and 3D resort maps are available for “2000+ resorts”.</li>
<li><strong>Replays and analytics</strong>, with statistics for every run.</li>
<li><strong>Live resort status</strong>: lift, run and grooming updates “at 60+ resorts”.</li>
<li><strong>Offline resort maps.</strong></li>
</ul>
<p>The help page also mentions speed heat maps and, for Apple Watch users, insights into effort. Older pages and the store listings call the paid features “Slopes Premium”; Plus is the current name of the main tier.</p>

<h2>What Slopes Explore adds</h2>
<p>Explore is the higher tier and includes everything in Plus. The plans page lists terrain overlays (steepness, snow preservation, first light and more), a personal heatmap of everywhere you have ridden, a route planner that shows slope angle and skin-track grade as you draw, and custom offline maps of any area, backcountry included. In December 2026 each of these was marked iOS on the plans page, with no Android mark. Whether and when they come to Android is not stated there.</p>

<h2>Slopes prices in the UK and the US</h2>
${priceTable()}
<p>The plans page shows US prices only ($34.99 and $79.99 a year) and notes that prices vary by country. It gives no price for family plans or day passes; those figures are from the App Store's list of in-app purchases. We could not read a price list on the Google Play listing, which says only that the app has in-app purchases, so Android prices are not stated here.</p>

<h2>How day passes work</h2>
<p>A day pass unlocks the paid features for one day of recording. Per Slopes' ${src('helpBilling', 'billing help page')}:</p>
<ul>
<li>A pass activates by itself when you start recording. If you start by mistake, stopping within a minute returns the pass unused.</li>
<li>Passes can be bought ahead and are kept on your account. They do not expire while unused, even across seasons.</li>
<li>What you record on an unlocked day keeps its premium features for good.</li>
</ul>
<p>Whether a day pass unlocks Explore's features as well as Plus's is not stated on the pages we read. At UK prices, eight single day passes cost more than a year of Plus, so the passes suit a short trip and the yearly plan suits a season.</p>

<h2>Family plans</h2>
<p>The plans page says a family plan “supports up to 6 total accounts”, while the App Store describes the purchases as “for a household of 5”; If the exact number matters to you, check in the app before buying.</p>

<h2>Trial, renewal and refunds</h2>
<ul>
<li><strong>Free trial.</strong> The plans page offers 7 days free on both Plus and Explore.</li>
<li><strong>What happens to your days afterwards.</strong> The help page compares a pass to a resort pass: days recorded while it is active stay unlocked after it ends.</li>
<li><strong>A year, not a season.</strong> The billing help page says an annual pass lasts a full year from purchase.</li>
<li><strong>Refunds.</strong> For Google Play purchases under 48 hours old, the help page points to Google Play's refund request; for others, to contacting Slopes through the app.</li>
</ul>

<h2>If you would rather pay nothing</h2>
<p>Slopes' free version may be all you need. If the thing you would be paying for is an offline piste map or directions around the resort, Fall Line is another route: it is a free ski tracker in which offline piste maps drawn from OpenStreetMap, directions by piste and lift, run-by-run statistics and friend groups are all included, with no paid tier, no adverts and no account. It is a newer and smaller app: it has no watch app, no 3D replays, and its maps are as complete as OpenStreetMap is for your resort. <a href="/slopes-vs-fall-line/">Slopes vs Fall Line</a> goes through the differences.</p>

${faqSection(QUESTIONS)}

${related('/slopes-free-version-and-prices/')}

${sourcesSection(ctx, ['plans', 'appStoreUk', 'appStoreUs', 'play', 'helpPremium', 'helpBilling'])}
${cta('Try Fall Line')}
</article>
`;
  },
};

import home from './home.mjs';
import homeDe from './home-de.mjs';
import homeFr from './home-fr.mjs';
import guides from './guides.mjs';
import guide from './guide.mjs';
import friends from './friends.mjs';
import faq from './faq.mjs';
import compare from './compare.mjs';
import applike from './apps-like-slopes.mjs';
import slopesPrices from './slopes-prices.mjs';
import slopesVs from './slopes-vs.mjs';
import slopesAndroid from './slopes-android.mjs';
import slopesFriends from './slopes-friends.mjs';
import bestFree from './best-free-ski-tracker-app.mjs';
import androidGuide from './ski-tracker-app-for-android.mjs';
import notfound from './notfound.mjs';

// Pages marked `slopesIntent`, plus /compare/ and /guides/ (`otherApps`), are
// the only ones that may name another app. Everything else presents Fall Line
// on its own; check.mjs fails the build's output otherwise.
export const pages = [home, homeDe, homeFr, guides, guide, friends, faq, compare, applike, slopesPrices, slopesVs, slopesAndroid, slopesFriends, bestFree, androidGuide, notfound];

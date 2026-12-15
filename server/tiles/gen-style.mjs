// Writes the MapLibre style tileserver-gl renders the base map from.
//
//   node gen-style.mjs <@protomaps/basemaps package dir> <out.json>
//
// Run by build-basemap.sh; not part of the friend server. The style is the
// Protomaps "light" flavour, over two local archives:
//
//   world    the whole planet, zoom 0 to WORLD_MAXZOOM. Drawn at every zoom,
//            so a place outside the detailed regions still shows coast, big
//            roads and towns (enlarged, soft) instead of nothing.
//   basemap  the regions of regions.geojson, down to zoom 15. Drawn on top
//            from zoom WORLD_MAXZOOM + 1. Its land and water areas cover the
//            world layers below, so nothing is drawn twice where both exist.
import { pathToFileURL } from 'node:url';
import path from 'node:path';
import fs from 'node:fs';

const [pkgDir, outFile] = process.argv.slice(2);
if (!pkgDir || !outFile) {
  console.error('usage: node gen-style.mjs <basemaps package dir> <out.json>');
  process.exit(2);
}
const worldMaxZoom = Number(process.env.WORLD_MAXZOOM ?? 7);
const { layers, namedFlavor } = await import(pathToFileURL(path.join(pkgDir, 'dist/esm/index.js')).href);
const flavor = namedFlavor('light');

const world = layers('world', flavor, { lang: 'en' }).map((l) => ({ ...l, id: `world_${l.id}` }));
const detail = layers('basemap', flavor, { lang: 'en' })
  .filter((l) => l.type !== 'background')
  .map((l) => ({ ...l, minzoom: Math.max(l.minzoom ?? 0, worldMaxZoom + 1) }));

const style = {
  version: 8,
  name: 'Fall Line base map (Protomaps light)',
  // Both resolved by tileserver-gl against its local fonts/ and sprites/.
  glyphs: '{fontstack}/{range}.pbf',
  sprite: '{style}',
  sources: {
    world: { type: 'vector', url: 'pmtiles://{world}' },
    basemap: { type: 'vector', url: 'pmtiles://{basemap}' },
  },
  layers: [...world, ...detail],
};

const fonts = new Set();
JSON.stringify(style.layers, (k, v) => {
  if (typeof v === 'string' && /^Noto Sans /.test(v)) fonts.add(v);
  return v;
});
fs.writeFileSync(outFile, JSON.stringify(style));
console.log(`${style.layers.length} layers; fonts: ${[...fonts].sort().join(', ')}`);

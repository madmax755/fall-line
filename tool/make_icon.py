#!/usr/bin/env python3
"""Renders the launcher icon from its SVG sources (needs cairosvg and Pillow).

The drawing lives in assets/icon/*.svg (1024 x 1024):

  icon.svg             full icon: gradient, two peaks, S-shaped ski track
  icon_background.svg  the gradient alone (Android adaptive background)
  icon_foreground.svg  the glyph alone, transparent, sized for the adaptive safe zone
                       once flutter_launcher_icons insets it by 16%
  icon_monochrome.svg  the glyph's silhouette for Android 13 themed icons, with
                       the track as a hole

The track is drawn twice: as a 50 px stroke with a round cap just below the
summit, and as the outline of that stroke cut out of the white peak with
fill-rule="evenodd". The cut-out keeps the track's edges free of an
anti-aliased white halo, and it needs no SVG mask, which cairosvg does not
support. If you change the track or the
peaks, change both in icon.svg, icon_foreground.svg and icon_monochrome.svg.

  python3 tool/make_icon.py           writes assets/icon/icon.png (RGB, no alpha),
                                      icon_background.png, icon_foreground.png,
                                      icon_monochrome.png
  python3 tool/make_icon.py --copies  also the store and website copies:
                                      docs/store/assets/app-store-icon-1024.png,
                                      docs/store/assets/play-icon-512.png,
                                      site/public/{favicon.svg,favicon.ico,icon-192.png,
                                      icon-512.png,apple-touch-icon.png},
                                      site/assets/img/icon-96.png

Then run:  dart run flutter_launcher_icons
"""
import argparse
import io
import os
import re

import cairosvg
from PIL import Image

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
ICON = os.path.join(ROOT, 'assets', 'icon')


def render(svg, size, rgb=False):
    png = cairosvg.svg2png(url=svg, output_width=size, output_height=size)
    im = Image.open(io.BytesIO(png)).convert('RGBA')
    return im.convert('RGB') if rgb else im


def save(im, *path):
    out = os.path.join(ROOT, *path)
    im.save(out, optimize=True)
    print('wrote', os.path.relpath(out, ROOT))


def launcher():
    save(render(os.path.join(ICON, 'icon.svg'), 1024, rgb=True), 'assets', 'icon', 'icon.png')
    save(render(os.path.join(ICON, 'icon_background.svg'), 1024, rgb=True), 'assets', 'icon', 'icon_background.png')
    for name in ('icon_foreground', 'icon_monochrome'):
        save(render(os.path.join(ICON, name + '.svg'), 1024), 'assets', 'icon', name + '.png')


def favicon_svg():
    """icon.svg with rounded corners (22% radius), comments dropped."""
    with open(os.path.join(ICON, 'icon.svg')) as f:
        text = re.sub(r'<!--.*?-->\n?', '', f.read(), flags=re.S)
    body = text[text.index('>') + 1:text.rindex('</svg>')].strip()
    body = body.replace('</defs>', '<clipPath id="round"><rect width="1024" height="1024" rx="225"/></clipPath>\n</defs>', 1)
    head, rest = body.split('</defs>', 1)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">\n'
            f'{head}</defs>\n<g clip-path="url(#round)">{rest.rstrip()}\n</g>\n</svg>\n')


def copies():
    full = os.path.join(ICON, 'icon.svg')
    save(render(full, 1024, rgb=True), 'docs', 'store', 'assets', 'app-store-icon-1024.png')
    save(render(full, 512, rgb=True), 'docs', 'store', 'assets', 'play-icon-512.png')
    for size, name in ((512, 'icon-512.png'), (192, 'icon-192.png'), (180, 'apple-touch-icon.png')):
        save(render(full, size, rgb=True), 'site', 'public', name)
    save(render(full, 96, rgb=True), 'site', 'assets', 'img', 'icon-96.png')
    ico = os.path.join(ROOT, 'site', 'public', 'favicon.ico')
    render(full, 48, rgb=True).save(ico, sizes=[(16, 16), (32, 32), (48, 48)])
    print('wrote', os.path.relpath(ico, ROOT))
    out = os.path.join(ROOT, 'site', 'public', 'favicon.svg')
    with open(out, 'w') as f:
        f.write(favicon_svg())
    print('wrote', os.path.relpath(out, ROOT))


def main():
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--copies', action='store_true', help='also write the store and website copies')
    a = p.parse_args()
    launcher()
    if a.copies:
        copies()


if __name__ == '__main__':
    main()

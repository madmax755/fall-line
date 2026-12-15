#!/usr/bin/env python3
"""Regenerates the committed images of the site from the store artwork.

Only needed when the store screenshots or the icon change; the results are
committed, so the site build itself needs nothing but Node.

  python3 site/tools/make-images.py [--shots DIR] [--icon FILE] [--og-only]

Needs Pillow with WebP support and the Inter font (for the share picture).
"""
import argparse, glob, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = os.path.dirname(HERE)
IMG = os.path.join(SITE, 'assets', 'img')
PUBLIC = os.path.join(SITE, 'public')

p = argparse.ArgumentParser()
p.add_argument('--shots', default='/workspace/fall-line-appstore/final/iphone-6.9')
p.add_argument('--icon', default='/workspace/fall-line-listing/icon-512.png')
p.add_argument('--font', default='/usr/share/fonts/truetype/sand-box/google/Inter/Inter-VariableFont_opsz,wght.ttf')
p.add_argument('--og-only', action='store_true', help='redraw only public/og.png')
a = p.parse_args()

NAMES = {'01': 'track', '02': 'lift', '03': 'map', '04': 'friends', '05': 'day', '06': 'directions', '07': 'history'}
os.makedirs(IMG, exist_ok=True); os.makedirs(PUBLIC, exist_ok=True)

shots = {}
for f in sorted(glob.glob(os.path.join(a.shots, '*.png'))):
    key = NAMES.get(os.path.basename(f)[:2])
    if not key: continue
    im = Image.open(f).convert('RGB')
    shots[key] = im
    for w in (() if a.og_only else (720, 360)):
        h = round(im.height * w / im.width)
        im.resize((w, h), Image.LANCZOS).save(os.path.join(IMG, f'{key}-{w}.webp'), 'WEBP', quality=78, method=6)
        print(key, w, h)

icon = Image.open(a.icon).convert('RGB')
if not a.og_only:
    for size, name in ((512, 'icon-512.png'), (192, 'icon-192.png'), (180, 'apple-touch-icon.png')):
        icon.resize((size, size), Image.LANCZOS).save(os.path.join(PUBLIC, name), optimize=True)
    icon.save(os.path.join(PUBLIC, 'favicon.ico'), sizes=[(16, 16), (32, 32), (48, 48)])
    icon.resize((96, 96), Image.LANCZOS).save(os.path.join(IMG, 'icon-96.png'), optimize=True)

# Share picture, 1200x630: the icon's gradient, the name, two real screens.
W, H = 1200, 630
top, bottom = (9, 52, 88), (13, 110, 120)
og = Image.new('RGB', (W, H))
d = ImageDraw.Draw(og)
for y in range(H):
    t = y / (H - 1)
    d.line([(0, y), (W, y)], fill=tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))

def font(size, weight):
    f = ImageFont.truetype(a.font, size)
    try: f.set_variation_by_axes([14, weight])  # opsz, wght
    except Exception: pass
    return f

def phone(im, height, radius=34):
    w = round(im.width * height / im.height)
    im = im.resize((w, height), Image.LANCZOS)
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, height - 1], radius, fill=255)
    frame = Image.new('RGBA', (w + 12, height + 12), (0, 0, 0, 0))
    ImageDraw.Draw(frame).rounded_rectangle([0, 0, w + 11, height + 11], radius + 6, fill=(8, 12, 16, 255), outline=(60, 80, 96, 255), width=2)
    frame.paste(im, (6, 6), mask)
    return frame

def drop(canvas, layer, xy):
    shadow = Image.new('RGBA', canvas.size, (0, 0, 0, 0))
    sh = Image.new('RGBA', layer.size, (0, 0, 0, 150))
    shadow.paste(sh, (xy[0] + 6, xy[1] + 16), layer.split()[3])
    shadow = shadow.filter(ImageFilter.GaussianBlur(18))
    canvas.alpha_composite(shadow); canvas.alpha_composite(layer, xy)

og = og.convert('RGBA')
drop(og, phone(shots['map'], 560), (905, 110))
drop(og, phone(shots['track'], 600), (660, 60))
d = ImageDraw.Draw(og)
ic = icon.resize((112, 112), Image.LANCZOS)
m = Image.new('L', ic.size, 0); ImageDraw.Draw(m).rounded_rectangle([0, 0, 111, 111], 26, fill=255)
og.paste(ic, (70, 78), m)
d.rounded_rectangle([70, 78, 181, 189], 26, outline=(255, 255, 255, 70), width=2)
d.text((70, 222), 'Fall Line', font=font(104, 800), fill='white')
d.text((74, 340), 'Ski Tracker', font=font(46, 500), fill=(200, 232, 244))
d.text((74, 424), 'The best ski tracker.', font=font(34, 700), fill=(125, 220, 255))
d.text((74, 468), "And it's free.", font=font(34, 500), fill='white')
d.text((74, 536), 'No ads · No account · No subscription', font=font(24, 500), fill=(180, 222, 236))
og.convert('RGB').save(os.path.join(PUBLIC, 'og.png'), optimize=True)
print('done')

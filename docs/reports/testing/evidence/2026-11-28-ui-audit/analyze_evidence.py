"""Offline screenshot inventory, pair differences and contrast diagnostics (Pillow).
Usage: python analyze_evidence.py /workspace/ui-audit-evidence/2026-11-28
Does not operate the game or modify screenshots. Coordinates refer to whole-desktop captures.
"""
import collections
import hashlib
import json
import pathlib
import sys
from PIL import Image, ImageChops

root = pathlib.Path(sys.argv[1])
shots = root / 'screenshots'

def luminance(rgb):
    c = [v / 255 for v in rgb]
    c = [v / 12.92 if v <= .04045 else ((v + .055) / 1.055) ** 2.4 for v in c]
    return sum(x * w for x, w in zip(c, [.2126, .7152, .0722]))

def contrast(a, b):
    x, y = sorted([luminance(a), luminance(b)])
    return round((y + .05) / (x + .05), 3)

def rgb(s):
    return tuple(bytes.fromhex(s.lstrip('#')))

pairs = [
    ('后勤新档切页收起，伴随页面切换', 'F01-01-logistics-expanded', 'F01-03-logistics-collapsed'),
    ('书架切页收起，伴随页面切换', 'F02-01-shelf-expanded', 'F02-02-shelf-collapsed'),
    ('调试抽屉收起', 'F03-01-drawer-open', 'F03-02-drawer-closed'),
    ('全部后勤切页收起', 'F04-01-full-logistics', 'F04-02-full-logistics-collapsed'),
    ('开局引导收起', '34-setup-character', 'F05-01-guide-collapsed'),
    ('地图图例收起', 'F06-01-legend-open', 'F06-02-legend-closed'),
    ('委托石板收起', 'F06-02-legend-closed', 'F07-02-commissions-closed'),
    ('委托石板重新展开', 'F07-02-commissions-closed', 'F07-03-commissions-reopened'),
    ('稳定结局下战记收起', 'F08-02-log-open-stable', 'F08-03-log-closed'),
    ('稳定结局下战记重新展开', 'F08-03-log-closed', 'F08-04-log-reopened'),
    ('战利品窗口收起', '78-loot-collected', 'F09-02-loot-minimized'),
    ('4.7.1 中文后勤切页收起', 'F10-01-logistics-471', 'F10-02-logistics-collapsed-471'),
    ('4.7.1 英文后勤切书架，折叠/展开互换', 'F11-01-logistics-en-large', 'F11-02-logistics-closed-shelf-open'),
    ('4.7.1 720p 英文后勤切页收起', 'F12-01-logistics-en-720', 'F12-02-logistics-en-720-closed'),
]
output = []
for name, a, b in pairs:
    first, second = Image.open(shots / (a + '.png')).convert('RGB'), Image.open(shots / (b + '.png')).convert('RGB')
    diff = ImageChops.difference(first, second)
    changed = sum(1 for pixel in diff.getdata() if max(pixel) > 12)
    output.append(dict(name=name, before=a+'.png', after=b+'.png', bbox=diff.getbbox(), changed_over_12_percent=round(changed / (first.width * first.height) * 100, 3), note='Pixel differences include cursor, animation and whole-page changes; not an automated defect verdict.'))
(root / 'pairs.json').write_text(json.dumps(output, ensure_ascii=False, indent=2))
manifest = []
for p in sorted(shots.glob('*.png')):
    im = Image.open(p)
    manifest.append(dict(file=p.name, size=im.size, bytes=p.stat().st_size, sha256=hashlib.sha256(p.read_bytes()).hexdigest()))
(root / 'screenshots.json').write_text(json.dumps(manifest, ensure_ascii=False, indent=2))
# Palette diagnostics are deliberately separate from rendered-pixel diagnostics.
palette = json.load(open('data/authoring/ui/text_colors.json'))
colors = [(k, v) for k,v in palette['styles'].items()]
colors += [('rarity'+str(i), v) for i,v in enumerate(palette['rarity'])]
colors += [('damage.'+k, v) for k,v in palette['damage'].items()]
palette_results = [dict(name=k, light=contrast(rgb(v['light']), rgb('f6eedb')), dark=contrast(rgb(v['dark']), rgb('171a20'))) for k,v in colors]
# Foreground sample chosen as darkest saturated green within the observed title text.
# Background is sampled on the same row outside the glyphs. Antialiasing reduces edge contrast.
rendered = []
for filename, box, background in [('96-achievements-en-large.png', (288,320,412,337), (900,331)), ('100-tech-en-large.png', (1090,407,1132,426), (1195,400))]:
    im = Image.open(shots / filename).convert('RGB')
    green = collections.Counter(c for c in im.crop(box).getdata() if c[1] > c[0]*1.15 and c[1] > c[2]*1.15)
    if green:
        fg = min(green, key=luminance); count = green[fg]; bg = im.getpixel(background)
        rendered.append(dict(file=filename, foreground_region=box, foreground_rgb=fg, occurrences=count, background_xy=background, background_rgb=bg, ratio=contrast(fg,bg), limitation='Darkest observed green glyph pixel against one local background sample; antialiasing and texture prevent treating this as an exact source-color ratio or a page-wide certificate.'))
(root / 'contrast.json').write_text(json.dumps(dict(palette=palette_results, rendered=rendered), ensure_ascii=False, indent=2))
print(json.dumps(dict(screenshots=len(manifest), pairs=len(output), palette_entries=len(palette_results), light_below_4_5=[x for x in palette_results if x['light']<4.5], dark_below_4_5=[x for x in palette_results if x['dark']<4.5], rendered=rendered), ensure_ascii=False, indent=2))

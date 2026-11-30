"""Read original screenshots; write hashes, fold comparisons and WCAG ratios.
Usage: python summarize_evidence.py EVIDENCE_DIRECTORY OUTPUT_DIRECTORY
Requires Pillow. Does not alter screenshots.
"""
import hashlib
import json
import sys
from collections import Counter
from pathlib import Path
from PIL import Image, ImageChops

source, output = map(Path, sys.argv[1:])
output.mkdir(parents=True, exist_ok=True)
def save(name, value):
    (output / name).write_text(json.dumps(value, ensure_ascii=False, indent=2) + '\n')
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
shots = source / 'screenshots'
files = sorted(shots.glob('*.png'))
save('screenshots.json', {'directory': str(shots), 'screenshots': [
    {'file': p.name, 'sha256': sha(p), 'size': list(Image.open(p).size),
     'category': 'acceptance-candidate-see-report' if p.name.startswith('accepted-') else 'diagnostic-or-flow-see-report'}
    for p in files]})
roi = (265, 152, 1322, 872)
pairs = []
for group, first in [('logistics', 'accepted-nursery-zh-large-720.png'),
                     ('commissions', 'accepted-commissions-expand-0.png'),
                     ('shelf', 'accepted-shelf-expand-0.png')]:
    previous = first
    for n in range(1, 4):
        for action in ('fold', 'expand'):
            current = f'accepted-{group}-{action}-{n}.png'
            a, b = (Image.open(shots / f).convert('RGB') for f in (previous, current))
            full = ImageChops.difference(a, b)
            content = ImageChops.difference(a.crop(roi), b.crop(roi))
            changed = sum(v != (0, 0, 0) for v in content.getdata())
            pairs.append({'group': group, 'cycle': n, 'action': action,
                          'before': previous, 'after': current,
                          'full_changed_bbox': full.getbbox(),
                          'content_changed_pixels': changed})
            previous = current
save('fold-comparisons.json', {'content_region': roi, 'pairs': pairs})

def luminance(rgb):
    c = [v / 255 for v in rgb]
    c = [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in c]
    return sum(x * y for x, y in zip(c, (.2126, .7152, .0722)))
def ratio(fg, bg):
    a, b = sorted([luminance(tuple(bytes.fromhex(fg))), luminance(tuple(bytes.fromhex(bg)))])
    return round((b + .05) / (a + .05), 4)
new_tip = 'accepted-deep-tooltip-last-column.png'
bg_sample = Counter(Image.open(shots / new_tip).convert('RGB').crop((866, 291, 1224, 545)).getdata()).most_common(3)
checks = []
for fg, purpose in [('5598e6', 'rare item body'), ('5fa85f', 'uncommon item body'), ('fa8a86', 'HP/danger')]:
    for bg in ['3f3c35', '171a21']:
        checks.append({'foreground': fg, 'background': bg, 'purpose': purpose,
                       'ratio': ratio(fg, bg), 'normal_text_4_5': ratio(fg, bg) >= 4.5})
for bg in ['171a20', '3a3f48']:
    checks.append({'foreground': 'fa8a86', 'background': bg, 'purpose': 'HP/danger palette bounds', 'ratio': ratio('fa8a86', bg)})
checks.append({'foreground': '5a5145', 'background': 'cfc8b6', 'purpose': 'disabled recipe label', 'ratio': ratio('5a5145', 'cfc8b6')})
save('contrast.json', {'method': 'WCAG 2.x relative sRGB luminance; source full-intensity foreground, flat interior background; anti-aliased edge pixels excluded',
 'new_tip_screenshot': new_tip, 'sample_region': [866, 291, 1224, 545], 'dominant_colors': bg_sample,
 'checks': checks, 'limits': 'Targeted colors only; does not certify all game colors, gradients, disabled controls or every foreground/background combination.'})
logs = ['integration-ui.log', 'delivery-full.log', 'delivery-ui.log', 'audit-final-focus.log', 'shops-final.log', 'rest-delivery.log', 'baseline-records.log', 'delivery-native.log', 'delivery-rest-native.log', 'layout-all-crops.log']
save('logs.json', {'directory': str(source), 'logs': [{'file': f, 'sha256': sha(source / f)} for f in logs]})
print(json.dumps({'screenshots': len(files), 'pairs': len(pairs), 'pairs_with_content_changes': sum(p['content_changed_pixels'] > 0 for p in pairs)}, ensure_ascii=False))

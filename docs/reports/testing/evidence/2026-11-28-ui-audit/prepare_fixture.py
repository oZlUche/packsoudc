"""Generate only an isolated UI-review fixture; never run against a player's save.
Usage: python prepare_fixture.py NEW_PLAYER_META_JSON NEW_OUTPUT_META_JSON
The output must not already exist. Does not operate or run the game.
"""
import json
import pathlib
import sys
source, target = map(pathlib.Path, sys.argv[1:])
d = json.loads(source.read_text())
d['commissions']['grants'].update({k: True for k in ['nursery', 'alchemy', 'canteen', 'bias']})
d['commissions']['arrived'].update({k: 1 for k in ['growers', 'cartographers', 'pantheon']})
d['commissions']['formal_extractions'] = 10
d['commissions']['rep'].update({k: 100 for k in ['society', 'greylamp', 'legion', 'growers', 'cartographers', 'pantheon']})
d['funds'] = 10000
d['dust'] = 500
with target.open('x') as output:
    json.dump(d, output, ensure_ascii=False, indent=2)

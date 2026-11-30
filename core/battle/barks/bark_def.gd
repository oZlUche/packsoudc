## 423 (author 2026-11-30, report 422 part 3 option A): the short lines one opponent says when the player gets to it.
## The speaker is a hunter ([HunterDef] id) or the enemy fought ([EnemyDef] id); 425 widened it from bosses to every
## enemy that has a lines file, which is every human one (beasts and constructs stay silent).
## Content pipeline: `data/authoring/barks/*.json` -> `data/barks/*.tres`. Presentation only: [BarkScript] reads the
## finished replay log, nothing here reaches the simulation.
class_name BarkDef
extends Resource

## speaker id: a hunter id or an enemy id
@export var id: StringName = &""
@export var lines: Array[BarkLine] = []

static var _defs: Dictionary = {}


static func defs() -> Dictionary:
	if _defs.is_empty():
		for res in ContentPaths.load_resources(ContentPaths.BARKS):
			if res is BarkDef:
				_defs[(res as BarkDef).id] = res
	return _defs


static func get_def(p_id: StringName) -> BarkDef:
	return defs().get(p_id, null)


## Who speaks in this fight: the hunter on a hunter fight, the enemy on any other (425: elite and ordinary fights too).
## The caller still drops a speaker that has no lines file.
static func speaker_of(battle_type: StringName, hunter_id: StringName, enemy_id: StringName) -> StringName:
	if battle_type == &"hunter":
		return hunter_id
	return enemy_id


## 425: only hunters and bosses carry a grudge from one run to the next; an ordinary or elite enemy is a new person every time.
static func remembers(battle_type: StringName) -> bool:
	return battle_type in [&"hunter", &"core"]


## 425: lines in the middle of one battle. The smaller the fight, the less it talks.
static func mid_lines(battle_type: StringName) -> int:
	if remembers(battle_type):
		return BarkScript.MAX_MID
	return 3 if battle_type == &"elite" else 2


## lines for [param p_key] in hp state [param state] ([constant BarkLine.STRONG] / [constant BarkLine.WEAK])
func lines_for(p_key: StringName, state: StringName) -> Array[BarkLine]:
	var out: Array[BarkLine] = []
	for l in lines:
		if l != null and l.key == p_key and l.text != "" and (l.when == BarkLine.ANY or l.when == state):
			out.append(l)
	return out

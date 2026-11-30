## 423 (author 2026-11-30, report 422 part 3 option A): the short lines one opponent says when the player gets to it.
## The speaker is a hunter ([HunterDef] id) or a boss (the [EnemyDef] id fought on a core node).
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


## Who speaks in this fight: the hunter on a hunter fight, the enemy on a core fight, nobody otherwise.
static func speaker_of(battle_type: StringName, hunter_id: StringName, enemy_id: StringName) -> StringName:
	if battle_type == &"hunter":
		return hunter_id
	if battle_type == &"core":
		return enemy_id
	return &""


## lines for [param p_key] in hp state [param state] ([constant BarkLine.STRONG] / [constant BarkLine.WEAK])
func lines_for(p_key: StringName, state: StringName) -> Array[BarkLine]:
	var out: Array[BarkLine] = []
	for l in lines:
		if l != null and l.key == p_key and l.text != "" and (l.when == BarkLine.ANY or l.when == state):
			out.append(l)
	return out

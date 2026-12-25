## Sample runs for the altar conversion rule ([P07EarthConvert]) and for the faithless card pick practice.
## One real run from tools/p07/earth_pool.gd make() (free mode, real faiths and card table, never saved),
## stood on its first spawn point, given a small borrowed bag ([constant KIT], uids from [constant UID_SAMPLE]) and the
## pantheon's convert node (convert on, temples [constant TEMPLES]); each sample is a save-format copy of it with its
## level state set as [constant SAMPLES] says.
extends RefCounted

const P := preload("res://tools/p07/earth_pool.gd")
## Tab order. earth_brute = earth, rock + its upgrade and two layers of a base card, nothing else owed, the earth guard
## on the shield, this altar already used; brute_earth = brute, break + its upgrade, two layers of a base card, one
## sacrificed qual and one regular pick owed, three cards already on display; faithless = no god, the opening qual slot;
## closed = the pantheon's convert node not reached; only_one = earth is the only opened temple; locked = not on the
## map yet; converted = this run already converted once
const SAMPLES: Array[String] = ["earth_brute", "brute_earth", "faithless", "closed", "only_one", "locked", "converted"]
const TEMPLES: Array[StringName] = [&"earth", &"brute"]
const BOARD := Vector2i(7, 6)
## Borrowed pieces: [item id, cell, rotation]
const KIT := [[&"round_shield", Vector2i(0, 0), 0], [&"longsword", Vector2i(2, 1), 0], [&"leather_armor", Vector2i(3, 3), 0],
	[&"knife", Vector2i(6, 4), 0]]
const UID_SAMPLE := 1_650_000_000
const GENERIC_CARDS: Array[StringName] = [&"card_hp_flat", &"card_carry", &"card_rest"]
const EARTH_PAIR: Array[StringName] = [&"god_earth_rock", &"god_earth_rock_up"]
const EARTH_BASE := &"god_earth_grounded"
const BRUTE_PAIR: Array[StringName] = [&"god_brute_break", &"god_brute_break_up"]
const BRUTE_BASE := &"god_brute_damage"


#region samples
## Every sample: [{key, run}]. The runs are only read by the practice
static func make_samples() -> Array:
	var base := P.make("default")
	if base == null:
		return []
	base.pick_spawn(base.map.entry_ids[0])
	base.board = practice_bag(base)
	base.faith_convert = true
	base.faith_temples = TEMPLES.duplicate()
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_SAMPLE + 100
	var out: Array = []
	for k in SAMPLES:
		var r := P07EarthConvert.clone_run(base)
		_set_up(r, k)
		out.append({"key": StringName(k), "run": r})
	ItemInstance._next_uid = saved
	base.dispose()
	return out


## A 7x6 practice bag (no bag pieces needed) with the borrowed kit
static func practice_bag(from: RunState) -> GridInventory:
	var grid := GridInventory.new(BOARD, RunState.BOARD_ID, false)
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_SAMPLE
	for row in KIT:
		var def := from.items.get_def(row[0])
		if def != null:
			grid.place(ItemInstance.create(def), row[1], row[2])
	ItemInstance._next_uid = saved
	return grid


static func _set_up(r: RunState, k: String) -> void:
	var lv := LevelModule.of(r)
	match k:
		"brute_earth":
			r.choose_starting_faith(&"brute")
			_at_level(lv, 7, 5, 2)
			_take(lv, BRUTE_PAIR, BRUTE_BASE)
			lv.god_state[LevelModule.SACRIFICE_DUE] = 1
			lv.god_state[BruteRagePerk.FLESH_KEY] = 40.0
			lv.offer()     # the sacrificed qual's three cards are already on display
		"faithless":
			r.choose_starting_faith(&"")
		_:
			r.choose_starting_faith(&"earth")
			_at_level(lv, 6, 5, 2)
			_take(lv, EARTH_PAIR, EARTH_BASE)
			var shield := r.board.get_item(kit_uid(0))
			TempLayers.grant(shield, TempLayers.EARTH_GUARD, "search", &"earth", r.temp_issued)
			r.item_sources[str(shield.uid)] = {"source": "search", "def": String(shield.def.id)}
			var a := AltarModule.of(r)
			a.node = r.travel.current_id
			a.used[r.travel.current_id] = true     # this altar's offering was made already
			match k:
				"closed":
					r.faith_convert = false
				"only_one":
					r.faith_temples = [&"earth"] as Array[StringName]
				"locked":
					r.phase = RunState.Phase.PICK_SPAWN
				"converted":
					r.faith_converted = true


static func _at_level(lv: LevelModule, level: int, picks: int, quals: int) -> void:
	lv.xp = float(lv.rules().total_for(level))
	lv.level_seen = level
	lv.picks_done = picks
	lv.qual_done = quals


static func _take(lv: LevelModule, pair: Array[StringName], base_card: StringName) -> void:
	lv.taken.clear()
	for cid in pair:
		lv.taken[String(cid)] = 1
	lv.taken[String(base_card)] = 2
	for cid in GENERIC_CARDS:
		lv.taken[String(cid)] = 1


static func kit_uid(i: int) -> int:
	return UID_SAMPLE + i


## Everything practice must not touch, one string per sample
static func snapshot(samples: Array) -> Array[String]:
	var out: Array[String] = []
	for s in samples:
		var one: RunState = s["run"]
		out.append(JSON.stringify(one.to_dict()))
	return out


static func dispose(samples: Array) -> void:
	for s in samples:
		(s["run"] as RunState).dispose()
	samples.clear()


## Every file under [param dir] (recursive) with its md5: the real save (user://meta.json), a run save, settings.
## Logs and the shader / object caches are left out (the engine writes those by itself)
static func user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(user_files(dir.path_join(sub)))
	return out
#endregion

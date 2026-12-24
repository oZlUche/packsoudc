class_name CoreRewards
extends RefCounted

const KIND_MATERIAL := &"material"
const KIND_BLANK := &"blank"
const KIND_CLUE := &"clue"

const REWARD_DEFS := {
	&"core_guardian": {KIND_MATERIAL: &"rivet_box", KIND_BLANK: &"steel_round_shield", KIND_CLUE: "背靠背包"},
	&"grand_magus": {KIND_MATERIAL: &"", KIND_BLANK: &"magus_staff", KIND_CLUE: "星轨仪"},
	&"great_clock": {KIND_MATERIAL: &"brass_gear", KIND_BLANK: &"pendulum_blade", KIND_CLUE: "齿轮中继摆法图解"},
	&"pendulum_foreman": {KIND_MATERIAL: &"mainspring", KIND_BLANK: &"gear_arm", KIND_CLUE: "双面日课袋"},
}

## 红装只允许在原队列尾追加。无法证实原序的批次整批放弃。
static func align(rolled: Dictionary, before: Array) -> void:
	var ids: Array = rolled.dropped
	if ids.size() < before.size() or ids.slice(0, before.size()) != before:
		rolled.erase("core_sources")
		return
	while rolled.core_sources.size() < ids.size():
		rolled.core_sources.append({})


static func plain(def: ItemDef) -> bool:
	return Blessings.eligible(def) and not def.is_no_random_source() and not def.is_bullion() and not def.is_token() and ItemValue.of(def) > 0


## 装袋按同名队列回填，整组排除有状态的同款。物品来源不确定时不能补线索。
static func blocked_ids(content: Dictionary) -> Dictionary:
	var blocked := {}
	for entry in content.get("items", []):
		for key in entry:
			if key not in ["id", "at", "rot", "carried"]:
				blocked[StringName(entry.id)] = true
	return blocked


static func resolve(enemy: StringName, level: int, known: bool, content: Dictionary,
		rolled: Dictionary, db: ItemDatabase, rng: RandomNumberGenerator) -> Dictionary:
	var row: Dictionary = REWARD_DEFS.get(enemy, {})
	var ids: Array = rolled.dropped
	var sources: Array = rolled.get("core_sources", [])
	if row.is_empty() or not rolled.has("core_sources") or sources.size() != ids.size():
		return {}
	var blocked := blocked_ids(content)
	var candidates: Array[int] = []
	var uncertain := false
	for i in ids.size():
		var source: Dictionary = sources[i]
		if source.is_empty():
			continue
		if ids[i] != source.id or blocked.has(ids[i]):
			uncertain = true
			continue
		if plain(db.get_def(ids[i])):
			candidates.append(i)
	if candidates.is_empty():
		return {"kind": "clue"} if not known and not uncertain else {}
	if rng.randi_range(1, 100) > (35 if level >= 9 else 30 if level >= 4 else 25):
		return {}
	var pick := rng.randi_range(1, 90 if known else 100)
	if pick > 90:
		return {"kind": "clue"}
	var target: StringName = row[KIND_MATERIAL if pick <= 60 else KIND_BLANK]
	if target == &"" or blocked.has(target):
		return {}
	var replacement := db.get_def(target)
	if not plain(replacement) or db.is_locked(target):
		return {}
	candidates.sort_custom(func(a: int, b: int) -> bool: return sources[a].slot < sources[b].slot)
	for i in candidates:
		var old := db.get_def(ids[i])
		if old.id == target or old.rarity != replacement.rarity or old.cell_count() != replacement.cell_count():
			continue
		if sources[i].value != ItemValue.of(replacement) or sources[i].value != ItemValue.of(old):
			continue
		return {"kind": "item", "slot": sources[i].slot, "index": i, "old": String(old.id),
			"item": String(target), "value": sources[i].value}
	return {}


## 已掷定的包只用一次。预装不占正式 UID，装不下任何一件就放弃替换。
static func pack(content: Dictionary, rolled: Dictionary, db: ItemDatabase, result: Dictionary) -> GridInventory:
	if result.get("kind") != "item":
		return DropResolver.corpse_of(content, rolled, db)
	var next := ItemInstance._next_uid
	var trial := rolled.duplicate(true)
	trial.dropped[result.index] = StringName(result.item)
	var board := DropResolver.corpse_of(content, trial, db)
	var remaining: Array = trial.dropped.duplicate()
	remaining.append_array(trial.treasure)
	remaining.append_array(trial.bags)
	for inst in board.items():
		remaining.erase(inst.def.id)
	if not remaining.is_empty():
		ItemInstance._next_uid = next
		result.clear()
		return DropResolver.corpse_of(content, rolled, db)
	rolled.dropped[result.index] = StringName(result.item)
	return board


static func selected(run: RunState, node: MapNode) -> Dictionary:
	return {"chapter": String(run.chapter.id), "enemy": String(node.content.enemy),
		"node": node.id, "seed": run.run_seed, "spent": false, "known": false, "result": {}}


static func valid(run: RunState, state: Dictionary) -> bool:
	if run.chapter == null or state.get("chapter") != String(run.chapter.id) or state.get("seed") != run.run_seed:
		return false
	var id: Variant = state.get("node")
	if typeof(id) not in [TYPE_INT, TYPE_FLOAT] or id != int(id) or not run.map.has_node(int(id)):
		return false
	var n := run.map.get_node(int(id))
	var enemy: Variant = state.get("enemy")
	if n.type != &"core" or n.content.get("enemy") != enemy or not enemy is String:
		return false
	if not state.get("spent") is bool or not state.get("known") is bool or not state.get("result") is Dictionary:
		return false
	if state.chapter == "free_mode":
		return enemy in ["core_guardian", "grand_magus"] and n.layout.get("kind") == "core"
	return state.chapter == "clockwork_hourglass" and enemy in ["great_clock", "pendulum_foreman"] and n.layout.get("fixed") == "core"


static func restore(run: RunState, raw: Variant) -> void:
	if not raw is Dictionary or not valid(run, raw) or not run.core_reward.is_empty():
		return
	var state: Dictionary = raw.duplicate(true)
	if state.spent != run.boss_cleared or not state.spent and not state.result.is_empty():
		return
	if state.spent:
		if run.core_encounter.get("enemy") != state.enemy:
			return
		var result: Dictionary = state.result
		if result.get("kind") == "item":
			var row: Dictionary = REWARD_DEFS[StringName(state.enemy)]
			if not result.get("item") is String or result.item == "" or StringName(result.item) not in [row.material, row.blank]:
				return
		elif not result.is_empty() and result.get("kind") != "clue":
			return
		if state.get("pending") is bool and state.pending and run.travel.current_id == state.node:
			run.core_reward_box = run.pending_loot
	run.core_reward = state


static func clue_key(state: Dictionary) -> String:
	return state.chapter + "/" + state.enemy


static func clean_clues(raw: Variant) -> Dictionary:
	var out := {}
	if raw is Dictionary:
		for id in REWARD_DEFS:
			var chapter := "free_mode" if id in [&"core_guardian", &"grand_magus"] else "clockwork_hourglass"
			var key := chapter + "/" + String(id)
			if raw.get(key) is bool and raw[key]:
				out[key] = true
	return out


static func clue_text(enemy: StringName) -> String:
	var en := {&"core_guardian": "Back-to-back pack", &"grand_magus": "Orrery",
		&"great_clock": "Gear relay layout", &"pendulum_foreman": "Two-sided routine bag"}
	return UiText.pick({"zh": "线索 " + String(REWARD_DEFS[enemy][KIND_CLUE]), "en": "Clue: " + String(en[enemy])})

## MOD-103：科技效果在独立副本上推导，原等级任何时刻不变；研究走原入口。对照真实 TechService。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const E := preload("res://core/run/mod_103/mod103_effects.gd")
const Run := preload("res://core/run/mod_103/mod103_run.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod103_"

const LEVELS := {"board_cols": 1, "board_rows": 1, "safe_box": 2, "pack": 2, "market": 1, "warehouse": 2, "staffcraft": 2}


## 推导时偷看真实 meta 的等级（重入读取）
class Probe extends TechEffect:
	var real: MetaState = null
	var watch: StringName = &""
	var seen: Array = []

	func derive(_meta: MetaState, _level: int) -> void:
		if real != null:
			seen.append(TechService.level(real, watch))


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.funds = 100000
	f.meta.insight = 100000
	for id in LEVELS:
		f.meta.tech_levels[id] = LEVELS[id]
	f.meta.tech_deposits["board_rows"] = {"x": 1}
	TechService.derive(f.meta, f.tech_defs)
	return f


## 对照：干净 meta 按给定等级跑真实 TechService.derive 的结果
static func _control(f: GameFlow, levels: Dictionary) -> Dictionary:
	var m := MetaState.new(f.meta.rules)
	m.facility_levels = f.meta.facility_levels.duplicate(true)
	for id in levels:
		m.tech_levels[id] = levels[id]
	TechService.derive(m, f.tech_defs)
	return E.view(m)


static func _zero(levels: Dictionary, ids: Array) -> Dictionary:
	var out := levels.duplicate()
	for id in out:
		if ids.is_empty() or ids.has(String(id)):
			out[id] = 0
	return out


static func _cases() -> Array:
	return [
		["all_on", {}, []],
		["research_off", {K.TECH_RESEARCH: false}, []],
		["effects_off", {K.TECH_EFFECTS: false}, LEVELS.keys()],
		["one_off", {K.TECH_EFFECTS_OFF: ["board_cols"]}, ["board_cols"]],
		["two_off", {K.TECH_EFFECTS_OFF: ["pack", "market"]}, ["pack", "market"]],
		["research_and_one", {K.TECH_RESEARCH: false, K.TECH_EFFECTS_OFF: ["safe_box"]}, ["safe_box"]],
		["research_and_effects", {K.TECH_RESEARCH: false, K.TECH_EFFECTS: false}, LEVELS.keys()],
	]


static func run_matrix_vs_tech_service(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "matrix")
	for row in _cases():
		var levels: Dictionary = f.meta.tech_levels.duplicate()
		var deposits: Dictionary = f.meta.tech_deposits.duplicate(true)
		var desk := Run.open(f, row[1])
		var got := desk.effects()
		t.eq(String(got["why"]), "", row[0] + ": derived")
		t.eq(f.meta.tech_levels, levels, row[0] + ": levels untouched by derive")
		var off: Array = row[2]
		var want: Dictionary = LEVELS.duplicate() if off.is_empty() else _zero(LEVELS, off)
		t.eq(E.stamp_of({}, got["effects"]), E.stamp_of({}, _control(f, want)), row[0] + ": same as TechService on effect levels")
		t.eq(desk.refresh(), "", row[0] + ": applied")
		t.eq(f.meta.tech_levels, levels, row[0] + ": levels untouched by apply")
		t.eq(f.meta.tech_deposits, deposits, row[0] + ": deposits untouched")
		t.eq(E.stamp_of({}, E.view(f.meta)), E.stamp_of({}, got["effects"]), row[0] + ": meta shows derived values")
	Support.cleanup(PREFIX + "matrix")


static func run_single_off_keeps_neighbors(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "single")
	var on := E.view(f.meta)
	var desk := Run.open(f, {K.TECH_EFFECTS_OFF: ["board_cols"]})
	desk.refresh()
	t.eq(f.meta.board_bonus.x, 0, "board_cols off")
	t.eq(f.meta.board_bonus.y, (on["board_bonus"] as Vector2i).y, "board_rows next to it kept")
	t.eq(f.meta.safe_bonus, on["safe_bonus"], "safe box kept")
	t.eq(f.meta.tech_buffs.size(), (on["tech_buffs"] as Array).size(), "buffs kept")
	t.eq(f.meta.warehouse.page_count(), on["warehouse_pages"], "pages kept")
	t.eq(desk.level(&"board_cols"), 1, "level still 1")
	Support.cleanup(PREFIX + "single")


static func run_reentrant_read(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "reenter")
	var probe := Probe.new()
	probe.real = f.meta
	probe.watch = &"safe_box"
	var def := TechDef.new()
	def.id = &"probe"
	def.effect = probe
	f.tech_defs.append(def)
	var desk := Run.open(f, {K.TECH_EFFECTS: false})
	desk.refresh()
	t.eq(probe.seen, [2], "read during derive sees the real level")
	# 旧宿主（临时换零级表）读到 0：本卡要去掉的那一刻
	probe.seen.clear()
	H.new(f, K.snapshot({K.TECH_EFFECTS: false})).derive_effects()
	t.eq(probe.seen, [0], "contrast: old host shows temporary zero")
	t.eq(int(f.meta.tech_levels["safe_box"]), 2, "contrast: restored afterwards")
	f.tech_defs.pop_back()
	Support.cleanup(PREFIX + "reenter")


static func run_repeat_no_stack(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "repeat")
	var on := Run.open(f, {})
	var off := Run.open(f, {K.TECH_EFFECTS_OFF: ["pack"]})
	on.refresh()
	var first := E.stamp_of({}, E.view(f.meta))
	var a: Dictionary = on.effects()
	var b: Dictionary = on.effects()
	t.eq(a["stamp"], b["stamp"], "same derive twice")
	for i in 3:
		on.refresh()
	t.eq(E.stamp_of({}, E.view(f.meta)), first, "refresh x3: no stacking")
	off.refresh()
	t.check(E.stamp_of({}, E.view(f.meta)) != first, "pack off changes buffs")
	on.refresh()
	on.refresh()
	t.eq(E.stamp_of({}, E.view(f.meta)), first, "back on: same as before, not doubled")
	var counts := {}
	for bid in f.meta.tech_buffs:
		counts[bid] = int(counts.get(bid, 0)) + 1
	for bid in counts:
		t.eq(counts[bid], 1, "buff once: " + String(bid))
	Support.cleanup(PREFIX + "repeat")


static func run_research_off(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "research")
	var desk := Run.open(f, {K.TECH_RESEARCH: false})
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	var deposits: Dictionary = f.meta.tech_deposits.duplicate(true)
	var funds := f.meta.funds
	t.check(not desk.upgrade(&"board_rows"), "upgrade refused")
	t.check(not desk.submit(&"board_rows", 1), "submit refused")
	t.eq(f.meta.tech_levels, levels, "levels kept")
	t.eq(f.meta.tech_deposits, deposits, "deposits kept")
	t.eq(f.meta.funds, funds, "funds kept")
	var before := E.view(f.meta)
	desk.refresh()
	t.eq(E.stamp_of({}, E.view(f.meta)), E.stamp_of({}, before), "learned effects stay")
	Support.cleanup(PREFIX + "research")


static func _fill(f: GameFlow, id: StringName) -> Array:
	var def := f.tech_of(id)
	var uids: Array = []
	for key in TechService.needed(f.meta, def):
		for i in int(TechService.needed(f.meta, def)[key]):
			var inst := ItemInstance.create(f.items.get_def(StringName(key)), 0)
			inst.uid = f.meta.allocate_uid()
			f.meta.warehouse.try_add(inst)
			uids.append(inst.uid)
	return uids


static func run_upgrade_via_original(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "upgrade")
	f.meta.tech_deposits.clear()
	f.meta.tech_levels["board_cols"] = 0
	TechService.derive(f.meta, f.tech_defs)
	var desk := Run.open(f, {K.TECH_EFFECTS_OFF: ["board_cols"]})
	var need := TechService.needed(f.meta, f.tech_of(&"board_cols"))
	if not need.is_empty():
		t.check(not desk.upgrade(&"board_cols"), "no items: upgrade refused (no bypass)")
		t.eq(int(f.meta.tech_levels["board_cols"]), 0, "level still 0")
	for uid in _fill(f, &"board_cols"):
		t.check(desk.submit(&"board_cols", uid), "submit via original entry")
	f.meta.tech_levels["hauling"] = 0
	t.check(not desk.upgrade(&"board_cols"), "prereq hauling missing: refused (no bypass)")
	t.eq(int(f.meta.tech_levels["board_cols"]), 0, "prereq missing: level still 0")
	f.meta.tech_levels["hauling"] = 1
	var funds := f.meta.funds
	t.check(desk.upgrade(&"board_cols"), "upgrade via original entry")
	t.eq(int(f.meta.tech_levels["board_cols"]), 1, "level +1")
	t.check(f.meta.funds <= funds, "paid")
	t.eq(f.meta.board_bonus.x, 0, "single off still off after upgrade")
	var on := Run.open(f, {})
	on.refresh()
	t.eq(E.stamp_of({}, E.view(f.meta)), E.stamp_of({}, _control(f, f.meta.tech_levels)), "back on = TechService on real levels")
	Support.cleanup(PREFIX + "upgrade")


static func run_stale(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	var desk := Run.open(f, {K.TECH_EFFECTS_OFF: ["safe_box"]})
	var got := desk.effects()
	f.meta.tech_levels["safe_box"] = 1
	var before := E.stamp_of({}, E.view(f.meta))
	t.eq(desk.apply(got), E.WHY_STALE, "levels changed since derive: stale")
	t.eq(E.stamp_of({}, E.view(f.meta)), before, "stale: nothing written")
	t.eq(desk.refresh(), "", "re-derive ok")
	t.eq(E.apply(null, got), E.WHY_NO_META, "no meta")
	var none := Run.open(null, {})
	t.eq(String(none.effects()["why"]), E.WHY_NO_META, "no service")
	Support.cleanup(PREFIX + "stale")


static func run_save_load_twice(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var cfg := {K.TECH_EFFECTS_OFF: ["board_cols", "pack"]}
	var desk := Run.open(f, cfg)
	desk.refresh()
	var want := E.stamp_of({}, E.view(f.meta))
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	var deposits: Dictionary = f.meta.tech_deposits.duplicate(true)
	var snap: Variant = JSON.parse_string(JSON.stringify(desk.snap))
	for i in 2:
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		t.check(m != null, "load %d" % i)
		m.facility_levels[Market.ID] = f.meta.facility_levels.get(Market.ID, 1)
		f.meta = m
		snap = JSON.parse_string(JSON.stringify(snap))
		var again := Mod103Desk.new(f, snap)
		t.eq(again.refresh(), "", "refresh after load %d" % i)
		t.eq(E.stamp_of({}, E.view(f.meta)), want, "same effects after load %d" % i)
		var lv := {}
		for id in f.meta.tech_levels:
			lv[String(id)] = int(f.meta.tech_levels[id])
		t.eq(lv, levels, "levels after load %d" % i)
		t.eq(f.meta.tech_deposits.keys(), deposits.keys(), "deposits after load %d" % i)
	Support.cleanup(PREFIX + "save")


static func run_recipe_level(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "recipe")
	var off := Run.open(f, {K.TECH_EFFECTS_OFF: ["staffcraft"]})
	t.eq(off.recipe_level(&"staffcraft"), 0, "recipe tech off: effect level 0")
	t.eq(off.level(&"staffcraft"), 2, "real level 2")
	var on := Run.open(f, {})
	t.eq(on.recipe_level(&"staffcraft"), 2, "on: 2")
	Support.cleanup(PREFIX + "recipe")

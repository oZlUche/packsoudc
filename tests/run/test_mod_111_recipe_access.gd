## MOD-111 配方科技的可用等级与锻造资格（[Mod111Access]），真实配方、TechService、Smithy 与 MOD-05/103：
## 已学配方、基础配方、未学配方，分别关研究、单项效果、全部效果及锻造；旧报价遇关项、读档后恢复、研究升级；
## 原等级与已交材料不变，基础配方不被相邻开关误伤，补箭不受影响。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const R := preload("res://core/meta/mod_05/mod05_camp_rules.gd")
const A := preload("res://core/run/mod_111/mod111_access.gd")
const Run := preload("res://core/run/mod_111/mod111_run.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod111_"

const BASIC := &"smith_copper_ingot"
const LEARNED := &"smith_magic_staff"       # staffcraft 1
const HIGH := &"smith_mage_staff"           # staffcraft 2 + 铁匠铺 2 级
const UNLEARNED := &"smith_mithril_ingot"   # mithril_smelting（没学）


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 100000
	f.meta.insight = 100000
	f.meta.tech_levels["staffcraft"] = 2
	f.meta.tech_levels["smithy"] = 1
	f.meta.tech_deposits["mithril_smelting"] = {"x": 1}
	TechService.derive(f.meta, f.tech_defs)
	for id in ["copper_ore", "copper_ore", "crystal_shards", "crystal_shards", "wooden_stick"]:
		var inst := ItemInstance.create(f.items.get_def(StringName(id)), 0)
		inst.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(inst)
	return f


static func _states(f: GameFlow, snap: Dictionary) -> Array:
	return [BASIC, LEARNED, HIGH, UNLEARNED].map(func(id: StringName) -> String: return String(A.check(f, snap, id)["state"]))


static func run_matrix(t: TestCase) -> void:
	t.begin("MOD-111 · 关研究、单项效果、全部效果、锻造：四类配方的资格")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "matrix")
	t.check(f.facility_open(Smithy.ID), "smithy open in this save")
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	var deposits: Dictionary = f.meta.tech_deposits.duplicate(true)
	var cases := [
		["all on", {}, [A.S_OK, A.S_OK, A.S_MATERIALS, A.S_NOT_LEARNED]],
		["research off", {K.TECH_RESEARCH: false}, [A.S_OK, A.S_OK, A.S_MATERIALS, A.S_NOT_LEARNED]],
		["staffcraft effect off", {K.TECH_EFFECTS_OFF: ["staffcraft"]}, [A.S_OK, A.S_EFFECT_OFF, A.S_EFFECT_OFF, A.S_NOT_LEARNED]],
		["smithy effect off", {K.TECH_EFFECTS_OFF: ["smithy"]}, [A.S_OK, A.S_OK, A.S_SMITHY_LEVEL, A.S_NOT_LEARNED]],
		["all effects off", {K.TECH_EFFECTS: false}, [A.S_OK, A.S_EFFECT_OFF, A.S_EFFECT_OFF, A.S_NOT_LEARNED]],
		["forge off", {K.SMITHY: false}, [A.S_SMITHY_OFF, A.S_SMITHY_OFF, A.S_SMITHY_OFF, A.S_SMITHY_OFF]],
	]
	for row in cases:
		var snap := Run.snap_of(row[1])
		t.eq(_states(f, snap), row[2], row[0])
		t.eq([f.meta.tech_levels, f.meta.tech_deposits], [levels, deposits], row[0] + ": levels and deposits untouched")
		var fl: Dictionary = R.allow(snap, "fletch.quote", {"facility_open": true})
		t.eq(bool(fl["ok"]), true, row[0] + ": arrow refill not affected")
	var cat := A.catalog(f, Run.snap_of({}))
	t.eq(cat.size(), f.smith_recipes.size(), "catalog lists every recipe")
	t.eq(A.check(f, Run.snap_of({}), &"nope")["state"], A.S_NO_RECIPE, "unknown recipe")
	Support.cleanup(PREFIX + "matrix")


static func run_same_result(t: TestCase) -> void:
	t.begin("MOD-111 · 目录、详情、制作前校验同一份结果")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "same")
	var snap := Run.snap_of({K.TECH_EFFECTS_OFF: ["staffcraft"]})
	var cat := A.catalog(f, snap)
	for row in cat:
		var one := A.check(f, snap, StringName(String(row["id"])))
		t.eq([one["state"], one["stamp"]], [row["state"], row["stamp"]], "catalog = detail: " + String(row["id"]))
	var basic := A.check(f, snap, BASIC)
	t.eq(A.confirm(f, snap, basic), "", "basic: confirm passes")
	t.eq(A.confirm(f, snap, A.check(f, snap, LEARNED)), A.S_EFFECT_OFF, "effect off: confirm refuses")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-111 · 旧报价遇关项、材料变化、研究升级：提交前重读，旧结果不放行")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	var on := Run.snap_of({})
	var q := A.check(f, on, LEARNED)
	t.eq(q["state"], A.S_OK, "quoted ok")
	t.eq(A.confirm(f, Run.snap_of({K.TECH_EFFECTS_OFF: ["staffcraft"]}), q), A.X_STALE, "effect switched off after quote: stale")
	t.eq(A.confirm(f, Run.snap_of({K.SMITHY: false}), q), A.X_STALE, "forge off after quote: stale")
	var stick := f.meta.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == &"wooden_stick")[0] as ItemInstance
	f.meta.warehouse.remove(stick.uid)
	t.eq(A.confirm(f, on, q), A.X_STALE, "material gone: stale")
	t.eq(A.check(f, on, LEARNED)["state"], A.S_MATERIALS, "now: materials")
	f.meta.warehouse.try_add(stick)
	t.eq(A.confirm(f, on, q), "", "material back: same quote ok again")
	var u := A.check(f, on, UNLEARNED)
	f.meta.tech_levels["mithril_smelting"] = 1
	t.eq(A.confirm(f, on, u), A.X_STALE, "research upgraded: old quote stale")
	t.check(A.check(f, on, UNLEARNED)["state"] != A.S_NOT_LEARNED, "now learned")
	t.eq(A.confirm(null, on, q), A.X_BAD, "no service")
	Support.cleanup(PREFIX + "stale")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-111 · 两轮存读后：资格与戳不变，原等级不变")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "reload")
	var snap := Run.snap_of({K.TECH_EFFECTS_OFF: ["smithy"]})
	var before := A.catalog(f, snap)
	var levels: Dictionary = f.meta.tech_levels.duplicate()
	for i in 2:
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		f.meta = m
		snap = JSON.parse_string(JSON.stringify(snap))
		var after := A.catalog(f, snap)
		t.eq(after.map(func(r: Dictionary) -> String: return String(r["state"])), before.map(func(r: Dictionary) -> String: return String(r["state"])), "states after load %d" % i)
		var lv := {}
		for id in f.meta.tech_levels:
			lv[String(id)] = int(f.meta.tech_levels[id])
		t.eq(lv, levels, "levels after load %d" % i)
	Support.cleanup(PREFIX + "reload")

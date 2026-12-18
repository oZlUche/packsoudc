## MOD-14 遭遇开关接线（[Mod12Config] / [Mod12Gate] 接进 GameFlow 与本趟存档）。
## A1：出发时按开关冻结并随档存；旧配置（大地试用总键）按原义迁移，写了键的逐项决定，不再整组绑在总键上；
## 逃跑、偷取、再入、战前页、胜利交尸体都过开关层。A2：逃跑×偷取四组合、未知敌、重返同点、已偷后存退、跳过（退回）与普通战斗、
## 两次存读与旧档
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const E := preload("res://tests/run/test_p07_encounter_actions.gd")
const T := preload("res://tests/run/test_p07_theft_settlement.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const L := preload("res://core/run/faith/p07_action_ledger.gd")
const K := preload("res://core/run/mod_12/mod12_keys.gd")


## 按开关 [param sw] 出发（大地试用总键 [param earth]），站在第一个出生点
static func _begin(c: TestSupport.Content, sw: Dictionary, earth: bool = false, who: StringName = &"andreus") -> GameFlow:
	var f := Support.flow(c, E.PREFIX, 0.0)
	f.settings.earth_trial = earth
	f.encounter_switch = sw
	var ch := CS._character(c, who)
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], ch, []) != null:
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(f.run.map.entry_ids[0])
			f.run.hooks.register(&"player_spec", func() -> CombatantSpec: return BattleCompiler.compile_board(null))
			return f
	return null


## 同 [method T._at_point]，按开关出发
static func _at(c: TestSupport.Content, sw: Dictionary, earth: bool = false, who: StringName = &"andreus") -> GameFlow:
	var f := _begin(c, sw, earth, who)
	if f == null:
		return null
	var node := E._point(f.run)
	if node == null:
		return null
	E._arrive(f, node)
	var content: Dictionary = f.run.events.pending_battle.get("content", {})
	content["items"] = []
	content["spoils"] = T.SPOILS.duplicate()
	content.erase("guaranteed_drops")
	return f


static func _sw(escape: Variant, theft: Variant) -> Dictionary:
	return {String(K.ESCAPE): escape, String(K.THEFT): theft}


static func _left(run: RunState) -> int:
	return P07EncounterActions.chances(run).x


static func _sig(run: RunState) -> String:
	return JSON.stringify([run.encounter_actions, run.theft_settlement, run.skills.to_dict() if run.skills != null else {},
		run.loot_commits, run.events.pending_battle.keys()])


static func run_migrate(t: TestCase) -> void:
	t.begin("MOD-14 A1 · 旧配置按原义迁移：没写键 = 跟大地试用总键；写了键逐项决定；坏值、旧键、未知键照 12 的规则")
	var f := GameFlow.new()
	f.settings.earth_trial = true
	var on := f.encounter_config_now()
	t.check(on.on(K.ESCAPE) and on.on(K.THEFT) and on.on(K.FOUR_SECOND), "总键开、没写键：本版三项开（原义）")
	f.settings.earth_trial = false
	var off := f.encounter_config_now()
	t.check(not off.on(K.ESCAPE) and not off.on(K.THEFT) and not off.on(K.FOUR_SECOND), "总键关、没写键：三项关（原义，不补开）")
	t.eq(String(off.query(K.ESCAPE)["reason"]), "disabled", "原因 disabled")
	f.encounter_switch = {String(K.ESCAPE): true}
	var split := f.encounter_config_now()
	t.check(split.on(K.ESCAPE) and not split.on(K.THEFT), "总键关、只写逃跑开：逃跑开，偷取仍跟总键关（不整组绑）")
	f.settings.earth_trial = true
	f.encounter_switch = {String(K.THEFT): false}
	var split2 := f.encounter_config_now()
	t.check(split2.on(K.ESCAPE) and not split2.on(K.THEFT) and split2.on(K.FOUR_SECOND), "总键开、只关偷取：只关偷取")
	f.encounter_switch = {String(K.THEFT): "no", "expedition_bags": true, "encounter.zzz": 1, "map.camp": false}
	var odd := f.encounter_config_now()
	t.check(odd.on(K.THEFT) and bool(odd.query(K.THEFT)["invalid"]), "坏值：沿用原基线（开），记 invalid")
	t.check(not odd.on(K.BAGS) and String(odd.query(K.BAGS)["source"]) == "legacy:expedition_bags", "借包旧键迁移；本版不在，关")
	t.eq(odd.unknown, {"encounter.zzz": 1}, "遭遇段未知键保留，别的模块键不进来")
	for key in [K.WEALTH, K.RECEIPT, K.BAGS]:
		t.eq(String(odd.query(key)["reason"]), "absent", "%s 缺版单列：absent" % key)


static func run_begin(t: TestCase) -> void:
	t.begin("MOD-14 A1 · 出发：开关冻结进本趟并随档；总键关、只开逃跑也有逃跑与共享记录，大地试用一族不开；教学章不盖快照")
	var c := E._content()
	var f := _begin(c, {String(K.ESCAPE): true}, false)
	if f == null:
		t.check(false, "出发")
		return
	var cfg := f.encounter_cfg()
	t.check(cfg.on(K.ESCAPE) and not cfg.on(K.THEFT), "本趟：逃跑开、偷取关")
	t.check(P07EncounterActions.on(f.run), "逃跑服务开了（不再要总键）")
	t.check(f.run.earth_trial.is_empty() and not P07AndreusTen.on(f.run), "大地试用、十牌仍跟总键（关）")
	var d: Dictionary = f.run.to_dict()
	t.check(d.has(Mod12Run.INPUT), "本趟存档带开关快照")
	f.encounter_switch = {String(K.ESCAPE): false}
	t.check(f.encounter_cfg().on(K.ESCAPE), "出发后改设置：本趟不变（冻结）")
	var g := _begin(c, {}, false)
	t.check(g != null and not P07EncounterActions.on(g.run) and not P07TheftSettlement.view(g.run).get("shown", false), "总键关、没写键：同原版，没有逃跑与偷取")


static func run_four_combos(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 逃跑×偷取四组合：战前页给什么、退回能不能用、直调拒时什么都不动、开着的照常结")
	var c := E._content()
	for combo in [[true, true], [true, false], [false, true], [false, false]]:
		var tag := "逃跑%s/偷取%s" % ["开" if combo[0] else "关", "开" if combo[1] else "关"]
		var f := _at(c, _sw(combo[0], combo[1]))
		if f == null:
			t.check(false, "%s：到战点" % tag)
			continue
		var run := f.run
		var ev := f.escape_view()
		var sv := f.steal_view()
		t.eq([bool(ev.get("shown", false)), bool(sv.get("shown", false))], [combo[0], combo[1]], "%s：战前页逃跑、偷取的有无" % tag)
		t.eq(f.retreat_reason() == "", not combo[0], "%s：关逃跑照旧能退回，开着改为逃跑" % tag)
		var real_s := P07TheftSettlement.view(run)
		var real_e := P07EncounterActions.escape_view(run)
		if not combo[1]:
			var before := _sig(run)
			t.eq(String(f.steal(real_s)["why"]), Mod12Gate.X_OFF, "%s：拿本版偷取页硬按：拒" % tag)
			t.eq(_sig(run), before, "%s：不锁不掷不扣" % tag)
		if not combo[0]:
			var before2 := _sig(run)
			t.eq(bool(f.escape_battle(real_e)["ok"]), false, "%s：拿本版逃跑页硬按：拒" % tag)
			t.eq(_sig(run), before2, "%s：没留人、没开战、记录不动" % tag)
			t.eq(f.rechallenge(), Mod12Gate.X_OFF, "%s：再入关" % tag)
		if combo[1]:
			var left := _left(run)
			var r := f.steal(sv)
			t.check(bool(r.get("ok", false)), "%s：偷取照常" % tag)
			t.eq(_left(run), left - 1, "%s：只扣一次" % tag)
		Support.cleanup(E.PREFIX)


static func run_off_win_full(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 普通战斗：关偷取打赢给完整原战利品（= 开着没偷），两边都只走一次胜利结算")
	var c := E._content()
	var f := _at(c, _sw(true, false))
	var g := _at(c, _sw(true, true))
	if f == null or g == null:
		t.check(false, "到战点")
		return
	var off_loot := T._win(f)
	var on_loot := T._win(g)
	t.check(not off_loot.is_empty(), "关偷取有战利品")
	t.eq(off_loot, on_loot, "关偷取 = 开着没偷")
	Support.cleanup(E.PREFIX)


static func run_unknown_and_four(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 未知敌与四秒预览：关预览不给面板；没有敌人的点不给、不估算；开着按本版资格")
	var c := E._content()
	var f := _at(c, {String(K.FOUR_SECOND): false}, true)
	var g := _at(c, {}, true)
	if f == null or g == null:
		t.check(false, "到战点")
		return
	var node := T._node(f)
	t.eq(f.encounter_four_second(node), false, "关：不给")
	t.eq(g.encounter_four_second(T._node(g)), P07FourSecond.shown(g.run, T._node(g)), "开：按本版资格")
	var blank := MapNode.new()
	blank.type = &"battle"
	blank.content = {}
	t.eq(g.encounter_four_second(blank), false, "未知敌（没有敌人的点）：不给")
	var before := JSON.stringify(f.run.to_dict())
	f.encounter_four_second(node)
	t.eq(JSON.stringify(f.run.to_dict()), before, "问过不改本趟")
	Support.cleanup(E.PREFIX)


static func run_return_same_point(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 重返同点：逃跑留点 → 存退两次 → 再次挑战：同一敌人、开关快照不变、白逃不扣次数")
	var c := E._content()
	var f := _at(c, _sw(true, true))
	if f == null:
		t.check(false, "到战点")
		return
	var left := _left(f.run)
	var node := T._node(f)
	var r := f.escape_battle(f.escape_view())
	t.check(bool(r["ok"]) and String(r["outcome"]) == L.O_STAY, "逃跑留点")
	var b1 := E._back(f.run)
	var b2 := E._back(b1)
	t.eq(Mod12Run.config_of(b2).effective, f.encounter_cfg().effective, "两次存读：开关不变")
	t.eq(P07EncounterActions.stay_node(b2).id if P07EncounterActions.stay_node(b2) != null else -1, node.id, "读回：仍留在那个点上")
	t.eq(_left(f.run), left, "白逃不扣")
	t.eq(f.rechallenge(), "", "再次挑战：开")
	t.eq(f.run.events.pending_battle_node().id, node.id, "同一个点等着开打")
	Support.cleanup(E.PREFIX)


static func run_stolen_save(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 已偷后存退：偷中 → 存读 → 原凭据只回原结果不再扣；已付候选拿得到；关偷取的旧档快照照样挡新偷取")
	var c := E._content()
	var f := _at(c, _sw(true, true))
	if f == null:
		t.check(false, "到战点")
		return
	var v := f.steal_view()
	var left := _left(f.run)
	var r := f.steal(v)
	t.check(bool(r["ok"]) and bool(r.get("hit", false)), "偷中")
	var b := E._back(f.run)
	var again := Mod12Gate.steal(b, Mod12Run.config_of(b), v)
	t.check(bool(again["ok"]) and bool(again["replay"]), "读回后同一凭据：回原结果")
	t.eq(_left(b), left - 1, "只扣过那一次")
	var off := Mod12Config.from(_sw(true, false))
	Mod12Run.stamp(b, off)
	var b2 := E._back(b)
	t.check(not Mod12Run.config_of(b2).on(K.THEFT), "改成关偷取的快照随档读回")
	var k := String((r["offer"] as Array)[0])
	t.check(Mod12Gate.pick(b2, Mod12Run.config_of(b2), k) != null, "关着也能拿完已付的候选")
	t.eq(String(Mod12Gate.steal(b2, Mod12Run.config_of(b2), P07TheftSettlement.view(b2))["why"]), Mod12Gate.X_OFF, "新的偷取被挡")
	t.eq(_left(b2), left - 1, "仍只扣一次")
	Support.cleanup(E.PREFIX)


static func run_no_pool_text(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 缺共享次数服务：偷取可见不可点，写「缺少【随机应变】」，和次数用完分开；直调拒、不锁不扣；白逃照常")
	var c := E._content()
	var f := _at(c, _sw(true, true))
	if f == null:
		t.check(false, "到战点")
		return
	if f.run.skills != null:
		f.run.skills.dispose()
	var rs := RunSkills.new()
	rs.setup(f.run, [] as Array[RunSkill])
	f.run.skills = rs
	var sv := f.steal_view()
	t.check(bool(sv["shown"]) and String(sv["why"]) == UiText.t("encounter.no_pool"), "偷取：可见、原因是缺能力")
	t.check(String(sv["why"]) != P07TheftSettlement.tx("left"), "和次数不够那句不同")
	var before := _sig(f.run)
	t.eq(String(f.steal(P07TheftSettlement.view(f.run))["why"]), Mod12Gate.X_NO_POOL, "直调：拒")
	t.eq(_sig(f.run), before, "不锁不扣")
	var ev := f.escape_view()
	t.check(bool(ev["shown"]) and String(ev["why"]) == "", "白逃照常给")
	Support.cleanup(E.PREFIX)


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-14 A2 · 旧档：缺开关快照 = 默认，但不补开资格（总键关的旧趟仍没有逃跑与偷取）；总键开的旧趟照原样")
	var c := E._content()
	var f := _begin(c, {}, false)
	var g := _at(c, {}, true)
	if f == null or g == null:
		t.check(false, "出发")
		return
	var d: Dictionary = JSON.parse_string(JSON.stringify(f.run.to_dict()))
	d.erase(Mod12Run.INPUT)
	var old := RunState.from_dict(d, f.run.chapter, f.run.items, f.run.enemies, f.run.sets)
	t.eq(String(Mod12Run.config_of(old).query(K.ESCAPE)["source"]), "missing", "旧档：记 missing")
	f.run = old
	t.eq([bool(f.escape_view().get("shown", false)), bool(f.steal_view().get("shown", false))], [false, false], "总键关的旧趟：不补开")
	var d2: Dictionary = JSON.parse_string(JSON.stringify(g.run.to_dict()))
	d2.erase(Mod12Run.INPUT)
	var old2 := RunState.from_dict(d2, g.run.chapter, g.run.items, g.run.enemies, g.run.sets)
	if g.run.character != null:
		old2.set_character(g.run.character)
	t.check(P07EncounterActions.on(old2) and Mod12Run.config_of(old2).on(K.ESCAPE), "总键开的旧趟：遭遇记录与默认开照旧")
	Support.cleanup(E.PREFIX)

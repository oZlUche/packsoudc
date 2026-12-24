## SKILL-HUNDRED-01 技巧之神【百器成招】：招式表、排队、临场三式、耐力断连、起手与快慢、进池条件、存档与改信、战前小窗
extends RefCounted

const L := preload("res://tests/run/test_level_372.gd")
const FX := preload("res://tests/battle/test_effect_system.gd")
const CARD := "god_skill_hundred"


static func _run(god: StringName = &"skill") -> RunState:
	var run := L._start(61)
	run.selected_faith = god
	if god == &"skill":
		LevelModule.of(run).taken[CARD] = 1
	for id in ["shortsword", "bandage", "brass_gear"]:
		TestSupport.put(run.board, run.items.get_def(StringName(String(id))))
	return run


## 只摆 [param ids] 的棋盘（从左到右，一件隔一格），返回 [棋盘, 各件]
static func _board(run: RunState, ids: Array) -> Array:
	var b := GridInventory.new(Vector2i(60, 6), 1, false)
	var out: Array[ItemInstance] = []
	var x := 0
	for id in ids:
		var it := ItemInstance.create(run.items.get_def(StringName(String(id))))
		b.place(it, Vector2i(x, 0), 0)
		x += 4
		out.append(it)
	return [b, out]


static func _spec(run: RunState, b: GridInventory, stamina: float, regen: float = 0.0) -> CombatantSpec:
	var base := CombatantBaseline.with_hp(5000.0)
	base.base_stats[String(BattleStats.MAX_STAMINA)] = stamina
	base.base_stats[String(BattleStats.REGEN_STAMINA)] = regen
	base.base_stats[String(BattleStats.CRIT_CHANCE)] = 0.0
	var rules: Array[AbilityRule] = [SkillMomentumPerk.new().rule_for(LevelModule.of(run))]
	var spec := BattleCompiler.compile_board(b, base, [] as Array[StatModifier], rules)
	SkillHundredPerk.graft(run, spec)
	return spec


static func _foe(block: float) -> CombatantSpec:
	var base := CombatantBaseline.with_hp(5000.0)
	base.base_stats[String(BattleStats.BLOCK)] = block
	return BattleCompiler.compile_board(GridInventory.new(Vector2i(2, 2), 1, false), base)


static func _fight(me: CombatantSpec, foe: CombatantSpec, sec: float) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	return BattleSim.run(me, foe, rng, sec)


static func _marks(res: BattleResult, key: StringName) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and e.side == 0 and String(e.payload.get("key", "")) == String(key):
			out.append(snappedf(StatMath.to_float(e.time), 0.01))
	return out


static func _hits(res: BattleResult) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1 and String(e.payload.get("origin", "")) == "card:" + CARD:
			out.append(roundi(StatMath.to_float(e.get_int(&"amount"))))
	return out


static func _stamina(res: BattleResult) -> Array:
	var out: Array = []
	for raw in res.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and String(e.payload.get("key", "")) == String(BattleStats.RES_STAMINA) and int(e.payload.get("delta", 0)) < 0:
			out.append(roundi(StatMath.to_float(int(e.payload["current"]))))
	return out


static func run_table(t: TestCase) -> void:
	t.begin("百器 · 设计稿第三节的时间表：纱布、钢圆盾、黄铜齿轮、麦酒，8 点耐力打格挡 4")
	var run := _run()
	var set_ := _board(run, ["bandage", "steel_round_shield", "brass_gear", "ale"])
	var res := _fight(_spec(run, set_[0], 8.0), _foe(4.0), 6.0)
	t.eq(_marks(res, HundredArms.HIT), [0.6, 1.2, 1.8, 2.4], "四招的时刻")
	t.eq(_stamina(res), [6, 4, 2, 0], "每招付 2 点")
	t.eq(_hits(res), [0, 5, 4, 2], "实伤")
	t.eq(_marks(res, HundredArms.MISS), [5.4], "5.4 秒纱布就绪，没耐力，只断一次")
	t.eq(_marks(res, &"skill_reset"), [5.4], "连击跟着清一次")
	var turn := _board(run, ["steel_round_shield", "brass_gear", "ale", "bandage"])
	t.eq(_hits(_fight(_spec(run, turn[0], 8.0), _foe(4.0), 3.0)), [4, 1, 5, 0], "换顺序后的实伤")
	for one in [set_, turn]:
		var sum := 0
		for n in _hits(_fight(_spec(run, one[0], 8.0), _foe(0.0), 3.0)):
			sum += int(n)
		t.eq(sum, 23, "没有格挡：两套首轮都是 23")
	run.dispose()


static func run_raw(t: TestCase) -> void:
	t.begin("百器 · 招式威力表与动作细节")
	var run := _run()
	var want := {"riposte_buckler": ["shield", 5], "steel_round_shield": ["shield", 7], "kite_shield": ["shield", 8], "leather_armor": ["armor", 6],
		"chain_mail": ["armor", 7], "knife": ["weapon", 4], "shortsword": ["weapon", 6], "bandage": ["remedy", 3], "salve": ["remedy", 4], "ale": ["food", 6],
		"field_rations": ["food", 5], "brass_gear": ["component", 4], "steam_vent": ["component", 5], "poison_vial": ["material", 3], "whetstone": ["material", 4]}
	for id in want:
		var def := run.items.get_def(StringName(String(id)))
		t.eq([String(SkillHundredPerk.kind_of(def)), SkillHundredPerk.raw_of(def, null)], want[id], String(id))
	var fine := {"poison_vial": "poison", "steam_vent": "fire", "bandage": "wrap", "kite_shield": "heavy", "brass_gear": "knock", "ale": "echo", "salve": "light"}
	for id in fine:
		t.eq(String(SkillHundredPerk.detail_of(run.items.get_def(StringName(String(id))))), fine[id], "%s 的动作细节" % id)
	for id in run.items.ids():
		var d := run.items.get_def(id)
		if d != null and not d.is_bag:
			var n := SkillHundredPerk.raw_of(d, null)
			if n < 1 or n > 12:
				t.check(false, "%s 的威力 %d 出了 1 到 12" % [id, n])
	run.dispose()


static func run_details(t: TestCase) -> void:
	t.begin("百器 · 三式重复时留末尾、回响、毒每 3 秒一次、断连清三式")
	var e := HundredArms.new()
	for k in ["shield", "remedy", "shield", "food"]:
		e.rows.append({"uid": e.rows.size() + 1, "kind": k, "detail": "light", "raw": 3})
	t.eq(e.plan(4).map(func(p: Dictionary) -> bool: return bool(p["finish"])), [false, false, false, true], "盾、药、盾、食：第四招才凑齐")
	var st := e.fresh()
	e.strike(st, 0, 0)
	e.strike(st, 1, 0)
	HundredArms.break_forms(st)
	t.check(not bool(e.strike(st, 3, 0)["finish"]), "断连后重新凑")
	var run := _run()
	var jars := _board(run, ["mead", "clay_bowls"])
	t.eq(_hits(_fight(_spec(run, jars[0], 100.0), _foe(4.0), 1.3)), [0, 2], "上一招被挡完：陶碗 4 + 2 - 4")
	var vials := _board(run, ["poison_vial", "poison_vial", "poison_vial"])
	var spec := _spec(run, vials[0], 100.0)
	for it in spec.items:
		it.rules.clear()     # 只看百器附的
	var n := 0
	for raw in _fight(spec, _foe(0.0), 4.7).log:
		var ev := raw as BattleEvent
		if ev.name == BattleEvent.STATUS_STACKED and ev.side == 1 and ev.get_name(&"buff") == &"poison" and int(ev.payload.get("delta", 0)) > 0:
			n += 1
	t.eq(n, 1, "三瓶连着敲：3 秒里只附一次")
	run.dispose()


static func run_uses(t: TestCase) -> void:
	t.begin("百器 · 敲药瓶不耗次数，喝完的不再出招；包、委托物、收着的不出招")
	var run := _run()
	var b := _board(run, ["salve", "brass_gear"])
	var spec := _spec(run, b[0], 200.0)
	var salve: ItemInstance = (b[1] as Array)[0]
	var res := _fight(spec, _foe(0.0), 20.0)
	var fired := 0
	var struck := 0
	for raw in res.log:
		var e := raw as BattleEvent
		if e.side == 0 and e.get_int(&"uid") == salve.uid:
			fired += 1 if e.name == BattleEvent.ITEM_FIRED else 0
			struck += 1 if String(e.payload.get("key", "")) == String(HundredArms.HIT) else 0
	t.eq([fired, struck], [0, 5], "血没掉：伤药一口没喝，照样出了五招")
	var foe := FX._spec(50000.0, [])
	var rt := CombatantRuntime.from_spec(spec, 0)
	t.check(HundredArms._usable(salve.uid, rt), "没喝过：能用")
	for r in rt.rules:
		if (r as RuleRuntime).source_uid == salve.uid:
			(r as RuleRuntime).state[UsesCost.KEY] = 1
	t.check(not HundredArms._usable(salve.uid, rt), "喝完了：不再出招")
	t.check(foe != null, "对手")
	var bagged := GridInventory.new(Vector2i(8, 8), 1, true)
	var pack := ItemInstance.create(run.items.get_def(&"mirror_pack")) if run.items.get_def(&"mirror_pack") != null else null
	if pack != null:
		bagged.place(pack, Vector2i.ZERO, 0)
	var letter := ItemInstance.create(run.items.get_def(&"commission_letter"))
	t.eq(SkillHundredPerk.why_not(letter, b[0]), &"sealed", "委托物")
	var keep := ItemDef.new()
	keep.is_bag = true
	t.eq(SkillHundredPerk.why_not(ItemInstance.create(keep), b[0]), &"bag", "包")
	t.eq(SkillHundredPerk.why_not(salve, b[0], {salve.uid: true}), &"stopped", "等着被带动的")
	run.dispose()


static func run_rate(t: TestCase) -> void:
	t.begin("百器 · 2、4、8、16 件的出手频率不超过上限；急速不加快；升级满速 4 点每秒；慢打翻倍")
	var run := _run()
	for n: int in [2, 4, 8, 16]:
		var ids: Array = []
		ids.resize(mini(n, 15))
		ids.fill("brass_gear")
		var b := GridInventory.new(Vector2i(16, 1), 1, false)
		for i in n:
			b.place(ItemInstance.create(run.items.get_def(&"brass_gear")), Vector2i(i, 0), 0)
		var spec := _spec(run, b, 5000.0)
		var hits := _marks(_fight(spec, _foe(0.0), 48.0), HundredArms.HIT).size()
		var top := 48.0 * minf(n / 4.8, 1.0 / 0.6)
		t.check(hits <= ceili(top) and hits >= floori(top) - n, "%d 件：48 秒 %d 招（上限 %.0f）" % [n, hits, top])
	var lv := LevelModule.of(run)
	lv.taken["god_skill_hundred_up"] = 1
	t.eq(SkillHundredPerk.modes(lv), [&"fast", &"base", &"slow", &"rest"] as Array[StringName], "升级多一档满速")
	var many := GridInventory.new(Vector2i(16, 1), 1, false)
	for i in 16:
		many.place(ItemInstance.create(run.items.get_def(&"brass_gear")), Vector2i(i, 0), 0)
	t.check(is_equal_approx(_spec(run, many, 100.0).hundred.drain_per_sec(), 4.0), "满速每秒 4 点")
	SkillHundredPerk.set_mode(lv, &"base")
	t.check(is_equal_approx(_spec(run, many, 100.0).hundred.gap_sec, 0.6), "可以换回常速")
	SkillHundredPerk.set_mode(lv, &"slow")
	t.check(is_equal_approx(_spec(run, many, 100.0).hundred.gap_sec, 1.0), "升级后的慢打 1 秒")
	SkillHundredPerk.set_mode(lv, &"rest")
	t.check(_spec(run, many, 100.0).hundred == null, "收手：不出招")
	run.dispose()


static func run_pool(t: TestCase) -> void:
	t.begin("百器 · 进池：和徒手大师互斥，棋盘空着不出，三种以上更常见；别的牌权重不变")
	var run := _run()
	var lv := LevelModule.of(run)
	t.check(not lv.eligible(&"god_skill_fist") and lv.eligible(&"god_skill_hundred_up"), "拿了百器：徒手大师不出，升级进池")
	lv.taken.erase(CARD)
	t.check(lv.eligible(StringName(CARD)) and lv.eligible(&"god_skill_fist") and not lv.eligible(&"god_skill_hundred_up"), "没拿：两张都能出，升级不出")
	lv.taken["god_skill_fist"] = 1
	t.check(not lv.eligible(StringName(CARD)), "拿了徒手大师：百器不出")
	lv.taken.erase("god_skill_fist")
	for raw in run.board.items().duplicate():
		if not (raw as ItemInstance).def.is_bag:
			run.board.remove((raw as ItemInstance).uid)
	t.check(not lv.eligible(StringName(CARD)), "棋盘空着：不出")
	t.eq(lv._weight_now(&"god_skill_gap"), 1.0, "别的牌权重不变")
	for id in ["bandage", "brass_gear"]:
		TestSupport.put(run.board, run.items.get_def(StringName(String(id))))
	t.eq(lv._weight_now(StringName(CARD)), 1.0, "两种：权重 1")
	TestSupport.put(run.board, run.items.get_def(&"ale"))
	t.eq(lv._weight_now(StringName(CARD)), 1.5, "三种：权重 1.5")
	run.dispose()


static func run_state(t: TestCase) -> void:
	t.begin("百器 · 正式编译接上；起手与快慢进存档；改信停用；神明行为不多算；没拿牌的战斗不变")
	var run := _run()
	var lv := LevelModule.of(run)
	var order := SkillHundredPerk.order(run.board)
	t.check(order.size() >= 2 and run.compile_player().hundred != null, "正式编译里有百器")
	t.eq(run.compile_player().hundred.rows.size(), order.size(), "棋盘上每件都排进去")
	SkillHundredPerk.set_first(lv, order[1].uid)
	SkillHundredPerk.set_mode(lv, &"slow")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(lv.to_dict()))
	lv.god_state.clear()
	lv.restore(saved)
	t.eq([SkillHundredPerk.first_of(lv), SkillHundredPerk.mode_of(lv)], [order[1].uid, &"slow"], "读档还是这件起手、慢打")
	t.eq(int(run.compile_player().hundred.plan(1)[0]["uid"]), order[1].uid, "第一招是它")
	run.board.remove(order[1].uid)
	t.eq(int(run.compile_player().hundred.plan(1)[0]["uid"]), order[0].uid, "起手的那件不在了：按棋盘顺序")
	SkillHundredPerk.set_mode(lv, &"base")
	var res := _fight(run.compile_player(), _foe(0.0), 10.0)
	var fired := 0
	for raw in res.log:
		var e := raw as BattleEvent
		fired += 1 if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and SkillMomentum.is_weapon(CombatantRuntime.from_spec(run.compile_player(), 0), e.get_int(&"uid")) else 0
	var mech: Dictionary = RunState.battle_summary(res, true, run.board)["mechanic"]
	t.check(_marks(res, HundredArms.HIT).size() > 0, "打出了百器")
	t.eq(int(mech.get("skill_momentum", 0)), fired * 2, "只按原武器出手记（每次两笔，和原来一样）")
	var tip := SkillHundredPerk.tip_line(run, order[0])
	t.check(tip.begins_with("百器："), "悬浮窗一句：%s" % tip)
	var log_ := BattleNarrator.lines(res, ["我", "敌"], [CombatantSpec.item_names(run.compile_player(), run.items), {}])
	t.check(log_.any(func(l: Dictionary) -> bool: return str(l).contains("抄起")) and not str(log_).contains("抄起?"), "战记写得出名字")
	lv.convert_faith(&"skill", &"brute")
	run.selected_faith = &"brute"
	t.check(run.compile_player().hundred == null and not lv.god_state.has(SkillHundredPerk.KEY), "改信：停用，设置清掉")
	run.dispose()


static func run_off(t: TestCase) -> void:
	t.begin("百器 · 没拿这张牌：技巧之神的规则里不多听事件，战斗一字不差")
	var run := _run()
	var lv := LevelModule.of(run)
	lv.taken.erase(CARD)
	var rule := SkillMomentumPerk.new().rule_for(lv)
	t.check(not (rule.trigger as FaithMechanicTrigger).events.has(BattleEvent.EFFECT_RESOLVED), "不听")
	t.eq(run.compile_player().hundred, null, "没有百器")
	run.dispose()


static func run_box(t: TestCase) -> void:
	t.begin("百器 · 战前小窗：六行、点一行改起手、换快慢")
	var run := _run()
	var box := HundredBox.new()
	box.setup(run)
	t.eq([box.rows.size(), box.modes.size()], [HundredBox.SHOWN, 3], "六招、三档")
	var uid := int(box.rows[1][1])
	box.set_first(uid)
	t.eq(int(box.rows[0][1]), uid, "点第二行：它排到第一")
	box.set_mode(&"rest")
	t.eq(box.rows.size(), 0, "收手：不列")
	box.free()
	run.dispose()


static func frame_prebattle(t: TestCase, root: Window) -> void:
	t.begin("百器 · 真的战前屏：有键，点开小窗，换快慢后键上的字跟着变；没有武器也不提醒空手")
	const Setup := preload("res://tests/ui/test_setup_180.gd")
	const Support := preload("res://tests/run/flow_support.gd")
	const PREFIX := "skill_hundred_01"
	var game: Variant = Setup._game(root, PREFIX)
	var flow: GameFlow = game.flow
	var setup: Variant = game.base()
	setup.show_page(1)
	setup.choose_preset(-1)
	setup.show_page(2)
	setup.set_run_seed(7)
	var pv: MapPreview = setup.preview()
	pv.size = Vector2(640, 600)
	pv.finish()
	setup.pick_spawn(pv.entry_ids()[0])
	setup.close_hint()
	t.check(Support.depart(setup), "出发")
	var run := flow.run
	run.selected_faith = &"skill"
	LevelModule.of(run).taken[CARD] = 1
	for id in ["bandage", "brass_gear", "ale"]:
		TestSupport.put(run.board, run.items.get_def(StringName(String(id))))
	var map: Variant = game.base()
	if map.has_method("rules_open") and map.rules_open():
		map.close_rules()
	var dist := MapNavigator.distance_map(run.map, run.travel.current_id)
	var target := -1
	for nid in dist:
		if run.map.get_node(int(nid)).type in [&"battle", &"elite"] and int(nid) != run.travel.current_id and (target < 0 or int(dist[nid]) < int(dist[target])):
			target = int(nid)
	t.check(target >= 0 and Support.walk_to(flow, target, GameFlow.Screen.PREBATTLE), "走到一个战斗点")
	var pre: Variant = load("res://ui/game/prebattle_screen.gd").new()
	pre.flow = flow
	pre.font = UiPalette.cjk_font()
	pre.screen = GameFlow.Screen.PREBATTLE
	root.add_child(pre)
	pre.open(flow.last_payload)
	if pre._hundred == null:
		t.check(false, "战前屏上有【百器】键")
	else:
		t.eq(pre._hundred.text, "百器 常速", "键上写着快慢")
		t.check(not pre.unarmed(), "有百器：不算空手")
		pre.toggle_hundred()
		t.check(pre._hundred_box != null and pre._hundred_box.rows.size() == HundredBox.SHOWN, "小窗列出六招")
		pre._hundred_box.set_mode(&"slow")
		t.eq(pre._hundred.text, "百器 慢打", "键上的字跟着变")
		pre.toggle_hundred()
		t.check(pre._hundred_box == null, "再点一下收起")
	pre.queue_free()
	game.queue_free()
	Support.cleanup(PREFIX)

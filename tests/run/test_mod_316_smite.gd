extends RefCounted
## MOD-316：秒杀收尾与实际战斗的结算差异。同一份挂战分两路：秒杀（smite_pending_battle）与真打（start_pending_battle）。
## 普通敌人从同一存档读出两份副本各走一路；搜索遭遇的会话不进存档，按同一种子现开两局各走一路。
## 核空挂战、重复提交、节点状态、会话续接、战利品只交一次、通知胜利与实际出手、晶石次数、读回不再结算。

const K := preload("res://core/run/mod_316/mod316_keys.gd")
const M := preload("res://core/run/mod_316/mod316_smite.gd")
const R := preload("res://tests/run/test_retreat_flee_248.gd")
const CS := preload("res://tests/run/test_character_skills.gd")


static func _weak_foe(s: RunState) -> void:
	(s.events.pending_battle["content"] as Dictionary)[EnemyKit.HP_MULT] = 0.01     # 两路同样改：真打必赢，掉落种子不变


## 开局给一把斧子：真打打得动（两路同样有）
static func _armed(c: TestSupport.Content) -> RunState:
	var s := R._start(c)
	if s != null:
		s.board.try_add(ItemInstance.create(s.items.get_def(&"battle_axe")), true)
	return s


static func _node_run(c: TestSupport.Content) -> RunState:
	var s := _armed(c)
	var n := R._battle_next(s) if s != null else null
	if n == null or not s.step_to(n.id) or s.events.pending_battle.is_empty():
		return null
	_weak_foe(s)
	return s


static func _copy(s: RunState) -> RunState:
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var o := RunState.from_dict(d, s.chapter, s.items, s.enemies, s.sets)
	o.difficulty = s.difficulty
	o.hunter_defs = s.hunter_defs
	o.install_modules()
	return o


static func _search_run(c: TestSupport.Content) -> RunState:
	var s := _armed(c)
	if s == null:
		return null
	var rules: NodeRules = s.events.rules.duplicate(true)
	rules.search = rules.search.duplicate(true)
	rules.search.encounter_curve.clear()
	rules.search.encounter_curve.append(1.0)
	rules.search.encounter_event = &"search_encounter"
	s.events.rules = rules
	var search: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.is_visited():
			search = n
			break
	if search == null:
		return null
	R._event(s, &"search_encounter")
	s.events._open_search(search, true)
	var ev := s.events.pending_event()
	if ev == null or ev.id != &"search_encounter":
		return null
	s.events.choose(R._option(ev, "迎战"))
	if s.events.pending_battle.is_empty():
		return null
	_weak_foe(s)
	return s


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-316 · 明细开关：缺省开、布尔照用、非布尔只停这一项；空挂战")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var c := CS._content()
	var s := R._start(c)
	t.eq(M.go(s, M.SMITE, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果，不动局")
	t.eq(M.go(s, "other")["why"], "bad_mode", "不认的路")
	var keep := JSON.stringify(s.to_dict())
	for mode in [M.SMITE, M.FIGHT]:
		var r := M.go(s, mode)
		t.eq([r["why"], r["finished"], r["loot_handed"], r["wallet_delta"]], ["no_pending", 0, 0, 0], "空挂战 %s：原入口返回假，不发通知、不交战利品" % mode)
	t.eq(JSON.stringify(s.to_dict()), keep, "空挂战两路后局不变")


static func run_node(t: TestCase) -> void:
	t.begin("MOD-316 · 普通敌人：同一存档两份副本，秒杀与真打的收尾差")
	var c := CS._content()
	var base := _node_run(c)
	t.not_null(base, "停在普通敌人的战前屏")
	if base == null:
		return
	var a := _copy(base)
	var b := _copy(base)
	t.check(not a.events.pending_battle.is_empty() and not b.events.pending_battle.is_empty(), "读档后两份都停在同一场")
	var sm := M.go(a, M.SMITE)
	var fi := M.go(b, M.FIGHT)
	t.check(sm["ok"] and fi["ok"], "两路原入口都接了")
	t.eq([sm["notice_won"], sm["acted_won"], sm["smite"]], [true, true, true], "秒杀：通知打赢，空结果胜方 0，last_battle 记 smite")
	t.eq([fi["notice_won"], fi["acted_won"], fi["smite"]], [true, true, false], "真打：真打赢，不记 smite")
	t.eq([sm["battle_keyed"], fi["battle_keyed"]], [false, true], "last_battle：秒杀没有 battle_id 这一格（委托按 smite 记键），真打有（本局没开回放档，值为空）")
	t.eq([sm["loot_handed"], fi["loot_handed"]], [1, 1], "两路战利品都只交一次")
	t.eq(sm["loot"], fi["loot"], "掉落一样（同一条 loot 种子）：%s" % [sm["loot"]])
	t.eq([sm["reward"], sm["wallet_delta"]], [fi["reward"], fi["wallet_delta"]], "进账一样（%s）" % [sm["reward"]])
	t.eq([sm["visited"], fi["visited"], sm["pending_left"], fi["pending_left"]], [true, true, false, false], "两路点都用过，挂战清掉")
	t.eq(sm["order"], ["finished", "loot", "reward"], "秒杀通知顺序：结束 → 战利品 → 进账")
	t.eq(sm["order"], fi["order"], "与真打顺序同")
	t.eq(sm["xp_delta"], 0.0, "秒杀不记战斗经验")
	t.check(float(fi["xp_delta"]) > 0.0, "真打记战斗经验（%.1f）" % fi["xp_delta"])
	t.eq(sm["charges_used"], {}, "秒杀不耗晶石次数")
	var d := M.compare(sm, fi)
	t.check(d["keys"].has("xp_delta") and d["keys"].has("smite") and d["keys"].has("battle_id"), "差别：%s" % [d["keys"]])
	t.check(not d["keys"].has("loot") and not d["keys"].has("wallet_delta") and not d["keys"].has("loot_handed"), "掉落、进账、交接次数不在差别里")
	var again_s := M.go(a, M.SMITE)
	var again_f := M.go(b, M.FIGHT)
	t.eq([again_s["why"], again_s["loot_handed"], again_s["wallet_delta"], again_f["why"], again_f["loot_handed"]], ["no_pending", 0, 0, "no_pending", 0], "重复提交：不再结算")
	for pair in [[a, "秒杀"], [b, "真打"]]:
		var back := _copy(pair[0])
		t.check(back.events.pending_battle.is_empty(), "%s后读回：没有挂战" % pair[1])
		var r := M.go(back, M.SMITE)
		t.eq([r["why"], r["loot_handed"], r["wallet_delta"], r["xp_delta"]], ["no_pending", 0, 0, 0.0], "%s后读回再提交：不再结算" % pair[1])


static func _fed(s: RunState) -> bool:
	var me: CombatantSpec = s.hooks.player_spec() if s.hooks.has(&"player_spec") else null
	return me != null and not me.fed_uids.is_empty()


static func run_search(t: TestCase) -> void:
	t.begin("MOD-316 · 搜索遭遇：同一种子现开两局，会话接着开；秒杀只能直接调用（神罚只给战斗 / 精英点）")
	var c := CS._content()
	var a := _search_run(c)
	var b := _search_run(c)
	t.check(a != null and b != null, "两局都停在搜索遭遇的战前屏")
	if a == null or b == null:
		return
	t.eq(String(a.events.pending_battle.get("kind", "")), "search", "挂战种类 search")
	t.eq(JSON.stringify(a.events.pending_battle), JSON.stringify(b.events.pending_battle), "两局挂战一样")
	var perk := SmitePerk.new()
	t.eq(perk.prebattle_actions(a, &"search"), [] as Array[Dictionary], "原神罚不给搜索遭遇按钮：秒杀这一路只能直接调用")
	var sm := M.go(a, M.SMITE)
	var fi := M.go(b, M.FIGHT)
	t.eq([sm["ok"], sm["notice_won"], sm["smite"], fi["smite"]], [true, true, true, false], "两路都接了；秒杀记 smite")
	t.eq([sm["session_after"], fi["session_after"]], [true, true], "两路打赢后会话都接着开")
	t.eq([sm["visited"], fi["visited"]], [false, false], "点还没用过（还能再搜）")
	t.eq(sm["event_after"], fi["event_after"], "回到同一屏（%s）" % sm["event_after"])
	t.eq([sm["loot_handed"], fi["loot_handed"], sm["loot"]], [1, 1, fi["loot"]], "战利品各交一次、一样")
	t.eq(sm["closed"], [], "会话没有收掉")
	t.eq(sm["xp_delta"], 0.0, "秒杀不记战斗经验")
	var again := M.go(a, M.SMITE)
	t.eq([again["why"], again["loot_handed"]], ["no_pending", 0], "重复提交：不再结算")
	var back := _copy(a)
	t.check(back.events.current_search == null, "读回：搜索会话不进存档（宿主原样）")
	t.eq(M.go(back, M.FIGHT)["why"], "no_pending", "读回再提交：不再结算")


## 棋盘上找一处放法杖 + 一颗火焰晶石（晶石压在杖头右边那格的装载槽），两路同样有
static func _staff(s: RunState) -> bool:
	var g := s.board
	for y in g.size.y:
		for x in g.size.x - 1:
			var staff := ItemInstance.create(s.items.get_def(&"magic_staff"))
			if not g.place(staff, Vector2i(x, y), 0):
				continue
			var crystal := ItemInstance.create(s.items.get_def(&"fire_crystal"))
			if g.place(crystal, Vector2i(x + 1, y), 0) and BattleCompiler.compile_board(g).fed_uids.has(crystal.uid):
				return true
			g.remove(crystal.uid)
			g.remove(staff.uid)
	return false


static func run_charges(t: TestCase) -> void:
	t.begin("MOD-316 · 晶石次数：真打按喂能的那几件扣，秒杀不扣")
	var c := CS._content()
	var base := _node_run(c)
	if base == null:
		t.check(false, "停在普通敌人的战前屏")
		return
	t.check(_staff(base), "棋盘上放下法杖与喂能的火焰晶石")
	var a := _copy(base)
	var b := _copy(base)
	var sm := M.go(a, M.SMITE)
	var fi := M.go(b, M.FIGHT)
	t.eq(sm["charges_used"], {}, "秒杀：晶石次数不变")
	t.check(_fed(b), "真打那份：晶石在喂能名单里")
	t.eq((fi["charges_used"] as Dictionary).size(), 1, "真打：喂能的晶石扣了次数（%s）" % [fi["charges_used"]])
	t.eq([sm["xp_delta"], fi["loot"]], [0.0, sm["loot"]], "同局两路掉落仍一样")

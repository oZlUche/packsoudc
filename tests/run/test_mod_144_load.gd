extends RefCounted
## MOD-144：负重对走图与开场的实际影响（真实装卸跨档、容量为零、来源加成失效、出发前换件、锁定后换开关、读档恢复、扣步、开场编译、通知次数）。

const M := preload("res://tests/run/test_mod_07_run.gd")
const CS := preload("res://tests/run/test_character_skills.gd")


static func _content() -> TestSupport.Content:
	return CS._content()


## 角色副本：负重上限改成 [param cap]；[param free] > 0 时带一个熟门熟路
static func _char(c: TestSupport.Content, id: StringName, cap: int, free := 0) -> CharacterDef:
	var ch := CS._character(c, id).duplicate(true) as CharacterDef
	ch.weight_capacity = cap
	if free > 0:
		var fx := TravelDiscount.new()
		fx.every = free
		var p := PassiveSkill.new()
		p.id = &"probe"
		p.display_name = "probe"
		p.passive = [fx] as Array[Effect]
		var list: Array[RunSkill] = []
		for s in ch.skills:
			list.append(s)
		list.append(p)
		ch.skills = list
	return ch


static func _run(c: TestSupport.Content, ch: CharacterDef) -> RunState:
	return M._start(c, {}, ch)


static func _put(s: RunState, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(s.items.get_def(id))
	return inst if s.board.try_add(inst, true) else null


## 数 [signal RunState.encumbrance_changed] 的盒子
static func _counter(s: RunState) -> Dictionary:
	var box := {"n": 0, "levels": []}
	s.encumbrance_changed.connect(func(lv: int) -> void:
		box["n"] = int(box["n"]) + 1
		(box["levels"] as Array).append(lv))
	return box


## 走一步（优先没去过的点，饱腹只在初到时减），返回真扣的行动点与预览值
static func _step(s: RunState) -> Dictionary:
	var to := M._neighbour(s)
	for id in s.travel.available_moves():
		if not s.travel.history.has(id) and id != s.travel.current_id:
			to = id
			break
	if to < 0:
		return {"ok": false}
	var intent := MapNavigator.resolve_step(s.map, s.travel.current_id, to)
	var quoted := s.travel.cost_of(intent)
	var base := intent.action_cost
	var before := s.travel.clock.total
	var ok := M._go(s, to)
	return {"ok": ok, "spent": s.travel.clock.total - before, "quoted": quoted, "base": base}


static func run_cross(t: TestCase) -> void:
	t.begin("MOD-144 · 真实装卸跨档：预览逐项、级别通知只随原规则，出发不再多发；关了两处回基础，开回来复原")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9))
	t.not_null(s, "开局")
	if s == null:
		return
	var box := _counter(s)
	var m := Mod144Run.attach(s)
	var base_max := s.compile_player().baseline.total_of(BattleStats.MAX_STAMINA)
	var v0 := m.view()
	t.eq(int(v0["level"]), 0, "空包 = 轻装")
	t.eq(int(v0["mult"]), 1, "倍数 1")
	t.eq(int((v0["capacity"] as Dictionary)["base"]), 9, "角色基础上限")
	var h1 := _put(s, &"warhammer")
	var h2 := _put(s, &"warhammer")
	t.check(h1 != null and h2 != null, "两把战锤上棋盘")
	var v := m.view()
	var w: Dictionary = v["weight"]
	t.eq(int(w["generic"]), ItemWeight.total(s.board), "通用 = 棋盘原重")
	t.eq(int(w["total"]), s.carry_weight(), "总重 = 原 carry_weight")
	t.eq(int((v["capacity"] as Dictionary)["total"]), s.carry_capacity(), "上限 = 原 carry_capacity")
	t.eq(int(v["level"]), s.encumbrance_level(), "级别 = 原 encumbrance_level")
	t.eq(int(v["level"]), 3, "24 / 9 = 第 3 级")
	t.eq(int(v["mult"]), 2, "第 3 级走路 ×2")
	t.eq(s.travel.action_cost_mult, 2, "原规则已写进旅程（棋盘变化自己刷新）")
	t.check(not ((v["combat"] as Dictionary)["baseline"] as Array).is_empty(), "开场有基线减益")
	var host_n := int(box["n"])
	t.check(host_n >= 1, "装上时原规则发了级别通知：%d 次" % host_n)
	var res := m.depart("d1", v["ticket"])
	t.check(bool(res["ok"]), "出发：%s" % str(res))
	t.eq(int(res["notices"]), 0, "级别没变，出发不多发通知")
	t.eq(int(box["n"]), host_n, "总次数不变")
	t.eq(int(m.depart("d1", v["ticket"])["notices"]), 0, "同号回放")
	# 卸一把：24 → 12，12 > 10.8 = 第 1 级
	s.board.remove(h2.uid)
	t.eq(s.encumbrance_level(), 1, "卸下一把 = 第 1 级")
	t.eq(int(box["n"]), host_n + 1, "卸下跨档，原规则通知一次")
	t.eq(s.travel.action_cost_mult, 1, "第 1 级不加倍")
	# 关开关：两处都回基础
	var sw := m.set_config({"load.effects": false})
	t.eq(int(sw["changed"]), 1, "切开关当场落地：1 → 0 原信号一次（界面刷新）")
	t.eq(bool(sw["prompt"]), false, "切开关不提示")
	t.eq(int(box["n"]), host_n + 2, "原信号累计 +1")
	var off := m.view()
	t.eq(int((off["effective"] as Dictionary)["level"]), 0, "关 = 生效级别 0")
	t.eq(int(off["level"]), 1, "分项照列原级别")
	var r2 := m.depart("d2", off["ticket"])
	t.check(bool(r2["ok"]), "关着出发：%s" % str(r2))
	t.eq(s.encumbrance_level(), 0, "原入口也读到 0 级")
	t.eq(s.travel.action_cost_mult, 1, "走路回 1")
	t.eq(int(r2["notices"]), 0, "开关已落地，出发不再重复通知")
	t.eq(s.compile_player().baseline.total_of(BattleStats.MAX_STAMINA), base_max, "开场耐力上限 = 基础（与空包时一样）")
	s.board.try_add(h2, true)
	t.eq(s.encumbrance_level(), 0, "关着再装上也不升级")
	t.eq(s.travel.action_cost_mult, 1, "关着走路仍是 1")
	var sw2 := m.set_config({})
	t.eq(int(sw2["changed"]), 1, "开回来：0 → 3 原信号一次")
	t.eq(bool(sw2["prompt"]), false, "开回来也不提示")
	var on := m.view()
	var r3 := m.depart("d3", on["ticket"])
	t.check(bool(r3["ok"]), "开回来")
	t.eq(s.encumbrance_level(), 3, "恢复第 3 级")
	t.eq(s.travel.action_cost_mult, 2, "恢复 ×2")
	t.eq(int(r3["notices"]), 0, "已落地，不重复")
	# 正常装卸经出发提交：跨档按原提示
	s.board.remove(h2.uid)
	var r4 := m.depart("d4", m.view()["ticket"])
	t.check(bool(r4["ok"]), "卸下后出发")
	t.eq(int(r4["notices"]), 0, "卸下当时原信号已发过，提交不重复")
	t.eq(bool(r4["prompt"]), false, "没有新变化就不提示")
	var held := m.view()
	s.board.try_add(h2, true)
	var r5 := m.depart("d5", m.view()["ticket"])
	t.eq(String(m.depart("d6", held["ticket"]).get("why", "")), Mod144Load.WHY_STALE, "换件后旧凭据作废")
	t.check(bool(r5["ok"]), "装上后出发")
	s.dispose()


static func run_pct_split(t: TestCase) -> void:
	t.begin("MOD-144 · 分项：马库斯操练的武器减重单列，总重照原公式")
	var c := _content()
	var s := _run(c, _char(c, &"marcus", 48))
	if s == null:
		t.check(false, "开局")
		return
	_put(s, &"warhammer")
	var v := Mod144Load.view(s)
	var w: Dictionary = v["weight"]
	t.check(int(w["pct_rules"]) < 0, "操练减重 %d" % int(w["pct_rules"]))
	t.eq(int(w["generic"]) + int(w["pct_rules"]) + int(w["earth"]), int(w["total"]), "分项加起来 = 总重")
	t.eq(int(w["total"]), s.carry_weight(), "= 原 carry_weight")
	s.dispose()


static func run_zero_cap(t: TestCase) -> void:
	t.begin("MOD-144 · 容量为零：不算负重，级别 0、倍数 1、没有减益；开关不影响")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 0))
	if s == null:
		t.check(false, "开局")
		return
	_put(s, &"warhammer")
	_put(s, &"warhammer")
	for cfg in [{}, {"load.effects": false}]:
		var m := Mod144Run.attach(s, cfg)
		var v := m.view()
		t.eq(int((v["capacity"] as Dictionary)["total"]), 0, "上限 0")
		t.eq(int(v["level"]), 0, "级别 0")
		t.eq(int(v["mult"]), 1, "倍数 1")
		t.eq(((v["combat"] as Dictionary)["baseline"] as Array).size(), 0, "没有减益")
		t.check(bool(m.depart("z", v["ticket"])["ok"]), "出发通过")
		t.eq(s.travel.action_cost_mult, 1, "走路 1")
	s.dispose()


static func run_source_lapse(t: TestCase) -> void:
	t.begin("MOD-144 · 来源加成失效：餐食的负重上限加成随饱腹走完失效，旧凭据 stale，重看后升级")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9))
	if s == null:
		t.check(false, "开局")
		return
	var mm := MealModule.of(s)
	t.not_null(mm, "有餐食模块")
	if mm == null:
		return
	mm.meal = {"flat": {"carry": 10.0}, "pct": {}, "satiety": 1, "count": 1}
	mm.satiety = 1
	s.refresh_encumbrance()
	_put(s, &"warhammer")
	var m := Mod144Run.attach(s)
	var v := m.view()
	t.eq(int((v["capacity"] as Dictionary)["other"]), 10, "其他来源 +10")
	t.eq(int(v["level"]), 0, "12 / 19 = 轻装")
	var box := _counter(s)
	var a := _step(s)
	t.check(bool(a.get("ok", false)), "走第一步")
	t.eq(s.carry_capacity(), 19, "饱腹归零那一步加成还留着")
	var b := _step(s)
	t.check(bool(b.get("ok", false)), "走第二步")
	t.eq(s.carry_capacity(), 9, "走出这一步加成失效")
	t.eq(s.encumbrance_level(), 1, "原规则升到第 1 级")
	t.eq(int(box["n"]), 1, "通知一次")
	var st := m.depart("l1", v["ticket"])
	t.eq(String(st["why"]), Mod144Load.WHY_STALE, "旧凭据 = stale")
	t.eq(int(((st["view"] as Dictionary)["capacity"] as Dictionary)["other"]), 0, "重看：其他来源 0")
	t.check(bool(m.depart("l2", (st["view"] as Dictionary)["ticket"])["ok"]), "新凭据出发")
	t.eq(int(box["n"]), 1, "出发不再多发")
	s.dispose()


static func run_swap_before(t: TestCase) -> void:
	t.begin("MOD-144 · 出发前换件：凭据看的是同一份装备，换了 = stale，不落地")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9))
	if s == null:
		t.check(false, "开局")
		return
	var h := _put(s, &"warhammer")
	var m := Mod144Run.attach(s, {"load.effects": false})
	var v := m.view()
	s.board.remove(h.uid)
	_put(s, &"warhammer")
	var res := m.depart("s1", v["ticket"])
	t.eq(String(res["why"]), Mod144Load.WHY_STALE, "换件 = stale")
	t.check(s.encumbrance != null, "stale 不落地（规则没挪开）")
	t.check(not m.book.has("s1"), "stale 不记账")
	t.eq(String(m.depart("s1", {})["why"]), Mod144Load.WHY_BAD, "没凭据 = bad_request")
	s.dispose()


static func run_steps(t: TestCase) -> void:
	t.begin("MOD-144 · 实际扣步：开 = 原倍数，关 = 基础；独立免费步两边都留着")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9, 3))
	if s == null:
		t.check(false, "开局")
		return
	_put(s, &"warhammer")
	_put(s, &"warhammer")
	var m := Mod144Run.attach(s)
	t.eq(int(m.view()["free_step_every"]), 3, "免费步每 3 步")
	t.check(bool(m.depart("o1", m.view()["ticket"])["ok"]), "开着出发")
	var on_spent: Array = []
	for i in 4:
		var r := _step(s)
		if not bool(r.get("ok", false)):
			t.check(false, "第 %d 步走不动" % (i + 1))
			return
		t.eq(int(r["spent"]), int(r["quoted"]), "第 %d 步真扣 = 预览" % (i + 1))
		on_spent.append([int(r["spent"]), int(r["base"])])
	t.eq(int(on_spent[0][0]), int(on_spent[0][1]) * 2, "开：第 1 步 ×2")
	t.eq(int(on_spent[3][0]), 0, "开：第 4 步免费")
	m.set_config({"load.effects": false})
	t.check(bool(m.depart("o2", m.view()["ticket"])["ok"]), "关着出发")
	t.eq(s.travel.free_step_every, 3, "免费步留着")
	var off_spent: Array = []
	for i in 4:
		var r := _step(s)
		if not bool(r.get("ok", false)):
			t.check(false, "关后第 %d 步走不动" % (i + 1))
			return
		t.eq(int(r["spent"]), int(r["quoted"]), "关后第 %d 步真扣 = 预览" % (i + 1))
		off_spent.append([int(r["spent"]), int(r["base"])])
	t.eq(int(off_spent[0][0]), int(off_spent[0][1]), "关：第 1 步基础")
	t.eq(int(off_spent[3][0]), 0, "关：第 4 步仍免费")
	s.dispose()


static func run_lock(t: TestCase) -> void:
	t.begin("MOD-144 · 开场编译与锁定：同场次不重算；换开关只影响下一场；原 compile_player 结果对得上")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9))
	if s == null:
		t.check(false, "开局")
		return
	_put(s, &"warhammer")
	_put(s, &"warhammer")
	var m := Mod144Run.attach(s)
	var a := m.lock("b1")
	t.eq(String(a["battle"]), "b1", "回执带场次号")
	t.eq(int(a["level"]), 3, "第一场按第 3 级")
	t.check(is_equal_approx(float(a["max_stamina"]), float(s.compile_player().baseline.total_of(BattleStats.MAX_STAMINA))),
		"= 原 compile_player")
	m.set_config({"load.effects": false})
	var again := m.lock("b1")
	t.check(bool(again.get("replay", false)), "同场次回放")
	t.eq(int(again["level"]), 3, "锁定场次不重算")
	t.eq(again["max_stamina"], a["max_stamina"], "减益照旧")
	var b := m.lock("b2")
	t.eq(int(b["level"]), 0, "下一场按关")
	t.check(int(a["max_stamina"]) < int(b["max_stamina"]), "第一场耐力上限被减：%s < %s" % [a["max_stamina"], b["max_stamina"]])
	t.eq(int(b["max_stamina"]), s.compile_player().baseline.total_of(BattleStats.MAX_STAMINA), "下一场 = 关着的原 compile_player")
	t.eq(((b["combat"] as Dictionary)["items"] as Array).size(), 0, "没有急速减益")
	s.dispose()


static func run_restore(t: TestCase) -> void:
	t.begin("MOD-144 · 读档恢复：回执与锁定场次随本层存档；读回后关着再落地一次，原入口读到 0 级")
	var c := _content()
	var s := _run(c, _char(c, &"andreus", 9))
	if s == null:
		t.check(false, "开局")
		return
	_put(s, &"warhammer")
	_put(s, &"warhammer")
	var m := Mod144Run.attach(s, {"load.effects": false})
	t.check(bool(m.depart("r1", m.view()["ticket"])["ok"]), "关着出发")
	var locked := m.lock("b1")
	var saved: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var run_saved: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	var s2 := RunState.from_dict(run_saved, c.chapter, c.items, c.enemies, c.sets)
	t.not_null(s2, "读回这一局")
	if s2 == null:
		return
	t.check(s2.encumbrance != null, "读档时章节重新给了规则")
	var m2 := Mod144Run.attach(s2, saved.get("cfg", {}), saved)
	t.eq(m2.cfg.enabled, false, "开关随档")
	var rep := m2.depart("r1", {})
	t.check(bool(rep.get("replay", false)), "同号回放")
	var again := m2.lock("b1")
	t.check(bool(again.get("replay", false)), "锁定场次随档")
	t.eq(int(again["level"]), int(locked["level"]), "级别一样")
	t.eq(again["max_stamina"], locked["max_stamina"], "耐力上限一样（JSON 浮点已整理）")
	var rs := m2.resume()
	t.eq(String(rs["cause"]), Mod144Load.CAUSE_LOAD, "读档续玩按快照落地，不用再点出发")
	t.eq(bool(rs["prompt"]), false, "读档不提示")
	t.eq(s2.encumbrance_level(), 0, "首次移动前原入口已是 0 级")
	t.eq(s2.travel.action_cost_mult, 1, "走路 1")
	s.dispose()
	s2.dispose()


static func run_invalid(t: TestCase) -> void:
	t.begin("MOD-144 · 开关：未写 = 开；非布尔 = invalid，只停这一项（同关）")
	var a := Mod144Config.from({})
	t.check(a.enabled, "未写 = 开")
	var b := Mod144Config.from({"load.effects": "yes"})
	t.check(not b.enabled, "非布尔 = 停")
	t.eq(b.reason, "invalid", "原因 invalid")
	t.eq(b.to_dict(), {"load.effects": "yes"}, "原值照存")
	var d := Mod144Config.from({"load.effects": false})
	t.eq(d.reason, "disabled", "显式关")
	t.eq(Mod144Config.from(null).enabled, true, "坏输入 = 默认开")

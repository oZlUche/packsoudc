extends RefCounted
## MOD-183：节点界面收起与重新打开的资格核对。真开局对照原版 hide_overlay / can_reopen / reopen_node：
## 搜索与商店会话、必须先选的事件、搜索遭遇战利品的强制后续、开关关 / 坏值、重复恢复、只读查询不动状态、读档两轮凭据失效。

const NS := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_183/mod183_keys.gd")
const G := preload("res://core/run/mod_183/mod183_gate.gd")
const PREFIX := "mod183_"


static func _start(t: TestCase, c, tag: String, type: StringName, keep: bool = false) -> GameFlow:
	var kit: LoadoutDef = NS._kit(c)
	var found: Dictionary = NS._seed_with(c, type, kit.items)
	if found.is_empty():
		t.check(false, "找不到出生点旁有 %s 的种子" % type)
		return null
	var f := S.flow(c, PREFIX + tag, 100000.0, null, keep)
	var run := f.begin(c.chapter, kit, int(found["seed"]))
	if run == null:
		t.check(false, "开局")
		return null
	f.pick_spawn(int(found["entry"]))
	run.wallet.earn(100000, &"test")
	t.check(f.step_to(int(found["next"])), "走上 %s 点" % type)
	return f


static func _into_search(t: TestCase, f: GameFlow) -> bool:
	var labels: Array = NS._labels(f.last_payload.get("def", null))
	t.check(f.choose_event(maxi(labels.find("搜索"), 0)), "选「搜索」")
	return f.screen == GameFlow.Screen.SEARCH and f.run.events.current_search != null


static func _state(f: GameFlow) -> String:
	return JSON.stringify(f.run.map.to_dict()) + JSON.stringify(f.run.rng.to_dict()) + str(f.screen)


static func run_search_session(t: TestCase) -> void:
	t.begin("MOD-183 · 搜索会话：只读查询不动状态；收起 → 凭据 → 回到同一会话；已开着不重复开；结果同原版")
	var c := NS._content()
	var f := _start(t, c, "search", &"search")
	if f == null or not _into_search(t, f):
		t.check(false, "没进到搜索屏")
		S.cleanup(PREFIX + "search")
		return
	var session := f.run.events.current_search
	var st0 := _state(f)
	for i in 3:
		t.eq(String(G.target(f)["kind"]), "search", "只读查询第 %d 次：目标是搜索" % (i + 1))
	t.eq(_state(f), st0, "只读查询三次：地图、随机、屏幕不变")
	t.eq(String(G.hide_plan(f)["act"]), "minimize", "可选收起")
	var h := G.hide(f)
	t.check(bool(h["ok"]) and f.screen == GameFlow.Screen.MAP, "缺键 = 原样能收")
	t.eq(String(h["ticket"]["kind"]), "search", "凭据：搜索")
	t.check(f.run.events.current_search == session and session.active, "会话还开着")
	t.check(f.can_reopen(), "原版：能回到这个点")
	t.eq(String(G.reopen_why(f, h["ticket"])["why"]), "", "候选：凭据对得上")
	var r := G.reopen(f, h["ticket"])
	t.check(bool(r["ok"]) and f.screen == GameFlow.Screen.SEARCH, "回到搜索屏")
	t.check(f.run.events.current_search == session, "同一会话")
	t.eq(String(G.reopen(f, h["ticket"])["why"]), "not_map", "已开着：不重复开")
	t.eq(f.screen, GameFlow.Screen.SEARCH, "屏幕没被二次进点")
	S.cleanup(PREFIX + "search")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-183 · 开关：关 = 不收且什么都不动；坏值只停这一项；已收起的会话关了也能回")
	var c := NS._content()
	var f := _start(t, c, "switch", &"search")
	if f == null or not _into_search(t, f):
		t.check(false, "没进到搜索屏")
		S.cleanup(PREFIX + "switch")
		return
	var st0 := _state(f)
	var off := G.hide(f, {K.KEY: false})
	t.check(not bool(off["ok"]) and String(off["why"]) == "off", "关：不收")
	t.eq(_state(f), st0, "关：状态不变，还在搜索屏")
	var bad := G.hide(f, {K.KEY: "yes"})
	t.check(not bool(bad["ok"]) and String(bad["why"]) == "bad_value", "坏值：只停收起并说明")
	t.eq(String(K.resolve({})["why"]), "default", "缺键 = 默认开")
	var h := G.hide(f, {K.KEY: true})
	t.check(bool(h["ok"]), "开：收起")
	var r := G.reopen(f, h["ticket"])
	t.check(bool(r["ok"]) and f.screen == GameFlow.Screen.SEARCH, "回来不看开关：收起后关了开关也有路回")
	S.cleanup(PREFIX + "switch")


static func run_must_choose(t: TestCase) -> void:
	t.begin("MOD-183 · 必须先选的事件：不能收（同原版）；关开关也不屏蔽这一屏；目标是事件")
	var c := NS._content()
	var f := _start(t, c, "event", &"search")
	if f == null:
		S.cleanup(PREFIX + "event")
		return
	t.eq(f.screen, GameFlow.Screen.EVENT, "站在事件屏")
	var plan := G.hide_plan(f)
	t.check(String(plan["act"]) == "refused" and String(plan["why"]) == "must_choose", "候选：必须先选")
	var off := G.hide(f, {K.KEY: false})
	t.eq(String(off["why"]), "must_choose", "关开关：原因仍是必须先选，不是 off")
	t.eq(f.screen, GameFlow.Screen.EVENT, "事件屏还在")
	t.check(not f.hide_overlay(), "原版：也不能收")
	t.eq(String(G.target(f)["kind"]), "event", "目标：事件")
	S.cleanup(PREFIX + "event")


static func run_shop(t: TestCase) -> void:
	t.begin("MOD-183 · 商店会话：只读查询不重抽货；收起 → 回来同一店、同一批货；重复恢复不重进点")
	var c := NS._content()
	var f := _start(t, c, "shop", &"shop")
	if f == null:
		S.cleanup(PREFIX + "shop")
		return
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 5:
		guard += 1
		f.choose_event(0)
	var shop := f.run.events.current_shop
	if f.screen != GameFlow.Screen.SHOP or shop == null:
		t.check(false, "没进到商店屏")
		S.cleanup(PREFIX + "shop")
		return
	var goods := func() -> String: return str(shop.board.items().map(func(i: ItemInstance) -> int: return i.uid))
	var g0: String = goods.call()
	var purse := shop.purse
	for i in 3:
		t.eq(String(G.target(f)["kind"]), "shop", "只读查询第 %d 次：目标是商店" % (i + 1))
	t.eq(goods.call(), g0, "只读查询：货没重抽")
	var h := G.hide(f)
	t.check(bool(h["ok"]) and f.screen == GameFlow.Screen.MAP, "收起")
	t.check(bool(G.reopen(f, h["ticket"])["ok"]) and f.run.events.current_shop == shop, "回到同一店")
	t.eq(goods.call(), g0, "同一批货")
	t.eq(shop.purse, purse, "商人钱袋不变")
	t.eq(String(G.reopen(f, h["ticket"])["why"]), "not_map", "重复恢复：不重进点")
	t.eq(goods.call(), g0, "重复恢复后货仍不变")
	S.cleanup(PREFIX + "shop")


static func run_search_loot_forced(t: TestCase) -> void:
	t.begin("MOD-183 · 搜索遭遇战利品：收起是强制后续（落地 → 再搜 / 走），关开关也照原版走；BOSS 已倒也不抢优先级")
	var c := NS._content()
	var f := _start(t, c, "loot", &"search")
	if f == null:
		S.cleanup(PREFIX + "loot")
		return
	var rules: NodeRules = f.run.events.rules.duplicate(true)
	rules.search.encounter_curve.clear()
	rules.search.encounter_curve.append(1.0)
	f.run.events.rules = rules
	_into_search(t, f)
	var guard := 0
	while guard < 8 and f.screen != GameFlow.Screen.LOOT and f.screen != GameFlow.Screen.MAP:
		guard += 1
		match f.screen:
			GameFlow.Screen.EVENT:
				f.choose_event(0)
			GameFlow.Screen.PREBATTLE:
				f.start_battle()
			GameFlow.Screen.BATTLE:
				f.resume()
			_:
				guard = 99
	if f.screen != GameFlow.Screen.LOOT or not bool(f.run.events.pending.get("search_stage", false)):
		t.check(String(G.hide_plan(f).get("why", "")) != "search_loot", "（这个种子没停在搜索遭遇战利品屏：%d）不报搜索后续" % f.screen)
		S.cleanup(PREFIX + "loot")
		return
	var plan := G.hide_plan(f)
	t.check(String(plan["act"]) == "forced" and String(plan["why"]) == "search_loot", "强制后续：搜索战利品")
	f.run.boss_cleared = true
	t.eq(String(G.hide_plan(f)["why"]), "search_loot", "BOSS 已倒：仍按原优先级先走搜索战利品")
	f.run.boss_cleared = false
	var h := G.hide(f, {K.KEY: false})
	t.check(bool(h["ok"]), "关开关：强制后续照走")
	t.check(f.run.pending_loot == null, "没拿的落地（同原版）")
	t.check(f.screen == GameFlow.Screen.EVENT or f.screen == GameFlow.Screen.SEARCH, "到「再搜 / 走」")
	t.check(h["ticket"].is_empty(), "没回地图：不给凭据")
	S.cleanup(PREFIX + "loot")


static func run_reload(t: TestCase) -> void:
	t.begin("MOD-183 · 读档两轮（商店 / 搜索）：旧凭据不拿来开；候选目标与原版 can_reopen 一致；地图状态读回一致")
	for type in [&"shop", &"search"]:
		_reload(t, type)


static func _reload(t: TestCase, type: StringName) -> void:
	var c := NS._content()
	var f := _start(t, c, "reload", type)
	if f == null:
		S.cleanup(PREFIX + "reload")
		return
	if type == &"search":
		_into_search(t, f)
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 5:
		guard += 1
		f.choose_event(0)
	var h := G.hide(f)
	t.check(bool(h["ok"]), "收起")
	var tk: Dictionary = h["ticket"]
	var map0 := JSON.stringify(f.run.map.to_dict())
	for turn in 2:
		t.check(f.save(), "第 %d 轮：存档" % (turn + 1))
		var g := S.flow(c, PREFIX + "reload", 100000.0, null, true)
		t.check(g.continue_run(), "第 %d 轮：读档" % (turn + 1))
		t.eq(JSON.stringify(g.run.map.to_dict()), map0, "第 %d 轮：地图一致" % (turn + 1))
		var r := G.reopen_why(g, tk)
		var kind := String(G.target(g)["kind"])
		t.eq(kind != "", g.can_reopen(), "%s 第 %d 轮：候选目标有无同原版 can_reopen" % [type, turn + 1])
		t.check(not bool(G.reopen(g, tk)["ok"]), "%s 第 %d 轮：旧凭据不开" % [type, turn + 1])
		if kind == "":
			t.eq(String(r["why"]), "none", "%s：读档后原版也没有可回的（%s）" % [type, "宿主发现" if type == &"shop" else ""])
		else:
			if g.screen != GameFlow.Screen.MAP:
				t.eq(String(r["why"]), "not_map", "%s 第 %d 轮：读档后直接停在 %s 屏：不重复开" % [type, turn + 1, kind])
				t.check(bool(G.hide(g)["ok"]) and g.screen == GameFlow.Screen.MAP, "%s：先收起" % type)
			t.eq(String(G.reopen_why(g, tk)["why"]), "stale", "%s 第 %d 轮：旧凭据 stale" % [type, turn + 1])
			var fresh: Dictionary = G.target(g)["ticket"]
			t.check(bool(G.reopen(g, fresh)["ok"]), "%s 第 %d 轮：新凭据回来（%s）" % [type, turn + 1, kind])
			var h2 := G.hide(g)
			if bool(h2["ok"]):
				tk = h2["ticket"]
		f = g
	S.cleanup(PREFIX + "reload")

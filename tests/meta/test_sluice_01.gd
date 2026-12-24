## SLUICE-01 水闸所：两道闸只由那张图决定；开了以后处处走得到、撤离点不更远；预览画的就是进图后的；
## 确认出发才扣钱；不能开的图、底图二、钱不够都灰着并说明；没开闸时和没有水闸所一模一样
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const SEEDS := 200


static func _chapter(id: StringName) -> ChapterDef:
	return load("res://data/chapters/%s.tres" % id)


static func _pair(e: Array) -> Array:
	return [mini(int(e[0]), int(e[1])), maxi(int(e[0]), int(e[1]))]


static func _roads(g: MapGraph) -> Dictionary:
	var out := {}
	for e in g.edges:
		out[_pair([e.from_id, e.to_id])] = true
	return out


## 一道闸有什么不对（空 = 都对）
static func _wrong(g: MapGraph, gate: Dictionary) -> String:
	var g2 := Sluice.opened(g, gate)
	if g2 == null:
		return "开不成"
	var was := _roads(g)
	var now := _roads(g2)
	if now.keys().filter(func(k: Array) -> bool: return not was.has(k)) != [gate["open"]] or was.keys().filter(func(k: Array) -> bool: return not now.has(k)) != [gate["flood"]]:
		return "不是正好多一条、少一条"
	if g2.node_ids() != g.node_ids():
		return "点变了"
	for id in gate["flood"]:
		if g.get_node(id).type == &"core":
			return "淹了首领门口的路"
	var around := MapGraph.from_dict(g.to_dict())     # 首领挡着，不从那里穿
	for id in g.node_ids():
		if g.get_node(id).type == &"core":
			around.remove_node(id)
	var near := MapNavigator.distance_map(around, gate["open"][0])
	var steps := int(near.get(gate["open"][1], 99))
	if steps < 3 or steps > 5:
		return "近路两头原来隔 %d 步" % steps
	if mini(int(near[gate["flood"][0]]), int(near[gate["flood"][1]])) >= steps:
		return "淹的路不在近路附近"
	for entry in g.entry_ids:
		var a := g if g.entry_ids.size() == 1 else MapGraph.from_dict(g.to_dict())
		var b := MapGraph.from_dict(g2.to_dict())
		a.demote_entries(entry)
		b.demote_entries(entry)
		var da := MapNavigator.distance_map(a, entry)
		var db := MapNavigator.distance_map(b, entry)
		if db.size() != b.node_count():
			return "从 %d 有走不到的点" % entry
		for id in b.node_ids():
			var type := b.get_node(id).type
			if type == &"extract" and int(db[id]) > int(da[id]):
				return "从 %d 去撤离点 %d 变远了" % [entry, id]
			if type == &"core" and absi(int(db[id]) - int(da[id])) > 2:
				return "从 %d 去首领差了不止 2 步" % entry
	return ""


## 三张图的种子检查各在自己的套件里跑（test_sluice_01_hourglass / _mine / _wood），好并行
static func sweep(t: TestCase, id: StringName, scale: StringName) -> void:
	t.begin("SLUICE-01 · %s %s：%d 个种子，每张都有闸；处处走得到，撤离点不更远" % [id, scale, SEEDS])
	var bad: Array[String] = []
	var none := 0
	for s in SEEDS:
		var g := _chapter(id).map_source.resolve(s, scale)
		var twice := s % 10 == 0     # 反复看不变：抽十分之一的种子
		var before := JSON.stringify(g.to_dict()) if twice else ""
		var gates := Sluice.gates(g)
		if gates.is_empty():
			none += 1
		if twice and (JSON.stringify(g.to_dict()) != before or Sluice.gates(g) != gates):
			bad.append("种子 %d：看一眼就变了" % s)
		if gates.size() == 2 and (gates[0]["open"] == gates[1]["open"] or gates[0]["flood"] == gates[1]["flood"]):
			bad.append("种子 %d：两道一样" % s)
		for gate in gates:
			var why := _wrong(g, gate)
			if why != "":
				bad.append("种子 %d：%s" % [s, why])
	t.eq(none, 0, "没有闸的图")
	t.eq(bad.slice(0, 5), [], "不对的")


static func run_refuse(t: TestCase) -> void:
	t.begin("SLUICE-01 · 只有三张图能开；对不上的闸开不了，图不动")
	for id in [&"free_mode", &"thunder_ridge", &"frozen_ford", &"prologue"]:
		t.check(not Sluice.fits(_chapter(id)), "%s 不能开" % id)
	var g := _chapter(&"sunken_mine").map_source.resolve(1, &"medium")
	var before := JSON.stringify(g.to_dict())
	var gate := Sluice.gates(g)[0]
	t.check(not Sluice.apply(g, {}) and not Sluice.apply(g, {"open": gate["open"], "flood": gate["open"]}) and not Sluice.apply(g, {"open": gate["flood"], "flood": gate["flood"]}), "开不了")
	t.eq(JSON.stringify(g.to_dict()), before, "图没动")


static func _game(root: Window, rep: int):
	var game = F._game(root, {"cartographers": rep})
	for ch in game.flow.chapters:
		game.flow.meta.grant_unlock(StringName("main:" + String(ch.id)))     # 每张主图都开着
	return game


## 走到出征选图页，挑好 [param id]
static func _at_map(game, id: StringName, funds := 100):
	game.flow.meta.funds = funds
	var setup = F._setup(game)
	setup.show_page(2)
	_pick_chapter(setup, id)
	return setup


static func _pick_chapter(setup, id: StringName) -> void:
	for i in setup._chapters.size():
		if setup._chapters[i].id == id:
			setup.choose_chapter(i)
			return


static func _key(setup, i: int) -> Button:
	return setup._extras.find_child("Sluice_%d" % (i + 1), true, false)


static func frame_entry(t: TestCase, root: Window) -> void:
	t.begin("SLUICE-01 · 入口：74 没有，75 有；不能开的图、钱不够不列；换图换规模作废；重进不换")
	var game = _game(root, 74)
	var flow: GameFlow = game.flow
	var setup = _at_map(game, &"sunken_mine")
	t.check(_key(setup, 0) == null, "74：没有这一行")
	flow.meta.commissions.rep["cartographers"] = 75
	setup = _at_map(game, &"sunken_mine")
	t.check(_key(setup, 0) != null and not _key(setup, 0).disabled and not _key(setup, 1).disabled, "75：两道都能选")
	var gates: Array = setup.sluice_gates()
	setup.pick_spawn(setup._preview.entry_ids()[0])
	var spawn: int = setup.spawn_id
	setup.choose_sluice(1)
	t.eq([setup.sluice_gate(), setup._preview.gate], [gates[1], gates[1]], "选上第二道，预览画的是它")
	t.eq(setup.spawn_id, spawn, "挑好的出生点还在")
	t.eq(_roads(setup._preview.graph), _roads(Sluice.opened(setup.base_graph(setup.chapter(), setup.scale_id), gates[1])), "预览上的路")
	t.check(_key(setup, 1).button_pressed and not _key(setup, -1).button_pressed, "按下的是第二道")
	t.eq([flow.meta.funds, setup.cash_cap()], [100, 70], "没出发不扣钱；能带的现金先留出 30")
	setup.choose_sluice(-1)
	t.check(setup.sluice_gate().is_empty() and setup._preview.gate.is_empty() and setup.cash_cap() == 100, "能退回不开")
	setup.choose_sluice(0)
	setup.choose_scale(&"large")
	t.check(setup.sluice_gate().is_empty() and setup._preview.gate.is_empty(), "换规模作废")
	t.check(setup.sluice_gates() != gates, "重新给两道")
	setup.choose_scale(&"small")
	setup.choose_scale(&"medium")
	_pick_chapter(setup, &"free_mode")
	t.check(_key(setup, 0) == null and setup.sluice_note(0) == UiText.t("sluice.no_map"), "废墟不能开，不列")     # DEPART-TIDY-01：选不了的不列
	flow.meta.funds = 29
	_pick_chapter(setup, &"clockwork_hourglass")
	t.check(_key(setup, 0) == null and setup.sluice_note(0) == UiText.t("sluice.poor") % 30, "29 金：钱不够，不列")
	flow.meta.funds = 30
	setup._refresh()
	t.check(_key(setup, 0) != null, "30 金：刚好")
	setup.choose_sluice(0)
	flow.meta.funds = 29
	setup._refresh()
	t.check(setup.can_depart() != "" and not setup.depart(), "选好以后钱没了：出发不了")
	t.check(_key(setup, 0) != null and _key(setup, -1) != null, "那一道还列着，能退回不开")
	setup.cancel()
	t.eq(flow.meta.funds, 29, "取消不扣")
	# 指定的种子会盖过固定的那份，这里不指定
	flow.next_run_seed = -1
	flow.new_run()
	setup = game.base()
	setup.show_page(2)
	var seed_: int = setup.run_seed
	setup.cancel()
	flow.new_run()
	setup = game.base()
	setup.show_page(2)
	t.eq(setup.run_seed, seed_, "取消重进：还是那张图、那两道闸")
	F._close(game)


static func frame_second_map(t: TestCase, root: Window) -> void:
	t.begin("SLUICE-01 · 和底图二不能同一趟：选了底图二闸就关上、不列；换回来能开")
	var game = _game(root, 100)
	var setup = _at_map(game, &"clockwork_hourglass")
	setup.choose_sluice(0)
	t.check(not setup.sluice_gate().is_empty(), "底图一开着闸")
	setup.choose_atlas(true)
	t.check(setup.sluice_gate().is_empty() and setup._preview.gate.is_empty() and setup.sluice_price() == 0, "闸关上，不收钱")
	t.check(_key(setup, 0) == null and setup.sluice_note(0) == UiText.t("sluice.no_second"), "不列了")
	setup.choose_atlas(false)
	t.check(_key(setup, 0) != null, "换回底图一能开")
	F._close(game)


static func _go(t: TestCase, root: Window, id: StringName, rep: int, pick: int) -> Dictionary:
	var game = _game(root, rep)
	var flow: GameFlow = game.flow
	flow.next_run_seed = 5
	var setup = _at_map(game, id)
	setup.choose_sluice(pick)
	var shown := _roads(setup._preview.graph)
	var run: RunState = F._depart(t, game, setup)
	return {"game": game, "run": run, "shown": shown, "gate": run.module_inputs.get(Sluice.INPUT, {}), "map": JSON.stringify(run.map.to_dict()), "funds": flow.meta.funds}


static func frame_depart(t: TestCase, root: Window) -> void:
	for id in [&"clockwork_hourglass", &"sunken_mine", &"tangled_wood"]:
		t.begin("SLUICE-01 · %s 出发：扣 30 一次，进图的路和预览一样；新路照常花时间、照常被淹；读档还在" % id)
		var a := _go(t, root, id, 75, 0)
		var run: RunState = a["run"]
		t.eq(a["funds"], 70, "扣了 30")
		t.eq(_roads(run.map), a["shown"], "进图的路就是预览的路")
		t.check(a["game"].flow.sluice.is_empty(), "用过就清掉")
		var open: Array = a["gate"]["open"]
		var back := RunSave.from_text(RunSave.to_text(run), a["game"].flow.items, a["game"].flow.enemies, a["game"].flow.sets)
		t.eq(_roads(back.map), a["shown"], "读档后路还在")
		back.dispose()
		var rising := ErosionMechanic.new()     # 【构造】侵蚀（矿井的水位）定在下一步推进
		rising.first_at_action = run.travel.clock.total + 1
		var field := ErosionField.new()
		field.setup(run, rising)
		run.travel.erosion = field
		run.travel.current_id = open[0]
		var clock := run.travel.clock.total
		var cd := CountdownModule.of(run)
		var left: int = cd.left()
		run.map.get_node(open[1]).state = MapNode.State.VISITED     # 【构造】只看走路，不触发点上的事
		t.check(run.step_to(open[1]), "新路走得过去")
		t.eq([run.travel.clock.total - clock, left - cd.left()], [1, 1], "走一步花一步，倒计时照走")
		t.eq(field.eroded_bands, 0, "走新路，水位照样涨一层")
		t.check(run.map.neighbors(open[1]).has(open[0]), "两头都能走")
		F._close(a["game"])


static func frame_plain(t: TestCase, root: Window) -> void:
	for id in [&"clockwork_hourglass", &"sunken_mine", &"tangled_wood"]:
		t.begin("SLUICE-01 · %s 没开闸：和没有水闸所一模一样，不扣钱；开了闸，点和内容也一样" % id)
		var none := _go(t, root, id, 74, -1)
		F._close(none["game"])
		var shut := _go(t, root, id, 75, -1)
		F._close(shut["game"])
		t.eq(shut["map"], none["map"], "地图一样")
		t.eq(shut["funds"], 100, "不扣钱")
		t.check(shut["gate"].is_empty(), "没记开闸")
		var open := _go(t, root, id, 75, 1)
		F._close(open["game"])
		var types := func(raw: String) -> Array: return (JSON.parse_string(raw)["nodes"] as Array).map(func(n: Dictionary) -> Array: return [n["id"], n["type"], n["content_seed"], n["erosion_band"], n["content"].get("enemy", "")])
		t.eq(types.call(open["map"]), types.call(none["map"]), "点、敌人、哪一步被淹都没变")


static func frame_fail(t: TestCase, root: Window) -> void:
	t.begin("SLUICE-01 · 出发没成：不扣钱；没到声望、不能开的图，硬塞一道也不收")
	var game = _game(root, 75)
	var flow: GameFlow = game.flow
	flow.meta.funds = 100
	flow.sluice = {"open": [1, 2], "flood": [3, 999]}
	t.check(flow.begin(_chapter(&"sunken_mine"), null, 5) == null, "路对不上，不出发")
	t.eq([flow.meta.funds, flow.sluice], [100, {}], "没扣钱，也不留到下一趟")
	flow.sluice = {"open": [1, 2], "flood": [3, 999]}
	var run := flow.begin(_chapter(&"free_mode"), null, 5)
	t.check(run != null and not run.module_inputs.has(Sluice.INPUT) and flow.meta.funds == 100, "废墟：当没开")
	F._close(game)


static func frame_rubbing(t: TestCase, root: Window) -> void:
	t.begin("SLUICE-01、RUBBING-01 · 用拓本的这一趟开不了闸，不列；不用拓本又能开")
	var game = _game(root, 100)
	var flow: GameFlow = game.flow
	var setup = _at_map(game, &"sunken_mine")
	var d: DifficultyDef = setup.difficulty()
	flow.meta.commissions.perks[MapRubbing.BOOK] = {"sunken_mine": {"chapter": "sunken_mine", "scale": String(setup.scale_id),
		"difficulty": String(d.id) if d != null else "", "walked": [], "map": setup.base_graph(setup.chapter(), setup.scale_id).to_dict()}}
	setup._rebuild_map_list()
	setup.choose_sluice(0)
	t.check(not setup.sluice_gate().is_empty(), "先开了第一道")
	setup.choose_rubbing(true)
	t.check(setup.rub_now() and setup.sluice_gate().is_empty() and setup.sluice_price() == 0, "改用拓本：闸作废，不收钱")
	t.check(_key(setup, 0) == null and setup.sluice_note(0) == UiText.t("sluice.no_rub"), "不列了")
	setup.choose_rubbing(false)
	t.check(_key(setup, 0) != null, "不用拓本又能开")
	game.free()

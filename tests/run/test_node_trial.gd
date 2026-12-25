## 477：单环节试用 —— 点哪个环节就直接站在哪个环节上，写明的都算数；试用台只管填那份字典。
extends RefCounted

const PREFIX := "user://test_node_trial"
const Bench := preload("res://ui/trial/trial_bench.tscn")


static func _enter(t: TestCase, spec: Dictionary) -> GameFlow:
	var f := NodeTrial.new_flow(PREFIX)
	t.eq(NodeTrial.enter(f, spec), "", "进得去 %s" % [spec])
	return f


static func _done(f: GameFlow) -> void:
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_kinds(t: TestCase) -> void:
	("477 · 每种环节都直接站上去")
	var f := NodeTrial.new_flow(PREFIX)
	var want := {"event": GameFlow.Screen.EVENT, "battle": GameFlow.Screen.PREBATTLE, "elite": GameFlow.Screen.PREBATTLE,
		"search": GameFlow.Screen.EVENT, "shop": GameFlow.Screen.SHOP, "chest": GameFlow.Screen.CHEST,
		"rest": GameFlow.Screen.EVENT, "extract": GameFlow.Screen.EVENT, "core": GameFlow.Screen.PREBATTLE,
		"wagon": GameFlow.Screen.EVENT, "walk": GameFlow.Screen.EVENT}
	t.eq(want.size(), NodeTrial.KINDS.size(), "每一种都看了")
	for kind: String in want:
		var spec := {"kind": kind}
		if kind == "event":
			spec["id"] = "event_clock_vendor"
		t.eq(NodeTrial.enter(f, spec), "", "%s：进得去" % kind)
		t.eq(f.run.travel.current_id, NodeTrial.TARGET, "%s：人在那个点上" % kind)
		t.eq(f.screen, want[kind], "%s：开的就是那一屏" % kind)
	_done(f)


static func run_event(t: TestCase) -> void:
	("477 · 点名事件、金币、体力，选哪项走哪项")
	var f := _enter(t, {"kind": "event", "id": "event_clock_vendor", "coins": 50, "vitality": 2})
	t.eq(f.run.events.pending_event().id, &"event_clock_vendor", "就是点名的那个事件")
	t.eq(f.run.wallet.balance, 50, "金币照写的给")
	t.eq(f.run.vitality.current, 2, "体力照写的给")
	var rows := NodeTrial.play(f, [0] as Array[int])
	t.eq(rows[0]["picked"], 0, "选了第 0 项")
	t.eq(f.run.wallet.balance, 30, "投币扣了 20")
	t.eq(NodeTrial.enter(f, {"kind": "event", "id": "event_clock_vendor", "coins": 0}), "", "同一个 flow 接着试下一次")
	var open := NodeTrial.options_of(f)
	t.check(open[0]["locked"] != "" and open[3]["locked"] == "", "没钱投不了币，离开总能选")
	rows = NodeTrial.play(f, [0] as Array[int])
	t.eq(rows[0]["picked"], 1, "点的那项选不了就挑第一个能选的")
	_done(f)


static func run_battle(t: TestCase) -> void:
	("477 · 点名敌人与自己带什么，打完给结果；同一个种子结果一样")
	var spec := {"kind": "battle", "id": "raider", "items": "shortsword, knife", "seed": 3}
	var f := _enter(t, spec)
	t.eq(String((f.run.events.pending_battle["content"] as Dictionary)["enemy"]), "raider", "对面是点名的敌人")
	var mine := NodeTrial.names_in(f.run.board) + NodeTrial.names_in(f.run.storage)
	t.check(mine.has("shortsword") and mine.has("knife"), "带着写的两件：%s" % [mine])
	var a := NodeTrial.play(f)
	t.check(a.any(func(r: Dictionary) -> bool: return r["screen"] == "战斗" and float(r["seconds"]) > 0.0), "真打了一场")
	t.eq(NodeTrial.enter(f, spec), "", "再来一次")
	t.eq(NodeTrial.play(f), a, "同一个种子一模一样")
	var named := NodeTrial.full(spec)
	named["items"] = "%s，%s" % [Names.of(f.items.get_def(&"shortsword")), Names.of(f.items.get_def(&"knife"))]
	t.eq(NodeTrial.enter(f, named), "", "写名字也认")
	t.eq(NodeTrial.play(f), a, "写名字和写 id 是一回事")
	_done(f)


static func run_search_and_reload(t: TestCase) -> void:
	("477 · 写明搜出什么；站上去之后读档接着走")
	var f := _enter(t, {"kind": "search", "finds": "shortsword,knife/salve"})
	t.check(f.continue_run(), "读得回来")
	t.eq(f.run.travel.current_id, NodeTrial.TARGET, "还在那个点上")
	var found := []
	for row in NodeTrial.play(f):
		if row["screen"] == "搜索":
			found = row["items"]
	t.eq(found, [&"shortsword", &"knife", &"salve"], "两次搜索照写的给")
	_done(f)


static func run_result(t: TestCase) -> void:
	("477 · 直接进撤离结算")
	var f := _enter(t, {"kind": "extract"})
	var rows := NodeTrial.play(f)
	t.eq(rows[-1], {"screen": "结算", "outcome": "extracted", "reason": "extract"}, "走到结算屏")
	_done(f)


static func run_refusals(t: TestCase) -> void:
	("477 · 写错了说得出哪里错")
	var f := NodeTrial.new_flow(PREFIX)
	for bad: Dictionary in [{"kind": "x"}, {"coin": 5}, {"kind": "event", "id": "x"}, {"kind": "battle", "id": "x"}, {"kind": "shop", "id": "x"},
			{"chapter": "x"}, {"character": "x"}, {"difficulty": "x"}, {"faith": "x"}, {"items": "x"}, {"kind": "search", "finds": "x"}]:
		t.check(NodeTrial.refusal(f, bad) != "", "拦得住 %s" % [bad])
	t.eq(NodeTrial.refusal(f, {}), "", "什么都不写也能试")
	for ch in f.chapters:
		if not f.tutorial_chapters().has(ch):
			t.eq(NodeTrial.enter(f, {"kind": "rest", "chapter": String(ch.id)}), "", "每张主图都能借：%s" % ch.id)
	for who in f.characters:
		t.eq(NodeTrial.enter(f, {"kind": "rest", "character": String(who.id)}), "", "每个角色都能用：%s" % who.id)
		t.eq(f.run.character_id, who.id, "用的就是 %s" % who.id)
	_done(f)


static func frame_bench(t: TestCase, root: Window) -> void:
	("477 · 试用台：挑好写成一份字典，回来还在")
	MapPlaytest.spec = {"kind": "battle", "id": "raider", "chapter": "free_mode", "coins": 7}
	var b := Bench.instantiate()
	root.add_child(b)
	t.eq(b.spec["id"], "raider", "上次挑的敌人还在")
	t.eq(b.spec["coins"], 7, "上次写的金币还在")
	t.eq(b._list.get_selected_items().size(), 1, "名单上标着它")
	b._filter.text = "event"
	b._pick_kind("event", "")
	t.eq(b._ids.size(), b._flow.event_defs.size() + 1, "换成事件：全部事件加一行随机")
	b._filter.text = "clock_vendor"
	b._fill_list()
	t.eq(b._ids, ["", "event_clock_vendor"] as Array[String], "按 id 找得到")
	b.spec["items"] = "没有这个"
	t.check(not b.start() and b._status.text != "", "写错了不进游戏，说原因")
	t.eq(MapPlaytest.take(), "", "没留条子")
	b.queue_free()
	MapPlaytest.request({"kind": "shop", "chapter": "free_mode"})
	t.eq(MapPlaytest.take(), "free_mode", "条子给正式游戏")
	t.eq(MapPlaytest.back, MapPlaytest.BENCH, "返回回试用台")
	MapPlaytest.spec = {}
	MapPlaytest.back = MapPlaytest.EDITOR
	MapPlaytest.playing = false


static func run_named_bag(t: TestCase) -> void:
	("477 · 点名的包比角色自带的先摆：自带的占满了就让位，东西一件不丢")
	var f := _enter(t, {"kind": "battle", "id": "raider", "items": "rotary_rack, bag_small, warhammer, knife, knife", "seed": 3})
	var on := NodeTrial.names_in(f.run.board)
	t.check(on.has("rotary_rack") and on.has("bag_small"), "两只包都摆上了：%s" % [on])
	var all := on + NodeTrial.names_in(f.run.storage)
	t.check(all.has("warhammer") and all.count("knife") == 2, "武器都在：%s" % [all])
	t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "raider", "items": "rotary_rack, warhammer", "seed": 3}), "", "再进一次")
	t.check(NodeTrial.names_in(f.run.storage).has("warhammer"), "背不下的在脚边")
	_done(f)

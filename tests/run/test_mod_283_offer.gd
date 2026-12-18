## MOD-283 单座神坛献祭点数与实际经验（[Mod283Config] [Mod283Offer] [Mod283Run]）：真实一局（自由模式、奉蛮神）、真实献祭规矩与 LevelRules，
## 原 AltarModule.offer / LevelModule.offer_at；多件混合、同座分次、恰好封顶、超过上限、换座、存读后继续；
## 核经验增量、信仰记录与委托通知次数；预览不触发回调，停明细不影响实际收益。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _start(prefix: String) -> RunState:
	var c = NodeScreens._content()
	var f := Support.flow(c, prefix)
	f.faith_defs = FaithDef.load_all()
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		return null
	f.pick_spawn(run.map.entry_ids[0])
	Support.follow(run, &"brute")
	return run


static func _open(run: RunState, node_id: int) -> MapNode:
	var altar := AltarModule.of(run)
	altar.used.clear()
	altar.node = node_id
	return run.map.get_node(node_id)


static func _inst(run: RunState, id: StringName) -> ItemInstance:
	return ItemInstance.create(run.items.get_def(id))


## 献祭值为正的几件（按点数从小到大），以及一件献祭值为 0 的
static func _valued(run: RunState) -> Dictionary:
	var def := run.active_faith()
	var pos: Array = []
	var zero: StringName = &""
	for id in run.items.ids():
		var d := run.items.get_def(id)
		var v := def.offering_value(d)
		if v > 0:
			pos.append([v, id])
		elif zero == &"" and v == 0:
			zero = id
	pos.sort_custom(func(a, b): return int(a[0]) < int(b[0]) if int(a[0]) != int(b[0]) else String(a[1]) < String(b[1]))
	return {"pos": pos, "zero": zero}


## 凑一组点数恰好为 [param want] 的件（从小件里贪心凑；凑不齐返回空）
static func _exact(run: RunState, want: int) -> Array:
	var pos: Array = _valued(run)["pos"]
	var out: Array = []
	var left := want
	var i := pos.size() - 1
	while i >= 0 and left > 0:
		if int(pos[i][0]) <= left:
			out.append(_inst(run, pos[i][1]))
			left -= int(pos[i][0])
		else:
			i -= 1
	return out if left == 0 else []


static func run_config(t: TestCase) -> void:
	t.begin("MOD-283 · 开关：缺省开，关 / 非布尔只停明细，未知键留着，存读")
	t.eq(Mod283Config.from({}).why(), "", "缺省开")
	t.eq(Mod283Config.from({"altar.offer_detail": false}).why(), "off", "关")
	t.eq(Mod283Config.from({"altar.offer_detail": "1"}).why(), "invalid", "非布尔")
	t.eq(Mod283Config.from({"altar.offer_detail": true, "a": 1}).unknown, {"a": 1}, "未知键留着")
	t.eq(Mod283Run.restore(Mod283Run.save(Mod283Config.from({"altar.offer_detail": false}))).why(), "off", "存读")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-283 · 多件混合：一件 0 值 + 两件有值 + 空 —— 有效 2 件、原始点数 = 两件之和；预览不触发回调（没信号、不写节点、经验不动）；真献对账无差")
	var run := _start("mod283a")
	var v := _valued(run)
	var node := _open(run, run.travel.current_id)
	var a := _inst(run, v["pos"][0][1])
	var b := _inst(run, v["pos"][1][1])
	var z := _inst(run, v["zero"]) if v["zero"] != &"" else null
	var insts := [a, z, b, null]
	var box := {"noted": 0, "level": 0}
	AltarModule.of(run).noted.connect(func(_s: String) -> void: box["noted"] = int(box["noted"]) + 1)
	LevelModule.of(run).level_changed.connect(func() -> void: box["level"] = int(box["level"]) + 1)
	var xp0 := LevelModule.of(run).xp
	var content0 := JSON.stringify(node.content)
	var pv := Mod283Offer.preview(run, insts)
	t.eq([int(pv["count"]), int(pv["raw"])], [2, int(v["pos"][0][0]) + int(v["pos"][1][0])], "有效 2 件、点数相加")
	t.eq([int(box["noted"]), int(box["level"]), LevelModule.of(run).xp == xp0, JSON.stringify(node.content) == content0, AltarModule.of(run).is_open()], [0, 0, true, true, true], "预览：不发信号、不写、不关神坛")
	var res := Mod283Offer.offer(run, insts)
	t.eq([bool(res["ok"]), res["diff"], int(res["faith_rows"])], [true, [], 1], "真献：对账无差，信仰记一条")
	t.eq([int(box["noted"]), AltarModule.of(run).is_open()], [1, false], "真献：一条日志信号、神坛关")
	t.check(is_equal_approx(float(res["xp_delta"]), float(pv["got"]) * float(pv["mult"])), "经验增量 = 进得了的点 × 系数")


static func run_cap(t: TestCase) -> void:
	t.begin("MOD-283 · 同座分次、恰好封顶、超过上限：第一次差 5 点封顶、第二次恰好封顶、第三次全超（照献不涨、信仰照记原始点数、神坛照关）；与原入口一致")
	var run := _start("mod283b")
	var cap := LevelModule.of(run).rules().offering_cap
	var node := _open(run, run.travel.current_id)
	var first := _exact(run, cap - 5)
	t.check(not first.is_empty(), "凑出 %d 点" % (cap - 5))
	var r1 := Mod283Offer.offer(run, first)
	t.eq([bool(r1["ok"]), int(r1["preview"]["got"]), String(r1["preview"]["why"])], [true, cap - 5, ""], "第一次：全进")
	_open(run, node.id)
	var second := _exact(run, 5)
	var r2 := Mod283Offer.offer(run, second)
	t.eq([bool(r2["ok"]), int(r2["preview"]["room"]), int(r2["preview"]["got"]), int(node.content["altar_offered"])], [true, 5, 5, cap], "第二次：恰好封顶")
	_open(run, node.id)
	var third := _exact(run, 7) if not _exact(run, 7).is_empty() else [_inst(run, _valued(run)["pos"][0][1])]
	var xp0 := LevelModule.of(run).xp
	var r3 := Mod283Offer.offer(run, third)
	t.eq([bool(r3["ok"]), String(r3["preview"]["why"]), int(r3["out"]["xp"]), LevelModule.of(run).xp == xp0, int(r3["faith_rows"]), int(run.faith_power.history[-1]["gained"])],
		[true, "full", 0, true, 1, int(r3["preview"]["raw"])], "第三次：已满，经验不涨，信仰照记原始点数")
	t.eq(AltarModule.of(run).is_open(), false, "已满也照样关神坛")


static func run_over(t: TestCase) -> void:
	t.begin("MOD-283 · 一次就超过上限：只进 cap 点，超出 over = 原始 − cap，实际经验 = round(cap × 系数)")
	var run := _start("mod283c")
	var cap := LevelModule.of(run).rules().offering_cap
	_open(run, run.travel.current_id)
	var many: Array = []
	var pos: Array = _valued(run)["pos"]
	var sum := 0
	var i := pos.size() - 1
	while sum <= cap and i >= 0:
		many.append(_inst(run, pos[i][1]))
		sum += int(pos[i][0])
		i -= 1
	var res := Mod283Offer.offer(run, many)
	var pv: Dictionary = res["preview"]
	t.eq([bool(res["ok"]), int(pv["got"]), int(pv["over"]), String(pv["why"]), int(res["out"]["xp"])], [true, cap, sum - cap, "capped", roundi(cap * float(pv["mult"]))], "超出不涨")


static func run_switch_and_reload(t: TestCase) -> void:
	t.begin("MOD-283 · 换座：另一座神坛额度另算；存读后继续：每座已献随存档走，读回后接着算剩余额度")
	var run := _start("mod283d")
	var cap := LevelModule.of(run).rules().offering_cap
	var here := run.travel.current_id
	var other := -1
	for id in run.map.node_ids():
		if id != here:
			other = id
			break
	_open(run, here)
	Mod283Offer.offer(run, _exact(run, cap))
	var n2 := _open(run, other)
	var small := int(_valued(run)["pos"][0][0])
	var pv := Mod283Offer.preview(run, _exact(run, small), n2)
	t.eq([int(pv["offered"]), int(pv["room"]), int(pv["got"])], [0, cap, small], "换座：额度另算")
	var r2 := Mod283Offer.offer(run, _exact(run, small), n2)
	t.eq(bool(r2["ok"]), true, "另一座献 %d 点" % small)
	var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(run.map.to_dict())))
	t.eq([int(back.get_node(here).content.get("altar_offered", 0)), int(back.get_node(other).content.get("altar_offered", 0))], [cap, small], "存读：每座已献跟着走")
	var n3 := back.get_node(other)
	var pv3 := Mod283Offer.preview(run, _exact(run, cap), n3)
	t.eq([int(pv3["room"]), int(pv3["got"]), int(pv3["over"])], [cap - small, cap - small, small], "读回后接着算")


static func run_difficulty(t: TestCase) -> void:
	t.begin("MOD-283 · 难度换算：进阶难度下系数 = LevelRules.mult(级)，实际经验 = round(进得了的点 × 系数)，经验池按未取整的数加")
	var run := _start("mod283e")
	var hard: DifficultyDef = null
	for d in GameFlow.load_difficulties():
		if (d as DifficultyDef).level == 5:
			hard = d
	t.check(hard != null, "进阶五在")
	if hard == null:
		return
	run.difficulty = hard
	_open(run, run.travel.current_id)
	var lv := LevelModule.of(run)
	var res := Mod283Offer.offer(run, _exact(run, 7))
	t.eq([bool(res["ok"]), float(res["preview"]["mult"]) == lv.rules().mult(5), int(res["out"]["xp"])], [true, true, roundi(7 * lv.rules().mult(5))], "系数 %s" % str(res["preview"]["mult"]))


static func run_notify(t: TestCase) -> void:
	t.begin("MOD-283 · 委托通知：带着一张「在神坛献祭」的委托 —— 预览说会通知 1 条，真献加 1 行；同一座再献（已满）不再加；预览不加")
	var run := _start("mod283f")
	var cm := CommissionModule.of(run)
	var d := CommissionDef.new()
	d.id = &"mod283_test_offer"
	var st := CommissionStage.new()
	st.goal = &"altar_offer"
	st.count = 3
	d.stages = [st] as Array[CommissionStage]
	Commissions.defs().append(d)
	cm.tracked.append({"id": "mod283_test_offer", "stage": 0})
	var node := _open(run, run.travel.current_id)
	var rows0 := cm.rows.size()
	var pv := Mod283Offer.preview(run, _exact(run, 5))
	t.eq([int(pv["notify"]), cm.rows.size()], [1, rows0], "预览：说 1 条、不加")
	var res := Mod283Offer.offer(run, _exact(run, 5))
	t.eq([bool(res["ok"]), int(res["notify"])], [true, 1], "真献：加 1 行")
	_open(run, node.id)
	var again := Mod283Offer.offer(run, _exact(run, 5))
	t.eq([bool(again["ok"]), int(again["notify"])], [true, 0], "同一座再献：不再加（每座一次）")
	Commissions.defs().erase(d)
	cm.tracked.pop_back()


static func run_off(t: TestCase) -> void:
	t.begin("MOD-283 · 停明细：关 / 非布尔 —— 照原 offer 直走，实际收益（经验、已献、信仰记录）与开着一样")
	var a := _start("mod283g")
	var b := _start("mod283h")
	_open(a, a.travel.current_id)
	_open(b, b.travel.current_id)
	var ra := Mod283Offer.offer(a, _exact(a, 12))
	var rb := Mod283Offer.offer(b, _exact(b, 12), null, Mod283Config.from({"altar.offer_detail": false}))
	t.eq([String(rb["why"]), int(rb["out"]["xp"]), LevelModule.of(b).xp, int(b.current_node().content.get("altar_offered", 0)), b.faith_power.history.size()],
		["plain:off", int(ra["out"]["xp"]), LevelModule.of(a).xp, int(a.current_node().content.get("altar_offered", 0)), a.faith_power.history.size()], "收益一样")

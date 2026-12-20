## MOD-616：连走毁物按逐步深度判。真实游戏屏，自由模式、进阶九、种子 7、出生点 1（链 1 → 9 → 16 → 26，侵蚀带 0 / 1 / 2 / 3）。
## 交深转浅（多报的最小路径）、浅转深、折返、中途停下；空背包、不可侵蚀、单件临界、多件分摊与集中、毁后移出；
## 搜表与小例枚举。逐步表、中英文案与实走记录见工具。
extends RefCounted

const T := preload("res://tools/mod_616_walk_item_depth.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关 map.walk_item_loss_detail：缺省开；关了 / 非布尔只停明细；未知键原样留；存读一致")
	t.eq(Mod616Config.from({}).why(), "", "缺省开")
	t.eq(Mod616Config.from({Mod616Config.KEY: false}).why(), "off", "关")
	t.eq(Mod616Config.from({Mod616Config.KEY: "on"}).why(), "invalid", "非布尔只停本项")
	var c := Mod616Config.from({Mod616Config.KEY: true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod616Run.restore(Mod616Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod616Run.restore({}).why(), "", "没存过 = 缺省")
	t.eq(String(Mod616Run.look(Mod616Config.from({Mod616Config.KEY: 1}), null, [] as Array[int])["why"]), "invalid", "坏值 look 只回原因、不读局面")


static func run_verdict(t: TestCase) -> void:
	t.begin("判毁规则：一定 = 次数超过各件（差层 − 1）之和；可能 = 最少差层 ≤ 次数；没有道具 / 没有侵蚀 = 不说")
	t.eq(Mod616Loss.verdict([], 3), Mod616Loss.NONE, "空背包")
	t.eq(Mod616Loss.verdict([2], 0), Mod616Loss.NONE, "不侵蚀")
	t.eq(Mod616Loss.verdict([2], 1), Mod616Loss.SAFE, "差 2 层侵蚀 1 次：不会毁")
	t.eq(Mod616Loss.verdict([1], 1), Mod616Loss.SURE, "单件临界")
	t.eq(Mod616Loss.verdict([2, 2], 2), Mod616Loss.MAYBE, "两件各差 2，两次：集中会毁、分摊不毁")
	t.eq(Mod616Loss.verdict([2, 2], 3), Mod616Loss.SURE, "三次：怎么分都毁")
	t.eq(Mod616Loss.verdict([1, 3], 2), Mod616Loss.MAYBE, "毁后移出：可能")
	t.eq(Mod616Loss.verdict([3], 1, 2), Mod616Loss.MAYBE, "可能再多的次数也算进最坏")
	var e := Mod616Loss.enumerate([1, 3], 2)
	t.eq(int(e["seqs"]), 3, "[1,3] 两次：合法序列 3（先挑差 1 的毁掉后只剩一件）")
	t.check(absf(float(e["p_any"]) - 0.75) < 0.0001, "[1,3] 两次至少毁一件的概率 0.75（先挑差 1 的 1/2，先挑差 3 再挑差 1 的 1/4）")
	var bad := 0
	for x: Dictionary in T.enum_table():
		if not bool(x["ok"]):
			bad += 1
	t.eq(bad, 0, "小例枚举（差层 1..3、一到三件、0..4 次）逐步判与合法分配全对得上")
	t.eq(Mod616Loss.line({"verdict": Mod616Loss.MAYBE, "why": Mod616Loss.STOP_END, "stop": 2}, "zh"), "可能毁掉一件道具", "文案只说可能")
	t.eq(Mod616Loss.line({"verdict": Mod616Loss.SURE, "why": Mod616Loss.STOP_VITALITY, "stop": 1}, "en"), "Stops at move 1 (out of vitality): will destroy an item", "停点在前")


static func _ok(t: TestCase, h: Dictionary, verdict: String, hits: int, lost: int) -> void:
	var op: Dictionary = h["op"]
	var q: Dictionary = op["plan"]
	var s := String(h["name"])
	t.eq(String(q["verdict"]), verdict, "%s：判 %s" % [s, verdict])
	t.eq(int(op["hits"]), hits, "%s：实走侵蚀 %d 次" % [s, hits])
	t.eq(int(op["lost"]), lost, "%s：实走毁 %d 件" % [s, lost])
	t.check(bool(op["went"]), "%s：地图屏点击连走" % s)
	t.check(bool(op["hits_ok"]) and bool(op["verdict_ok"]) and bool(op["stop_ok"]), "%s：次数、判、停点与实走对得上" % s)
	t.check(bool(op["plan_same"]) and bool(op["hover_same"]), "%s：重复判 / 悬停结果相同" % s)
	t.check(bool(op["save_same"]) and bool(op["rng_same"]) and bool(h["look_same"]), "%s：悬停与判不改存档、不抽随机" % s)
	t.eq(String(h["look_off"]["why"]), "off", "%s：开关关只回原因" % s)
	t.check(String(op["hover_zh"]).contains("随机侵蚀一件随身道具") or String(q["verdict"]) == Mod616Loss.NONE or int(q["host_layer"]) > 0, "%s：原浮窗照常" % s)
	for it in ["蜜柚"]:
		t.check(not String(op["zh"]).contains(it), "%s：本卡一行不说哪一件" % s)


static func frame_paths(t: TestCase, root: Window) -> void:
	t.begin("交深转浅（多报最小路径）/ 浅转深 / 折返 / 中途停下：逐步判与实走")
	var mk := T.make_game(root)
	var d := T.run_scene(mk, "deep_shallow")
	_ok(t, d, Mod616Loss.SAFE, 1, 0)
	var dq: Dictionary = d["op"]["plan"]
	t.check(bool(dq["over"]), "交深转浅：前缀估算报可能、逐步判不会（多报）")
	t.eq(int(dq["prefix_steps"]), 2, "前缀估算按 2 次算")
	t.eq(int(dq["sure"]), 1, "逐步只有深度 2 的那一步侵蚀")
	t.check(String(d["op"]["hover_zh"]).contains("进入后随机侵蚀一件随身道具"), "原浮窗不变")
	var sd := T.run_scene(mk, "shallow_deep")
	_ok(t, sd, Mod616Loss.SURE, 2, 1)
	t.check(not bool(sd["op"]["plan"]["over"]) and not bool(sd["op"]["plan"]["under"]), "浅转深：前缀与逐步一致")
	var bk := T.run_scene(mk, "back")
	t.eq(int(bk["pre"][0]["hits"]), 1, "折返：去程侵蚀一次")
	_ok(t, bk, Mod616Loss.SURE, 1, 1)
	t.eq((bk["op"]["plan"]["lefts"] as Array), [1], "折返：按去程后的层数判")
	var sv := T.run_scene(mk, "stop_vit")
	_ok(t, sv, Mod616Loss.SAFE, 1, 0)
	t.eq(String(sv["op"]["plan"]["why"]), Mod616Loss.STOP_VITALITY, "中途停下：体力耗尽停在第 1 步")
	t.eq(String(sv["nostop"]["verdict"]), Mod616Loss.SURE, "不停时会毁：停点之后的侵蚀不算")
	t.eq(int(sv["op"]["steps"]), 1, "实走停在第 1 步")


static func frame_bags(t: TestCase, root: Window) -> void:
	t.begin("空背包 / 不可侵蚀 / 单件临界 / 多件分摊与集中 / 毁后移出")
	var mk := T.make_game(root)
	_ok(t, T.run_scene(mk, "empty"), Mod616Loss.NONE, 0, 0)
	_ok(t, T.run_scene(mk, "pinned"), Mod616Loss.NONE, 0, 0)
	_ok(t, T.run_scene(mk, "single"), Mod616Loss.SURE, 1, 1)
	var s2 := T.run_scene(mk, "split2")
	_ok(t, s2, Mod616Loss.MAYBE, 2, int(s2["op"]["lost"]))
	t.check(int(s2["op"]["lost"]) <= 1, "两次分在两件最多毁一件")
	_ok(t, T.run_scene(mk, "split3"), Mod616Loss.SURE, 3, 1)
	var g := T.run_scene(mk, "gone")
	_ok(t, g, Mod616Loss.MAYBE, 2, int(g["op"]["lost"]))


static func frame_search(t: TestCase, root: Window) -> void:
	t.begin("多报搜表：最小多报路径是两步交深转浅")
	var s := T.search(T.make_game(root))
	var b: Dictionary = s["best"]
	t.eq(int(b.get("n", 0)), 2, "最小两步")
	t.eq(b.get("depths", []), [2, 1], "深度 2 转 1")
	t.eq(b.get("lefts", []), [2], "一件差 2 层")
	var one_over := 0
	for x: Dictionary in s["rows"]:
		if int(x["n"]) == 1 and bool(x["over"]):
			one_over += 1
	t.eq(one_over, 0, "一步的路不会多报")

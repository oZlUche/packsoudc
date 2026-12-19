## MOD-605：野兽战前交谈的资格、跳过战斗与实收赠物。真实游戏屏（自由模式种子 7、起点 1、奉自然之神、关猎手、体力 9999）。
## 自然遭遇按交谈 / 开战、旧按钮与流程入口重复提交、读档重开、下一场；非野兽、无对应牌；构造首领、空池、提交前待战失效。
extends RefCounted

const T := preload("res://tools/mod_605_talk_battle_reward.gd")


static func _rows(t: TestCase, rows: Array, tag: String) -> void:
	for row: Dictionary in rows:
		var j: Dictionary = row["judge"]
		t.check(bool(j["ok"]), "%s · %s：%s" % [tag, row["stage"], "；".join(j["fails"])])
		t.eq(bool(row["host"]), String(row["why"]) == "", "%s · %s：自己的资格判断 = 宿主给不给" % [tag, row["stage"]])


static func _row(rows: Array, stage: String) -> Dictionary:
	for row: Dictionary in rows:
		if String(row["stage"]) == stage:
			return row
	return {}


static func test_config(t: TestCase) -> void:
	t.begin("开关 faith.talk_detail：缺省开；关了 / 非布尔只停明细；未知键原样留")
	t.eq(Mod605Config.from({}).why(), "", "缺省开")
	t.eq(Mod605Config.from({"faith.talk_detail": false}).why(), "off", "关")
	t.eq(Mod605Config.from({"faith.talk_detail": "yes"}).why(), "invalid", "非布尔只停本项")
	var c := Mod605Config.from({"faith.talk_detail": true, "x.y": 3})
	t.eq(int(c.unknown["x.y"]), 3, "未知键留着")
	t.eq(Mod605Run.restore(Mod605Run.save(c)).to_dict(), c.to_dict(), "存读一致")
	t.eq(Mod605Run.restore({"mod605": 5}).why(), "", "坏的存档值当缺省")
	t.eq(String(Mod605Run.look(Mod605Config.from({"faith.talk_detail": false}), null)["why"]), "off", "关了 look 只回原因")
	t.eq(Mod605Talk.why_not(null, &"battle"), "no_events", "没有一局")
	t.eq(Mod605Talk.submit_plan(null)["path"], "refuse", "没有一局不提交")


static func frame_natural(t: TestCase, root: Window) -> void:
	t.begin("自然遭遇：野兽战前屏有「交谈」，按下跳过战斗、点用过、赠物落地；旧按钮再按与流程入口再交都不动；下一场照常")
	var res := T.natural(T.make_game(root), "mod605t1")
	var r: Mod605Run = res["run"]
	var ex: Dictionary = res["extra"]
	t.eq(String(ex["target"].get("species", "")), "beast", "起点旁有野兽（自然遭遇）")
	t.eq(String(ex["walk"]["screen"]), "prebattle", "走进去停在战前屏")
	t.check(bool(ex["window"]["button"]) and bool(ex["window"]["visible"]) and not bool(ex["window"]["disabled"]), "交谈按钮看得见、能按")
	_rows(t, res["rows"], "自然")
	var first := _row(res["rows"], "自然遭遇 · 交谈")
	t.eq(String(first["judge"]["path"]), "skip", "按下走跳战")
	t.eq(Mod605Run.count(first["heard"], "battle_finished"), 0, "没打")
	t.eq((first["gifts"] as Array).size(), 1, "给了一件")
	if (first["gifts"] as Array).size() == 1:
		var g: Dictionary = first["gifts"][0]
		t.eq(String(g["at"]), "地上", "赠物在地上")
		t.check(bool(g["says_ground"]), "通知说放地上")
		t.eq(String(g["def"]), String(first["plan"]["predict"]["def"]), "实收 = 预测")
	t.eq(String(first["screen_after"]), "map", "回到地图")
	for st in ["重复 · 旧按钮再按", "重复 · 流程入口再交"]:
		var rep := _row(res["rows"], st)
		t.eq(String(rep["judge"]["path"]), "refuse", "%s：拒绝" % st)
		t.eq(int(rep["delta"]["gift_n"]), 0, "%s：赠物次数不动" % st)
	var nx: Dictionary = ex["next"]
	t.check(nx.has("target"), "找到下一场")
	if nx.has("target"):
		t.eq(String(nx["screen"]), "prebattle", "下一场照常停在战前屏")
		t.eq(bool(nx["button"]), String(nx["target"]["species"]) == "beast", "下一场按钮跟着对手种类")
	r.close()


static func frame_fight(t: TestCase, root: Window) -> void:
	t.begin("对照：同一场按开战 = 打了、没有赠物；下一场与交谈那局是同一场")
	var mk := T.make_game(root)
	var res := T.fight(mk, "mod605t2")
	var r: Mod605Run = res["run"]
	_rows(t, res["rows"], "开战")
	var row := _row(res["rows"], "同一场 · 开战")
	t.eq(String(row["judge"]["path"]), "fight", "开战")
	t.eq(Mod605Run.count(row["heard"], "battle_finished"), 1, "战斗结束信号一次")
	t.eq(Mod605Run.count(row["heard"], "battle_skipped"), 0, "没跳过")
	t.check(bool(row["visited_after"]), "点用过")
	var nf: Dictionary = res["extra"]["next"]
	r.close()
	var res2 := T.natural(mk, "mod605t2b")
	var nt: Dictionary = res2["extra"]["next"]
	if nf.has("target") and nt.has("target"):
		t.eq(nt["target"], nf["target"], "交谈与开战之后的下一场是同一场")
	(res2["run"] as Mod605Run).close()


static func frame_refusals(t: TestCase, root: Window) -> void:
	t.begin("非野兽（自然遭遇）与无对应牌：战前屏没有交谈按钮，流程入口硬交被拒、什么都不动")
	var mk := T.make_game(root)
	var nb := T.not_beast(mk, "mod605t3")
	t.check(String(nb["extra"]["target"].get("species", "beast")) != "beast", "起点旁的非野兽")
	t.check(not bool(nb["extra"]["window"]["button"]), "非野兽：没有按钮")
	_rows(t, nb["rows"], "非野兽")
	t.eq(String(_row(nb["rows"], "非野兽 · 流程入口硬交")["why"]), "not_beast", "原因：不是野兽")
	(nb["run"] as Mod605Run).close()
	var nc := T.no_card(mk, "mod605t4")
	t.check(not bool(nc["extra"]["window"]["button"]), "无对应牌：没有按钮")
	_rows(t, nc["rows"], "无对应牌")
	t.eq(String(_row(nc["rows"], "无对应牌 · 流程入口硬交")["why"]), "no_card", "原因：没拿牌")
	(nc["run"] as Mod605Run).close()


static func frame_built(t: TestCase, root: Window) -> void:
	t.begin("构造：按钮建好后改成首领 / 对手非野兽 / 待战清掉都被拒；点不在了先抽赠物再失败；之后正常交谈抽到下一件")
	var res := T.built(T.make_game(root), "mod605t5")
	var r: Mod605Run = res["run"]
	_rows(t, res["rows"], "构造")
	for st in ["构造 · 首领（按钮还在）", "构造 · 提交前对手换成非野兽", "构造 · 提交前待战清掉"]:
		var row := _row(res["rows"], st)
		t.check(bool(row["window"]["visible"]), "%s：按钮还看得见" % st)
		t.eq(String(row["judge"]["path"]), "refuse", "%s：提交时拒绝" % st)
	var gone := _row(res["rows"], "构造 · 提交前点不在了")
	t.eq(String(gone["judge"]["path"]), "roll_only", "点不在了：只抽")
	t.eq(int(gone["delta"]["gift_n"]), 1, "点不在了：赠物次数 +1")
	t.check((gone["gifts"] as Array).is_empty(), "点不在了：没给")
	var last := _row(res["rows"], "构造之后 · 正常交谈")
	t.eq(int(last["plan"]["predict"]["n"]), 1, "之后的交谈是第 1 次给")
	t.eq((last["gifts"] as Array).size(), 1, "之后正常给一件")
	r.close()


static func frame_empty_pool(t: TestCase, root: Window) -> void:
	t.begin("构造空池：按钮照出，按下照跳战、点用过，什么都没给，赠物次数照加")
	var res := T.empty_pool(T.make_game(root), "mod605t6")
	var r: Mod605Run = res["run"]
	t.check(bool(res["extra"]["window"]["button"]), "空池：按钮照出")
	_rows(t, res["rows"], "空池")
	var row := _row(res["rows"], "构造 · 空池交谈")
	t.eq(int(row["plan"]["predict"]["pool"]), 0, "池子是空的")
	t.eq(Mod605Run.count(row["heard"], "battle_skipped"), 1, "照跳战")
	t.check((row["gifts"] as Array).is_empty(), "没给")
	t.eq(int(row["delta"]["gift_n"]), 1, "赠物次数 +1")
	r.close()


static func frame_reopen(t: TestCase, root: Window) -> void:
	t.begin("关闭重开：等着开打收不起；存档读档回到战前屏、按钮还在，交谈给的与没重开时同一件")
	var mk := T.make_game(root)
	var res := T.reopen(mk, "mod605t7")
	var r: Mod605Run = res["run"]
	var ex: Dictionary = res["extra"]
	t.check(not bool(ex["hide"]), "叠层收不起")
	t.check(bool(ex["reopen"]["saved"]) and bool(ex["reopen"]["went"]), "存档、读档")
	t.eq(String(ex["reopen"]["screen"]), "prebattle", "读档停回战前屏")
	t.eq(ex["reopen"]["gift_n"][0], ex["reopen"]["gift_n"][1], "赠物次数存读一致")
	t.check(bool(ex["window2"]["button"]), "按钮还在")
	_rows(t, res["rows"], "重开")
	var row := _row(res["rows"], "读档重开 · 交谈")
	r.close()
	var base := T.natural(mk, "mod605t7b")
	var first := _row(base["rows"], "自然遭遇 · 交谈")
	if (row["gifts"] as Array).size() == 1 and (first["gifts"] as Array).size() == 1:
		t.eq(String(row["gifts"][0]["def"]), String(first["gifts"][0]["def"]), "重开前后给的是同一件")
	else:
		t.check(false, "两边都给了一件")
	(base["run"] as Mod605Run).close()

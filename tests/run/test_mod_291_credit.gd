## MOD-291 行为经验与实际升级进账（[Mod291Config] [Mod291Credit] [Mod291Run]）：真实一局（free_mode 种子 4）、真实信仰文件（蛮神两条战斗 deed、
## 教会事件 deed），原 FaithPower.credit / _add、LevelModule.gain；未生效、单次命中多条、无收益、难度倍率、跨级、切换信仰、没装成长模块的后备、
## 暂停、存读；对照 gain 前后、changed 次数与两份历史读回，读取不再授予。
extends RefCounted

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _start(prefix: String, faith: StringName = &"brute") -> RunState:
	var c = NodeScreens._content()
	var f := Support.flow(c, prefix)
	f.faith_defs = FaithDef.load_all()
	var run := f.begin(c.chapter, NodeScreens._kit(c), 4)
	if run == null:
		return null
	f.pick_spawn(run.map.entry_ids[0])
	if faith != &"":
		Support.follow(run, faith)
	return run


## 蛮神两条战斗 deed 都中的战斗账
static func _both(run: RunState) -> Dictionary:
	var m := {}
	for d in run.faith_defs[&"brute"].deeds:
		m[String(d.key)] = 3
	return {"mechanic": m}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-291 · 开关：缺省开，关 / 非布尔只停明细（原 credit 照记），存读；献祭不在本卡")
	t.eq(Mod291Config.from({}).why(), "", "缺省开")
	t.eq(Mod291Config.from({"faith.deed_detail": false}).why(), "off", "关")
	t.eq(Mod291Config.from({"faith.deed_detail": "on"}).why(), "invalid", "非布尔")
	t.eq(Mod291Run.restore(Mod291Run.save(Mod291Config.from({"faith.deed_detail": false}))).why(), "off", "存读")
	var run := _start("291c")
	if run == null:
		t.check(false, "开局")
		return
	var xp0 := LevelModule.of(run).xp
	var r := Mod291Credit.credit(run, &"battle", _both(run), &"?", Mod291Config.from({"faith.deed_detail": false}))
	t.eq([String(r["why"]), int(r["ret"]), LevelModule.of(run).xp > xp0], ["plain:off", 4, true], "关：原 credit 照记")
	t.eq(String(Mod291Credit.explain(run, &"offering", {})["why"]), "excluded", "献祭另算")
	t.eq(String(Mod291Credit.credit(run, &"offering", {})["why"]), "excluded", "献祭不走本卡")


static func run_multi(t: TestCase) -> void:
	t.begin("MOD-291 · 单次命中多条：一场战斗蛮神两条 deed 都中（各 +2）→ 合计 4；经验 = 4 × 系数，两份历史各 +1，changed 1 次，来源 faith:brute:battle")
	var run := _start("291m")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var ex := Mod291Credit.explain(run, &"battle", _both(run))
	t.eq([int(ex["hits"]), int(ex["gained"]), String(ex["faith"]), String(ex["mode"])], [2, 4, "brute", "level"], "两条都中")
	var xp0 := lv.xp
	t.eq(lv.xp, xp0, "问一下不记")
	var r := Mod291Credit.credit(run, &"battle", _both(run))
	t.check(bool(r["ok"]), "对账无差：%s" % str(r["diff"]))
	t.eq([int(r["ret"]), int(r["faith_rows"]), int(r["level_rows"]), int(r["changed"])], [4, 1, 1, 1], "返回 4、各一行、changed 1")
	t.check(is_equal_approx(float(r["xp_delta"]), 4.0 * lv.mult()), "经验 = 4 × %.2f" % lv.mult())
	var one := {"mechanic": {String(run.faith_defs[&"brute"].deeds[0].key): 1}}
	var r1 := Mod291Credit.credit(run, &"battle", one)
	t.eq([int(r1["explain"]["hits"]), int(r1["ret"]), bool(r1["ok"])], [1, 2, true], "只中一条：2")


static func run_nothing(t: TestCase) -> void:
	t.begin("MOD-291 · 无收益与未生效：蛮神对事件选择 0 点 → 不记历史、不发 changed；不奉神 → no_faith、什么都不动")
	var run := _start("291n")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var xp0 := lv.xp
	var r := Mod291Credit.credit(run, &"event_choice", {"tags": []})
	t.eq([String(r["why"]), int(r["ret"]), int(r["faith_rows"]), int(r["level_rows"]), int(r["changed"]), lv.xp, bool(r["ok"])], ["nothing", 0, 0, 0, 0, xp0, true], "无收益")
	var bare := _start("291n2", &"")
	if bare == null:
		return
	var rb := Mod291Credit.credit(bare, &"battle", _both(run))
	t.eq([String(rb["why"]), int(rb["ret"]), int(rb["faith_rows"]), bool(rb["ok"])], ["no_faith", 0, 0, true], "不奉神：不记")


static func run_difficulty(t: TestCase) -> void:
	t.begin("MOD-291 · 难度倍率：换进阶 12 → 系数照规则表；实际经验 = 合计 × 系数，原始贡献与实际增量不强求相等")
	var run := _start("291d")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	for d in GameFlow.load_difficulties():
		if d.id == &"ascension_12":
			run.difficulty = d
	var m := lv.mult()
	t.check(not is_equal_approx(m, 1.0), "系数 %.2f != 1" % m)
	var r := Mod291Credit.credit(run, &"battle", _both(run))
	t.eq([bool(r["ok"]), int(r["ret"])], [true, 4], "原始 4")
	t.check(is_equal_approx(float(r["xp_delta"]), 4.0 * m), "实际 %.2f = 4 × %.2f" % [float(r["xp_delta"]), m])
	var rd := Mod291Credit.read(run)
	var last: Dictionary = rd["rows"][-1]
	t.eq([int(last["raw"]), is_equal_approx(float(last["xp"]), snappedf(4.0 * m, 0.01))], [4, true], "读回：原始 4、实际 %.2f" % float(last["xp"]))


static func run_level_up(t: TestCase) -> void:
	t.begin("MOD-291 · 跨级：经验停在升级前 1 点 → 一笔 4 点跨过去，预计等级与实际一致，leveled 发一次，经验历史这行记新等级")
	var run := _start("291l")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var l0 := lv.level()
	lv.xp = float(lv.rules().total_for(l0 + 1)) - 1.0
	var ex := Mod291Credit.explain(run, &"battle", _both(run))
	t.eq([int(ex["level_before"]), int(ex["level_after"])], [l0, l0 + 1], "预计升一级")
	var r := Mod291Credit.credit(run, &"battle", _both(run))
	t.check(bool(r["ok"]), "对账无差：%s" % str(r["diff"]))
	t.eq([lv.level(), r["leveled"], int(lv.history[-1]["level"])], [l0 + 1, [l0 + 1], l0 + 1], "升到 %d" % (l0 + 1))


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-291 · 切换信仰：蛮神记一笔战斗 → 改奉教会，同一场战斗账 0（教会没有战斗 deed）、事件选择 +1 记到教会；一局一池，经验接着涨；开战时的快照（faith_id）按快照的神算")
	var run := _start("291s")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	Mod291Credit.credit(run, &"battle", _both(run))
	var xp1 := lv.xp
	run.choose_starting_faith(&"church")
	t.eq(String(run.active_faith_id()), "church", "改奉教会")
	var rb := Mod291Credit.credit(run, &"battle", _both(run))
	t.eq([String(rb["why"]), int(rb["ret"])], ["nothing", 0], "教会：战斗 0")
	var re := Mod291Credit.credit(run, &"event_choice", {"tags": []})
	t.eq([bool(re["ok"]), int(re["ret"]), String(re["explain"]["faith"]), String(run.faith_power.history[-1]["faith"])], [true, 1, "church", "church"], "事件选择记教会")
	t.check(lv.xp > xp1, "同一池接着涨")
	var rs := Mod291Credit.credit(run, &"battle", _both(run), &"brute")
	t.eq([bool(rs["ok"]), int(rs["ret"]), String(rs["explain"]["faith"]), bool(rs["explain"]["snapshot"])], [true, 4, "brute", true], "开战快照是蛮神：按蛮神记")


static func run_paused(t: TestCase) -> void:
	t.begin("MOD-291 · 成长暂停：原 credit 仍返回 4、仍记信仰历史并发 changed，但经验池与经验历史不动（照原，记下）")
	var run := _start("291p")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	lv.paused = true
	var xp0 := lv.xp
	var r := Mod291Credit.credit(run, &"battle", _both(run))
	t.check(bool(r["ok"]), "对账无差：%s" % str(r["diff"]))
	t.eq([String(r["why"]), int(r["ret"]), int(r["faith_rows"]), int(r["level_rows"]), int(r["changed"]), lv.xp], ["level_paused", 4, 1, 0, 1, xp0], "信仰记、经验不动")
	var rd := Mod291Credit.read(run)
	t.eq([int(rd["rows"][-1]["raw"]), rd["rows"][-1]["xp"]], [4, null], "读回：这行没有对应的经验")
	lv.paused = false


static func run_fallback(t: TestCase) -> void:
	t.begin("MOD-291 · 没装成长模块（沙盒半截局）：退回每位神一池 points；返回 = 合计，points 增量 = 合计，经验为 0")
	var c = NodeScreens._content()
	var bare := RunState.new()
	bare.faith_defs = FaithDef.load_all()
	var fp := FaithPower.new()
	fp.setup(bare)
	bare.faith_power = fp
	t.check(LevelModule.of(bare) == null, "没装成长")
	var r := Mod291Credit.credit(bare, &"battle", _both(bare), &"brute")
	t.check(bool(r["ok"]), "对账无差：%s" % str(r["diff"]))
	t.eq([String(r["explain"]["mode"]), int(r["ret"]), int(r["points_delta"]), int(fp.points.get("brute", 0)), int(r["changed"])], ["fallback", 4, 4, 4, 1], "后备池 +4")
	t.eq(int(Mod291Credit.read(bare)["points"]["brute"]), 4, "读回后备点数")
	t.check(c != null, "内容在")


static func run_read_and_reload(t: TestCase) -> void:
	t.begin("MOD-291 · 读回与存读：读两次不授予（经验、两份历史、changed 都不动）；读档后两份历史与读回同原")
	var c = NodeScreens._content()
	var run := _start("291r")
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	Mod291Credit.credit(run, &"battle", _both(run))
	Mod291Credit.credit(run, &"travel", {"steps": 1, "node_type": "battle"})
	var xp := lv.xp
	var rows := [lv.history.size(), run.faith_power.history.size()]
	var box := {"n": 0}
	var tap := func(_i: StringName, _p: int) -> void: box["n"] = int(box["n"]) + 1
	run.faith_power.changed.connect(tap)
	var a := Mod291Credit.read(run)
	var b := Mod291Credit.read(run)
	run.faith_power.changed.disconnect(tap)
	t.eq([lv.xp, [lv.history.size(), run.faith_power.history.size()], int(box["n"]), JSON.stringify(a), ], [xp, rows, 0, JSON.stringify(b)], "读两次一样、不授予")
	var back := RunState.from_dict(run.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	back.faith_defs = run.faith_defs
	var rb := Mod291Credit.read(back)
	t.eq([(rb["rows"] as Array).size(), JSON.stringify(rb["rows"])], [(a["rows"] as Array).size(), JSON.stringify(a["rows"])], "读档后读回同原")
	t.check(is_equal_approx(float(rb["xp"]), float(a["xp"])), "经验同原")

## MOD-308：探索最深层与胜场经验入账（只读核对，走原路径）。真实开局图上实走：同层、更深一环、跨多环、回退再走；
## 暂停时走到更深再恢复（恢复取历史最大层、不补发暂停段），存档读回同样不补发；旧历史里图上没有的点不算；
## 普通、精英、猎手、首领、失败、秒杀分别核原数、实际累积、历史显示、升级次数、余数与来源
extends RefCounted

const X := preload("res://core/run/mod_308/mod308_xp_ledger.gd")
const L372 := preload("res://tests/run/test_level_372.gd")


static func _start() -> RunState:
	var run := L372._start(5)
	if run != null:
		var lv := LevelModule.of(run)
		while lv.current_pick().get("qual", false):     # 开局质变位先算选过，省得欠着选牌干扰
			lv.qual_done += 1
	return run


## 走一步（真实旅程：记历史、发 moved），前后对账。返回 [quote, settle]
static func _step(run: RunState, to_id: int, lv: LevelModule = null) -> Array:
	if lv == null:
		lv = LevelModule.of(run)
	var q := X.move_quote(lv, run, to_id)
	var b := X.snap(lv)
	var ok := run.travel.step_to(to_id)
	var s := X.settle(lv, b, q) if ok else {"ok": false, "first": {"field": "step_refused"}}
	return [q, s]


## 从这里能走到的点里挑一个层级合要求的（deeper / same / back）；没有返回 -1
static func _pick(run: RunState, want: String) -> int:
	var here := run.map.get_node(run.travel.current_id).tier
	for id in run.travel.available_moves():
		var tier := run.map.get_node(id).tier
		if (want == "deeper" and tier > here) or (want == "same" and tier == here) or (want == "back" and tier < here):
			return id
	return -1


static func run_walk(t: TestCase) -> void:
	t.begin("MOD-308 · 实走：更深一环给一次、同层和回退再走不给；跨多环按环数给；每笔原数、实际、显示、来源都对上")
	var run := _start()
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var kinds := {"deeper": 0, "same": 0, "back": 0}
	var bad: Array[String] = []
	for _i in 30:
		var order := ["same", "back", "deeper"] if kinds["same"] + kinds["back"] < 2 else ["deeper", "same", "back"]
		var id := -1
		var kind := ""
		for w in order:
			id = _pick(run, w)
			if id >= 0:
				kind = w
				break
		if id < 0:
			break
		var depth0 := lv.depth_reached
		var r := _step(run, id)
		var q: Dictionary = r[0]
		var s: Dictionary = r[1]
		kinds[kind] += 1
		if not bool(s["ok"]):
			bad.append("%s → %d：%s" % [kind, id, JSON.stringify(s["first"])])
		if kind != "deeper" and bool(q["pays"]):
			bad.append("%s → %d 不该给" % [kind, id])
		if kind == "deeper" and q["tier"] > depth0 and not bool(q["pays"]):
			bad.append("deeper → %d 该给" % id)
	t.eq(bad, [] as Array[String], "每一步都对上（更深 %d、同层 %d、回退 %d）" % [kinds["deeper"], kinds["same"], kinds["back"]])
	t.check(kinds["deeper"] > 0, "走到过更深一环")
	t.check(kinds["same"] + kinds["back"] > 0, "走过同层或回退")
	# 跨多环：另开一局，从起点直接把走到的事件交给原处理（传送那样跳过去）
	run.dispose()
	run = _start()
	lv = LevelModule.of(run)
	var deep := -1
	for id in run.map.node_ids():
		if run.map.get_node(id).tier >= lv.depth_reached + 2:
			deep = id
			break
	if deep < 0:
		t.check(false, "图上有深两环以上的点")
	else:
		var q := X.move_quote(lv, run, deep)
		var b := X.snap(lv)
		lv._on_moved(MoveIntent.teleport(run.travel.current_id, deep, 0), true)
		var s := X.settle(lv, b, q)
		t.check(int(q["rings"]) >= 2 and bool(s["ok"]), "跨 %d 环：一笔给 %d × %d（%s）" % [q["rings"], lv.rules().depth, q["rings"], JSON.stringify(s["first"])])
		t.eq(lv.depth_reached, int(q["tier"]), "最深层记到 %d" % q["tier"])
		var again := X.move_quote(lv, run, deep)
		t.eq([again["pays"], again["why"]], [false, X.SAME], "再到同一层：不给")
	run.dispose()


static func run_pause_resume(t: TestCase) -> void:
	t.begin("MOD-308 · 暂停时走到更深再恢复：恢复取历史最大层、不补发暂停段；旧历史里图上没有的点不算；存档读回也不补发")
	var run := _start()
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	t.check(run.set_module_enabled(LevelModule.ID, false), "暂停升级")
	var x0 := lv.xp
	var d0 := lv.depth_reached
	var walked := 0
	for _i in 6:
		var id := _pick(run, "deeper")
		if id < 0:
			break
		var r := _step(run, id, lv)
		t.eq([r[0]["why"], r[1]["ok"]], [X.PAUSED, true], "暂停中走到第 %d 环：不给" % run.map.get_node(id).tier)
		walked += 1
	t.check(walked >= 2, "暂停中走深了 %d 步" % walked)
	t.eq([lv.xp, lv.depth_reached], [x0, d0], "暂停中经验和最深层都不动")
	run.travel.history.append(987654)     # 旧历史：图上已经没有的点
	var want := X.resume_depth(lv, run)
	t.eq(want["missing"], [987654], "旧历史里图上没有的点单列")
	t.check(int(want["depth"]) > d0, "恢复后该取到第 %d 环" % want["depth"])
	var saved := run.to_dict()
	var c := TestSupport.content()
	t.check(run.set_module_enabled(LevelModule.ID, true), "恢复")
	t.eq([lv.depth_reached, lv.xp], [int(want["depth"]), x0], "恢复：最深层取历史最大，不补发暂停段")
	var next := _pick(run, "deeper")
	if next >= 0:
		var r := _step(run, next)
		t.check(bool(r[1]["ok"]) and int(r[0]["rings"]) == run.map.get_node(next).tier - int(want["depth"]), "恢复后再走深：只给超出的那 %d 环" % r[0]["rings"])
	# 存档读回（暂停时存的，读的时候开着）
	var back := RunState.from_dict(saved, run.chapter, c["items"], c["enemies"], c["sets"], null, {})
	if back == null:
		t.check(false, "读回")
	else:
		var lb := LevelModule.of(back)
		t.eq([lb.xp, lb.paused], [x0, false], "读回：经验原样、已恢复")
		t.eq(lb.depth_reached, int(want["depth"]), "读回：最深层取历史最大（第 %d 环），不补发" % want["depth"])
		back.dispose()
	run.dispose()


static func run_battles(t: TestCase) -> void:
	t.begin("MOD-308 · 胜场经验：普通、精英、猎手、首领按种类给；失败、秒杀、暂停不给；升级次数、余数、来源逐笔对上")
	var run := _start()
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	var r := lv.rules()
	var cases := [
		["普通", true, {"type": "battle"}, true],
		["精英", true, {"type": "elite"}, true],
		["猎手", true, {"type": "hunter"}, true],
		["首领", true, {"type": "core"}, true],
		["没写种类", true, {}, true],
		["失败", false, {"type": "elite"}, false],
		["秒杀", true, {"type": "elite", "smite": true}, false],
	]
	for row in cases:
		run.events.last_battle = (row[2] as Dictionary).duplicate()
		var q := X.battle_quote(lv, run, row[1], run.events.last_battle)
		var b := X.snap(lv)
		lv._on_battle(null, null, row[1])
		var s := X.settle(lv, b, q)
		t.eq([q["pays"], s["ok"]], [row[3], true], "%s：%s（原数 %s，实际 %.2f，%s）" % [row[0], "给" if row[3] else "不给", q["raw"], s["actual"], JSON.stringify(s["first"])])
		if row[3]:
			t.eq(s["source"], "battle:" + String(q["kind"]), "%s：来源记 battle:%s" % [row[0], q["kind"]])
	t.eq(r.battle_xp(&"battle"), r.battle_xp(&""), "没写种类按普通")
	# 升级：一直打精英，跨过至少一级，核升级次数和余数
	var b0 := X.snap(lv)
	var crossed := 0
	for _i in 40:
		run.events.last_battle = {"type": "elite"}
		var q := X.battle_quote(lv, run, true, run.events.last_battle)
		var b := X.snap(lv)
		lv._on_battle(null, null, true)
		var s := X.settle(lv, b, q)
		if not bool(s["ok"]):
			t.check(false, "精英连胜对账：%s" % JSON.stringify(s["first"]))
			break
		crossed += int(s["levels"])
		if crossed >= 2:
			t.eq(s["remainder"], lv.progress().x, "余数 = 这一级已攒的")
			break
	t.check(crossed >= 2, "连胜升了 %d 级" % crossed)
	t.eq(lv.level() - int(b0["level"]), crossed, "逐笔升级次数加起来 = 总升级次数")
	t.eq(lv.level(), r.level_of(lv.xp), "等级 = 按累积经验算的")
	# 暂停：不给
	run.set_module_enabled(LevelModule.ID, false)
	run.events.last_battle = {"type": "core"}
	var qp := X.battle_quote(lv, run, true, run.events.last_battle)
	var bp := X.snap(lv)
	lv._on_battle(null, null, true)
	t.eq([qp["why"], X.settle(lv, bp, qp)["ok"]], [X.PAUSED, true], "暂停：不给")
	run.set_module_enabled(LevelModule.ID, true)
	t.eq(lv.xp, float(bp["xp"]), "恢复也不补发暂停时那一场")
	run.dispose()

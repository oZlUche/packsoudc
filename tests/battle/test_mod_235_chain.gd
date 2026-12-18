## MOD-235 调用型道具的目标和实际出手链（[Mod235Config] [Mod235Chain] [Mod235Run]），走原入口：
## 棋盘 → BattleCompiler.compile（resolve_calls）→ BattleSim.run_context（RuleEngine.call_linked 写 calls）。
## 换位前后同种子、左空格、目标不参战、同次两个调用效果、连带触发、附魔父事件；核双方 UID、父事件、根事件、实际次数与资源差；
## 关来源查询不影响战斗；读回账本不重复出手。
extends RefCounted

const P := preload("res://tests/battle/test_p04_call.gd")


static func _battle(defs: Array, sec: float = 3.05, stamina: float = -1.0, setup: Callable = Callable()) -> Dictionary:
	var r := P._row(defs)
	if setup.is_valid():
		setup.call(r)
	var ctx := P._ctx(r["board"])
	if stamina >= 0.0:
		P._put(ctx, BattleStats.RES_STAMINA, stamina)
	var inp := CompileInput.new()
	inp.baseline = P._baseline()
	var spec := BattleCompiler.compile(r["board"], inp)
	P._run(ctx, sec)
	return {"board": r["board"], "uids": r["uids"], "ctx": ctx, "spec": spec, "plan": Mod235Chain.plan(r["board"], spec),
		"led": Mod235Chain.ledger(ctx)}


static func _classes(led: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for r in led["rows"]:
		out.append(String(r["class"]) + (":" + String(r["reason"]) if String(r["reason"]) != "" else ""))
	return out


static func run_config(t: TestCase) -> void:
	t.begin("MOD-235 · 开关：缺省开，关 / 非布尔只停来源查询，未知键留着，存读")
	t.eq(Mod235Config.from({}).why(), "", "缺省开")
	t.eq(Mod235Config.from({"call.source": false}).why(), "off", "关")
	t.eq(Mod235Config.from({"call.source": 1}).why(), "invalid", "非布尔")
	t.eq(Mod235Config.from({"a.b": 1}).unknown, {"a.b": 1}, "未知键留")
	var run := Mod235Run.new()
	run.cfg = Mod235Config.from({"call.source": false})
	t.eq(Mod235Run.restore(run.save()).cfg.why(), "off", "开关存读")
	t.eq(Mod235Run.restore({}).cfg.why(), "", "旧档：开")
	t.eq(Mod235Run.restore({"mod235": "x"}).book, {}, "坏块：空账")


static func run_pair(t: TestCase) -> void:
	t.begin("MOD-235 · 基本配对：驱动右、被调左；计划 = 原编译；3 秒 3 次主动 3 次被调，父事件 = 驱动那一下，根同")
	var b := _battle([P._callee([P._stamina(2.0)]), P._driver()], 3.05, 20.0)
	var left: int = b["uids"][0]
	var right: int = b["uids"][1]
	t.eq(b["plan"], [{"driver": right, "callee": left, "left": left, "target": Mod235Chain.T_TARGET, "stopped": true}], "计划：右调左，左停自主")
	var led: Dictionary = b["led"]
	t.eq(_classes(led), ["called", "called", "called"] as Array[String], "三次都被调")
	var s := Mod235Chain.summary(led)
	t.eq(int(s[right].get("auto", 0)), 3, "驱动主动 3 下")
	t.eq(int(s[right]["drive"]), 3, "3 下都驱动成功")
	t.eq(int(s[left].get("call", 0)), 3, "被调 3 下")
	t.eq(int(s[left].get("auto", 0)), 0, "被调件没自己出手")
	t.eq(StatMath.to_int(int(s[left]["spent"].get("stamina", 0))), 6, "资源差：被调扣耐力 3 × 2 = 6")
	t.eq(P._cur(b["ctx"]), 14, "实际耐力 20 → 14")
	for f in led["fires"]:
		if String(f["kind"]) != "call":
			continue
		t.eq(int(f["parent_uid"]), right, "被调出手的父事件是驱动")
		var row: Dictionary = {}
		for r in led["rows"]:
			if int(r["fire"]) == int(f["seq"]):
				row = r
		t.eq(int(row.get("parent", -2)), int(f["parent"]), "账行父事件 = 出手父事件")
		t.eq(int(row.get("root", -2)), int(f["root"]), "账行根 = 出手根")
		t.eq(int(f["root"]), int(f["parent"]), "根就是驱动那一下自主")
		t.eq([int(row["driver"]), int(row["callee"])], [right, left], "双方 UID")


static func run_swap(t: TestCase) -> void:
	t.begin("MOD-235 · 换位前后同种子：驱动换到左边 → 左空格无目标，原被调件恢复自主（3 秒 6 下）；记 no_target")
	var before := _battle([P._callee(), P._driver()])
	var after := _battle([P._driver(), P._callee()])
	var d: int = after["uids"][0]
	var c: int = after["uids"][1]
	t.eq(after["plan"], [{"driver": d, "callee": 0, "left": 0, "target": Mod235Chain.T_LEFT_EMPTY, "stopped": false}], "换位后：左空格")
	t.eq(_classes(after["led"]), ["no_target:no_callee", "no_target:no_callee", "no_target:no_callee"] as Array[String], "3 次都无目标")
	var s := Mod235Chain.summary(after["led"])
	t.eq(int(s[d]["no_target"]), 3, "驱动记无目标 3")
	t.eq(int(s[c].get("auto", 0)), 6, "原被调件自主 6 下")
	t.eq(int(s[c].get("call", 0)), 0, "没被调")
	var sb := Mod235Chain.summary(before["led"])
	t.eq(int(sb[before["uids"][0]].get("call", 0)) + int(sb[before["uids"][0]].get("auto", 0)), 3, "换位前：被调件共出手 3 下")
	t.eq(after["ctx"].seed_value(), before["ctx"].seed_value(), "同种子")


static func run_benched(t: TestCase) -> void:
	t.begin("MOD-235 · 目标不参战：左边标不参战 → 计划 left_out、调用 no_callee、左边不出手")
	var b := _battle([P._callee(), P._driver()], 3.05, -1.0, func(r: Dictionary) -> void:
		((r["board"] as GridInventory).get_item(r["uids"][0]) as ItemInstance).set_benched(true))
	var left: int = b["uids"][0]
	var right: int = b["uids"][1]
	t.eq(b["plan"], [{"driver": right, "callee": 0, "left": left, "target": Mod235Chain.T_LEFT_OUT, "stopped": false}], "计划：左边不参战")
	t.eq(_classes(b["led"]), ["no_target:no_callee", "no_target:no_callee", "no_target:no_callee"] as Array[String], "无目标")
	t.eq(P._count(P._fires(b["ctx"]), left), 0, "左边不出手")


static func run_double(t: TestCase) -> void:
	t.begin("MOD-235 · 同次两个调用效果：每下只调一次，第二个记拒绝 already_called，父事件相同")
	var twice := P._def(P.DRIVER, [P._rule(OnSchedule.new(), 1.0, [CallItem.new(), CallItem.new()])])
	var b := _battle([P._callee(), twice])
	t.eq(_classes(b["led"]), ["called", "refused:already_called", "called", "refused:already_called", "called", "refused:already_called"] as Array[String], "成对")
	var rows: Array = b["led"]["rows"]
	for i in range(0, rows.size(), 2):
		t.eq(int(rows[i]["parent"]), int(rows[i + 1]["parent"]), "第 %d 下：两条同一父事件" % (i >> 1))
	var s := Mod235Chain.summary(b["led"])
	t.eq(int(s[b["uids"][0]].get("call", 0)), 3, "实际被调 3 下（不是 6）")
	t.eq(int(s[b["uids"][1]]["refused"].get("already_called", 0)), 3, "拒绝 3")


static func run_chain(t: TestCase) -> void:
	t.begin("MOD-235 · 连带触发：连带来的驱动不能调用（not_auto）；听同侧出手的件同一串只响应一次（父 = 驱动那一下），被调出手同根")
	var heard := OnItemFired.new()
	heard.same_side = true
	var chained_driver := P._def(P.DRIVER, [P._rule(heard, 0.0, [CallItem.new()])])
	var starter := P._def(&"p04_starter", [P._rule(OnSchedule.new(), 1.0, [P._hit()])])
	var b := _battle([P._callee(), chained_driver, starter], 1.05)
	for r in b["led"]["rows"]:
		t.eq(String(r["class"]) + ":" + String(r["reason"]), "refused:not_auto", "连带驱动：拒绝 not_auto（%s）" % r["kind"])
	t.eq(P._count(P._fires(b["ctx"]), b["uids"][0]), 0, "被调件没出手")
	# 被调出手连带：左二 = 听同侧出手的件（不是驱动），放在最右
	var echo := OnItemFired.new()
	echo.same_side = true
	var listener := P._def(&"p04_listener", [P._rule(echo, 0.0, [P._hit()])])
	var b2 := _battle([P._callee(), P._driver(), listener], 1.05)
	var led: Dictionary = b2["led"]
	var call_seq := -1
	var drive_seq := -1
	for f in led["fires"]:
		if String(f["kind"]) == "call":
			call_seq = int(f["seq"])
			drive_seq = int(f["root"])
	t.check(call_seq >= 0, "有一次被调出手")
	# 原 292：同一串里一件只连带出手一次。驱动自主与被调出手同属一串，听同侧出手的件只响应一次（听到的是驱动那一下）
	var heard_n := 0
	for f in led["fires"]:
		if int(f["uid"]) == int(b2["uids"][2]):
			heard_n += 1
			t.eq(String(f["kind"]), "chain", "连带类")
			t.eq(int(f["root"]), drive_seq, "根 = 驱动那一下自主")
			t.eq(int(f["parent"]), drive_seq, "父事件 = 驱动那一下（不是被调那一下）")
	t.eq(heard_n, 1, "同一串只连带 1 次（被调出手不再连带它）")
	for f in led["fires"]:
		if int(f["seq"]) == call_seq:
			t.eq(int(f["root"]), drive_seq, "被调出手与连带同一个根")
	t.eq(_classes(led), ["called"] as Array[String], "账行只有那次调用，连带出手不进调用账")


static func run_enchant(t: TestCase) -> void:
	t.begin("MOD-235 · 附魔父事件：宿主自主出手后挂的附魔类调用被拒 not_auto，父事件 = 宿主那一下自主，零扣费")
	var own := OnItemFired.new()
	own.self_only = true
	var host := P._def(P.DRIVER, [P._rule(OnSchedule.new(), 1.0, [P._hit()]), P._rule(own, 0.0, [CallItem.new()])])
	var b := _battle([P._callee([P._stamina(10.0)]), host], 1.05, 20.0)
	var led: Dictionary = b["led"]
	var auto_seq := -1
	for f in led["fires"]:
		if String(f["kind"]) == "auto" and int(f["uid"]) == int(b["uids"][1]):
			auto_seq = int(f["seq"])
	t.eq(_classes(led), ["refused:not_auto"] as Array[String], "拒绝 not_auto")
	var row: Dictionary = led["rows"][0] if not (led["rows"] as Array).is_empty() else {}
	t.eq(String(row.get("kind", "")), "enchant", "发动类型 enchant")
	t.eq(int(row.get("parent", -2)), auto_seq, "父事件 = 宿主自主")
	t.eq(int(row.get("root", -2)), auto_seq, "根 = 宿主自主")
	t.eq(row.get("spent", {}), {}, "零扣费")
	t.eq(P._cur(b["ctx"]), 20, "耐力不动")


static func run_cost(t: TestCase) -> void:
	t.begin("MOD-235 · 资源不够：被调拒绝 cost，零扣；实际次数与资源差按账")
	var b := _battle([P._callee([P._stamina(8.0)]), P._driver()], 3.05, 20.0)
	t.eq(_classes(b["led"]), ["called", "called", "refused:cost"] as Array[String], "20 耐力：两次够，第三次不够")
	var s := Mod235Chain.summary(b["led"])
	t.eq(StatMath.to_int(int(s[b["uids"][0]]["spent"].get("stamina", 0))), 16, "扣 16")
	t.eq(P._cur(b["ctx"]), 4, "剩 4")
	t.eq(int(s[b["uids"][1]]["refused"].get("cost", 0)), 1, "拒绝 1")


static func run_book(t: TestCase) -> void:
	t.begin("MOD-235 · 账本：同编号只记一次；存读（JSON）后再记同编号返回旧账，不重跑；关来源查询不记、战斗照旧")
	var b := _battle([P._callee(), P._driver()])
	var run := Mod235Run.new()
	var led := run.record("run1@node3#1", b["ctx"])
	t.eq((led["rows"] as Array).size(), 3, "记 3 行")
	var again := run.record("run1@node3#1", P._ctx(P._row([P._driver()])["board"]))
	t.eq(again, led, "同编号：原样返回（不拿新战斗重算）")
	var text := JSON.stringify(run.save())
	var back := Mod235Run.restore(JSON.parse_string(text))
	t.check(back.book.has("run1@node3#1"), "读回有这场")
	var replay := back.record("run1@node3#1", b["ctx"])
	t.eq((replay["rows"] as Array).size(), 3, "读回后同编号：仍 3 行，不重复出手")
	t.eq(back.book.size(), 1, "账本一场")
	var off := Mod235Run.new()
	off.cfg = Mod235Config.from({"call.source": false})
	var b2 := _battle([P._callee(), P._driver()])
	t.eq(off.record("x", b2["ctx"]), {}, "关：不记")
	t.eq(off.book, {}, "关：账本空")
	t.eq(P._count(P._fires(b2["ctx"]), b2["uids"][0], "call"), 3, "关：战斗照旧被调 3 下")
	var bad := Mod235Run.new()
	bad.cfg = Mod235Config.from({"call.source": "no"})
	t.eq(bad.record("x", b2["ctx"]), {}, "非布尔：不记")
	# 编译读回：棋盘存读后计划一致
	var g: GridInventory = b["board"]
	var db := ItemDatabase.new()
	for raw in g.items():
		db.register((raw as ItemInstance).def)
	var g2 := GridInventory.from_dict(g.to_dict(), db)
	if g2 != null:
		var inp := CompileInput.new()
		inp.baseline = P._baseline()
		t.eq(Mod235Chain.plan(g2, BattleCompiler.compile(g2, inp)), b["plan"], "棋盘读回：计划一致")

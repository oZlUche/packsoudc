## MOD-453：同刻定时规则的顺序与失效条目；原推进逐刻照跑，和按（时刻, 次序键）的独立排序对照
extends RefCounted

const X := preload("res://core/run/mod_453/mod453_sched.gd")
const ONE := StatMath.ONE


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod453Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod453Config.from({"combat.schedule_retire_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod453Config.from({"combat.schedule_retire_detail": 1})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod453Config.from({"combat.schedule_retire_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod453Run.restore(JSON.parse_string(JSON.stringify(Mod453Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("双方同刻、提前净化、恰在到期、同 ID 重挂、次序键重号：出手序列、付费与伤害对照")
	var res := X.run_all()
	var rows: Array = res["rows"]
	for r: Dictionary in rows:
		t.check(bool(r["ok"]), "%s：got %s want %s paid %s/%s hits %s" % [r["name"], r["got"], r["want"], r["paid"], r["want_paid"], r["hits"]])
	var both: Dictionary = rows[0]
	t.check(bool(both["exact"]), "双方同刻：次序键各不同，序列逐条一致")
	t.eq((both["got"] as Array).slice(0, 4).map(func(x: Array) -> int: return int(x[1])), [0, 0, 1, 1], "同刻先 0 方后 1 方")
	var cut: Dictionary = rows[1]
	t.eq((cut["got"] as Array).filter(func(x: Array) -> bool: return x[2] == "mod453_x").size(), 0, "提前净化：旧条目不出手")
	t.eq(cut["paid"], [6, 0], "提前净化：只付了道具 6 次")
	t.eq(cut["heap_at_cut"], 2, "提前净化：净化那一刻旧条目还在堆里")
	t.eq(cut["heap"], 1, "提前净化：弹出丢弃后不再入堆")
	t.eq((rows[2]["got"] as Array).filter(func(x: Array) -> bool: return x[2] == "mod453_y").size(), 0, "时长 = 冷却：先到期，不出手")
	t.eq((rows[3]["got"] as Array).filter(func(x: Array) -> bool: return x[2] == "mod453_y").size(), 1, "时长多一个最小单位：1 秒那下照出手")
	t.eq((rows[2]["got"] as Array).filter(func(x: Array) -> bool: return x[0] == ONE).size(), 1, "同刻道具规则恰在到期时刻照出手")
	var re: Dictionary = rows[4]
	var xs: Array = (re["got"] as Array).filter(func(x: Array) -> bool: return x[2] == "mod453_x").map(func(x: Array) -> int: return int(x[0]))
	t.eq(xs, [int(1.5 * ONE), int(2.5 * ONE)], "重挂：只有新实例按自己的时刻出手")
	t.eq(re["old_ready"], ONE, "重挂：旧实例就绪时刻停在 1 秒，没再推进")
	var ro: Dictionary = rows[5]
	t.check(bool(ro["dup"]), "次序键重号：解除 X 后挂的 Z 与在场的 Y 同号 %s" % [ro["orders"]])
	t.check(int(ro["ties"]) > 0, "次序键重号：同刻同键并列")


static func run_heap(t: TestCase) -> void:
	t.begin("改变入堆次序与空堆")
	var res := X.run_all()
	var p: Dictionary = res["push"]
	t.check(bool(p["ok"]), "四条键各不同：24 种入堆次序弹出相同 %s" % [p["distinct"]])
	t.check(int(p["tie_distinct"]) >= 2, "同时刻同键：弹出次序随入堆次序变（%d 种）" % int(p["tie_distinct"]))
	var e: Dictionary = res["empty"]
	t.check(bool(e["ok"]), "空堆：%s" % [e])

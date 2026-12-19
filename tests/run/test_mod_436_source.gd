## MOD-436：按层效果的取值来源与优先级；构造矩阵按结果反推采用的量，实战组合与真实反应
extends RefCounted

const X := preload("res://core/run/mod_436/mod436_source.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod436Config.from({})).has("probes"), "缺省开")
	t.eq(String(X.look(Mod436Config.from({"combat.source_stacks_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod436Config.from({"combat.source_stacks_detail": "y"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod436Config.from({"combat.source_stacks_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod436Run.restore(JSON.parse_string(JSON.stringify(Mod436Run.save(c)))).why(), "off", "存读回")


static func run_probes(t: TestCase) -> void:
	t.begin("构造矩阵：反应 > 状态层 > 施加增量 > 缺省；四种按层效果连续两次都按同一个量")
	var rows := X.run_probes()
	for r: Dictionary in rows:
		t.check(bool(r["ok"]), "%s：期望 %s，两次结果 %s" % [r["name"], r["want"], r["rows"]])
		t.eq(r["fresh_reaction"], 0, "%s：新上下文反应量为 0" % r["name"])
	var by := {}
	for r: Dictionary in rows:
		by[r["name"]] = r
	t.eq(by["全部候选，反应正（只能构造）"]["used"], X.R_VAL, "反应正优先")
	t.eq(by["反应正，无状态无事件（真实反应的上下文）"]["used"], X.R_VAL, "真实反应的上下文取反应量")
	t.eq(by["反应零，状态来源 + 施加事件"]["used"], X.B_VAL, "反应 0 落到状态层，压过增量")
	t.eq(by["反应负（只能构造）"]["used"], X.B_VAL, "反应负同 0")
	t.eq(by["状态来源 0 层（只能构造）"]["used"], 0, "状态 0 层原样取 0（不兜底 1）")
	t.eq(by["道具来源 + 施加事件"]["used"], X.D_VAL, "道具来源取增量")
	t.eq(by["道具来源 + 施加事件缺增量（只能构造）"]["used"], 1, "缺增量 = 1")
	t.eq(by["道具来源 + 施加事件增量 0（只能构造）"]["used"], 1, "增量 0 → 1")
	t.eq(by["道具来源 + 施加事件增量负（只能构造）"]["used"], 1, "增量负 → 1")
	t.eq(by["道具来源 + 非施加事件带增量"]["used"], 1, "非施加事件不读增量")
	t.eq(by["道具来源，无事件（缺省）"]["used"], 1, "缺省 1")
	t.eq(by["全部候选，反应正（只能构造）"]["kept_reaction"], X.R_VAL, "同一上下文两次执行反应量仍在（宿主每次新建上下文）")


static func run_fights(t: TestCase) -> void:
	t.begin("实战组合：状态规则取层、施加触发取增量、状态规则听施加仍取状态层、普通规则取 1")
	for k in ["buff_rule", "delta_rule", "buff_hears_event", "plain"]:
		var f := X.fight(k)
		t.check(bool(f["ok"]), "%s：每下 %d，实得 %s" % [k, f["want"], f["hits"]])


static func run_reaction(t: TestCase) -> void:
	t.begin("真实反应（不改配方）：反应量 = min(已有, 新来)，按层伤害 = amount × N；同场普通规则仍取 1，上下文不留反应量")
	var r := X.reaction_fight(&"bleed", &"fire", 4, 6)
	t.check(not r.has("skipped"), "找到印与反应：%s" % r)
	t.check(bool(r.get("ok", false)), "反应：%s" % r)
	var r2 := X.reaction_fight(&"poison", &"fire", 6, 2)
	t.check(bool(r2.get("ok", false)), "已有多于新来：%s" % r2)
	for pair in [[&"bleed", &"ice"], [&"poison", &"ice"], [&"bleed", &"poison"], [&"poison", &"lightning"]]:
		var r3 := X.reaction_fight(pair[0], pair[1], 3, 5)
		t.check(r3.has("skipped") or bool(r3.get("ok", false)), "%s + %s：%s" % [pair[0], pair[1], r3])

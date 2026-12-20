## MOD-624：配额补缺的证人（手摆小图 + 暴力全列举交叉验证；生成器上的取样在工具里）
extends RefCounted


static func _judge(name_: String) -> Dictionary:
	var c := Mod624Cases.build(name_)
	return Mod624Witness.judge(c["typer"], 1, c["types"])


static func run_kinds(t: TestCase) -> void:
	var want := {
		"只换顺序": "原样有合法序列",
		"占比单独受限": "单独受限（路线最低占比）",
		"必须型单独受限": "单独受限（必须型保护）",
		"叠加受限": "叠加受限",
		"放宽也无解": "放宽两样也无解",
		"原补缺会卡住": "单独受限（必须型保护）",
	}
	for n in want:
		t.eq(String(_judge(n)["kind"]), String(want[n]), "%s 的分类" % n)


static func run_brute_agrees(t: TestCase) -> void:
	for n in Mod624Cases.names():
		for v in Mod624Witness.VARIANTS:
			var c := Mod624Cases.build(n)
			var typ: Mod624Typer = c["typer"]
			Mod624Witness.set_variant(typ, v)
			var seq_b := Mod624Cases.brute_sequence(typ, 1, 6)
			var end_b := Mod624Cases.brute_terminal(typ, 1)
			var s := Mod624Witness.sequence(typ, 1)
			var f := Mod624Witness.terminal(typ, 1)
			t.eq(String(s["status"]) == Mod624Witness.FOUND, seq_b, "%s·%s 序列与暴力一致" % [n, v])
			t.eq(String(f["status"]) == Mod624Witness.FOUND, end_b, "%s·%s 终态与暴力一致" % [n, v])


static func run_search_leaves_graph(t: TestCase) -> void:
	var c := Mod624Cases.build("叠加受限")
	var typ: Mod624Typer = c["typer"]
	var before := Mod624Witness._state_key(typ, 1)
	Mod624Witness.judge(typ, 1, c["types"])
	t.eq(Mod624Witness._state_key(typ, 1), before, "四种做法搜完图原样")
	t.check(not typ.relax_share and not typ.relax_mandatory, "开关回到原样")


static func run_sequence_replays(t: TestCase) -> void:
	for n in ["只换顺序", "叠加受限"]:
		var c := Mod624Cases.build(n)
		var typ: Mod624Typer = c["typer"]
		var v := "原样" if n == "只换顺序" else "都放宽"
		Mod624Witness.set_variant(typ, v)
		var s := Mod624Witness.sequence(typ, 1)
		var ok := true
		for st in s["seq"]:
			ok = ok and typ.can(int(st[0]), StringName(st[1]))
			typ.put(int(st[0]), StringName(st[1]))
		t.check(ok and Mod624Witness.quota_met(typ, 1), "%s：给出的序列逐步过 _can_become 并补齐" % n)


static func run_order_fill(t: TestCase) -> void:
	var r := Mod624Cases.fill_rate("只换顺序", 60)
	t.check(int(r["ok"]) > 0 and int(r["stall"]) > 0, "同一张图，原补缺有的种子成、有的先挑中间就卡住（%s）" % str(r))
	t.eq(int(r["short"]), 0, "这一例挑错了不是缺、是卡住（候选只剩中间那个精英自己）")
	var s := Mod624Cases.fill_rate("原补缺会卡住", 5)
	t.eq(int(s["stall"]), 5, "候选只剩同型点：每个种子都卡住")


static func run_fill_matches_original(t: TestCase) -> void:
	# 不卡住的例子：副本补缺与原 _enforce_quota 改的点、随机状态都一样
	for n in ["只换顺序", "占比单独受限", "必须型单独受限", "叠加受限"]:
		for sd in [1, 2, 3, 7]:
			var a := Mod624Cases.build(n, sd)
			var b := Mod624Cases.build(n, sd)
			var ta: Mod624Typer = a["typer"]
			var tb: Mod624Typer = b["typer"]
			ta.quota_steps()
			if ta.stalled:
				continue
			tb.call("_enforce_quota_original")
			t.eq(Mod624Witness._state_key(ta, 1), Mod624Witness._state_key(tb, 1), "%s 种子 %d：类型相同" % [n, sd])
			t.eq(ta._rng.state, tb._rng.state, "%s 种子 %d：随机状态相同" % [n, sd])


static func run_blockers(t: TestCase) -> void:
	var b := _judge("占比单独受限")["blockers"] as Dictionary
	t.eq(int((b["elite"] as Dictionary).get("路线最低占比", 0)), 4, "四个点都被占比拦")
	var m := _judge("必须型单独受限")["blockers"] as Dictionary
	t.eq(int((m["elite"] as Dictionary).get("已是必须型", 0)), 3, "三个点都是必须型")


static func run_survey_matches_original(t: TestCase) -> void:
	var cfg := Mod624Survey.config(&"medium", {"elite": [2, 2]})
	var kinds := {}
	for sd in [6240000, 6240001, 6240002]:
		var r := Mod624Survey.root(cfg, sd)
		t.check(bool(r["same"]), "根 %d：跑了原生成器的每次尝试与副本相同（出图、拒因、类型、随机状态）" % sd)
		if not (r["witness"] as Dictionary).is_empty():
			kinds[r["witness"]["kind"]] = true
			t.check(Mod624Witness.VARIANTS.all(func(v): return (r["witness"]["rows"] as Dictionary).has(v)), "根 %d：四种做法都问了" % sd)
	t.check(not kinds.is_empty(), "取样里至少有一个根走到了证人")


static func run_free_mode_never_fills(t: TestCase) -> void:
	# 原配置每环下限都是 0：补缺一步也不跑
	var cfg := Mod624Survey.config(&"medium", {})
	var r := Mod624Survey.root(cfg, 6240000)
	var fills := 0
	for row in r["rows"]:
		fills += int(row["fills"])
	t.eq(fills, 0, "自由模式原配额下补缺不跑")
	t.check((r["witness"] as Dictionary).is_empty(), "也就没有证人")

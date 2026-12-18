## MOD-107 集市刷新中断后的账实核对前后表（只读，测试存档目录用完即删）：
##     godot --headless --path . --script res://tools/mod_107_restock_recovery.gd > table.md
## 调用点；正常付费 / 返营与原 GameFlow 对照；五种中断与矛盾情形下 MOD-99 settle_pending 与本层 recover 的结论、之后再交的结果与余额。退出码 0。
extends SceneTree

const T99 := preload("res://tests/run/test_mod_99_market.gd")
const R := preload("res://core/run/mod_107/mod107_recovery.gd")
const S := "slot1"


func _d(f: GameFlow) -> String:
	var g := R.digest(f.meta)
	return "种子 %d · 次数 %d · 锁 %s · 余额 %d · 货列 #%d" % [int(g["seed"]), int(g["refreshes"]), str(g["locks"]), int(g["funds"]), hash(String(g["stock"])) % 100000]


func _init() -> void:
	var out: Array[String] = ["# MOD-107 集市刷新中断后的账实核对（真实 GameFlow / Market，开关与报价沿用 MOD-99）", "", "## 调用点", ""]
	for hp in Mod107Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in R.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var cfg := Mod99Config.from({})
	var p := T99._pair("tool107")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	for f in [a, b]:
		Market.toggle_lock(f.meta, 1)
	var book := R.new_book()
	out.append_array(["", "## 正常提交（左 = 本层，右 = 原 GameFlow）", "", "| 步 | 本层 | 原服务 | 一样 |", "|---|---|---|---|"])
	var q := Mod99Market.quote(b, cfg)
	var want := R.predict(b, "paid")
	var r1 := R.pay(b, cfg, book, S, q, "r1")
	a.refresh_market()
	out.append("| 付费换货 r1（%d 币） | %s %s | %s | %s |" % [int(q["cost"]), r1["why"] if r1["why"] != "" else "过", _d(b), _d(a), str(T99._m(a) == T99._m(b))])
	out.append("| 副本预算 = 实落 | %s | — | — |" % str(want == R.digest(b.meta)))
	var r2 := R.after_run(b, cfg, book, S, "run1")
	a.after_run_market()
	out.append("| 返营补货 run1 | %s %s | %s | %s |" % [r2["why"] if r2["why"] != "" else "过", _d(b), _d(a), str(T99._m(a) == T99._m(b))])
	out.append("| 同号 r1 / 同趟 run1 再来 | %s / %s | — | %s |" % [R.pay(b, cfg, book, S, q, "r1")["why"], R.after_run(b, cfg, book, S, "run1")["why"], str(T99._m(a) == T99._m(b))])
	var off := R.after_run(b, Mod99Config.from({"market.after_run_restock": false}), book, S, "run2")
	out.append("| 关补货那趟 run2，开回来再来 | %s → %s | 不抽 | %s |" % [off["op"]["state"], R.after_run(b, cfg, book, S, "run2")["why"], str(T99._m(a) == T99._m(b))])
	T99._done("tool107")

	out.append_array(["", "## 中断与矛盾（每行从同一份新存档起；「再交」= 用原请求号、原报价再提交）", "",
		"| 情形 | MOD-99 settle_pending | 本层 recover | 换号新付费 | 再交 | 再交前后余额 |", "|---|---|---|---|---|---|"])
	var cases := [
		["付费后、写结论前断（重读两次）", "after", func(_f: GameFlow) -> void: pass],
		["原服务前断", "before", func(_f: GameFlow) -> void: pass],
		["原服务前断，免费补货先发生", "before", func(f: GameFlow) -> void: f.after_run_market()],
		["落账后断，有人买走第 1 格（同种子不同货列）", "after", func(f: GameFlow) -> void: f.meta.market_stock[0]["sold"] = true],
		["落账后断，余额另加 7", "after", func(f: GameFlow) -> void: f.meta.funds += 7],
		["原服务前断，余额另减 5", "before", func(f: GameFlow) -> void: f.meta.funds -= 5],
	]
	var n := 0
	for c in cases:
		n += 1
		var pp := T99._pair("tool107c%d" % n)
		var f: GameFlow = pp[1]
		var bk := R.new_book()
		var qq := Mod99Market.quote(f, cfg)
		R.pay(f, cfg, bk, S, qq, "r1", {"stop": c[1]})
		var op: Dictionary = bk["ops"][R.key(S, "paid", "r1")]
		var b99 := {"v": 1, "paid": {}, "runs": {}, "pending": {"kind": "paid", "rid": "r1", "ver": qq["ver"], "cost": int(qq["cost"]), "seed": int(op["before"]["seed"]), "funds": int(op["before"]["funds"])}}
		(c[2] as Callable).call(f)
		var bk2 := Mod107Run.round_trip(Mod107Run.round_trip(bk))
		var v99 := Mod99Market.settle_pending(f, b99.duplicate(true))
		var mine := R.recover(f, bk2, S, "paid", "r1")
		var other := "拦（held）" if not R.held_by(f, bk2, S, "r9").is_empty() else "可报"
		var f0 := f.meta.funds
		var again := R.pay(f, cfg, bk2, S, qq, "r1")
		var w := String(again["why"])
		if w == R.PREFIX + Mod99Market.X_STALE or w == R.PREFIX + Mod99Market.X_PRICE:
			w += " → 新报价再交：" + String(R.pay(f, cfg, bk2, S, Mod99Market.quote(f, cfg), "r1")["why"])
		out.append("| %s | %s | %s | %s | %s | %d → %d |" % [c[0], v99, mine, other, w if w != "" else "过", f0, f.meta.funds])
		T99._done("tool107c%d" % n)

	var lp := T99._pair("tool107l")
	var lf: GameFlow = lp[1]
	var b99l := Mod99Market.new_book()
	Mod99Market.pay(lf, cfg, b99l, Mod99Market.quote(lf, cfg), "old1")
	Mod99Market.after_run(lf, Mod99Config.from({"market.after_run_restock": false}), b99l, "runA")
	b99l["pending"] = {"kind": "paid", "rid": "old2", "ver": "x", "cost": 60, "seed": lf.meta.market_seed, "funds": lf.meta.funds}
	var lb := Mod107Run.restore(JSON.parse_string(JSON.stringify(Mod99Run.save(cfg, b99l))) as Dictionary, S)
	out.append_array(["", "## 旧记录（只有 mod99 的存档）", "", "| 旧条目 | 转成 | 再来 |", "|---|---|---|"])
	out.append("| 付费 old1 | %s | — |" % lb["ops"][R.key(S, "paid", "old1")]["state"])
	out.append("| 关项跳过的趟 runA | %s | %s |" % [lb["ops"][R.key(S, "run", "runA")]["state"], R.after_run(lf, cfg, lb, S, "runA")["why"]])
	out.append("| 未结清 pending old2（没有预期摘要） | %s | %s |" % [lb["ops"][R.key(S, "paid", "old2")]["state"], R.pay(lf, cfg, lb, S, {"ver": "x", "cost": 60}, "old2")["why"]])
	T99._done("tool107l")
	print("\n".join(out))
	quit(0)

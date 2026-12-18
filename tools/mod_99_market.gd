## MOD-99 集市两种换货前后表（只读，测试存档目录用完即删）：
##     godot --headless --path . --script res://tools/mod_99_market.gd > table.md
## 开关清单与调用点；本层与原 GameFlow 逐步对照（货列、余额、种子、付费次数）：报价、付费、同号重发、旧报价、余额不足、
## 同趟两次返营、新一趟、两键分别关、MOD-05 关换货；提交中断两种。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_99_market.gd")


func _s(f: GameFlow) -> String:
	var ids: Array = f.meta.market_stock.map(func(x: Dictionary) -> String: return String(x["id"]))
	return "%s | %d | %d | %d" % [" ".join(ids), f.meta.funds, f.meta.market_seed, f.meta.market_refreshes]


func _init() -> void:
	var out: Array[String] = ["# MOD-99 集市付费换货与返营补货分开结算（MOD-05 宿主 + 真实 GameFlow / Market）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod99Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append("| camp.* | MOD-05 | true | — | 交 MOD-05 快照 | — |")
	out.append_array(["", "## 调用点", ""])
	for hp in Mod99Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod99Market.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var p := T._pair("tool")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := Mod99Config.from({})
	var book := Mod99Market.new_book()
	out.append_array(["", "## 逐步（左 = 本层，右 = 原 GameFlow 同样的有效操作）", "",
		"| 步 | 本层结果 | 本层货列 | 余额 | 种子 | 付费次数 | 原货列 | 余额 | 种子 | 付费次数 |", "|---|---|---|---|---|---|---|---|---|---|"])
	var step := func(name: String, why: String) -> void:
		out.append("| %s | %s | %s | %s |" % [name, why if why != "" else "成", _s(b), _s(a)])
	var q1 := Mod99Market.quote(b, cfg)
	step.call("报价（费 %d）" % int(q1["cost"]), String(q1["why"]))
	a.refresh_market()
	step.call("付费 r1", String(Mod99Market.pay(b, cfg, book, q1, "r1")["why"]))
	step.call("同号重发 r1", String(Mod99Market.pay(b, cfg, book, q1, "r1")["why"]))
	step.call("旧报价 r2", String(Mod99Market.pay(b, cfg, book, q1, "r2")["why"]))
	var q2 := Mod99Market.quote(b, cfg)
	var keep := b.meta.funds
	b.meta.funds = int(q2["cost"]) - 1
	a.meta.funds = b.meta.funds
	step.call("余额不足 r3", String(Mod99Market.pay(b, cfg, book, q2, "r3")["why"]))
	b.meta.funds = keep
	a.meta.funds = keep
	a.after_run_market()
	step.call("返营 run1", String(Mod99Market.after_run(b, cfg, book, "run1")["why"]))
	step.call("同趟再返营 run1", String(Mod99Market.after_run(b, cfg, book, "run1")["why"]))
	a.after_run_market()
	step.call("返营 run2", String(Mod99Market.after_run(b, cfg, book, "run2")["why"]))
	var off_p := Mod99Config.from({"market.paid_refresh": false})
	step.call("关付费：付费 r4", String(Mod99Market.pay(b, off_p, book, Mod99Market.quote(b, cfg), "r4")["why"]))
	a.after_run_market()
	step.call("关付费：返营 run3", String(Mod99Market.after_run(b, off_p, book, "run3")["why"]))
	var off_r := Mod99Config.from({"market.after_run_restock": false})
	step.call("关补货：返营 run4", String(Mod99Market.after_run(b, off_r, book, "run4")["receipt"]["why"]))
	a.refresh_market()
	step.call("关补货：付费 r5", String(Mod99Market.pay(b, off_r, book, Mod99Market.quote(b, off_r), "r5")["why"]))
	step.call("开回来重发 run4", String(Mod99Market.after_run(b, cfg, book, "run4")["why"]))
	var bar := Mod99Config.from({"camp.barter": false})
	step.call("MOD-05 关换货：返营 run5", String(Mod99Market.after_run(b, bar, book, "run5")["receipt"]["why"]))
	var q6 := Mod99Market.quote(b, cfg)
	book["pending"] = {"kind": "paid", "rid": "r6", "ver": q6["ver"], "cost": int(q6["cost"]), "seed": b.meta.market_seed, "funds": b.meta.funds}
	b.refresh_market()
	a.refresh_market()
	step.call("中断（已落账未记）后重发 r6", String(Mod99Market.pay(b, cfg, book, q6, "r6")["why"]))
	var q7 := Mod99Market.quote(b, cfg)
	book["pending"] = {"kind": "paid", "rid": "r7", "ver": q7["ver"], "cost": int(q7["cost"]), "seed": b.meta.market_seed, "funds": b.meta.funds}
	a.refresh_market()
	step.call("中断（未落账）后重发 r7", String(Mod99Market.pay(b, cfg, book, q7, "r7")["why"]))
	out.append_array(["", "回执本：付费 %s；补货 %s" % [str((book["paid"] as Dictionary).keys()), str((book["runs"] as Dictionary).keys())]])
	T._done("tool")
	print("\n".join(out))
	quit(0)

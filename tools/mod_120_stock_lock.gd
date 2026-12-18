## MOD-120：散货锁定与换货保留对照（真实 GameFlow / Market 经 MOD-05 宿主）。
##
##     godot --headless --path . --script res://tools/mod_120_stock_lock.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_120_lock.gd")
const L := preload("res://core/run/mod_120/mod120_lock.gd")
const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")


func _row(f: GameFlow) -> String:
	return " ".join(PackedStringArray(f.meta.market_stock.map(func(r: Dictionary) -> String:
		return "%s%s%s" % [String(r["id"]), "[锁]" if bool(r["locked"]) else "", "（卖）" if bool(r["sold"]) else ""])))


func _init() -> void:
	var out: Array[String] = ["# MOD-120 散货锁定与换货保留（真实 GameFlow / Market；写锁走原 toggle_market_lock，换货走 MOD-05 宿主）", "", "## 调用点", ""]
	for b in L.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 锁、换、解", "", "| 步 | 结果 | 种子 · 次数 · 余额 | 货列 |", "|---|---|---|---|"])
	var f := T._flow("tool")
	var run := Mod120Run.open(f)
	var box := {"f": f}
	var line := func(step: String, res: String) -> void:
		var g: GameFlow = box["f"]
		out.append("| %s | %s | %d · %d · %d | %s |" % [step, res, g.meta.market_seed, g.meta.market_refreshes, g.meta.funds, _row(g)])
	line.call("开局（1 级）", "—")
	line.call("锁第 0 格", String(run.set_lock(0, true, run.ticket_of(0))["result"]))
	line.call("锁第 2 格", String(run.set_lock(2, true, run.ticket_of(2))["result"]))
	line.call("再锁第 0 格（重复）", String(run.set_lock(0, true, run.ticket_of(0))["result"]))
	var plan := run.keep_plan()
	line.call("预演换货", "保留 %s，新抽 %d 格（不抽不收）" % [str(plan["kept"].map(func(k: Dictionary) -> int: return int(k["slot"]))), int(plan["fresh"])])
	var old0 := run.ticket_of(0)
	var w1 := Mod05CampHost.new(f, K.snapshot({})).refresh_market()
	var c1 := run.check_after(plan)
	line.call("付费刷新（MOD-05 宿主）", w1 + "对照预演：" + (c1 if c1 != "" else "一致"))
	var plan2 := run.keep_plan()
	Mod05CampHost.new(f, K.snapshot({})).after_run_market()
	var c2 := run.check_after(plan2)
	line.call("返营免费换", "对照预演：" + (c2 if c2 != "" else "一致"))
	line.call("用换代前的凭据解第 0 格（同名换代）", String(run.set_lock(0, false, old0)["why"]))
	line.call("解第 2 格", String(run.set_lock(2, false, run.ticket_of(2))["result"]))
	line.call("再解第 2 格（重复）", String(run.set_lock(2, false, run.ticket_of(2))["result"]))
	var i := T._plain(f)
	if i == 0:
		i = 1
	run.set_lock(i, true, run.ticket_of(i))
	var b1 := f.buy_market(i)
	line.call("锁第 %d 格后买走（原入口）" % i, b1 if b1 != "" else "买了")
	line.call("锁已售的第 %d 格" % i, String(run.set_lock(i, true, run.ticket_of(i))["why"]))
	line.call("锁第 99 格（越界）", String(run.set_lock(99, true, {"gen": f.meta.market_seed, "slot": 99, "id": "x"})["why"]))
	line.call("停集市 camp.market=false 时解第 0 格", String(Mod120Run.open(f, {K.MARKET: false}).set_lock(0, false, run.ticket_of(0))["why"]))
	var h := Mod05CampHost.new(f, K.snapshot({K.BARTER: false}))
	line.call("停换货 camp.barter=false 时返营", "跑没跑：%s" % str(h.after_run_market()))
	var j := T._plain(f)
	var b2 := f.buy_market(j)
	line.call("停换货时买第 %d 格" % j, b2 if b2 != "" else "买了")
	Support.cleanup(T.PREFIX + "tool")
	out.append_array(["", "## 摊位缩减（2 级 → 1 级）", "", "| 步 | 结果 | 种子 · 次数 · 余额 | 货列 |", "|---|---|---|---|"])
	f = T._flow("tool2", 2)
	box["f"] = f
	run = Mod120Run.open(f)
	var n := f.meta.market_stock.size()
	run.set_lock(0, true, run.ticket_of(0))
	run.set_lock(n - 2, true, run.ticket_of(n - 2))
	line.call("2 级，锁第 0、%d 格" % (n - 2), "—")
	var p3 := run.keep_plan(1)
	line.call("按 1 级预演", "保留 %s，丢 %s" % [str(p3["kept"].map(func(k: Dictionary) -> int: return int(k["slot"]))), str(p3["lost"].map(func(k: Dictionary) -> String: return "%d(%s)" % [int(k["slot"]), k["why"]]))])
	f.meta.facility_levels[Market.ID] = 1
	f.after_run_market()
	var c3 := run.check_after(p3)
	line.call("降到 1 级后返营换", "对照预演：" + (c3 if c3 != "" else "一致"))
	Support.cleanup(T.PREFIX + "tool2")
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)

## MOD-110 摊位购买与仓库入库前后表（只读，测试存档目录用完即删）：
##     godot --headless --path . --script res://tools/mod_110_market_purchase.gd > table.md
## 调用点；三种买法的报价（副本预算的新 UID、位置、余额）与原 GameFlow 实落对照；拒与过期；中断读回；关集市。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_110_purchase.gd")
const P := preload("res://core/run/mod_110/mod110_purchase.gd")


func _items(q: Dictionary) -> String:
	return "，".join((q.get("items", []) as Array).map(func(it: Dictionary) -> String:
		return "%d %s %s" % [int(it["uid"]), it["def"], ("页%d(%d,%d)" % [int(it["page"]), int(it["at"][0]), int(it["at"][1])]) if it["where"] == "warehouse" else "包架第%d只" % int(it["index"])]))


func _init() -> void:
	var out: Array[String] = ["# MOD-110 摊位购买与仓库入库（真实 GameFlow / Market / 仓库 / 包架）", "", "## 调用点", ""]
	for hp in Mod110Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in P.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var p := T._pair("tool")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var cfg := T._cfg()
	var book := P.new_book()
	var line := T._listed(b)
	var l3 := line.duplicate()
	l3["n"] = 3
	var slot := T._loose_slot(b)
	out.append_array(["", "## 三种买法（报价 = 存档副本上跑原购买逻辑；右 = 原 GameFlow 同一步）", "", "| 买法 | 货 · 价 · 件数 | 报价预算的新件 | 余额 前 → 后 | 原服务后余额 | 存档一样 |", "|---|---|---|---|---|---|"])
	var steps := [["固定摊单件", line, func() -> void: a.buy_listed(&"remedy", StringName(line["id"]))],
		["固定摊按数量 3", l3, func() -> void: a.buy_listed_n(&"remedy", StringName(line["id"]), 3)],
		["散货摊第 %d 格" % slot, {"kind": "loose", "slot": slot}, func() -> void: a.buy_market(slot)]]
	var k := 0
	var first := {}
	for s in steps:
		k += 1
		var q := P.quote(b, cfg, s[1])
		var f0 := b.meta.funds
		var r := P.confirm(b, cfg, book, q["ticket"], "t%d" % k)
		if k == 1:
			first = q["ticket"]
		(s[2] as Callable).call()
		out.append("| %s | %s · %d · %d | %s | %d → %d（%s） | %d | %s |" % [s[0], q["def"], int(q["price"]), int(q["got"]), _items(q), f0, b.meta.funds, r["why"] if r["why"] != "" else "过", a.meta.funds, str(T._m(a) == T._m(b))])
	out.append("")
	out.append("同号重发 t1：`%s`；余额 %d 不变。" % [P.confirm(b, cfg, book, first, "t1")["why"], b.meta.funds])
	T._done("tool")

	var c := T._pair("tool2")[1] as GameFlow
	var bk := P.new_book()
	out.append_array(["", "## 拒与过期（每行之后余额、仓库、包架、货格都不变，回执本不记）", "", "| 情形 | 结果 | 不变 |", "|---|---|---|"])
	var row := func(name: String, act: Callable) -> void:
		var m0 := T._m(c)
		var why := String(act.call())
		out.append("| %s | %s | %s |" % [name, why, str(T._m(c) == m0 and (bk["buys"] as Dictionary).is_empty())])
	var cl := T._listed(c)
	var cs := T._loose_slot(c)
	var q1 := P.quote(c, cfg, {"kind": "loose", "slot": cs})
	c.meta.market_seed += 1
	row.call("同一格补上同名货（种子换了）", func() -> String: return String(P.confirm(c, cfg, bk, q1["ticket"], "x1")["why"]))
	var q2 := P.quote(c, cfg, {"kind": "loose", "slot": cs})
	c.refresh_market()
	row.call("付费刷新后用旧报价", func() -> String: return String(P.confirm(c, cfg, bk, q2["ticket"], "x2")["why"]))
	var q3 := P.quote(c, cfg, cl)
	c.meta.funds -= 1
	row.call("报价后余额另减 1", func() -> String: return String(P.confirm(c, cfg, bk, q3["ticket"], "x3")["why"]))
	var q4 := P.quote(c, cfg, cl)
	var ex := ItemInstance.create(c.items.get_def(&"iron_ore"), 0)
	ex.uid = c.meta.allocate_uid()
	c.meta.warehouse.try_add(ex)
	row.call("报价后仓库另进一件", func() -> String: return String(P.confirm(c, cfg, bk, q4["ticket"], "x4")["why"]))
	var keep := c.meta.funds
	c.meta.funds = 0
	row.call("余额 0", func() -> String: return String(P.quote(c, cfg, cl)["why"]))
	c.meta.funds = keep
	row.call("关集市后确认", func() -> String: return String(P.confirm(c, T._cfg({"camp.market": false}), bk, P.quote(c, cfg, cl)["ticket"], "x5")["why"]))
	row.call("camp.market = 3（坏值）", func() -> String: return String(P.quote(c, T._cfg({"camp.market": 3}), cl)["why"]))
	row.call("没有请求号", func() -> String: return String(P.confirm(c, cfg, bk, P.quote(c, cfg, cl)["ticket"], "")["why"]))
	var d := c.items.get_def(StringName(cl["id"]))
	var barter := "过" if bool(P.quote(c, T._cfg({"camp.barter": false}), {"kind": "loose", "slot": T._loose_slot(c)})["ok"]) else "拒"
	var n := 0
	while c.meta.warehouse.can_admit(d) and n < 2000:
		var x := ItemInstance.create(d, 0)
		x.uid = c.meta.allocate_uid()
		if not c.meta.warehouse.try_add(x):
			break
		n += 1
	row.call("仓满（又塞了 %d 件）" % n, func() -> String: return String(P.quote(c, cfg, cl)["why"]))
	out.append("")
	out.append("关集市时估价照算：%d（= Market.price_of）；关付费换货（camp.barter）时报价：`%s`。" % [P.estimate(c, d), barter])
	T._done("tool2")

	var ip := T._pair("tool3")
	var ia: GameFlow = ip[0]
	var ib: GameFlow = ip[1]
	var ibk := P.new_book()
	var il := T._listed(ib)
	out.append_array(["", "## 中断与读回重试", "", "| 步 | 结果 | 余额 | 与原服务买一次同 |", "|---|---|---|---|"])
	var iq := P.quote(ib, cfg, il)
	var s1 := P.confirm(ib, cfg, ibk, iq["ticket"], "i1", {"stop": "before"})
	out.append("| 原服务前断 | %s | %d | — |" % [s1["why"], ib.meta.funds])
	var back := Mod110Run.round_trip(cfg, Mod110Run.round_trip(cfg, ibk)[1])
	var s2 := P.confirm(ib, back[0], back[1], iq["ticket"], "i1")
	ia.buy_listed(&"remedy", StringName(il["id"]))
	out.append("| 两轮读回后重试 | %s | %d | %s |" % [s2["why"] if s2["why"] != "" else "过", ib.meta.funds, str(T._m(ia) == T._m(ib))])
	ibk = back[1]
	var iq2 := P.quote(ib, cfg, il)
	var s3 := P.confirm(ib, cfg, ibk, iq2["ticket"], "i2", {"stop": "after"})
	ia.buy_listed(&"remedy", StringName(il["id"]))
	out.append("| 原服务落账后、写结论前断 | %s | %d | %s |" % [s3["why"], ib.meta.funds, str(T._m(ia) == T._m(ib))])
	var b2 := Mod110Run.round_trip(cfg, ibk)
	var s4 := P.confirm(ib, b2[0], b2[1], iq2["ticket"], "i2")
	out.append("| 读回重试 | %s（补回执 %s） | %d | %s |" % [s4["why"] if s4["why"] != "" else "过", str(s4["receipt"]["recovered"]), ib.meta.funds, str(T._m(ia) == T._m(ib))])
	var iq3 := P.quote(ib, cfg, il)
	P.confirm(ib, cfg, b2[1], iq3["ticket"], "i3", {"stop": "before"})
	ib.meta.funds += 9
	var s5 := P.confirm(ib, cfg, b2[1], iq3["ticket"], "i3")
	out.append("| 原服务前断、其间余额另加 9 再重试 | %s | %d | — |" % [s5["why"], ib.meta.funds])
	var s6 := P.confirm(ib, cfg, b2[1], P.quote(ib, cfg, il)["ticket"], "i4")
	out.append("| 同一单子换号 i4 新报价 | %s | %d | — |" % [s6["why"], ib.meta.funds])
	var s7 := P.resolve(b2[1], "i3", "unwritten")
	var s8 := P.confirm(ib, cfg, b2[1], P.quote(ib, cfg, il)["ticket"], "i4")
	ia.meta.funds += 9
	ia.buy_listed(&"remedy", StringName(il["id"]))
	out.append("| 开发工具裁决 i3 没写（%s）后 i4 | %s | %d | %s |" % [s7 if s7 != "" else "过", s8["why"] if s8["why"] != "" else "过", ib.meta.funds, str(T._m(ia) == T._m(ib))])
	T._done("tool3")
	print("\n".join(out))
	quit(0)

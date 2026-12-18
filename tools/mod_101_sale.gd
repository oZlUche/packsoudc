## MOD-101 仓库卖出共用确认前后表（只读，测试存档目录用完即删）：
##     godot --headless --path . --script res://tools/mod_101_sale.gd > table.md
## 开关清单与调用点；三种入口逐件实值（UID、来源、位置、原估价）与原 sell_item / sell_bag / sell_selected 对照；拒因表；
## 预览后换件 / 挪位 / 改价 / 加锁、扣件失败、同号重发、单关卖出 / 单关集市。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_101_sale.gd")


func _rows(pv: Dictionary) -> String:
	return "；".join((pv["rows"] as Array).map(func(r: Dictionary) -> String:
		return "%d %s %s %s %d 币" % [int(r["uid"]), r["def"], r["src"], ("页%d(%d,%d)" % [int(r["page"]), int(r["at"][0]), int(r["at"][1])]) if r["src"] == "warehouse" else ("第%d只" % int(r["index"])), int(r["price"])]))


func _init() -> void:
	var out: Array[String] = ["# MOD-101 仓库单件、整包和批量卖出共用确认（真实 GameFlow 仓库 / 包架 / 余额）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod101Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append("| camp.* | MOD-05 | true | — | 交 MOD-05 快照 | — |")
	out.append_array(["", "## 调用点", ""])
	for hp in Mod101Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod101Sale.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var p := T._pair("tool")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := Mod101Config.from({})
	var book := Mod101Sale.new_book()
	out.append_array(["", "## 三种入口（左 = 本层，右 = 原 GameFlow）", "", "| 入口 | 预览（UID 来源 位置 原估价） | 跳过 | 本层合计 / 余额 | 原得 / 余额 |", "|---|---|---|---|---|"])
	var pv := Mod101Sale.preview(b, cfg, [{"kind": "item", "uid": u["sword1"]}])
	Mod101Sale.confirm(b, cfg, book, pv["ticket"], "s1")
	var g1 := a.sell_item(int(u["sword1"]))
	out.append("| 单件 | %s | — | %d / %d | %d / %d |" % [_rows(pv), int(pv["total"]), b.meta.funds, g1, a.meta.funds])
	var pb := Mod101Sale.preview(b, cfg, [{"kind": "bag", "uid": u["bag"]}])
	Mod101Sale.confirm(b, cfg, book, pb["ticket"], "s2")
	var g2 := a.sell_bag(int(u["bag"]))
	out.append("| 整包 | %s | — | %d / %d | %d / %d |" % [_rows(pb), int(pb["total"]), b.meta.funds, g2, a.meta.funds])
	for f in [a, b]:
		f.meta.warehouse.get_item(int(u["axe"])).set_locked(true)
		f.meta.toggle_favorite(&"salve")
	var ids := [u["sword2"], u["salve"], u["root"], u["axe"]]
	var pc := Mod101Sale.preview(b, cfg, [{"kind": "batch", "uids": ids}])
	Mod101Sale.confirm(b, cfg, book, pc["ticket"], "s3")
	var g3 := a.sell_selected(ids)
	out.append("| 批量 | %s | %s | %d / %d | %d（%d 件，锁 %d 收藏 %d）/ %d |" % [_rows(pc), ", ".join((pc["skipped"] as Array).map(func(s: Dictionary) -> String: return "%d %s" % [int(s["uid"]), s["why"]])),
		int(pc["total"]), b.meta.funds, int(g3["funds"]), int(g3["count"]), int(g3["locked"]), int(g3["favorite"]), a.meta.funds])
	out.append("")
	out.append("仓库与包架两边一字不差：%s；同号重发 s3：%s，余额 %d。" % [str(T._m(a) == T._m(b)), Mod101Sale.confirm(b, cfg, book, pc["ticket"], "s3")["why"], b.meta.funds])
	T._done("tool")
	var q := T._pair("tool2")
	var c: GameFlow = q[1]
	var v: Dictionary = q[2]
	out.append_array(["", "## 拒与过期（每行之后余额、仓库、包架都不变）", "", "| 情形 | 结果 | 不变 |", "|---|---|---|"])
	var check := func(name: String, why: String, m0: Array) -> void:
		out.append("| %s | %s | %s |" % [name, why, str(T._m(c) == m0)])
	var m := T._m(c)
	check.call("批量里同一件两次", String(Mod101Sale.preview(c, cfg, [{"kind": "batch", "uids": [v["salve"], v["salve"]]}])["why"]), m)
	check.call("整包与批量重叠", String(Mod101Sale.preview(c, cfg, [{"kind": "bag", "uid": v["bag"]}, {"kind": "batch", "uids": [v["bag"]]}])["why"]), m)
	var t1: Dictionary = Mod101Sale.preview(c, cfg, [{"kind": "batch", "uids": [v["sword1"], v["salve"]]}])["ticket"]
	var s1 := c.meta.warehouse.remove(int(v["sword1"]))
	var n := ItemInstance.create(s1.def, 0)
	n.uid = c.meta.allocate_uid()
	c.meta.warehouse.place(n, s1.origin, s1.rotation, 0)
	m = T._m(c)
	check.call("预览后同名换件", String(Mod101Sale.confirm(c, cfg, Mod101Sale.new_book(), t1, "x")["why"]), m)
	var t2: Dictionary = Mod101Sale.preview(c, cfg, [{"kind": "item", "uid": v["root"]}])["ticket"]
	c.meta_rules = c.meta_rules.duplicate() if c.meta_rules != null else MetaRules.new()
	c.meta_rules.sell_ratio = 0.25
	check.call("预览后改价（回收 0.5 → 0.25）", String(Mod101Sale.confirm(c, cfg, Mod101Sale.new_book(), t2, "x")["why"]), m)
	var t3: Dictionary = Mod101Sale.preview(c, cfg, [{"kind": "bag", "uid": v["bag"]}, {"kind": "batch", "uids": [v["salve"], v["root"]]}])["ticket"]
	check.call("扣到第 3 件失败（前 2 件放回）", String(Mod101Sale.confirm(c, cfg, Mod101Sale.new_book(), t3, "x", {"fail_after": 2})["why"]), m)
	check.call("关卖出：单件", String(Mod101Sale.preview(c, Mod101Config.from({"camp.sell": false}), [{"kind": "item", "uid": v["salve"]}])["why"]), m)
	out.append("| 关卖出：估价 / 购买 | %d / %s | — |" % [Mod05CampHost.new(c, Mod101Config.from({"camp.sell": false}).s05).price_of(c.items.get_def(&"salve")),
		Mod05CampHost.new(c, Mod101Config.from({"camp.sell": false}).s05).buy_listed(&"remedy", Market.catalogue(c.market(), c.items, Market.stall(&"remedy"), 1)[0]) == ""])
	var mk := Mod101Config.from({"camp.market": false})
	var t4: Dictionary = Mod101Sale.preview(c, mk, [{"kind": "item", "uid": v["salve"]}])["ticket"]
	var sold := String(Mod101Sale.confirm(c, mk, Mod101Sale.new_book(), t4, "m")["why"])
	out.append("| 关集市：本层卖出 | %s | — |" % (sold if sold != "" else "成交"))
	T._done("tool2")
	print("\n".join(out))
	quit(0)

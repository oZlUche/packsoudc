## MOD-102 炼金分解预览与确认前后表（只读，测试存档目录用完即删）：
##     godot --headless --path . --script res://tools/mod_102_alchemy_batch.gd > table.md
## 开关与调用点；混合清单逐件实值（UID、容器、位置、尘值、封顶、单件尘）与原 alchemy_preview / dissolve_items 对照；
## 拒与过期（重复 UID、同名换件、挪位、材料状态、解锁、关项后确认、坏值）；中断重试；读回重放；单关炼金后尘补料打造。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_102_alchemy.gd")
const P := Mod102Alchemy.PREFIX


func _rows(pv: Dictionary) -> String:
	return "；".join((pv["rows"] as Array).map(func(r: Dictionary) -> String:
		var where := ("页%d(%d,%d)" % [int(r["page"]), int(r["at"][0]), int(r["at"][1])]) if r["src"] == "warehouse" else "食材仓库(%d,%d)" % [int(r["at"][0]), int(r["at"][1])]
		return "%d %s %s 值%d%s 得%d" % [int(r["uid"]), r["def"], where, int(r["value"]), (" 顶%d" % int(r["cap"])) if bool(r["capped"]) else "", int(r["one"])]))


func _init() -> void:
	var out: Array[String] = ["# MOD-102 炼金分解预览与材料结算一致（真实 GameFlow 仓库 / 食材仓库 / 尘）", "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod102Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for hp in Mod102Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod102Alchemy.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var p := T._pair("tool")
	var a: GameFlow = p[0]
	var b: GameFlow = p[1]
	var u: Dictionary = p[2]
	var cfg := Mod102Config.from({})
	var book := Mod102Alchemy.new_book()
	var req := [u["ore1"], u["knife"], u["maul"], u["arrows"], u["root"], 99999]
	var pv := Mod102Alchemy.preview(b, cfg, req)
	var op: Dictionary = a.alchemy_preview(req)
	out.append_array(["", "## 混合清单（请求 %s）" % str(req), "", "折损 %.2f。" % float(pv["loss"]), "",
		"| 项 | 本层 | 原服务 |", "|---|---|---|"])
	out.append("| 逐件（UID 位置 尘值 封顶 单件尘） | %s | — |" % _rows(pv))
	out.append("| 跳过 | %s | 静默不算 |" % ", ".join((pv["skipped"] as Array).map(func(s: Dictionary) -> String: return "%d %s" % [int(s["uid"]), s["why"]])))
	out.append("| 件数 / 尘值 / 尘 / 卖价 | %d / %d / %d / %d | %d / %d / %d / %d |" % [int(pv["count"]), int(pv["value"]), int(pv["dust"]), int(pv["funds"]), int(op["count"]), int(op["value"]), int(op["dust"]), int(op["funds"])])
	out.append("| 逐件和（本层式） | %d | — |" % Mod102Alchemy.sum_of(pv["rows"], float(pv["loss"])))
	var r1 := Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "d1")
	var ga := a.dissolve_items(req)
	out.append("| 确认 / dissolve_items | %s 件 %d 尘 %d → 存尘 %d | 件 %d 尘 %d → 存尘 %d |" % [r1["why"] if r1["why"] != "" else "过", int(r1["receipt"]["count"]), int(r1["receipt"]["dust"]), b.meta.dust, int(ga["count"]), int(ga["dust"]), a.meta.dust])
	out.append("")
	out.append("两份存档（尘、仓库、食材仓库）一字不差：%s；同号重发 d1：%s。" % [str(T._m(a) == T._m(b)), Mod102Alchemy.confirm(b, cfg, book, pv["ticket"], "d1")["why"]])
	T._done("tool")

	var q := T._pair("tool2")
	var c: GameFlow = q[1]
	var v: Dictionary = q[2]
	var bk := Mod102Alchemy.new_book()
	out.append_array(["", "## 拒与过期（每行之后尘、仓库、食材仓库都不变，回执本不记）", "", "| 情形 | 结果 | 不变 |", "|---|---|---|"])
	var row := func(name: String, act: Callable) -> void:     # 先记存档再动手
		var m0 := T._m(c)
		var why := String(act.call())
		out.append("| %s | %s | %s |" % [name, why, str(T._m(c) == m0 and bk["jobs"].is_empty())])
	row.call("请求里同一件两次（原服务算 %d 件）" % int(c.alchemy_preview([v["ore1"], v["ore1"]])["count"]), func() -> String: return String(Mod102Alchemy.preview(c, cfg, [v["ore1"], v["ore1"]])["why"]))
	var t1 := Mod102Alchemy.preview(c, cfg, [v["ore1"]])
	var o := c.meta.warehouse.get_item(int(v["ore1"]))
	var at := o.origin
	var pg := c.meta.warehouse.page_of(o.uid)
	c.meta.warehouse.remove(o.uid)
	var twin := ItemInstance.create(c.items.get_def(&"iron_ore"), 0)
	twin.uid = o.uid
	twin.state["mod102_tag"] = 1
	c.meta.warehouse.place(twin, at, 0, pg)
	row.call("同号换成同名另一件", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, t1["ticket"], "x1")["why"]))
	c.meta.warehouse.remove(twin.uid)
	c.meta.warehouse.place(o, Vector2i(at.x, at.y + 2), 0, pg)
	row.call("同一件挪了格", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, t1["ticket"], "x2")["why"]))
	var t3 := Mod102Alchemy.preview(c, cfg, [v["arrows"]])
	c.meta.warehouse.get_item(int(v["arrows"])).state[WearProfile.CHARGES_KEY] = 1
	row.call("箭捆剩 1 支（材料状态变）", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, t3["ticket"], "x3")["why"]))
	var t4 := Mod102Alchemy.preview(c, cfg, [v["knife"], v["maul"]])
	c.meta.warehouse.get_item(int(v["knife"])).set_locked(false)
	row.call("跳过的刀解锁了", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, t4["ticket"], "x4")["why"]))
	c.meta.warehouse.get_item(int(v["knife"])).set_locked(true)
	var t5 := Mod102Alchemy.preview(c, cfg, [v["maul"]])
	row.call("预览后关 camp.alchemy 再确认", func() -> String: return String(Mod102Alchemy.confirm(c, Mod102Config.from({"camp.alchemy": false}), bk, t5["ticket"], "x5")["why"]))
	row.call("camp.alchemy = 2（坏值）", func() -> String: return String(Mod102Alchemy.confirm(c, Mod102Config.from({"camp.alchemy": 2}), bk, t5["ticket"], "x6")["why"]))
	row.call("没有请求号", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, t5["ticket"], "")["why"]))
	row.call("全是锁着的 / 不在的", func() -> String: return String(Mod102Alchemy.preview(c, cfg, [v["knife"], 99999])["why"]))
	var gid := T._add(c, &"amethyst_geode")
	var tg := Mod102Alchemy.preview(c, cfg, [gid])
	row.call("宝物晶洞（guarded）没过原危险确认", func() -> String: return String(Mod102Alchemy.confirm(c, cfg, bk, tg["ticket"], "x7")["why"]))
	var gok := Mod102Alchemy.confirm(c, cfg, bk, tg["ticket"], "x7", {"guarded_ok": true})
	out.append("")
	out.append("宝物晶洞过了原危险确认（guarded_ok）再确认：`%s`，得尘 %d。" % [gok["why"] if gok["why"] != "" else "过", int(gok["receipt"]["dust"])])
	bk = Mod102Alchemy.new_book()

	out.append_array(["", "## 中断重试", "", "| 步 | 结果 | 尘 | 件在 |", "|---|---|---|---|"])
	var t6 := Mod102Alchemy.preview(c, cfg, [v["maul"]])
	var s1 := Mod102Alchemy.confirm(c, cfg, bk, t6["ticket"], "i1", {"stop": "before"})
	out.append("| 记 pending 后、调原服务前断 | %s | %d | %s |" % [s1["why"], c.meta.dust, str(c.meta.warehouse.has_item(int(v["maul"])))])
	var back := Mod102Run.round_trip(cfg, bk)
	var s2 := Mod102Alchemy.confirm(c, back[0], back[1], t6["ticket"], "i1")
	out.append("| 读回重试 | %s 得 %d | %d | %s |" % [s2["why"] if s2["why"] != "" else "过", int(s2["receipt"]["dust"]), c.meta.dust, str(c.meta.warehouse.has_item(int(v["maul"])))])
	bk = back[1]
	var t7 := Mod102Alchemy.preview(c, cfg, [v["ore2"]])
	var s3 := Mod102Alchemy.confirm(c, cfg, bk, t7["ticket"], "i2", {"stop": "after"})
	out.append("| 原服务落账后、写回执前断 | %s | %d | %s |" % [s3["why"], c.meta.dust, str(c.meta.warehouse.has_item(int(v["ore2"])))])
	var back2 := Mod102Run.round_trip(cfg, bk)
	var s4 := Mod102Alchemy.confirm(c, back2[0], back2[1], t7["ticket"], "i2")
	out.append("| 读回重试 | %s（补回执 %s） | %d | %s |" % [s4["why"] if s4["why"] != "" else "过", str(s4["receipt"].get("recovered", false)), c.meta.dust, str(c.meta.warehouse.has_item(int(v["ore2"])))])
	var back3 := Mod102Run.round_trip(back2[0], back2[1])
	var s5 := Mod102Alchemy.confirm(c, back3[0], back3[1], t7["ticket"], "i2")
	out.append("| 两轮读回再发 | %s | %d | %s |" % [s5["why"], c.meta.dust, str(c.meta.warehouse.has_item(int(v["ore2"])))])
	out.append("")
	out.append("两轮存读回执本一致：%s。" % str(JSON.stringify(back3[1]) == JSON.stringify(back2[1])))

	var off := Mod102Config.from({"camp.alchemy": false})
	c.meta.dust += 100
	c.meta.funds = 200
	c.meta.facility_levels[Smithy.ID] = 1
	c.smith_recipes = SmithRecipeDef.load_all()
	c.meta.mark_forged(&"smith_warhammer")
	var fill := {"iron_ore": 1, "oak_log": 1}     # 仓库还剩挪过格的那块铁矿石
	var cost := Alchemy.dust_cost(SmithRecipeDef.find(c.smith_recipes, &"smith_warhammer"), c.items, fill)
	var d0 := c.meta.dust
	var fw := Mod05CampHost.new(c, off.s05).forge(&"smith_warhammer", fill)
	out.append_array(["", "## 单关炼金", "", "camp.alchemy 关：预览 `%s`；已有尘 %d 补料打战锤（camp.smithy 开）：`%s`，扣 %d 尘（应 %d）。" % [
		Mod102Alchemy.preview(c, off, [v["arrows"]])["why"], d0, fw if fw != "" else "过", d0 - c.meta.dust, cost]])
	T._done("tool2")
	print("\n".join(out))
	quit(0)

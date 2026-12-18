## MOD-146：首次取得与临时占位对照（真实 free_mode 开局 + 真实地图商店；原入口 = RunState.reconcile_owned、ShopSession.deal → _trade_committed）。
##
##     godot --headless --path . --script res://tools/mod_146_owned_source.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_146_owned.gd")
const Shop := preload("res://tests/run/test_shop_barter_290.gd")


func _line(out: Array[String], what: String, m: Mod146Run, uid: int) -> void:
	var d := m.diff()
	var row := T._row(d, uid)
	out.append("| %s | %s | %s | %s | %d | %s | %d |" % [what, String(row.get("status", "（不在手上）")), String(row.get("source", "")),
		str(row.get("first_def", "")), (d["fresh"] as Array).size(), "是" if m.run.owned_uids.has(uid) else "否", m.notices.size()])


func _init() -> void:
	var out: Array[String] = ["# MOD-146 首次取得与临时占位（free_mode；本层差异 / 登记 vs 原对账）", "", "## 调用点", ""]
	for k in Mod146Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod146Run.HOST_POINTS[k]])
	out.append_array(["", "## 一件商人货与一件自己的口粮", "", "| 步骤 | 状态 | 来源 | 定义首见 | 待对账件数 | 已对账 | 通知行 |", "|---|---|---|---|---|---|---|"])
	var s := T._run()
	var m := Mod146Run.attach(s)
	m.register("p0", m.diff()["ticket"])
	var shop := T._shop(s)
	var ware := Shop._cheapest(shop)
	Shop._take(shop, ware)
	_line(out, "商人货拖上板（未成交）", m, ware.uid)
	m.register("p1", m.diff()["ticket"])
	_line(out, "登记一次", m, ware.uid)
	shop.cancel_table()
	_line(out, "撤单", m, ware.uid)
	Shop._take(shop, ware)
	shop.deal()
	_line(out, "再拖上并成交", m, ware.uid)
	m.register("p2", m.diff()["ticket"])
	_line(out, "登记", m, ware.uid)
	m.register("p3", m.diff()["ticket"])
	_line(out, "重复对账", m, ware.uid)
	var r := ItemInstance.create(s.items.get_def(&"ration"))
	s.storage.admit(r)
	_line(out, "口粮落在地上（拾取前）", m, r.uid)
	m.register("p4", m.diff()["ticket"])
	_line(out, "登记", m, r.uid)
	s.storage.remove(r.uid)
	s.board.try_add(r, true)
	_line(out, "拿进包（搬动）", m, r.uid)
	Shop._give(shop, r)
	var sold := shop.deal()
	_line(out, "卖给商人（成交 %s）" % str(sold), m, r.uid)
	Shop._take(shop, r)
	_line(out, "回购拖回（未成交）", m, r.uid)
	shop.deal()
	_line(out, "回购成交", m, r.uid)
	m.register("p5", m.diff()["ticket"])
	_line(out, "登记", m, r.uid)
	out.append_array(["", "## 交易只读", "", "- 交易笔数 %d；买到 %s；卖出 %s" % [s.trades.size(), str(m.diff()["trades"]["bought"]), str(m.diff()["trades"]["sold"])],
		"- 口粮最初来源：%s" % JSON.stringify(s.item_sources[str(r.uid)])])
	s.dispose()
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var fa := FileAccess.open(args[1], FileAccess.WRITE)
		fa.store_string(text)
		fa.close()
	print(text)
	quit(0)

## MOD-119：地图商店交易盘报价与原 ShopSession 成交对照（真实 ShopSession）。
##
##     godot --headless --path . --script res://tools/mod_119_shop_table.gd -- --out [out.md]
extends SceneTree

const S := preload("res://tests/run/test_shop_barter_290.gd")
const T := preload("res://core/run/mod_119/mod119_table.gd")


func _pair(items: ItemDatabase, bal: int, seed_: int, r: EconomyRules = null) -> Array:
	return [S._shop(items, Wallet.new(bal), S._node(seed_), r), S._shop(items, Wallet.new(bal), S._node(seed_), r)]


func _same_uids(a: ShopSession, b: ShopSession) -> bool:
	var ua := a.board.items().map(func(i: ItemInstance) -> String: return String(i.def.id))
	var ub := b.board.items().map(func(i: ItemInstance) -> String: return String(i.def.id))
	ua.sort()
	ub.sort()
	return ua == ub and a.wallet.balance == b.wallet.balance and a.purse == b.purse


func _init() -> void:
	var items := S._items()
	var cfg := Mod06Config.from({})
	var out: Array[String] = ["# MOD-119 地图商店交易盘与找零（真实 ShopSession；左 = 本层报价 + 确认，右 = 同种子另开一家店直接走原 deal）", "", "## 调用点", ""]
	for b in T.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 成交对照", "", "| 情形 | 拿 / 给 / 随身 | 左盘 · 右盘 | 你补 · 他找 | 确认 | 余额 · 钱袋 前 → 后 | 原 deal 后余额 · 钱袋 | 一样 |", "|---|---|---|---|---|---|---|---|"])
	var rb := S._rules()
	var std: EconomyRules = load(ContentPaths.asset_file("economy_rules", "standard"))
	rb.belt_stock = std.belt_stock.duplicate()
	var cases := [
		["以物易物（长剑换最便宜的货）", 0, 5, null, "swap"],
		["只买：你补差", 100000, 9, null, "buy"],
		["只卖：他付", 0, 7, null, "sell"],
		["随身格 + 卖刀，腰带满", 100000, 11, rb, "belt_full"],
		["随身格，腰带能收", 100000, 13, rb, "belt_ok"],
	]
	for c in cases:
		var p := _pair(items, int(c[1]), int(c[2]), c[3])
		var rows := []
		for s in p:
			var ss := s as ShopSession
			match String(c[4]):
				"swap":
					S._give(ss, S._own(ss, items, &"longsword"))
					S._take(ss, S._cheapest(ss))
				"buy":
					S._take(ss, S._cheapest(ss))
				"sell":
					S._give(ss, S._own(ss, items, &"longsword"))
				"belt_full":
					ss.belt_grant = func(_id: StringName, _n: int) -> int: return 0
					ss.toggle_belt(0)
					S._give(ss, S._own(ss, items, &"knife"))
				"belt_ok":
					ss.belt_grant = func(_id: StringName, n: int) -> int: return n
					ss.toggle_belt(0)
			rows.append(ss)
		var a: ShopSession = rows[0]
		var b: ShopSession = rows[1]
		var room := 0 if String(c[4]) == "belt_full" else 1
		var qa := T.quote(a, cfg, {"belt_room": func() -> int: return room})
		var w0 := a.wallet.balance
		var p0 := a.purse
		var r := T.confirm(a, cfg, T.new_book(), qa.get("ticket", {}), "t1", {"belt_room": func() -> int: return room})
		b.deal()
		out.append("| %s | %d / %d / %d | %d · %d | %d · %d | %s | %d · %d → %d · %d | %d · %d | %s |" % [c[0], (qa["taken"] as Array).size(), (qa["given"] as Array).size(), (qa["belts"] as Array).size(),
			int(qa["left"]), int(qa["right"]), int(qa["paid"]), int(qa["change"]), r["why"] if r["why"] != "" else "过", w0, p0, a.wallet.balance, a.purse, b.wallet.balance, b.purse, str(_same_uids(a, b))])
	out.append_array(["", "## 拒、撤与过期（每行之后余额、钱袋、物主都不变）", "", "| 情形 | 结果 |", "|---|---|"])
	var r3 := S._rules()
	r3.shop_purse_base = 1
	r3.shop_purse_depth = 0
	var s3 := S._shop(items, Wallet.new(0), S._node(8), r3)
	S._give(s3, S._own(s3, items, &"longsword"))
	out.append("| 商人零钱不足（钱袋 1） | %s |" % T.quote(s3, cfg)["why"])
	var s4 := S._shop(items, Wallet.new(0), S._node(12))
	S._take(s4, S._cheapest(s4))
	out.append("| 你钱不够 | %s |" % T.quote(s4, cfg)["why"])
	var s := S._shop(items, Wallet.new(500), S._node(5))
	var ware := S._cheapest(s)
	var mine := S._own(s, items, &"longsword")
	S._take(s, ware)
	S._give(s, mine)
	var q := T.quote(s, cfg)
	out.append("| 关地图商店 map.shop=false 时确认 | %s |" % T.confirm(s, Mod06Config.from({"map.shop": false}), T.new_book(), q["ticket"], "x1")["why"])
	out.append("| map.shop 坏值 | %s |" % T.quote(s, Mod06Config.from({"map.shop": 1}))["why"])
	var c1 := T.cancel(s)
	out.append("| 临时撤单 | %s（回他盘 %s，回你这 %s；物主还原 %s） |" % [c1["why"] if c1["why"] != "" else "过", str(c1["back"]), str(c1["home"]), str(s.is_merchants(ware.uid) and not s.is_merchants(mine.uid))])
	out.append("| 撤单后用旧单确认 | %s |" % T.confirm(s, cfg, T.new_book(), q["ticket"], "x2")["why"])
	S._take(s, ware)
	var q2 := T.quote(s, cfg)
	S._give(s, mine)
	out.append("| 报价后又放上一件 | %s |" % T.confirm(s, cfg, T.new_book(), q2["ticket"], "x3")["why"])
	var q3 := T.quote(s, cfg)
	var book := T.new_book()
	var ok := T.confirm(s, cfg, book, q3["ticket"], "x4")
	out.append("| 成交 x4 | %s（事件：拿 %s，给 %s，付 %d，找 %d） |" % [ok["why"] if ok["why"] != "" else "过", str(ok["receipt"]["event"]["got"]), str(ok["receipt"]["event"]["gave"]), int(ok["receipt"]["event"]["paid"]), int(ok["receipt"]["event"]["change"])])
	out.append("| 重复确认 x4 | %s |" % T.confirm(s, cfg, book, q3["ticket"], "x4")["why"])
	var back := Mod119Run.restore(Mod119Run.save(Mod119Run.restore(Mod119Run.save(book))))
	out.append("| 两轮存读后重复确认 x4 | %s（回执一致 %s） |" % [T.confirm(s, cfg, back, q3["ticket"], "x4")["why"], str(back == book)])
	var s5 := S._shop(items, Wallet.new(500), S._node(6))
	var w5 := S._cheapest(s5)
	S._take(s5, w5)
	var q5 := T.quote(s5, cfg)
	s5.leave()
	out.append("| 离点后旧请求 | %s（货回他盘 %s） |" % [T.confirm(s5, cfg, T.new_book(), q5["ticket"], "x5")["why"], str(s5.is_merchants(w5.uid) and s5.board.has_item(w5.uid))])
	var s6 := S._shop(items, Wallet.new(500), S._node(5))
	var g6 := S._own(s6, items, &"longsword")
	S._give(s6, g6)
	var sh := Mod119Run.open(s6, {"map.shop": false}).shut()
	out.append("| 关地图商店，盘上有你的长剑 | %s（回你这 %s，店关 %s） |" % [sh["why"] if sh["why"] != "" else "过", str(sh["home"]), str(not s6.active)])
	var s7 := S._shop(items, Wallet.new(100000), S._node(9))
	S._take(s7, S._cheapest(s7))
	var run := Mod119Run.open(s7, {"camp.market": false})
	var r7 := run.confirm(run.quote()["ticket"], "x7")
	out.append("| 营地集市关 camp.market=false | %s |" % (r7["why"] if r7["why"] != "" else "过"))
	var text := "\n".join(out) + "\n"
	var args := OS.get_cmdline_user_args()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)

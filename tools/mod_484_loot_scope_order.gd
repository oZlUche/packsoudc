## MOD-484 证据：godot --headless --path . --script res://tools/mod_484_loot_scope_order.gd -- --out <md>
extends SceneTree

const X := preload("res://core/run/mod_484/mod484_order.gd")


static func _j(a: Array) -> String:
	return " ".join(a) if not a.is_empty() else "—"


func _init() -> void:
	var out := ""
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out = args[i + 1]
	var L: PackedStringArray = []
	var bad := 0
	L.append("# MOD-484 物品自带和套装解锁的掉落效果次序（工具 tools/mod_484_loot_scope_order.gd 生成）")
	L.append("")
	L.append("plain = 不要包的 4×4 盘，packed = 要包的 6×4 盘，地上 = ItemStash。物品自带：ia [ia]、ia2 [—]、ib [ib, 地图 ib_o]、ix [shared, ix]、ig [ig]、包 pack [pack]、套装 a 的包 bag_a [baga]。")
	L.append("套装（按实例计件，注册次序 b 在前）：a 档位表 [3 件: a3a, 地图 a3o, a3b] [1 件: a1a]；b 档位表 [2 件: b2a, shared] [4 件: b4a]。shared 是同一个资源。")
	L.append("掉落修改 Mod484Mark 按施加次序记标记并折出不交换的终值；「终值」= 新建 LootContext 施加 effects_in_scope(loot) 的结果，原 RunState._loot_context 连续调两次也逐项对照。")
	L.append("")
	L.append("| 情形 | 操作 | 物品自带 | 套装解锁 | 合并（loot） | 地图作用域 | 终值 / 抽取 | 批量中途 | 对照 |")
	L.append("|---|---|---|---|---|---|---|---|---|")
	for r: Dictionary in X.look()["rows"]:
		var ok := (r["bad"] as Array).is_empty()
		if not ok:
			bad += 1
		var first := true
		for st: Dictionary in r["rows"]:
			var g: Dictionary = st["got"]
			L.append("| %s | %s | %s | %s | %s | %s | %d / %d | %s | %s |" % [r["name"] if first else "", st["op"], _j(g["items"]), _j(g["sets"]), _j(g["all"]), _j(g["map"]),
				int(st["fold"]), int(st["rolls"]), "是" if bool(st["mid"]) else "", ("一致" if ok else "**不一致** %s" % [r["bad"]]) if first else ""])
			first = false
	var again := str(X.look()) == str(X.look())
	if not again:
		bad += 1
	L.append("")
	L.append("两轮重放逐字一致：%s。连续查询各用新上下文：终值、抽取次数与 _loot_context 每次一致；同一上下文施两次会翻倍（原入口不这样用）。" % ("是" if again else "否"))
	L.append("")
	L.append("观察（不改宿主，交主 Codex）：")
	L.append("- 作包用的包：不计套装件数，但它自带的掉落效果照算。")
	L.append("- 批量操作中途：物品自带读的是当前盘，套装解锁还停在批量前，同一次查询的两半来自不同时刻。")
	L.append("- 同一效果资源挂在物品和套装上：两处各算一次，不去重。")
	L.append("- item_effects_in_scope 不看休眠信仰物（recount 会跳过），读代码所见，本表未造信仰物。")
	L.append("")
	L.append("不一致 %d 组。" % bad)
	var text := "\n".join(L) + "\n"
	print(text)
	if out != "":
		var f := FileAccess.open(out, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	quit(0 if bad == 0 else 1)

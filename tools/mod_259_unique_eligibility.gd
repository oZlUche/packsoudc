## MOD-259：独一道具刹那（chana）放在各处时的资格对照表（一局临时档 free_mode 种子 7 + 真实仓库；每行只改放在哪儿）。
##
##     godot --headless --path . --script res://tools/mod_259_unique_eligibility.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_259_unique.gd")


func _line(name: String, r: Dictionary) -> String:
	var ps: PackedStringArray = []
	for p in r["pieces"]:
		ps.append("%s（%s）" % [String(p["key"]), "+".join(PackedStringArray(p["places"]))])
	return "| %s | %s | %s | %d | %s | %s | %s | %s |" % [name, "能给" if bool(r["ok"]) else "不给", String(r["why"]), int(r["count"]),
		"；".join(ps) if not ps.is_empty() else "—", "—" if r["original"] == null else ("能给" if bool(r["original"]) else "不给"),
		String(r["suspect"]) if String(r["suspect"]) != "" else "—", "无差" if Mod259Unique.check(r).is_empty() else "；".join(Mod259Unique.check(r))]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var lines: PackedStringArray = ["# MOD-259 独一道具再次发放前的资格", "",
		"每行一局新档（free_mode 种子 7），只改刹那放在哪儿。原闸 = UniqueItems.can_give。工具：`tools/mod_259_unique_eligibility.gd`。", "",
		"| 情形 | 本卡 | 原因 | 件数 | 件（身份与视图） | 原闸 | 差异 | 对账 |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	var setups := {
		"哪儿都没有": func(_r: RunState) -> void: pass,
		"待领": func(r: RunState) -> void: r.meta.reward_pending.append(T._make(r)),
		"仓库": func(r: RunState) -> void: r.meta.warehouse.try_add(T._make(r), true),
		"地上": func(r: RunState) -> void: r.storage.insert(T._make(r)),
		"节点存放": func(r: RunState) -> void: (r.modules.get(NodeStorageModule.ID) as NodeStorageModule).nodes[T._other_node(r).id] = [T._make(r)],
		"战利品暂存": func(r: RunState) -> void:
			r.pending_loot = GridInventory.new(Vector2i(6, 6), 0, false)
			r.pending_loot.try_add(T._make(r), true),
		"开着的店（现场 + 存档）": func(r: RunState) -> void:
			var shop := ShopSession.new(T._other_node(r), load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules, r.items, Wallet.new())
			for inst in shop.board.items():
				shop.board.remove((inst as ItemInstance).uid)
			shop.board.try_add(T._make(r), true)
			shop._persist()
			r.events.current_shop = shop,
		"敌人带着 + 待战那一场": func(r: RunState) -> void:
			var n := T._other_node(r)
			n.content["items"] = [{"id": "chana", "carried": true}]
			r.events.pending_battle = {"node": n.id, "type": "fight", "content": n.content.duplicate(true), "kind": "", "loss_cost": 0},
		"市场货架": func(r: RunState) -> void: r.meta.market_stock.append({"id": "chana"}),
	}
	for k in setups:
		var run := T._run()
		(setups[k] as Callable).call(run)
		lines.append(_line(k, T._look(run)))
	var items := ItemDatabase.new()
	items.load_dir()
	var meta := MetaState.new()
	meta.market_stock.append({"id": "chana"})
	lines.append(_line("缺物品表：仅仓库档，市场货架上一件", Mod259Unique.look(&"chana", meta, null, null, null, items.get_def(&"chana"))))
	lines.append(_line("缺物品表、也没定义", Mod259Unique.look(&"chana", meta, null, null)))
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()

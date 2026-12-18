## MOD-219：收藏切档与批量出售保护对照（真实 MetaState / ItemFavorites；原入口 = 直接按 ItemFavorites.toggle、MetaState.sell_selected）。
##
##     godot --headless --path . --script res://tools/mod_219_favorite_scope.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_219_fav.gd")
const F := preload("res://core/run/mod_219/mod219_fav.gd")


func _favs(m: MetaState, ids: Array) -> String:
	var on: Array = ids.filter(func(i: StringName) -> bool: return m.is_favorite(i))
	return "—" if on.is_empty() else ", ".join(on.map(func(i: StringName) -> String: return String(i)))


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var tw := T.twins()
	var ids: Array = [tw[0], tw[1]]
	var cfg := Mod219Config.from({})
	var out: Array[String] = ["# MOD-219 收藏切档与批量出售保护（本层 look / toggle vs 直接按原 ItemFavorites.toggle）", "",
		"两档各一份局外（档 1 / 档 2）。同名不同定义对照：%s / %s（%s）。" % [tw[0], tw[1], "显示名相同" if bool(tw[2]) else "没找到同名对"], "",
		"| 情形 | 本层结果 | 本层之后（档 1 ｜ 档 2） | 原入口之后（档 1 ｜ 档 2） | 与原 |", "|---|---|---|---|---|"]
	var rows := [["档 1 收藏 %s" % tw[0], "plain"], ["档 1 出单，切到档 2 后再按", "switch"], ["只读档按", "readonly"], ["存档写失败", "write"]]
	for cs in rows:
		var a1 := T.meta()
		var a2 := T.meta()
		var b1 := T.meta()
		var b2 := T.meta()
		var why := ""
		ItemFavorites.attach(a1)
		var tk := F.look(tw[0], cfg, 1)
		match String(cs[1]):
			"plain":
				why = F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 1})["why"]
				ItemFavorites.attach(b1)
				ItemFavorites.toggle(tw[0])
			"switch":
				ItemFavorites.attach(a2)
				why = F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 2})["why"]
				ItemFavorites.attach(b1)
				ItemFavorites.attach(b2)     # 原入口：悬浮窗还开着，换档后再点丝带
				ItemFavorites.toggle(tw[0])
			"readonly":
				why = F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 1, "writable": false})["why"]
				ItemFavorites.attach(b1)
				ItemFavorites.toggle(tw[0])
			"write":
				why = F.toggle(tk, cfg, F.new_book(), "r1", {"slot": 1, "save": func() -> bool: return false})["why"]
				ItemFavorites.attach(b1)
				ItemFavorites.toggle(tw[0])
		var mine := "%s ｜ %s" % [_favs(a1, ids), _favs(a2, ids)]
		var orig := "%s ｜ %s" % [_favs(b1, ids), _favs(b2, ids)]
		out.append("| %s | %s | %s | %s | %s |" % [cs[0], "成" if why == "" else why, mine, orig, "一样" if mine == orig else "不同"])
	ItemFavorites.attach(null)
	# 出售保护：副本 vs 真卖
	var m := T.meta()
	var n := T.meta()
	for x in [m, n]:
		for i in 3:
			T.add(x, &"longsword")
		for i in 2:
			T.add(x, &"hardwood_plank")
		x.toggle_favorite(&"longsword")
		(x.warehouse.get_item(1) as ItemInstance).set_locked(true)
	var uids := [1, 2, 3, 4, 5]
	var seen := F.sell_look(m, uids, 0.5, T._db())
	var real := n.sell_selected(uids, 0.5)
	out.append("")
	out.append("一键出售（长剑 ×3 收藏、其中 #1 锁着；木板 ×2）：")
	out.append("")
	out.append("| | 卖出 | 跳过·锁 | 跳过·收藏 | 得钱 | 留下 |")
	out.append("|---|---|---|---|---|---|")
	out.append("| 本层副本预览 | %d | %d | %d | %d | %s |" % [int(seen["count"]), int(seen["locked"]), int(seen["favorite"]), int(seen["funds"]), str(seen["kept"])])
	var left: Array = n.warehouse.items().map(func(it: ItemInstance) -> int: return it.uid)
	left.sort()
	out.append("| 原 sell_selected | %d | %d | %d | %d | %s |" % [int(real["count"]), int(real["locked"]), int(real["favorite"]), int(real["funds"]), str(left)])
	out.append("")
	out.append("「不同」：原丝带换档后还按得动，切的是新档；只读档原入口照切（不存也不拦）；写失败原入口不看。本层三处都拒且不动两档。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)

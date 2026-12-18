## MOD-229：大地守护层逐步对照（真实 free_mode 构筑小样开局、真实奉大地编译）。左 = 改信走本层，右 = 改信走原 select_faith。
##
##     godot --headless --path . --script res://tools/mod_229_temp_layers.gd -- --out [out.md]
extends SceneTree

const Flow := preload("res://tests/run/test_p04_flow.gd")
const Bags := preload("res://tests/inventory/test_bag_effects_209.gd")


func _make(c: TestSupport.Content) -> Array:
	var s := Flow._start(c, 5, true)
	s.board.clear()
	Bags._put(s.board, c.items, &"bag_leather", Vector2i.ZERO)
	Bags._put(s.board, c.items, &"bag_leather", Vector2i(3, 0))
	s.choose_starting_faith(&"earth")
	var g := ItemInstance.create(c.items.get_def(&"brass_plating"))
	s.record_source(g, "search")
	return [s, g]


func _cell(s: RunState, g: ItemInstance) -> String:
	var rec: Variant = s.temp_issued.get("earth_guard")
	var uid := str(int((rec as Dictionary).get("uid", -1))) if rec is Dictionary else "—"
	var blk := Flow._blk(s, g.uid) if s.board.has_item(g.uid) else 0
	return "%s · 格挡 %s · 记录 %s" % [Mod229Temp.state_of(s, g), str(blk) if s.board.has_item(g.uid) else "—", uid]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := TestSupport.load_content("free_mode", ["faiths"])
	var a := _make(c)
	var b := _make(c)
	var out: Array[String] = ["# MOD-229 大地守护：授予、休眠与清除逐步对照", "",
		"搜到的黄铜护板放在大地格（基础格挡 2，守护 +2）。每格：状态 · 正式编译格挡 · temp_issued 记的 uid。", "",
		"| 步 | 动作 | 本层（Mod229Temp.select） | 原入口（RunState.select_faith） |", "|---|---|---|---|"]
	var steps := [
		["入包", func(s: RunState, g: ItemInstance, _mine: bool) -> void: s.board.place(g, Vector2i.ZERO)],
		["放地面", func(s: RunState, g: ItemInstance, _mine: bool) -> void:
			s.board.remove(g.uid)
			s.storage.admit(g)],
		["捡回包", func(s: RunState, g: ItemInstance, _mine: bool) -> void:
			s.storage.remove(g.uid)
			s.board.place(g, Vector2i.ZERO)],
		["不奉神（暂断）", func(s: RunState, _g: ItemInstance, mine: bool) -> void:
			if mine:
				Mod229Temp.select(s, &"")
			else:
				s.select_faith(&"")],
		["回大地", func(s: RunState, _g: ItemInstance, mine: bool) -> void:
			if mine:
				Mod229Temp.select(s, &"earth")
			else:
				s.select_faith(&"earth")],
		["改奉太阳", func(s: RunState, _g: ItemInstance, mine: bool) -> void:
			if mine:
				Mod229Temp.select(s, &"sun")
			else:
				s.select_faith(&"sun")],
		["再回大地", func(s: RunState, _g: ItemInstance, mine: bool) -> void:
			if mine:
				Mod229Temp.select(s, &"earth")
			else:
				s.select_faith(&"earth")],
		["出包再入包", func(s: RunState, g: ItemInstance, _mine: bool) -> void:
			s.board.remove(g.uid)
			s.board.place(g, Vector2i.ZERO)],
	]
	var n := 0
	for st in steps:
		n += 1
		(st[1] as Callable).call(a[0], a[1], true)
		(st[1] as Callable).call(b[0], b[1], false)
		out.append("| %d | %s | %s | %s |" % [n, st[0], _cell(a[0], a[1]), _cell(b[0], b[1])])
	out.append("")
	out.append("差别在第 4、5 步：原入口把「不奉神」当改信，标记清掉、次数已用，回大地也拿不回；本层挂回为休眠（编译不算），回大地恢复。正式改信（第 6 步）两边一样清除，次数不退，改回大地与重新入包都不重发。")
	(a[0] as RunState).dispose()
	(b[0] as RunState).dispose()
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)

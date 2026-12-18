## MOD-169：返营一键入库与食材分流对照（真实 GameFlow + 局外档；原入口 GameFlow.store_all）。
##
##     godot --headless --path . --script res://tools/mod_169_return_store.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_169_store.gd")


func _rows(out: Array[String], name: String, r: Dictionary) -> void:
	for row in r.get("rows", []):
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s |" % [name, row["def"], row["to"], row.get("got", "—"), row.get("why", "") if String(row.get("why", "")) != "" else "—",
			"是" if bool(r.get("action", false)) else "否", "是" if bool(r.get("saved", false)) else "否", String(r.get("why", "")) if String(r.get("why", "")) != "" else ("通过" if bool(r.get("ok", false)) else "")])


func _init() -> void:
	var out: Array[String] = ["# MOD-169 返营一键入库与食材分流（原入口 GameFlow.store_all / MetaState.store_all）", "", "## 调用点", ""]
	for k in Mod169Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod169Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 物品 | 预演 | 实收 | 卡住 | 记动作 | 写档 | 核对 |", "|---|---|---|---|---|---|---|---|"])
	var c := T.GF._content()
	var f := T._flow(c)
	T._put(f, &"wild_berry")
	T._put(f, &"bandage")
	_rows(out, "分流开", T._confirm(Mod169Run.attach(f), "1"))
	f = T._flow(c)
	T._put(f, &"wild_berry")
	_rows(out, "分流关", T._confirm(Mod169Run.attach(f, {Mod169Config.SPLIT: false}), "1"))
	f = T._flow(c, false, Vector2i(2, 1))
	f.meta.board = GridInventory.new(RunState.BOARD_SIZE, MetaState.BOARD_ID, true)
	T._put(f, &"bag_leather", Vector2i(0, 0))
	for i in 3:
		T._put(f, &"bandage")
	var m := Mod169Run.attach(f)
	_rows(out, "满仓、包上三件", T._confirm(m, "1"))
	_rows(out, "连续再按", T._confirm(m, "2"))
	f = T._flow(c)
	T._put(f, &"bandage")
	f.newer_slot = 1
	_rows(out, "写档失败", T._confirm(Mod169Run.attach(f), "1"))
	f.newer_slot = 0
	T.Support.cleanup(T.PREFIX)
	var path := ""
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var text := "\n".join(out) + "\n"
	if path != "":
		var fh := FileAccess.open(path, FileAccess.WRITE)
		fh.store_string(text)
	else:
		print(text)
	quit()

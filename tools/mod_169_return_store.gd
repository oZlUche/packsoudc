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
	var band: ItemInstance = T._put(f, &"bandage")
	f.newer_slot = 1
	var ro := T._confirm(Mod169Run.attach(f), "1")
	var ro_board := f.meta.board.has_item(band.uid)
	f.newer_slot = 0
	var good := f.meta_path
	var blocker: String = T.Support.paths(T.PREFIX + "_block")["meta"]
	var fa := FileAccess.open(blocker, FileAccess.WRITE)
	fa.store_string("x")
	fa.close()
	f.meta_path = blocker + "/meta.json"
	var mw := Mod169Run.attach(f)
	var wf := T._confirm(mw, "1")
	var wf_board := f.meta.board.has_item(band.uid)
	var replay := mw.confirm("1", {})
	f.meta_path = good
	var fixed := T._confirm(mw, "2")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(blocker))
	out.append_array(["", "## 只读预拒与实际写错", "", "| 情形 | 回执 | 真局外档 | 搬了几件 | 记动作 | 写盘 |", "|---|---|---|---|---|---|",
		"| 只读档位（更新版本的存档） | %s | 纱布仍在板上：%s | %d | %s | %s |" % [String(ro["why"]), "是" if ro_board else "否", int(ro.get("moved", 0)), "是" if bool(ro.get("action", false)) else "否", "是" if bool(ro.get("saved", false)) else "否"],
		"| 实际写错（档位路径写不进去） | %s | 纱布仍在板上：%s；未动：%s | %d | %s | %s |" % [String(wf["why"]), "是" if wf_board else "否", "是" if bool(wf.get("untouched", false)) else "否", int(wf.get("moved", 0)), "是" if bool(wf.get("action", false)) else "否", "是" if bool(wf.get("saved", false)) else "否"],
		"| 同号再交 | %s（回放：%s） | — | — | — | — |" % [String(replay.get("why", "")), "是" if bool(replay.get("replay", false)) else "否"],
		"| 同档修好后新号重查 | %s | 纱布进主仓：%s | %d | %s | %s |" % ["通过" if bool(fixed["ok"]) else String(fixed["why"]), "是" if f.meta.warehouse.has_item(band.uid) else "否", int(fixed.get("moved", 0)), "是" if bool(fixed.get("action", false)) else "否", "是" if bool(fixed.get("saved", false)) else "否"]])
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

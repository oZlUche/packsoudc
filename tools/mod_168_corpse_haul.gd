## MOD-168：尸体掉落与搜索收获合并对照（真实 free_mode 构筑小样；原入口 RunState._offer_loot）。
##
##     godot --headless --path . --script res://tools/mod_168_corpse_haul.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_168_haul.gd")


func _row(out: Array[String], name: String, r: Dictionary) -> void:
	var stamped := int(r.get("stamped", 0))
	out.append("| %s | %s | %d | %d | %s | %s | %s | %d | %s |" % [name, String((r.get("batch", {}) as Dictionary).get("kind", "—")), (r.get("rows", []) as Array).size(), stamped,
		"是" if bool(r.get("merged", false)) else "否", str(r.get("size", "—")), "回放" if bool(r.get("replay", false)) else str(r.get("commit", "—")),
		int(r.get("events", 0)), "通过" if bool(r.get("ok", false)) else String(r.get("why", ""))])


func _init() -> void:
	var out: Array[String] = ["# MOD-168 尸体掉落与搜索收获合并（free_mode 构筑小样；原入口 RunState._offer_loot）", "", "## 调用点", ""]
	for k in Mod168Run.HOST_POINTS:
		out.append("- %s：%s" % [k, Mod168Run.HOST_POINTS[k]])
	out.append_array(["", "## 情形", "", "| 情形 | 批次 | 件数（含已待取） | 新词条 | 并箱 | 尺寸 | 批次号后 | 待取事件 | 核对 |", "|---|---|---|---|---|---|---|---|---|"])
	var c := TestSupport.load_content("free_mode")
	var s := T._start(c)
	var m := Mod168Run.attach(s)
	var ns := T._battles(s)
	var def := A2Def.of(s)
	_row(out, "空箱", m.offer(GridInventory.new(Vector2i(4, 3), 0, false), true))
	var a := T._corpse(s, ns[0], [def, def])
	_row(out, "同名两件", m.offer(a, true))
	_row(out, "同一份再通知", m.offer(a, true))
	_row(out, "背景包尸体并入", m.offer(T._corpse(s, ns[1], [def], [&"bag_leather"]), true))
	var many: Array = []
	for i in 14:
		many.append(&"ration")
	_row(out, "放不下扩高", m.offer(LootPacker.board_of(T._ids(many), Vector2i(6, 6), s.items), true))
	s.dispose()
	var off := T._start(c, {T.K.AFFIX_NEW: false})
	var mo := Mod168Run.attach(off)
	_row(out, "关新词条", mo.offer(T._corpse(off, T._battles(off)[0], [def, def]), true))
	off.dispose()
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


class A2Def:
	static func of(s: RunState) -> StringName:
		return T.A2._affix_def(s.items).id

## MOD-200 食堂菜单保存、改名和删除对照表（真 GameFlow + 真食堂；隔离局外档）：
##     godot --headless --path . --script res://tools/mod_200_menu_library.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_200/mod200_menu_library.gd")
const T := preload("res://tests/run/test_mod_200_menu_library.gd")
const S := preload("res://tests/run/flow_support.gd")
const SEED := 20261900


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _row(name: String, how: String, f: GameFlow, reply: String) -> String:
	return "| %s | %s | %s | %s | %s |" % [name, how, reply, " ".join(PackedStringArray(T.names(f))), " ".join(PackedStringArray(T.disk_names(f)))]


static func _r(r: Dictionary) -> String:
	return ("成" + ("（重放）" if bool(r.get("replayed", false)) else "")) if bool(r.get("ok", false)) else String(r.get("why", ""))


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 回答 | 内存 | 盘上 |", "|---|---|---|---|---|"]
	var f := T.flow("tool")
	var g: Mod200MenuLibrary = Q.new(f)
	T.abc(g)
	var refs: Array = g.list()["menus"].map(func(m): return m["ref"])
	rows.append(_row("删 A", "MOD-200", f, _r(g.delete(refs[0], "d1"))))
	rows.append(_row("重复删 A", "MOD-200", f, _r(g.delete(refs[0], "d1"))))
	rows.append(_row("拿旧序号改 B", "MOD-200", f, _r(g.rename(refs[1], "B2"))))
	var held := T.block(f.meta_path)
	rows.append(_row("写不进：改 C", "MOD-200", f, _r(g.rename(refs[2], "C2", "r"))))
	T.unblock(held)
	rows.append(_row("重试改 C", "MOD-200", f, _r(g.rename(refs[2], "C2", "r"))))
	f.module_switches = {Mod05CampKeys.CANTEEN_COOK: false}
	rows.append(_row("编辑关：删 C", "MOD-200", f, _r(g.delete(refs[2]))))
	f.module_switches = {}
	S.cleanup(T.PREFIX + "tool")
	var h := T.flow("tool_orig")
	T.abc(Q.new(h))
	rows.append(_row("删 0 号（A）", "原入口", h, "成" if h.canteen_delete_menu(0) else "否"))
	rows.append(_row("拿旧序号 1 改 B", "原入口", h, "成" if h.canteen_rename_menu(1, "B2") else "否"))
	held = T.block(h.meta_path)
	var ok := h.canteen_rename_menu(0, "X")
	T.unblock(held)
	rows.append(_row("写不进：改 0 号", "原入口", h, "成" if ok else "否"))
	S.cleanup(T.PREFIX + "tool_orig")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

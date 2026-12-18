## MOD-184 保存退出与未成交交易的恢复对照表（真 GameFlow，出生点旁的商店；隔离局档）：
##     godot --headless --path . --script res://tools/mod_184_quit_save.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_184/mod184_quit_save.gd")
const T := preload("res://tests/run/test_mod_184_quit_save.gd")
const S := preload("res://tests/run/flow_support.gd")
const SEED := 20261884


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


static func _row(name: String, how: String, ok: bool, why: String, ret: String, screen: String, kept: String) -> String:
	return "| %s | %s | %s | %s | %s | %s | %s |" % [name, how, "成" if ok else "否", why, ret, screen, kept]


static func _ret(r: Dictionary) -> String:
	var rt: Dictionary = r.get("returned", {})
	return "我 %d / 商 %d" % [(rt.get("mine", []) as Array).size(), (rt.get("theirs", []) as Array).size()]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 写成 | 原因 | 撤桌退回 | 之后在哪 | 盘上局档 |", "|---|---|---|---|---|---|---|"]
	var got := T.shop_flow("tool")
	if got.is_empty():
		return "出生点旁没有商店"
	var f: GameFlow = got["f"]
	var r := Q.save(f)
	rows.append(_row("空桌", "MOD-184 save", bool(r["ok"]), r["why"], _ret(r), "原处", "新"))
	T.both_ways(f)
	r = Q.save(f)
	rows.append(_row("双向摆货", "MOD-184 save", bool(r["ok"]), r["why"], _ret(r), "原处", "新"))
	T.both_ways(f)
	f.newer_slot = 1
	r = Q.save(f)
	rows.append(_row("只读位", "MOD-184 save", bool(r["ok"]), r["why"], _ret(r), "原处", "不动"))
	f.newer_slot = 0
	var last := FileAccess.get_file_as_string(f.save_path)
	T.both_ways(f)
	var held := T.block(f)
	r = Q.save_and_quit(f, false)
	var same := FileAccess.get_file_as_string(f.save_path) == last
	rows.append(_row("注入写错（提示关）", "MOD-184 退出", bool(r["ok"]), r["why"], _ret(r),
		"菜单" if f.screen == GameFlow.Screen.MAIN_MENU else "原处", "上一份" if same else "?"))
	DirAccess.remove_absolute(held)
	r = Q.save_and_quit(f)
	rows.append(_row("再次保存", "MOD-184 退出", bool(r["ok"]), r["why"], _ret(r),
		"菜单" if f.screen == GameFlow.Screen.MAIN_MENU else "原处", "新"))
	S.cleanup(T.PREFIX + "tool")
	var g_got := T.shop_flow("tool_orig")
	var g: GameFlow = g_got["f"]
	var g_last := FileAccess.get_file_as_string(g.save_path)
	T.both_ways(g)
	var gh := T.block(g)
	var ok := g.save_and_quit()
	rows.append(_row("注入写错", "原 save_and_quit", ok, "", "撤了", "菜单" if g.screen == GameFlow.Screen.MAIN_MENU else "原处",
		"上一份（之后的进度丢）" if FileAccess.get_file_as_string(g.save_path) == g_last else "?"))
	DirAccess.remove_absolute(gh)
	S.cleanup(T.PREFIX + "tool_orig")
	var h_got := T.shop_flow("tool_newer")
	var h: GameFlow = h_got["f"]
	var newer := JSON.stringify({"version": RunState.SAVE_VERSION + 1, "chapter": "x"})
	var w := FileAccess.open(h.save_path, FileAccess.WRITE)
	w.store_string(newer)
	w.close()
	r = Q.save(h)
	rows.append(_row("盘上新版局档", "MOD-184 save", bool(r["ok"]), r["why"], _ret(r), "原处", "新版原样"))
	var ok2 := h.save()
	rows.append(_row("盘上新版局档", "原 save", ok2, "", "撤了", "原处", "被盖掉" if FileAccess.get_file_as_string(h.save_path) != newer else "原样"))
	S.cleanup(T.PREFIX + "tool_newer")
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

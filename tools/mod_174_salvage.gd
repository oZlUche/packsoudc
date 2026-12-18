## MOD-174 不可续玩局档的物品打捞与备份对照表（真 GameFlow + 真 SaveSlots，隔离目录 user://mod174_tool_*，用 173 冻结样本）：
##     godot --headless --path . --script res://tools/mod_174_salvage.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时目录用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_174/mod174_salvage.gd")
const T := preload("res://tests/run/test_mod_174_salvage.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const ROOT := "user://mod174_tool_slots"
const SEED := 20261874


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


static func _row(name: String, how: String, f: GameFlow, c: TestSupport.Content, r: Dictionary) -> String:
	return "| %s | %s | %s | %s | %d | %d | %s | %s |" % [name, how, String(r.get("account", "")), String(r.get("backup_state", "")),
		T.ids(f).size(), T.disk_ids(c, f).size(), "在" if RunSave.exists(f.save_path) else "挪走", "写" if bool(r.get("notice", false)) else "无"]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var c = NodeScreens._content()
	var rows: Array[String] = ["| 情形 | 走法 | 入账 | 备份 | 内存仓库 | 盘上仓库 | 原位局档 | 提示 |", "|---|---|---|---|---|---|---|---|"]
	T.wipe(ROOT)
	var f := T.open(c, ROOT)
	T.put(f, T.void_text())
	var held := T.block(f.meta_path)
	f.continue_run()
	var orig := {"account": "未核", "backup_state": "ok" if f.run_backup != "" else "failed",
		"notice": FileAccess.file_exists(f.slots.repair_path(1))}
	rows.append(_row("局外写失败", "原 continue_run", f, c, orig))
	T.unblock(held)
	var g := T.open(c, ROOT)
	rows.append(_row("重启后", "原 continue_run", g, c, {"account": "", "backup_state": ""}))
	T.wipe(ROOT)
	f = T.open(c, ROOT)
	T.put(f, T.void_text())
	held = T.block(f.meta_path)
	var r := Q.salvage(f)
	rows.append(_row("局外写失败", "MOD-174", f, c, r))
	T.unblock(held)
	g = T.open(c, ROOT)
	rows.append(_row("重启后从备份补", "MOD-174", g, c, Q.salvage(g, true, String(r["backup"]))))
	T.wipe(ROOT)
	f = T.open(c, ROOT)
	T.put(f, T.void_text())
	var jammed := T.jam(f)
	rows.append(_row("备份挪不成", "MOD-174", f, c, Q.salvage(f)))
	T.unjam(jammed)
	g = T.open(c, ROOT)
	rows.append(_row("第一次重启", "MOD-174", g, c, Q.salvage(g)))
	g = T.open(c, ROOT)
	rows.append(_row("第二次重启（原位已空）", "MOD-174", g, c, Q.salvage(g)))
	T.wipe(ROOT)
	f = T.open(c, ROOT)
	T.put(f, T.void_text())
	rows.append(_row("提示关", "MOD-174", f, c, Q.salvage(f, false)))
	T.put(f, T.void_text(true))
	rows.append(_row("无可捞", "MOD-174", f, c, Q.salvage(f)))
	var d := T.R._run_v4()
	d["version"] = RunState.SAVE_VERSION + 1
	T.put(f, JSON.stringify(d))
	AtomicFile.remove(AtomicFile.prev_path(f.save_path))
	rows.append(_row("新版本档", "MOD-174", f, c, Q.salvage(f)))
	T.wipe(ROOT)
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

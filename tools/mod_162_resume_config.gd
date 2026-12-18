## MOD-162 正式续玩与历史回放配置来源的对照表（真 RunState；局档开局关 items.honor、progress.xp、hunters，JSON 读回）：
##     godot --headless --path . --script res://tools/mod_162_resume_config.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_162/mod162_resume_config.gd")
const T := preload("res://tests/run/test_mod_162_resume_config.gd")
const SEED := 20261862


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


static func _cell(r: Dictionary, key: String) -> String:
	if not bool(r.get("ok", false)):
		return String(r.get("why", ""))
	var row: Dictionary = T._row(Q.rows(r), key)
	return "%s（%s）" % ["开" if bool(row.get("value", false)) else "关", String(row.get("source", ""))]


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var d := T._save(c, T.OFF)
	var old: Dictionary = d.duplicate(true)
	for k in ["mod08", "mod09", "mod09_ledger"]:
		old.erase(k)
	old["module_switches"] = {}
	var cases := [
		["续玩：当前设置空表", T._resume(c, d, {}), d],
		["续玩：未传设置", T._resume(c, d, null), d],
		["续玩：当前关军功", T._resume(c, d, {"items.honor": false}), d],
		["续玩：当前开猎手", T._resume(c, d, {"hunters": true}), d],
		["回放：原快照", T._replay(c, d), d],
		["回放：缺键旧档", T._replay(c, old), old],
	]
	var rows: Array[String] = ["| 情形 | 军功 items.honor | 经验 progress.xp | 猎手 hunters | 重新打开 | 事件账 |", "|---|---|---|---|---|---|"]
	for row in cases:
		var r: Dictionary = row[1]
		var re := Q.resuming(r, row[2])
		var opened: Array = (re["items"] as Array) + (re["progress"] as Array) + (re["modules"] as Array)
		var ledger := "—"
		if r.get("state") != null:
			ledger = "有" if (r["state"] as RunState).mod09_ledger.has("battle:x:1") else "空"
		rows.append("| %s | %s | %s | %s | %s | %s |" % [row[0], _cell(r, "items.honor"), _cell(r, "progress.xp"), _cell(r, "hunters"),
			", ".join(opened) if not opened.is_empty() else "—", ledger])
		T._drop(r)
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)

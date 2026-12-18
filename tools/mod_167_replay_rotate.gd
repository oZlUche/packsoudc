## MOD-167 新局首场回放与旧回放保留的对照表（隔离临时目录 user://mod167_tool_slots，两个存档位，真 RunReplays 写读）：
##     godot --headless --path . --script res://tools/mod_167_replay_rotate.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时目录用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_167/mod167_replay_rotate.gd")
const T := preload("res://tests/run/test_mod_167_replay_rotate.gd")
const N272 := preload("res://tests/battle/test_battle_narrator_272.gd")
const ROOT := "user://mod167_tool_slots"
const SEED := 20261867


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


static func _runs(slot: int) -> String:
	var runs: Dictionary = Q.status(T._slot(slot, ROOT), "new_b")["runs"]
	var keys := runs.keys()
	keys.sort()
	var parts: Array[String] = []
	for k in keys:
		parts.append("%s×%d" % [k, int(runs[k])])
	return " ".join(parts) if not parts.is_empty() else "（空）"


static func _row(name: String, how: String, w: Dictionary) -> String:
	var got := String(w.get("path", "")).get_file()
	return "| %s | %s | %s | %s | %s | %s |" % [name, how, got if got != "" else String(w.get("why", "")),
		_runs(1), _runs(2), ", ".join(PackedStringArray(w.get("left", [])))]


static func table() -> String:
	var r: BattleResult = N272._result()
	var s1 := T._slot(1, ROOT)
	var rows: Array[String] = ["| 情形 | 走法 | 这场写成 / 原因 | 1 号存档位 | 2 号存档位 | 待清理 |", "|---|---|---|---|---|---|"]
	T.seed_slots(r, ROOT)
	T.block_first(s1, "new_b")
	var p := T.legacy(s1, "new_b", r, 1)
	rows.append(_row("首写失败", "原顺序", {"path": p, "why": "写失败"}))
	T.seed_slots(r, ROOT)
	T.block_first(s1, "new_b")
	rows.append(_row("首写失败", "MOD-167", T._w(s1, "new_b", r, 1)))
	T.seed_slots(r, ROOT)
	rows.append(_row("无存档位", "MOD-167", T._w("", "new_b", r, 1)))
	rows.append(_row("开关关着", "MOD-167", T._w(s1, "new_b", r, 1, false)))
	rows.append(_row("取消", "MOD-167", T._w(s1, "new_b", r, 1, true, true)))
	rows.append(_row("开关重开后首场", "MOD-167", T._w(s1, "new_b", r, 2)))
	rows.append(_row("第二场", "MOD-167", T._w(s1, "new_b", r, 3)))
	T.seed_slots(r, ROOT)
	var sub := T.stick(s1, "old_a")
	rows.append(_row("首场写成、旧局删不掉", "MOD-167", T._w(s1, "new_b", r, 1)))
	rows.append(_row("恢复（仍挡着）", "只清理", Q.recover(s1, "new_b")))
	DirAccess.remove_absolute(sub)
	rows.append(_row("恢复（挡着的拿掉）", "只清理", Q.recover(s1, "new_b")))
	rows.append(_row("再恢复", "只清理", Q.recover(s1, "new_b")))
	T._wipe(ROOT)
	return "\n".join(rows)

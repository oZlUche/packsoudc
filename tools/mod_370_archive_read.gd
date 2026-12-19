## MOD-370 证据表：隔离目录 user://mod370/tool 摆齐各种残缺档案（同测试的 _mixed），照原 BattleArchive 列与读，独立逐份判定。
## godot --headless --path . --script res://tools/mod_370_archive_read.gd
extends SceneTree

const T := preload("res://tests/run/test_mod_370_archive.gd")
const X := preload("res://core/run/mod_370/mod370_archive.gd")


func _init() -> void:
	var dir := X.fresh_dir("tool")
	T._mixed(dir, true)
	var c := X.look(dir)
	var out: Array[String] = ["# MOD-370 残缺档案并列", "",
		"文件 %d 个，读前读后字节相同：%s；原 stems %d 个，按名升序 %s；list %d 场，新的在前 %s。" % [int(c["files"]), str(c["same_bytes"]),
			(c["stems"] as Array).size(), str(c["order_ok"]), (c["listed"] as Array).size(), str(c["newest_first"])], "",
		"不认识的文件：%s" % ", ".join(c["unknown"]), "",
		"| 主干 | 有哪几份 | 回放（独立判定） | 日志 | 原 stems | 原 list（位置） | 还原 | 事件 | 胜方 | 时长 | 列不出原因 | 与日志头一致 | 像正常空战斗 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for r in c["rows"]:
		out.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [String(r["stem"]).get_slice("_a_", 1), "+".join(r["has"]),
			r["replay"], "%s（%d 条，坏 %d）" % [r["trace"], int(r["trace_lines"]), int(r["trace_bad"])], "是" if bool(r["in_stems"]) else "否",
			("是（%d）" % int(r["list_pos"])) if bool(r["listed"]) else "否", "是" if bool(r["restored"]) else "否", int(r["events"]),
			str(r["winner"]), str(r["duration"]), r["why"], "是" if bool(r["same_as_trace"]) else "否", "**是**" if bool(r["looks_normal_empty"]) else ""])
	X.clear(dir)
	print("\n".join(out))
	quit(0)

## MOD-359 导出包对照表（只在 user://test_mod359/ 里造虚拟目录，跑完删掉；不碰真实校准、日志与诊断目录，不上传）：
##     godot --headless --path . --script res://tools/mod_359_archive_check.gd -- --table
## 退出 0 = 各情形结论合预期、原件都不变，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样。
extends CliTool

const Q := preload("res://core/run/mod_359/mod359_archive_check.gd")
const T := preload("res://tests/run/test_mod_359_archive_check.gd")
const SEED := 20263590

static var all_ok := true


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
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 各行结论 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "合预期" if all_ok else "不合预期"])
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _j(a: Array) -> String:
	return "，".join(a) if not a.is_empty() else "—"


static func table() -> String:
	var lines: Array[String] = ["## 各情形", "", "| 情形 | 原返回 | 结论 | 包内文件 | 缺 | 多 | 内容不同 | 重复 | 空目录没目录项 | 原返回 = 文件数 | 原件不变 |",
		"|---|---:|---|---:|---|---|---|---|---|---|---|"]
	var out := T.ROOT.path_join("out")
	var cases: Array = []
	T.wipe()
	cases.append(["嵌套 + 中文名 + 空文件 + 空子目录", T.fixture(), out.path_join("a.zip"), Q.OK_FULL])
	var detail := {}
	for c in cases:
		DirAccess.make_dir_recursive_absolute(out)
		var r := Q.check(c[2], c[1])
		detail = r
		lines.append(_row(c[0], r, c[3]))
	T.wipe()
	var empty := T.ROOT.path_join("src/calibration")
	DirAccess.make_dir_recursive_absolute(empty)
	DirAccess.make_dir_recursive_absolute(out)
	lines.append(_row("空目录 + 缺目录", Q.check(out.path_join("e.zip"), [empty, T.ROOT.path_join("src/battle_logs")] as Array[String]), Q.EMPTY))
	T.wipe()
	var a := T.ROOT.path_join("src/x/calibration")
	var b := T.ROOT.path_join("src/y/calibration")
	T.put(a.path_join("runs.jsonl"), "A")
	T.put(b.path_join("runs.jsonl"), "BB")
	T.put(b.path_join("only_b.jsonl"), "b")
	DirAccess.make_dir_recursive_absolute(out)
	var same := Q.check(out.path_join("s.zip"), [a, b] as Array[String])
	lines.append(_row("两个同名目录（父目录不同）", same, Q.MISMATCH))
	var zr := ZIPReader.new()
	var got := ""
	if zr.open(out.path_join("s.zip")) == OK:
		got = zr.read_file("calibration/runs.jsonl").get_string_from_utf8()
		zr.close()
	T.wipe()
	var dirs := T.fixture()
	var held := out.path_join("held.zip")
	DirAccess.make_dir_recursive_absolute(held)
	lines.append(_row("目标位置被目录占住", Q.check(held, dirs), Q.FAILED))
	T.wipe()
	lines.append_array(["", "## 第一行的包内条目（读包列出的原样）", ""])
	for n in detail["archive"]["names"]:
		lines.append("- `%s`%s" % [n, "（%d 字节）" % int(detail["archive"]["files"][n]["size"]) if (detail["archive"]["files"] as Dictionary).has(n) else ""])
	lines.append("")
	lines.append("读包时目录项会按文件路径补出（顶层目录项因此列两次），里层空目录 `diagnostics/pinned/` 没有条目。")
	lines.append("同名目录那一包：`calibration/runs.jsonl` 有两条，按名字读出来的是 `%s`（源里两份分别是 `A`、`BB`）。" % got)
	return "\n".join(lines)


static func _row(label: String, r: Dictionary, want: String) -> String:
	var ok: bool = String(r["verdict"]) == want and bool(r["source_same"])
	all_ok = all_ok and ok
	return "| %s | %d | %s | %d | %s | %s | %s | %s | %s | %s | %s |" % [label, r["count"], r["verdict"], r["file_entries"], _j(r["missing"]), _j(r["extra"]),
		_j(r["differ"]), _j(r["dups"]), _j(r["lost_dirs"]), "是" if r["count_same"] else "否", "是" if r["source_same"] else "否"]

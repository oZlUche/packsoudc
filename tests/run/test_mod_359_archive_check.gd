## MOD-359：校准数据导出包与原始目录对照（只在 user://test_mod359/ 里造虚拟快照、诊断与对战日志，跑完删掉）
extends RefCounted

const Q := preload("res://core/run/mod_359/mod359_archive_check.gd")
const ROOT := "user://test_mod359"


static func wipe(path: String = ROOT) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for d in DirAccess.get_directories_at(path):
		wipe(path.path_join(d))
	for f in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	DirAccess.remove_absolute(path)


static func put(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


## 三个虚拟目录：校准（两份 jsonl + 一个空文件）、对战日志（嵌套 + 中文名）、诊断（嵌套 + 空的子目录）
static func fixture() -> Array[String]:
	var cal := ROOT.path_join("src/calibration")
	var logs := ROOT.path_join("src/battle_logs")
	var diag := ROOT.path_join("src/diagnostics")
	put(cal.path_join("snapshots.jsonl"), "{\"seed\": 1}\n{\"seed\": 2}\n")
	put(cal.path_join("runs.jsonl"), "{\"run_id\": \"run-a\"}\n")
	put(cal.path_join("empty.jsonl"), "")
	put(logs.path_join("run-a/0001.json"), "{\"winner\": 0}")
	put(logs.path_join("run-a/战斗记录.json"), "{\"winner\": 1}")
	put(diag.path_join("battles/b1/info.json"), "{}")
	DirAccess.make_dir_recursive_absolute(diag.path_join("pinned"))
	return [cal, logs, diag] as Array[String]


static func run_full(t: TestCase) -> void:
	t.begin("MOD-359 · 嵌套、中文文件名、空文件、空子目录：重开归档逐项比字节和相对路径；原件不变")
	wipe()
	var dirs := fixture()
	var zip := ROOT.path_join("out/a.zip")
	DirAccess.make_dir_recursive_absolute(zip.get_base_dir())
	var r := Q.check(zip, dirs)
	t.eq(r["verdict"], Q.OK_FULL, "对得上")
	t.eq(r["count"], 6, "原返回 6 个文件")
	t.check(bool(r["count_same"]), "原返回 = 包里文件条目数")
	t.eq([r["missing"], r["extra"], r["differ"], r["dups"]], [[], [], [], []], "不缺、不多、不变、不重复")
	t.check((r["archive"]["files"] as Dictionary).has("battle_logs/run-a/战斗记录.json"), "中文文件名原样进包")
	t.eq(r["archive"]["files"]["calibration/empty.jsonl"]["size"], 0, "空文件进包，0 字节")
	t.check(bool(r["root_dirs"]), "三个顶层目录项都在")
	t.eq(r["lost_dirs"], ["diagnostics/pinned/"], "里层的空目录没有目录项（原打包只给顶层留）")
	t.check(bool(r["source_same"]), "原件不变")
	wipe()


static func run_empty_missing(t: TestCase) -> void:
	t.begin("MOD-359 · 空目录、缺目录：照样成包，只有顶层目录项 = 空包，不是失败")
	wipe()
	var empty := ROOT.path_join("src/calibration")
	DirAccess.make_dir_recursive_absolute(empty)
	var gone := ROOT.path_join("src/battle_logs")
	var zip := ROOT.path_join("out/e.zip")
	DirAccess.make_dir_recursive_absolute(zip.get_base_dir())
	var r := Q.check(zip, [empty, gone] as Array[String])
	t.eq([r["count"], r["verdict"]], [0, Q.EMPTY], "0 个文件：空包")
	t.eq(r["archive"]["dirs"], ["calibration/", "battle_logs/"], "两个顶层目录项（缺的那个也留）")
	t.eq(r["inventory"]["missing"], [gone], "登记里列出缺的目录")
	t.eq(r["lost_dirs"], [], "顶层空目录有目录项")
	wipe()


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-359 · 两个同名目录（父目录不同）：写进同一前缀，重名条目重复、后写的覆盖不了先读的")
	wipe()
	var a := ROOT.path_join("src/x/calibration")
	var b := ROOT.path_join("src/y/calibration")
	put(a.path_join("runs.jsonl"), "A")
	put(b.path_join("runs.jsonl"), "BB")
	put(b.path_join("only_b.jsonl"), "b")
	var zip := ROOT.path_join("out/s.zip")
	DirAccess.make_dir_recursive_absolute(zip.get_base_dir())
	var r := Q.check(zip, [a, b] as Array[String])
	t.eq(r["inventory"]["clashes"], ["calibration"], "登记：顶层同名")
	t.eq(r["inventory"]["dup_paths"], ["calibration/runs.jsonl"], "登记：同一相对路径出现两次")
	t.eq(r["count"], 3, "原返回 3（两份 runs 都算）")
	t.eq(r["dups"], ["calibration/runs.jsonl"], "包里 runs.jsonl 有两条")
	t.eq(r["verdict"], Q.MISMATCH, "判对不上")
	t.check(bool(r["source_same"]), "原件不变")
	wipe()


static func run_unwritable(t: TestCase) -> void:
	t.begin("MOD-359 · 不可写目标：原返回 -1，判失败，不留包；原件不变")
	wipe()
	var dirs := fixture()
	var held := ROOT.path_join("out/held.zip")
	DirAccess.make_dir_recursive_absolute(held)     # 目标位置被目录占住
	var r := Q.check(held, dirs)
	t.eq([r["count"], r["verdict"]], [-1, Q.FAILED], "失败")
	t.check(DirAccess.dir_exists_absolute(held), "占位目录原样")
	t.check(bool(r["source_same"]), "原件不变")
	wipe()

## MOD-180：修复报告消费与展示对照表（隔离临时目录；候选与原版各走一遍）。
##
##     godot --headless --path . --script res://tools/mod_180_repair_report.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_180_repair_report.gd")
const N := preload("res://core/run/mod_180/mod180_notice.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	var lines: Array[String] = ["| 步骤 | 档 | 候选摘要 | 候选状态 | 原版摘要 | 文件还在（候选 / 原版） |", "|---|---|---|---|---|---|"]
	var c := T._flow("toolc")
	var h := T._flow("toolh")
	for f in [c, h]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("%s/2" % f.slots.root))
	var n := N.new()
	var row := func(step: String) -> void:
		var a := n.take(c)
		var b := h.repair_notice()
		lines.append("| %s | %d | %s | %s | %s | %s / %s |" % [step, c.slot, a.left(24), n.states.get(N.slot_key(c), "none"), b.left(24),
			FileAccess.file_exists(N.path_of(c)), FileAccess.file_exists(N.path_of(h))])
	T._report(c, 2)
	T._report(h, 2)
	row.call("一号档两件退款")
	row.call("同一开机再看")
	c.slot = 2
	h.slot = 2
	row.call("切到二号档")
	c.slot = 1
	h.slot = 1
	row.call("切回一号档")
	for f in [c, h]:
		var w := FileAccess.open(N.path_of(f), FileAccess.WRITE)
		w.store_string("{ bad")
		w.close()
	row.call("坏报告")
	T._wipe("toolc")
	T._wipe("toolh")
	return "\n".join(lines) + "\n"

## MOD-165：纪念物持有、能力资格与浮窗显示许可的对照表（真实序章二开局；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_165_keepsake_ability.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_165_keepsake_ability.gd")
const T2 := preload("res://tests/run/test_tutorial2.gd")
const M := preload("res://core/run/mod_165/mod165_keepsake.gd")

const CFGS := [["缺键", {}], ["开", {"assist.node_tooltips": true}], ["关", {"assist.node_tooltips": false}], ["非布尔", {"assist.node_tooltips": "x"}]]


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
	var c := T2._content()
	var lines: Array[String] = ["| 场景 | 许可 | 持有 | 能力 | 原 has_ability | 浮窗 | 来源 / 原因 | 原 tooltips_enabled | 待取通知 |", "|---|---|---|---|---|---|---|---|---|"]
	for scene in ["首次进入", "再次出发", "跳过序章后开局", "缺望远镜"]:
		var f := T._flow(c)
		match scene:
			"首次进入":
				f.new_run()
			"再次出发":
				f.new_run()
				f.take_notes()
				f.to_main_menu()
				RunSave.remove(T.SAVE)
				f.new_run()
			"跳过序章后开局":
				f.skip_prologue()
				f.begin_direct(T._p2(f), 1)
			"缺望远镜":
				f.new_run()
				f.meta.keepsakes.erase(&"spyglass")
		for cfg in CFGS:
			var tip := M.tooltips(f, cfg[1])
			lines.append("| %s | %s | %s | %s | %s | %s | %s / %s | %s | %d |" % [scene, cfg[0], ",".join(f.meta.keepsakes.map(func(x): return String(x))),
				",".join(M.abilities(f).keys()), f.has_ability(M.TOOLTIPS), tip["show"], tip["source"], tip["why"], f.tooltips_enabled(), M.pending_notes(f)])
		RunSave.remove(T.SAVE)
		MetaSave.remove(T.META)
	return "\n".join(lines) + "\n"

## MOD-156：核心战首胜提交对照表（真实开局到核心、真实存档写入与失败；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_156_core_clear.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_156_core_clear.gd")
const P01 := preload("res://tests/run/test_p01_first_clear.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const S := preload("res://tests/run/flow_support.gd")
const C := preload("res://core/run/mod_156/mod156_clear.gd")

const CASES := ["正常提交", "局内档写失败", "局外档写失败", "沙漏（无后继）", "后继已解锁", "提交后再提交"]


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
	var c := Base._content()
	var lines: Array[String] = ["| 场景 | 资格 | 会解锁 | 会提示 | 结果 | 新增首胜 / 解锁 / 提示 | 之后 core_clears | 之后 pending_maps |", "|---|---|---|---|---|---|---|---|"]
	for name in CASES:
		var f := T._won(c, &"clockwork_hourglass" if name == "沙漏（无后继）" else &"free_mode")
		if name == "后继已解锁":
			f.meta.grant_unlock(&"main:clockwork_hourglass")
		var s := C.status(f)
		var keep_run := f.save_path
		var keep_meta := f.meta_path
		if name == "局内档写失败":
			f.save_path = T.BAD
		if name == "局外档写失败":
			f.meta_path = T.BAD
		var g := C.new()
		var r := g.commit(f, T._req(f, "a"))
		if name == "提交后再提交":
			r = g.commit(f, T._req(f, "b"))
		f.save_path = keep_run
		f.meta_path = keep_meta
		var add: Dictionary = r.get("added", {"cleared": [], "unlocks": [], "pending": []})
		lines.append("| %s | %s | %s | %s | %s | %s / %s / %s | %s | %s |" % [name, "是" if bool(s["eligible"]) else String(s["why"]),
			"是" if bool(s["will_unlock"]) else "否", "是" if bool(s["will_prompt"]) else "否", "成功" if bool(r["ok"]) else String(r["why"]),
			add["cleared"], add["unlocks"], add["pending"], C._names(f.meta.core_clears), C._names(f.meta.pending_maps)])
		f.run.dispose()
		S.cleanup(P01.SLOT)
	return "\n".join(lines) + "\n"

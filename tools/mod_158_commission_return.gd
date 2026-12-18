## MOD-158：委托进度带回营地的对照表（真实开局、查验与交信、真实结算；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_158_commission_return.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_158_commission_return.gd")
const W1 := preload("res://tests/run/test_commissions_w1_336.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const R := preload("res://core/run/mod_158/mod158_return.gd")

## [名字, 走一步, 结局 extract/fail, 开关, 处理 none/pause/drop]
const CASES := [
	["正式撤离", true, "extract", {}, "none"],
	["战败", true, "fail", {}, "none"],
	["未走一步撤离", false, "extract", {}, "none"],
	["暂停后续玩", true, "extract", {}, "pause"],
	["局终禁止汇入", true, "extract", {M.KEY_COMMISSIONS: false}, "none"],
	["缺汇入模块", true, "extract", {}, "drop"],
]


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
	var c := TestSupport.load_content("free_mode")
	var t := TestCase.new()
	var lines: Array[String] = ["| 场景 | 正式局 | 预演 | 预演记账 / 返工 | 实际变动条目 | 一致 | 两条回路进度 | 信 | 正式撤离数 | 营地收到 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for cs in CASES:
		var f := T._ready(t, c, cs[1], cs[3])
		if String(cs[4]) == "pause":
			f.run.set_module_enabled(CommissionModule.ID, false)
		elif String(cs[4]) == "drop":
			f.run.modules.erase(CommissionModule.ID)
		var ext := String(cs[2]) == "extract"
		var p := R.preview(f, ext)
		if ext:
			f.run.force_extract()
		else:
			f.run.fail(&"tool")
		var r := R.new().settle(f, {"id": "x"})
		var changed: Array = (r["delta"] as Dictionary).keys()
		lines.append("| %s | %s | %s | %d / %d | %s | %s | %d | %s | %d | %s |" % [cs[0], "是" if bool(p["formal"]) else "否",
			String(p["why"]) if String(p["why"]) != "" else "汇入", int(p["credited"]), int(p["redo"]), ", ".join(changed) if not changed.is_empty() else "—",
			"是" if bool(r["match"]) else "否", T._progress(f, T.TWO), f.meta.commissions.state_of(T.LETTER),
			f.meta.commissions.formal_extractions, "是" if bool(r["merged"]) else "否"])
		S.cleanup(W1.PREFIX)
	return "\n".join(lines) + "\n"

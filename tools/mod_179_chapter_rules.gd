## MOD-179：规则卡展示与确认对照表（真开局；隔离临时档）。
##
##     godot --headless --path . --script res://tools/mod_179_chapter_rules.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_179_chapter_rules.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_179/mod179_keys.gd")
const M := preload("res://core/run/mod_179/mod179_card.gd")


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
	var c := GF._content()
	var lines: Array[String] = ["| 步骤 | 候选弹 | 原因 | 原版弹 | 确认结果 | 确认后已读 | 地图与随机数未变 |", "|---|---|---|---|---|---|---|"]
	var ch := T._chapter(c, "mod179_tool", ["R"] as Array[String])
	var f := T._open(c, "tool", ch)
	var st := T._state(f)
	var row := func(step: String, cfg: Dictionary, do_confirm: bool, ticket: Variant = null) -> void:
		var p := M.pending(f, cfg)
		var host := f.rules_card_pending()
		var res := "—"
		if do_confirm:
			var tk: Dictionary = ticket if ticket != null else p["ticket"]
			var r := M.confirm(f, tk)
			res = "ok" if bool(r["ok"]) else String(r["why"])
		lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [step, p["show"], p["why"], host, res, f.meta.has_seen_rules(ch.id), T._state(f) == st])
	row.call("关自动展示", {K.KEY: false}, false)
	row.call("坏值", {K.KEY: "x"}, false)
	var old: Dictionary = M.pending(f)["ticket"]
	f.slot = 2
	row.call("换档后旧凭据确认", {}, true, old)
	f.slot = 0
	f.newer_slot = 1
	row.call("存盘失败", {}, true)
	f.newer_slot = 0
	row.call("写失败后同一入口", {}, false)
	M.entry(f)
	row.call("下一次进图再确认", {}, true)
	row.call("重复关闭", {}, true, old)
	S.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"

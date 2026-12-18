## MOD-152：战后两项输出的分项写入对照表（真实开局、真实一场、隔离临时存档位；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_152_battle_output.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_152_battle_output.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const M := preload("res://core/run/mod_10/mod10_settle.gd")
const O := preload("res://core/run/mod_152/mod152_output.gd")

const CASES := [
	["both on", [], {}],
	["stats off", [M.KEY_STATS], {}],
	["replay off", [M.KEY_REPLAY], {}],
	["both off", [M.KEY_STATS, M.KEY_REPLAY], {}],
	["stats fail", [], {O.STATS: "fail"}],
	["replay crash before write", [], {O.REPLAY: "crash"}],
	["stats crash after write", [], {O.STATS: "crash_after"}],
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
	ItemInstance.reset_uid_counter()
	var c := GF._content()
	var found := T._found(c)
	var lines: Array[String] = ["| 场景 | 首写后（统计 / 回放） | 落盘 | 续写后 | 落盘 | 宿主事件号 |", "|---|---|---|---|---|---|"]
	var n := 0
	for cs in CASES:
		n += 1
		var x := T._ready(c, found, "tool%d" % n, cs[1])
		if x.is_empty():
			lines.append("| %s | 开局失败 | | | | |" % cs[0])
			continue
		var f: GameFlow = x["f"]
		var o: O = x["o"]
		o.inject = cs[2]
		f.start_battle()
		var fight := T._only(o)
		var first := "%s / %s" % [o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY)]
		var l1 := "%d / %d" % [o.landed(O.STATS), o.landed(O.REPLAY)]
		o.inject = {}
		var res := o.resume(fight)
		var second := "%s / %s（%s）" % [o.state_of(fight, O.STATS), o.state_of(fight, O.REPLAY), res["why"] if String(res["why"]) != "" else "补写"]
		var l2 := "%d / %d" % [o.landed(O.STATS), o.landed(O.REPLAY)]
		lines.append("| %s | %s | %s | %s | %s | %s |" % [cs[0], first, l1, second, l2, "已认领" if f.run.mod09_ledger.has(fight) else "未认领"])
		S.cleanup(T.PREFIX + "tool%d" % n)
		RunReplays.keep_only(T.SLOTS + "/1", "")     # 放掉回放簿的内存缓存，退出时不留
		o.uninstall()
		if f.run != null:
			f.run.dispose()
	T._wipe(T.SLOTS)
	return "\n".join(lines) + "\n"

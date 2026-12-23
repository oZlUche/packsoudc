## MOD-163：委托汇入与告示栏子键的对照表（真实一局撤离 / 战败，局外副本预演；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_163_commission_switches.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_163_commission_switches.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const ST := preload("res://core/run/mod_163/mod163_steps.gd")
const F := preload("res://core/run/mod_163/mod163_flow.gd")

const CONFIGS := [
	["全开", {}],
	["只停汇入", {"camp.commissions.merge": false}],
	["只停告示栏", {"camp.commissions.board": false}],
	["两子都停", {"camp.commissions.merge": false, "camp.commissions.board": false}],
	["总关子开", {"camp.commissions": false, "camp.commissions.merge": true, "camp.commissions.board": true}],
	["汇入非布尔", {"camp.commissions.merge": 1}],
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


static func _cell(res: Dictionary, id: String) -> String:
	var r := T._row(res, id)
	if r.is_empty():
		return "—"
	return ("跑" if r["run"] else "停") + ("" if String(r["why"]) == "" else "（%s）" % r["why"]) + ("" if r["run"] == r["host"] else " 不等于宿主")


static func table() -> String:
	var c := GF._content()
	var seed_ := int(GF._seed_with(c, &"battle").get("seed", 3))
	var lines: Array[String] = ["| 局 | 配置 | 汇入 | 撤离数 | 到来 | 告示栏刷新 | 撤下 / 补位 | 撤离数值 | 首次补位 | 自动接单 | 首次贴几张 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	for win in [true, false]:
		var f := T._ready(c, "tool_%s" % win, seed_, true, win)
		var g := T._open(c, "tool_first_%s" % win)
		if f == null:
			continue
		for cs in CONFIGS:
			var r := F.settle(f, cs[1])
			var cp := F.camp(g, cs[1])
			var b: Dictionary = r["board"]
			lines.append("| %s | %s | %s | %s | %s | %s | %s | %d | %s | %s | %d |" % ["撤离" if win else "战败", cs[0], _cell(r, ST.MERGE), _cell(r, ST.FORMAL), _cell(r, ST.ARRIVE),
				_cell(r, ST.BOARD_REFRESH), "%s / %s" % [b.get("expired", "—"), b.get("posted", "—")], int(r["formal"]),
				_cell(cp, ST.BOARD_FIRST), _cell(cp, ST.AUTO_TAKE), int(cp["posted"])])
		S.cleanup("mod10_tool_%s" % win)
		S.cleanup("mod10_tool_first_%s" % win)
	return "\n".join(lines) + "\n"

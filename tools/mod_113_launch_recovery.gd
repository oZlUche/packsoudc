## MOD-113：逐点断电 → 重启两次的恢复结果表（真实食堂 + 接收端替身）。
##
##     godot --headless --path . --script res://tools/mod_113_launch_recovery.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_113_launch_recovery.gd")
const T105 := preload("res://tests/run/test_mod_105_meal_launch.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_105/mod105_launch.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	if args.size() > 1:
		var f := FileAccess.open(args[1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish(0)


static func table() -> String:
	var c := TestSupport.load_content("free_mode")
	var lines: Array[String] = ["| crash at | restart 1 | live trip | effect count | pot after | receipt req | restart 2 | can launch |", "|---|---|---|---|---|---|---|---|"]
	for at in ["", "before_depart", "after_stage", "before_write", "after_write", "before_finish"]:
		var s := T._setup(c, "tool")
		var f: GameFlow = s[0]
		var store: Mod113Store = s[1]
		var ticket := L.quote(f, T105.on(), c.chapter, T.SAVE, "S1#1")
		var rv := Mod113Receiver.new(store, T.SAVE)
		rv.crash = at
		rv.launch(f, T105.on(), c.chapter, L.fresh_book(), ticket)
		var x := T._restart(f, store)
		var live: Dictionary = x[1]["live"]
		var y := T._restart(f, store)
		lines.append("| %s | %s | %s | %d | %d | %s | %s | %s |" % [at if at != "" else "(no crash)", x[1]["kind"], live.get("trip", "-"),
			int((live.get("effect", {}) as Dictionary).get("count", 0)), f.meta.canteen.pot.item_count(),
			"yes" if (x[2]["reqs"] as Dictionary).has(String(ticket["req"])) else "no", y[1]["kind"], (y[0] as Mod113Receiver).can_launch()])
		Support.cleanup(T105.PREFIX + "113tool")
	return "\n".join(lines) + "\n"

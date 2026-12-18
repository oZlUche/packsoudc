## MOD-147：进阶十一视野（intel_range 2，free_mode 种子 7）逐步流水：出生、走五步（含回头）、同点加成 +1.6（模拟）后再走。
## 每行与「地图屏每步对每个点问一次原 intel_visible」的原版对照。
##
##     godot --headless --path . --script res://tools/mod_147_intel_range.gd -- --out [out.md]
extends CliTool

const T := preload("res://tests/run/test_mod_147_intel_range.gd")
const T06 := preload("res://tests/run/test_mod_06_switches.gd")
const M := preload("res://core/run/mod_147/mod147_intel.gd")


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
	var c := T06._content()
	var a := T._run(c, 0.0, false)
	var b := T._run(c, 0.0, false)
	var d := M.new(b, Mod147Config.from({}), "S1")
	d.watch()
	var lines: Array[String] = ["## intel range 2, seed 7", "",
		"| # | action | at | reach | preview (new) | added | seen | same as original |", "|---|---|---|---|---|---|---|---|"]
	var n := 0
	var plan: Array = [["spawn", T.SPAWN]]
	var path: Array = []
	for i in 7:
		plan.append(["step", -1])
	plan.insert(3, ["back", -2])
	plan.insert(5, ["scout +1.6 (here)", -3])
	for p in plan:
		n += 1
		var to := int(p[1])
		var pv: Array = []
		if to == -3:
			T._scout(a, 1.6)
			T._scout(b, 1.6)
			T._ask(a)
			lines.append("| %d | %s | %d | %d | %d | — | %d | %s |" % [n, p[0], b.travel.current_id, d.reach(), d.preview(b.travel.current_id).size(), T._seen(b).size(), T._seen(a) == T._seen(b)])
			continue
		if to == -1:
			to = int(b.travel.available_moves()[0])
			if path.has(to) and b.travel.available_moves().size() > 1:
				to = int(b.travel.available_moves()[1])
		elif to == -2:
			to = int(path[path.size() - 2])
		pv = d.preview(to)
		var rows0 := (d.book["rows"] as Array).size()
		if p[0] == "spawn":
			a.pick_spawn(to)
			b.pick_spawn(to)
		else:
			T._step(a, to)
			T._step(b, to)
		T._ask(a)
		path.append(to)
		var row: Dictionary = (d.book["rows"] as Array)[-1] if (d.book["rows"] as Array).size() > rows0 else {"reach": d.reach(), "added": []}
		lines.append("| %d | %s | %d | %d | %d | %d | %d | %s |" % [n, p[0], to, row["reach"], pv.size(), (row["added"] as Array).size(), T._seen(b).size(), T._seen(a) == T._seen(b)])
	return "\n".join(lines) + "\n"

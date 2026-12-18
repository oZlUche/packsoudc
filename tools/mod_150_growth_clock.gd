## MOD-150：自然生长一趟的前后差异表（真实时钟与棋盘，荆棘种子；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_150_growth_clock.gd -- --out out.md
extends CliTool

const G207 := preload("res://tests/run/test_growth_207.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")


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
	var c := CS._content()
	var fx := G207._setup(c)
	if fx.is_empty():
		return "no run\n"
	var s: RunState = fx["run"]
	var sd: ItemInstance = fx["seed"]
	var g := Mod150Growth.new()
	g.watch(s)
	var lines: Array[String] = ["| # | 操作 | 成功 | 时钟增量 | 预演 | 真实（阶/步） | 序号 | 原因 | 差异 |", "|---|---|---|---|---|---|---|---|---|"]
	var steps: Array = [
		["wait", {"n": 3}, ""],
		["move", {"uid": sd.uid, "at": Vector2i(0, 1)}, ""],
		["drag", {"uid": sd.uid, "at": Vector2i(0, 0)}, ""],
		["drop", {"uid": sd.uid}, ""],
		["wait", {"n": 2}, ""],
		["place", {"uid": sd.uid}, ""],
		["wait", {"n": 3}, ""],
		["wait", {"n": 2}, "pause"],
		["drop", {"uid": sd.uid}, ""],
		["place", {"uid": sd.uid}, "resume"],
		["wait", {"n": 2}, "growth_off"],
		["wait", {"n": 1}, "growth_on"],
		["drop", {"uid": sd.uid}, ""],
	]
	var n := 0
	for st in steps:
		n += 1
		match String(st[2]):
			"pause":
				s.set_module_enabled(&"growth", false)
			"resume":
				pass
			"growth_off":
				s.mod08 = K.snapshot({K.GROWTH: false})
			"growth_on":
				s.mod08 = K.snapshot()
		var op := String(st[0])
		var guess := "—"
		if op == "wait":
			var p := Mod150Growth.preview(s, int(st[1]["n"]))
			guess = String(p["why"]) if String(p["why"]) != "" else _sa(_find(p["rows"], sd.uid).get("after", {}))
		var req: Dictionary = {"id": "t%d" % n, "op": op, "stamp": Mod150Growth.look(s)["stamp"]}
		req.merge(st[1], true)
		var r := g.go(req)
		if String(st[2]) == "resume":
			s.set_module_enabled(&"growth", true)
		var tags: Array = []
		for row in r.get("rows", []):
			for ch in row["changes"]:
				if int(ch["uid"]) == sd.uid:
					tags.append_array(ch["tags"])
		var d := int(r["after"]["total"]) - int(r["before"]["total"]) if r.has("after") else 0
		var label := op + (" (" + String(st[2]) + ")" if String(st[2]) != "" else "")
		lines.append("| %d | %s | %s | %d | %s | %d/%d | %d | %s | %s |" % [n, label, "是" if bool(r["ok"]) else "否", d, guess,
			GrowthProfile.stage_of(sd), GrowthProfile.ticks_of(sd), sd.placed_seq, Mod150Growth.fact(s, sd)["why"], ",".join(tags)])
	s.dispose()
	return "\n".join(lines) + "\n"


static func _find(rows: Array, uid: int) -> Dictionary:
	for r in rows:
		if int(r["uid"]) == uid:
			return r
	return {}


static func _sa(a: Dictionary) -> String:
	return "%d/%d" % [int(a.get("stage", 0)), int(a.get("ticks", 0))] if not a.is_empty() else "不列"

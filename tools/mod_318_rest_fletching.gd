## MOD-318：真实一局（free_mode，出生点旁休息点）挂起 rest_default，对几组箭捆余量列逐捆明细（缺口、掷数、加、补后、余量键）与实走核对；
## 再直接调原 RefillAmmo.apply 对照全满、上下限写反、没棋盘。
##
##     godot --headless --path . --script res://tools/mod_318_rest_fletching.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/run/test_mod_318_fletch.gd")


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var c := T._content()
	var lines: PackedStringArray = ["# MOD-318 休息点削箭：逐捆补充与次数", "",
		"free_mode 开局，出生点旁的休息点，真实 rest_default 削箭一项。工具：`tools/mod_318_rest_fletching.gd`。", "",
		"## 正式削箭（原 choose）", "",
		"| 组 | 禁选 | 箭捆（id 余量 → 明细补后 / 实际） | 地上 | 日志行 | 通知 | used_fletch | 核对 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- |"]
	var groups := [["空包", []], ["两捆木箭 2/20 + 破甲 14 + 满火箭", [[&"arrows", 2], [&"arrows", 20], [&"piercing_arrows", 14], [&"fire_arrows", -1]]],
		["只缺 1", [[&"arrows", 29]]], ["全满", [[&"arrows", -1], [&"fire_arrows", -1]]], ["空捆 0", [[&"arrows", 0], [&"arrows", 0]]]]
	for g in groups:
		var st := T._at_rest(c)
		if st.is_empty():
			continue
		var s: RunState = st["run"]
		var insts: Array = []
		for b in g[1]:
			insts.append(T._bundle(s.board, s.items, b[0], int(b[1])))
		var gr := T._bundle(s.storage, s.items, &"arrows", 3)
		var lk := Mod318Fletch.look(s.events, int(st["idx"]))
		var want := {}
		for p in lk["plan"]["rows"]:
			want[int(p["uid"])] = p
		var before: Array = []
		for inst in insts:
			before.append((inst as ItemInstance).charges())
		var r := Mod318Fletch.choose(s.events, int(st["idx"]), String(lk["stamp"]))
		var cells: PackedStringArray = []
		for k in insts.size():
			var inst := insts[k] as ItemInstance
			var p: Dictionary = want.get(inst.uid, {})
			cells.append("%s %d → %s / %d%s" % [String(inst.def.id), int(before[k]), str(p.get("after", "—")), inst.charges(),
				"（%.1f%%，+%d）" % [float(p["pct"]), int(p["add"])] if not p.is_empty() else ""])
		lines.append("| %s | %s | %s | %d | %d | %d | %s | %s |" % [g[0], String(lk["locked"]) if String(lk["locked"]) != "" else "—",
			"<br>".join(cells) if not cells.is_empty() else "—", gr.charges(), int(r.get("log_lines", 0)), int(r.get("notes", 0)),
			str(NodeEvents.rest_part_used(st["node"], &"fletch")), "无差" if (r["diff"] as Array).is_empty() else str(r["diff"])])
	lines.append_array(["", "## 直接调原 apply（绕过正式禁选）", "", "| 情形 | 范围 | 明细 | used_fletch 前 → 后 | 日志 | 核对 |", "| --- | --- | --- | --- | --- | --- |"])
	var db := ItemDatabase.new()
	db.load_dir()
	var cases := [["全满", 25, 50, true, [[&"arrows", -1]]], ["上下限写反 60/10", 60, 10, true, [[&"arrows", 0]]],
		["没棋盘", 25, 50, false, []], ["0%～0%", 0, 0, true, [[&"arrows", 0]]]]
	for cs in cases:
		var b: GridInventory = GridInventory.new(Vector2i(6, 6), 1, false) if bool(cs[3]) else null
		if b != null:
			for x in cs[4]:
				T._bundle(b, db, x[0], int(x[1]))
		var o := RefillAmmo.new()
		o.min_percent = int(cs[1])
		o.max_percent = int(cs[2])
		var d := Mod318Fletch.direct(o, T._ctx(7, b))
		var pr: PackedStringArray = []
		for p in d["plan"]["rows"]:
			pr.append("%s %d → %d（+%d）" % [String(p["id"]), int(p["before"]), int(p["after"]), int(p["add"])])
		lines.append("| %s | %d～%d | %s | %s → %s | %d | %s |" % [cs[0], int(d["plan"]["lo"]), int(d["plan"]["hi"]),
			"、".join(pr) if not pr.is_empty() else String(d["plan"]["why"]), str(d["used_before"]), str(d["used_after"]), int(d["log_added"]),
			"无差" if (d["diff"] as Array).is_empty() else str(d["diff"])])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
	print(text)
	quit()

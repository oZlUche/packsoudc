## P07-T05 skill trial (nothing is saved, no real run is touched):
##     godot --headless --path . --script res://tools/p07/p07_trial_skill.gd -- --table
##                                                                                     <- the comparison tables (markdown) on stdout
## Every attempt runs the L2-06 practice twice on the same start ([P07TrialSkill.attempt]): the plain fight and the
## fight where the first picked weapon gives way to the second. Exit 0 = every row could be run and the A1 pair came out
## as the card says (2 / 5 / 5 met, 7 / 3 / 1 not met).
extends CliTool

const T := preload("res://core/run/faith/p07_trial_skill.gd")
const P := preload("res://core/run/faith/p07_skill_yield_practice.gd")

## The rows written out in full: [sample, first, second, stamina]
const DETAIL := [
	["rack", "knife", "sword", 5], ["rack", "knife", "sword", 7], ["rack", "knife", "sword", 3], ["rack", "knife", "sword", 1],
	["rack", "sword", "knife", 5], ["rack", "knife", "third", 3], ["rack", "third", "sword", 7],
	["late", "knife", "sword", 5], ["late", "knife", "third", 3], ["crowd", "knife", "sword", 5], ["again", "knife", "sword", 5],
	["again", "knife", "sword", 7],
]
## The card's A1 pair: [first, second, stamina, met]
const A1 := [["knife", "sword", 5, true], ["knife", "sword", 7, false], ["knife", "sword", 3, false], ["knife", "sword", 1, false]]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	UiText.lang = String(opts.get("lang", "zh"))
	if not opts.has("table"):
		print("usage: --table")
		finish(1)
		return
	var bad := 0
	for row in A1:
		var a := T.attempt(T.S_RACK, String(row[0]), String(row[1]), int(row[2]))
		if bool(a["met"]) != bool(row[3]):
			bad += 1
			print("A1 MISMATCH ", row, " → ", a["why"])
	print(table())
	print("TABLE %s · A1 %d rows · %d mismatches" % ["OK" if bad == 0 else "FAIL", A1.size(), bad])
	finish(0 if bad == 0 else 1)


static func _row(cells: Array) -> String:
	return "| " + " | ".join(PackedStringArray(cells.map(func(c) -> String: return str(c)))) + " |"


static func _num(fp: int) -> String:
	var v := StatMath.to_float(fp)
	return "%d" % roundi(v) if is_equal_approx(v, float(roundi(v))) else String.num(v, 2)


static func _turns(a: Dictionary, mode: String, among: Array) -> String:
	var fight: Dictionary = a[mode]
	var parts: PackedStringArray = []
	for x in (a["turns"] as Dictionary)[mode]:
		var who := T.short_of(fight, int(x[0]))
		var nxt := (" 下次 %s" % T.secs(int(x[4]), among)) if int(x[4]) >= 0 else ""
		match String(x[1]):
			"fired":
				parts.append("%s %s%s" % [who, "额外" if String(x[2]) == "free" else "付%s" % _num(int(x[3])), nxt])
			"skipped":
				parts.append("%s 缺耐%s" % [who, nxt])
			"yield":
				parts.append("%s 让出%s" % [who, nxt])
	return " → ".join(parts) if not parts.is_empty() else "—"


static func _pair(d: Dictionary, key: String, fmt: Callable) -> String:
	var v: Array = d[key]
	return "%s / %s" % [fmt.call(int(v[0])), fmt.call(int(v[1]))]


static func _why(a: Dictionary) -> String:
	return "达标" if bool(a["met"]) else ", ".join(PackedStringArray((a["why"] as Array).map(func(w) -> String: return String(w))))


## Every pick on every sample (who goes first → who takes over, by starting stamina), then the detail rows
static func table() -> String:
	var out: PackedStringArray = []
	out.append("## 起点（来自 L2-06 演练样本）")
	out.append("")
	out.append(_row(["样本", "演练样本", "匕首 knife", "淬火匕首 third", "制式短剑 sword", "耐力回复/秒", "时长", "未选的也带上"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---"]))
	for s in T.SAMPLES:
		var f := T.facts(s)
		var cells: Array = [s, T.scene_of(s)]
		for w in T.RACK:
			var x := T.weapon_of(f, w)
			cells.append("耗 %s · %s 秒就绪" % [_num(int(x["cost"])), String.num(StatMath.to_float(int(x["ready"])), 4)])
		cells.append_array([_num(int(f["regen"])), _num(int(f["seconds"])), "是" if bool(f["carry_all"]) else "否"])
		out.append(_row(cells))
	out.append("")
	out.append("## 每种选法（行 = 先手 → 接手，列 = 起始耐力；格 = 达标或原判定原因）")
	for s in T.SAMPLES:
		out.append("")
		out.append("### %s" % s)
		out.append("")
		var head: Array = ["先 → 后"]
		for st in range(T.STAMINA_MIN, T.STAMINA_MAX + 1):
			head.append(st)
		out.append(_row(head))
		out.append(_row(head.map(func(_c) -> String: return "---")))
		for first in T.RACK:
			for second in T.RACK:
				if first == second:
					continue
				var cells: Array = ["%s → %s" % [first, second]]
				for st in range(T.STAMINA_MIN, T.STAMINA_MAX + 1):
					var a := T.attempt(s, first, second, st)
					cells.append(("**达标** %s" % T.secs(int(a["at"]))) if bool(a["met"]) else _why(a))
				out.append(_row(cells))
	out.append("")
	out.append("## 逐条（原样 / 所选；同一初态、同一种子 %d）" % P.SEED)
	out.append("")
	out.append(_row(["样本", "先 → 后 · 耐力", "判定时刻", "原样（调度顺序）", "所选（调度顺序）", "剩耐力", "连击", "断连（次/清层）", "这一刻出手数",
		"让出的一击", "其余同刻未让", "结论"]))
	out.append(_row(["---", "---", "---", "---", "---", "---", "---", "---", "---", "---", "---", "---"]))
	for row in DETAIL:
		var a := T.attempt(String(row[0]), String(row[1]), String(row[2]), int(row[3]))
		var choice := "%s → %s · %d" % [row[1], row[2], row[3]]
		if int(a["at"]) < 0:
			var tf: Array = a["times"]["first"]
			var ts: Array = a["times"]["second"]
			var both: Array = tf + ts
			out.append(_row([row[0], choice, "—（先 %s 秒、后 %s 秒）" % [T.secs(int(tf[0]), both) if not tf.is_empty() else "—",
				T.secs(int(ts[0]), both) if not ts.is_empty() else "—"], "—", "—", "—", "—", "—", "—", "—", "—", _why(a)]))
			continue
		var d: Dictionary = a["diff"]
		var among := []
		for mode in ["base", "trial"]:
			for x in (a["turns"] as Dictionary)[mode]:
				among.append(int(x[4]))
		var later: PackedStringArray = []
		for p in a["passes"]:
			if int(p[0]) != int(a["at"]):
				later.append("%s 秒 %s" % [T.secs(int(p[0])), String(p[1])])
		out.append(_row([row[0], choice, T.secs(int(a["at"])), _turns(a, "base", among), _turns(a, "trial", among), _pair(d, "left", _num),
			_pair(d, "combo", func(v: int) -> String: return str(v)), "%d/%d · %d/%d" % [int(d["breaks"][0]), int(d["cleared"][0]), int(d["breaks"][1]), int(d["cleared"][1])],
			_pair(d, "fires", func(v: int) -> String: return str(v)), _num(int(a["gave_up"])), "; ".join(later) if not later.is_empty() else "—", _why(a)]))
	out.append("")
	out.append("判定只读两场自己的出手行、连击账与让手行：原样里接手的那件在这一刻缺耐且断连，所选里先手让出（照常进冷却、不付、不出手），接手的那件自己付费出手、这一刻不断连、出手数不多于原样。")
	return "\n".join(out)

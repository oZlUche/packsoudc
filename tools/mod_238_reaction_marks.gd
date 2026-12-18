## MOD-238：多种元素印并存时的反应选择与消耗对照（真实印状态与反应表、原 ApplyStatus.apply / ReactionResolver）。
##
##     godot --headless --path . --script res://tools/mod_238_reaction_marks.gd -- --out [out.md]
extends SceneTree

const T := preload("res://tests/battle/test_mod_238_marks.gd")


func _fmt(d: Dictionary) -> String:
	var parts: PackedStringArray = []
	for k in d:
		parts.append("%s %d" % [k, int(d[k])])
	return "、".join(parts) if not parts.is_empty() else "无"


func _line(name: String, present: Array, id: String, n: int) -> String:
	var ctx := T._foe(present)
	var o := T._obs(ctx, id, n)
	var p: Dictionary = o["predict"]
	var ded: PackedStringArray = []
	for d in p.get("deduct", []):
		ded.append("%s 计 %d 实扣 %d" % [d["buff"], int(d["counted"]), int(d["actual"])])
	var real := "—"
	if not (o["reactions"] as Array).is_empty():
		real = "%s N %d" % [o["reactions"][0]["reaction"], int(o["reactions"][0]["N"])]
	return "| %s | %s %d | %s | %s | %s | %s | %s | %s | %s |" % [name, id, n, _fmt(o["before"]["by_element"]), String(p.get("present", "—")),
		String(p.get("basis", p["kind"])), "；".join(ded) if not ded.is_empty() else "—", real, str(int(p.get("leftover", n))) + " / 实加 " + str(int(o["leftover_added"])),
		_fmt(o["after"]["by_element"])]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var out: Array[String] = ["# MOD-238 元素印并存：反应选择与消耗", "",
		"每行：对手身上先挂旧印，再由我方原 ApplyStatus 施加新印。预测按原判据只读算，实际取这次施加发出的事件（反应 N、反应扣层、最后一笔加层）。", "",
		"| 情形 | 施加 | 之前（按元素） | 取哪种旧印 | 依据 | 逐个扣层（预测） | 实际反应 | 余量（预测 / 实加） | 之后 |", "|---|---|---|---|---|---|---|---|---|"]
	out.append(_line("同元素", [["scorch", 2]], "scorch", 3))
	out.append(_line("来量高于旧印", [["chill", 2]], "scorch", 3))
	out.append(_line("来量低于旧印", [["chill", 5]], "scorch", 2))
	out.append(_line("异元素并列", [["chill", 3], ["numb", 3]], "poison", 2))
	out.append(_line("并列且余量大", [["chill", 1], ["numb", 1]], "poison", 5))
	out.append(_line("层数多者优先", [["chill", 1], ["numb", 4]], "scorch", 2))
	out.append(_line("带保底", [["poison", 5, 3]], "scorch", 5))
	out.append("")
	out.append("## 交换两件施印先后（固定对手，开战各施一次）")
	out.append("")
	out.append("| 先后 | 反应 | 旧印 / 新印 | N | 反应扣层 |")
	out.append("|---|---|---|---|---|")
	for pair in [[["scorch", 3], ["chill", 2]], [["chill", 2], ["scorch", 3]]]:
		var ctx := T._duel(pair[0], pair[1])
		for r in Mod238Marks.from_log(ctx):
			var u: PackedStringArray = []
			for x in r["unstacked"]:
				u.append("%s %d 剩 %d" % [x["buff"], int(x["delta"]), int(x["left"])])
			out.append("| 先 %s %d 后 %s %d | %s | %s / %s | %d | %s |" % [pair[0][0], pair[0][1], pair[1][0], pair[1][1], r["reaction"], r["present"], r["incoming"], int(r["N"]), "、".join(u)])
	out.append("")
	out.append("每行只反应一次：余量（n − N）照常叠，「之后」里多出的同种印来自反应效果（凝毒补保底中毒、爆燃叠灼伤）；不再和留下的另一种印反应（并列且余量大那行麻痹 1 留着）。带保底那行 N 按 5 算、实扣 2。")
	var text := "\n".join(out) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)

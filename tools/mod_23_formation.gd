## MOD-23 前后表（只读，不存档；原演练真打，同种子）：
##     godot --headless --path . --script res://tools/mod_23_formation.gd > table.md
## 每场 × 关法：造成、承受、返还应得 / 实得（溢出 = 应得 − 实得）、前两次命中时刻与来源、开场盾、与全开的有效差额；以及八个 ID 差集。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const SCENES := ["a1_all", "a1_hook", "a2_short", "a2_relay_aab", "a2_relay_flip", "a2_extra", "a2_cancel", "a2_gear"]


static func _f(v: int) -> String:
	return "%.2f" % StatMath.to_float(v)


func _init() -> void:
	var out: Array[String] = ["# MOD-23 前后表（L2-09 原演练真打，种子 %d，12 秒）" % P.SEED, "",
		"| 场 | 场次 | 关法 | 造成 | 承受 | 返还应得 / 实得 / 溢出 | 前两次命中（时刻 来源） | 开场盾 | 造成差额 |", "|---|---|---|---|---|---|---|---|---|"]
	for scene in SCENES:
		for fight in P.FIGHT_ORDER:
			var base := Mod23Fight.play(scene, fight, {}, Mod23Fight.lock(Mod23Config.from({})))
			var offs: Array = [""]
			offs.append_array(P.row_of(scene).get("held", []))
			for card in offs:
				var raw := {}
				if String(card) != "":
					raw[String(Mod23Keys.key_of(String(card)))] = false
				var o := Mod23Fight.play(scene, fight, {}, Mod23Fight.lock(Mod23Config.from(raw)))
				var acc := P.account(o)
				var first: Array[String] = []
				for h in o["hits"]:
					if first.size() < 2:
						first.append("%s %s" % [_f(int(h["t"])), String(h["key"])])
				out.append("| %s | %d | %s | %s | %s | %s / %s / %s | %s | %s | %s |" % [scene, fight, "全开" if String(card) == "" else "关 " + String(card),
					_f(P.dealt(o)), _f(P.taken_total(o)), _f(int(acc["want"])), _f(int(acc["got"])), _f(int(acc["want"]) - int(acc["got"])),
					"；".join(first), _f(int(P.line(o, E.A_SHIELD_UP).get("pool", 0))), _f(P.dealt(o) - P.dealt(base))])
	out.append("")
	out.append("## 八个 ID 应测与实测")
	out.append("")
	out.append("| 关法 | 应测 | 实测 | 差集 |")
	out.append("|---|---|---|---|")
	var rows: Array = [["全开", {}]]
	for c in P07MarcusFormation.CARDS:
		rows.append(["关 " + c, {String(Mod23Keys.key_of(c)): false}])
	rows.append(["全关", null])
	for r in rows:
		var snap := Mod23Fight.lock(Mod23Config.from({}, false)) if r[1] == null else Mod23Fight.lock(Mod23Config.from(r[1]))
		var e := Mod23Fight.eight(snap)
		out.append("| %s | %s | %s | %s |" % [r[0], ",".join(e["expected"]), ",".join(e["tested"]), ",".join(e["diff"])])
	print("\n".join(out))
	quit(0)

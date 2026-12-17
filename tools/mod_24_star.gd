## MOD-24 同地图同种子前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_24_star.gd > table.md
## L2-07 原样本地图 full（节点来源见原演练 SOURCE）、同一串动作 × 关法，逐步：原因、余次、抽到的类型、待选、路标、时间、经验、
## 进战斗的盾与加伤。中途读档两轮。另列开关与强依赖表。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const M := preload("res://core/run/faith/p07_star_reroll_maps.gd")
const K := preload("res://core/run/faith/p07_star_reroll_cards.gd")

const CARDS := [K.P1, K.P2, K.P3, K.P4, K.S1]
const ACTS := [["confirm", 6, {"two": true}], ["choose", 0], ["step", 3], ["save"], ["step", 6], ["step", 3], ["step", 0], ["confirm", 1], ["step", 1], ["save"], ["step", 5], ["step", 10], ["step", 11]]


func _init() -> void:
	var out: Array[String] = ["# MOD-24 同地图同种子前后表（L2-07 样本地图 full，种子 %d）" % P.SEED, "",
		"持牌：%s。动作：%s。" % [", ".join(CARDS), JSON.stringify(ACTS)], "",
		"| 关法 | 步 | 动作 | 原因 | 余次 | 类型 | 待选 | 路标 | 时间 | 经验 | 战斗（点 盾 加伤） |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var offs: Array = [[]]
	for k in Mod24Keys.ORDER:
		offs.append([k])
	offs.append(Mod24Keys.ORDER)
	for off in offs:
		var raw := {}
		for k in off:
			raw[String(k)] = false
		var cfg := Mod24Config.from(raw)
		var p := P.open(M.FULL, CARDS)
		var name := "全开" if off.is_empty() else ("全关" if off.size() > 1 else "关 " + String(off[0]))
		for i in ACTS.size():
			var a: Array = ACTS[i]
			var r := {}
			match String(a[0]):
				"confirm":
					r = Mod24Star.confirm(p, cfg, int(a[1]), a[2] if a.size() > 2 else {})
				"choose":
					r = Mod24Star.choose(p, cfg, int(a[1]))
				"step":
					r = Mod24Star.step_to(p, cfg, int(a[1]))
				"save":
					var got := Mod24Run.round_trip(p, cfg)
					got = Mod24Run.round_trip(got[0], got[1])
					p = got[0]
					cfg = got[1]
					r = {"why": "两轮读档"}
			var fights: Array[String] = []
			for b in p.record["battles"]:
				fights.append("%d %d %d" % [int(b["id"]), int(b["shield"]), int(b["bonus"])])
			var types: Array = r.get("types", [])
			out.append("| %s | %d | %s | %s | %d | %s | %s | %d | %d | %d | %s |" % [name, i + 1, " ".join(a.slice(0, 2).map(func(x: Variant) -> String: return str(x))),
				String(r.get("why", "")), p.left(), ",".join(types.map(func(x: Variant) -> String: return String(x))),
				",".join((p.pending().get("types", []) as Array).map(func(x: Variant) -> String: return String(x))), p.markers().size(),
				int(p.travel().clock.total), p.exp_of(1), "；".join(fights)])
	out.append("")
	out.append("## 开关与强依赖")
	out.append("")
	out.append("| 键 | 牌 | 部分 | 强依赖 | 存档 |")
	out.append("|---|---|---|---|---|")
	for row in Mod24Keys.inventory():
		out.append("| %s | %s | %s | %s | %s |" % [row["key"], row["card"] if String(row["card"]) != "" else "（基础技能）", row["part"], ",".join(row["need"]), row["save"]])
	print("\n".join(out))
	quit(0)

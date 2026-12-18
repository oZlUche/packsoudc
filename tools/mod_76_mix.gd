## MOD-76 百草囊首笔加成前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_76_mix.gd > table.md
## 开关清单与调用点；1 / 2 / 3 / 4 种 × 开关（预览三块、开场 plan、实打第一笔实回、加成实回、结束生命）；
## a1_mix_full、a1_soup_mix 逐笔治疗来源；带汤 n4（持 06S1 / 06P1 / 06P2）× 本键 × MOD-36 开关。退出码 0。
extends SceneTree

const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const ROUTES := {1: ["n2"], 2: ["n1"], 3: ["n4"], 4: ["n4", "n2"]}
const HARD := {"foe": [{"dmg": 60.0, "cd": 1.0}], "seconds": 4.5}


func _init() -> void:
	var out: Array[String] = ["# MOD-76 百草囊首笔有效治疗加成（L2-11 演练与原战斗，MOD-36 之上）", "",
		"## 开关", "", "| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|---|"]
	for e in Mod76Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["card"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod76Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod76Mix.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 种类档（持 06P1，不熬汤，敌 60 / 1 秒，4.5 秒）", "",
		"| 种类 | 开关 | 盾 | p1（原档） | 原因 | 第一笔实回 | 加成实回 | 结束生命 / 上限 |", "|---|---|---|---|---|---|---|---|"])
	for n in [1, 2, 3, 4]:
		for cn in ["开", "关"]:
			var cfg := Mod76Config.from({} if cn == "开" else {"pouch.mix_heal": false})
			var p := P.open(["06P1"])
			for k in ROUTES[n]:
				p.search(String(k))
			var r := Mod76Mix.fight(p, cfg, Mod36Soup.fresh_rec(), {"row": HARD})
			var fx: Dictionary = r["effects"]
			var h := Mod76Mix.heals(r["out"])
			out.append("| %d | %s | %d | %d（%d） | %s | %s | %s | %s |" % [n, cn, int(fx["shield"]), int(fx["p1"]), int(fx["p1_tier"]), String(fx["p1_why"]) if String(fx["p1_why"]) != "" else "—",
				_heal(h["first"]), _num(h["mix"]), "%s / %s" % [_num(h["end"]), _num(h["max"])]])
	out.append("")
	for sc in ["a1_mix_full", "a1_soup_mix"]:
		out.append_array(["## %s 逐笔治疗" % sc, "", "| 开关 | 盾 / p1 / 汤 | 治疗（秒 · 量 · 来源） | 加成行（跟在多少之后 · 想要 · 实回 · 之后生命） | 结束生命 / 上限 |", "|---|---|---|---|---|"])
		for cn in ["开", "关"]:
			var o := Mod76Mix.play_scene(sc, Mod76Config.from({} if cn == "开" else {"pouch.mix_heal": false}))
			var fx: Dictionary = o["effects"]
			var hs: Array[String] = []
			for x in o["heals"]:
				hs.append("%.1f · %s · %s" % [float(x["t"]) / 10000.0, _num(x["amount"]), String(x["by"])])
			var mx: Dictionary = o["mix"]
			var ml := "—" if mx.is_empty() else "%s · %s · %s · %s" % [_num(mx["after"]), _num(mx["want"]), _num(mx["got"]), _num(mx["hp"])]
			out.append("| %s | %d / %d / %d | %s | %s | %s / %s |" % [cn, int(fx["shield"]), int(fx["p1"]), int(fx["soup"]), "；".join(hs) if not hs.is_empty() else "—", ml, _num(o["my_hp"]), _num(o["my_max"])])
		out.append("")
	out.append_array(["## 带汤（n4，持 06S1 / 06P1 / 06P2，汤 = 亲采梨 + 红果串）× 开关", "",
		"| 开关 | 结果 | 种类 / 盾 / p1 / 汤 | 留下的种类 | 没记的种类 | 用牌 | 场次 | 汤实回 | 加成实回 |", "|---|---|---|---|---|---|---|---|---|"])
	for cn in ["全开", "关加成", "关留籽（MOD-36）", "关留籽 + 关加成", "关汤（MOD-36）"]:
		var raw := {}
		if cn.contains("关加成"):
			raw["pouch.mix_heal"] = false
		if cn.contains("关留籽"):
			raw["seed.new"] = false
		if cn.contains("关汤"):
			raw["soup.new"] = false
		var p := P.open(["06S1", "06P1", "06P2"])
		p.search("n4")
		var r := Mod76Mix.fight(p, Mod76Config.from(raw), Mod36Soup.fresh_rec(), {"soup": [6, 5]})
		if String(r["why"]) != "":
			out.append("| %s | 拒：%s | — | — | — | %d | %d | — | — |" % [cn, String(r["why"]), (p.record["uses"] as Array).size(), (p.record["fights"] as Array).size()])
			continue
		var pl: Dictionary = r["plan"]
		var h := Mod76Mix.heals(r["out"])
		out.append("| %s | 开战 | %d / %d / %d / %d | %s | %s | %d | %d | %s | %s |" % [cn, int(pl["kinds"]), int(pl["shield"]), int(pl["p1"]), int(pl["soup"]),
			str(p.record["p2"].get(str(p.chapter()), [])), str(r["dropped"]), (p.record["uses"] as Array).size(), (p.record["fights"] as Array).size(), _num(h["soup"]), _num(h["mix"])])
	out.append("")
	print("\n".join(out))
	quit(0)


static func _num(v: Variant) -> String:
	return "%.1f" % (float(v) / 10000.0)


static func _heal(h: Dictionary) -> String:
	if h.is_empty():
		return "—"
	return "%.1f 秒 %s（%s）" % [float(h["t"]) / 10000.0, _num(h["amount"]), String(h["by"])]

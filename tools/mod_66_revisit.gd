## MOD-66 原地再挑战与离点恢复前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_66_revisit.gd > table.md
## 开关清单与调用点；T28 留点存档（E 偷到首件后溜走）× 三种去向 × 开关组合，逐步列位置、遭遇、敌人实例、
## 随身、余量、倒计时、步数与确认结果；再挑战后的新遭遇选单（MOD-30 过滤，不在 = 原选单）；连按、旧页、换敌、读回。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_revisit.gd")

const ROUTES := {
	"再挑战 → 免费逃 → B": [["again"], ["act", "free"], ["walk", "B"]],
	"直接到 B": [["walk", "B"]],
	"绕 A 返回": [["walk", "A"], ["walk", "E"], ["act", "free"], ["walk", "B"]],
}
const CONFIGS := {
	"全开": {},
	"关再挑战": {"action.rechallenge": false},
	"关逃跑（MOD-30）": {"action.escape": false},
	"禁偷（MOD-30）": {"action.steal": false},
	"再挑战坏值": {"action.rechallenge": "x"},
}


func _init() -> void:
	var out: Array[String] = ["# MOD-66 原地再挑战与离点恢复（T28 留点存档：E、余 1、倒计时 3、步数 0、携首件；MOD-30 %s）" % ("在（临时配测）" if Mod66Keys.m30_present() else "不在，选单照原版"), "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod66Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod66Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod66Revisit.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append("")
	for cn in CONFIGS:
		var cfg := Mod66Config.from(CONFIGS[cn])
		out.append_array(["## %s（关：%s）" % [cn, ", ".join(cfg.off_keys()) if not cfg.off_keys().is_empty() else "无"], ""])
		var pg := Mod66Revisit.page(T.base(T.SM_MAIN), cfg)
		out.append("恢复页：再挑战 %s；待接 %s" % [_why(pg["again"]), str(pg["pending"]) if not (pg["pending"] as Dictionary).is_empty() else "无"])
		out.append("")
		out.append_array(["| 去向 | 步 | 确认 | 结果 | 位置 | 遭遇 | 敌人 | 敌手序 | 随身 | 余量 | 倒计时 | 步数 |", "|---|---|---|---|---|---|---|---|---|---|---|---|"])
		for rn in ROUTES:
			var p := T.base(T.SM_MAIN)
			var rec := Mod66Revisit.fresh_rec()
			var i := 0
			for s in ROUTES[rn]:
				i += 1
				var q := {"req": "r%d" % i, "stamp": Mod66Revisit.stamp(p), "do": s[0]}
				if s[0] == "walk":
					q["to"] = s[1]
				elif s[0] == "act":
					q["act"] = s[1]
				var r := Mod66Revisit.go(p, cfg, rec, q)
				var b := Mod66Revisit.brief(p)
				out.append("| %s | %d | %s | %s | %s | %d | %d | %d | %s | %d | %d | %d |" % [rn, i, " ".join(PackedStringArray(s)), "确认" if bool(r["ok"]) else "拒绝：" + String(r["why"]),
					b["pos"], int(b["enc"]), int(b["inst"]), int(b["hands"]), ",".join(PackedStringArray(b["carried"])), int(b["left"]), int(b["countdown"]), int(b["steps"])])
		var p2 := T.base(T.SM_MAIN)
		Mod66Revisit.go(p2, cfg, Mod66Revisit.fresh_rec(), {"req": "x", "stamp": Mod66Revisit.stamp(p2), "do": "again"})
		var pg2 := Mod66Revisit.page(p2, cfg)
		var rows: Array[String] = []
		for a in pg2["acts"]:
			rows.append("%s%s" % [a["id"], "" if String(a["why"]) == "" else "（%s）" % a["why"]])
		out.append_array(["", "再挑战后新遭遇选单（%s）：%s；因开关没列：%s" % [pg2["filter"], "、".join(rows) if not rows.is_empty() else "—",
			str(pg2["off"]) if not (pg2["off"] as Dictionary).is_empty() else "无"], ""])
	out.append_array(_guard())
	print("\n".join(out))
	quit(0)


static func _why(w: String) -> String:
	return "可选" if w == "" else "不可选（%s）" % w


static func _guard() -> Array[String]:
	var out: Array[String] = ["## 连按、旧页、换敌、读回（全开）", "", "| 操作 | 结果 | 遭遇 | 步数 |", "|---|---|---|---|"]
	var cfg := Mod66Config.from({})
	var p := T.base(T.SM_MAIN)
	var rec := Mod66Revisit.fresh_rec()
	var s0 := Mod66Revisit.stamp(p)
	for row in [["再挑战 a1", {"req": "a1", "stamp": s0, "do": "again"}], ["连按 a1", {"req": "a1", "stamp": s0, "do": "again"}],
			["旧页再挑战 a2", {"req": "a2", "stamp": s0, "do": "again"}], ["旧页走 B a3", {"req": "a3", "stamp": s0, "do": "walk", "to": "B"}]]:
		var r := Mod66Revisit.go(p, cfg, rec, row[1])
		out.append("| %s | %s | %d | %d |" % [row[0], "重放首次回执" if bool(r["replay"]) else ("确认" if bool(r["ok"]) else "拒绝：" + String(r["why"])),
			int(p.st["enc"]["no"]), int(p.st["steps"])])
	var q := p.round_trip().round_trip()
	var back := Mod66Run.round_trip(cfg, rec)
	back = Mod66Run.round_trip(back[0], back[1])
	var r2 := Mod66Revisit.go(q, back[0], back[1], {"req": "a1", "stamp": "old", "do": "again"})
	out.append("| 两次读回后连按 a1 | %s | %d | %d |" % ["重放首次回执" if bool(r2["replay"]) else String(r2["why"]), int(q.st["enc"]["no"]), int(q.st["steps"])])
	var sw := T.base(T.SM_MAIN)
	var st := Mod66Revisit.stamp(sw)
	sw.swap_enemy()
	var r3 := Mod66Revisit.go(sw, cfg, Mod66Revisit.fresh_rec(), {"req": "b1", "stamp": st, "do": "again"})
	out.append("| 换敌后旧页再挑战 | 拒绝：%s；新页再挑战：%s | %d | %d |" % [r3["why"], _why(Mod66Revisit.page(sw, cfg)["again"]), int(sw.st["enc"]["no"]), int(sw.st["steps"])])
	out.append("")
	return out

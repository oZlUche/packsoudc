## MOD-82 返程类别偏好前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_82_prefer.gd > table.md
## 开关清单与调用点；类别 / 品质权重（四种偏好 × 开关、偏好类空池）；同种子真实命中（初判、07S2 再试、遭遇暂存、
## 读回后下一批）× 开 / 关 / 未持的抽取与核对；关发现照常行走。退出码 0（抽取与原 draw_batch 对不上时 1）。
extends SceneTree

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")

static var all_ok := true


func _init() -> void:
	var out: Array[String] = ["# MOD-82 返程发现的类别偏好（L2-08 演练 LOOP 图，MOD-69 之上）", "",
		"## 开关", "", "| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|---|"]
	for e in Mod82Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["card"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for hp in Mod82Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod82Pref.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 类别权重（品质权重各类 85 / 15 照旧，不随偏好）", "", "| 偏好 | 开关 | 有效偏好 | 原因 | 工料 | 食材 | 药品 | 矿物 |", "|---|---|---|---|---|---|---|---|"])
	for c in R.CLASSES + ["(未持)"]:
		for cn in ["开", "关"]:
			var p := P.open(M.LOOP, [] if c == "(未持)" else [{"card": K.P1, "prefer": c}])
			var lk := Mod82Pref.look(p, Mod82Config.from({} if cn == "开" else {"return.prefer": false}))
			out.append(_wrow(c, cn, lk))
	var pe := P.open(M.LOOP, [{"card": K.P1, "prefer": "food"}])
	var pool2: Dictionary = pe.pool.duplicate(true)
	pool2["food"] = [[], []]
	out.append(_wrow("food（食材空池）", "开", Mod82Pref.look(pe, Mod82Config.from({}), pool2)))
	out.append_array(["", "## 同种子真实命中（偏好食材）", "", "| 情形 | 开关 | 有效偏好 | 命中 | 批次 | 发现件 | = 原 draw_batch | 已选值 |", "|---|---|---|---|---|---|---|---|"])
	for cs in ["初判（4 → 0 → 4）", "07S2 再试", "遭遇暂存", "读回后下一批（回 1）"]:
		for cn in ["开", "关", "未持"]:
			out.append(_hit(cs, cn))
	var pj := P.open(M.LOOP, [{"card": K.P1, "prefer": "food"}], {"seed": T.seed_where({4: true})})
	var cj := Mod82Config.from({"return.judge": false})
	for id in [4, 0, 4]:
		Mod82Pref.step(pj, cj, id)
	out.append_array(["", "## 关发现（return.judge）", "", "- 走 4 → 0 → 4：到 %d，命中 %d，批次 %d；有效偏好仍是 %s（只是没有判定、没抽）" % [pj.here(), pj.hits(), (pj.record["batches"] as Array).size(), Mod82Pref.eff(pj, cj)["prefer"]], ""])
	print("\n".join(out))
	quit(0 if all_ok else 1)


static func _wrow(c: String, cn: String, lk: Dictionary) -> String:
	var w: Dictionary = lk["class_weights"]
	var e: Dictionary = lk["eff"]
	return "| %s | %s | %s | %s | %s | %s | %s | %s |" % [c, cn, String(e["prefer"]) if String(e["prefer"]) != "" else "—", String(e["why"]) if String(e["why"]) != "" else "—",
		str(w.get("craft", "—")), str(w.get("food", "—")), str(w.get("remedy", "—")), str(w.get("ore", "—"))]


static func _hit(cs: String, cn: String) -> String:
	var cards: Array = [] if cn == "未持" else [{"card": K.P1, "prefer": "food"}]
	var cfg := Mod82Config.from({"return.prefer": false} if cn == "关" else {})
	var p: P07ScavengerReturnPractice
	var rs: Array = []
	match cs:
		"07S2 再试":
			var s := T.seed_where({4: false}, func(x: int) -> bool: return T.again_roll(x, 4) < R.AGAIN_CHANCE)
			cards.append(K.S2)
			p = P.open(M.LOOP, cards, {"seed": s})
			for id in [4, 0, 4]:
				rs.append(Mod82Pref.step(p, cfg, id))
			rs.append(Mod82Pref.again(p, cfg))
		"遭遇暂存":
			p = P.open(M.LOOP, cards, {"seed": T.seed_where({4: true})})
			for id in [4, 0]:
				rs.append(Mod82Pref.step(p, cfg, id))
			p.set_encounter(4)
			rs.append(Mod82Pref.step(p, cfg, 4))
			p.end_encounter()
		"读回后下一批（回 1）":
			p = P.open(M.LOOP, cards, {"seed": T.seed_where({4: true, 1: true})})
			for id in [1, 4, 5, 4]:
				rs.append(Mod82Pref.step(p, cfg, id))
			var back := Mod82Run.round_trip(p, cfg)
			back = Mod82Run.round_trip(back[0], back[1])
			p = back[0]
			cfg = back[1]
			rs.append(Mod82Pref.step(p, cfg, 1))
		_:
			p = P.open(M.LOOP, cards, {"seed": T.seed_where({4: true})})
			for id in [4, 0, 4]:
				rs.append(Mod82Pref.step(p, cfg, id))
	var ok := true
	for r in rs:
		ok = ok and bool(r.get("drawn_ok", true))
	all_ok = all_ok and ok
	var last := (p.record["batches"] as Array).size() - 1
	var cls: Array[String] = []
	for u in p.batch(last).get("uids", []):
		var row: Dictionary = (p.record["trace"] as Dictionary)[str(int(u))]
		if String(row["how"]) == "found":
			cls.append("%s(%s)" % [String(row["id"]), String(row["cls"])])
	return "| %s | %s | %s | %d | %d | %s | %s | %s |" % [cs, cn, String(Mod82Pref.eff(p, cfg)["prefer"]) if String(Mod82Pref.eff(p, cfg)["prefer"]) != "" else "—",
		p.hits(), last + 1, "、".join(cls) if not cls.is_empty() else "—", "是" if ok else "否", p.prefer() if p.prefer() != "" else "—"]

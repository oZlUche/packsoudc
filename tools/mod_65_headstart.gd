## MOD-65 先手准备与识破前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_65_headstart.gd > table.md
## 开关清单与调用点；每个 T23 场景 × 洞察 1 / 2 × 四种开关的合计；主线逐次账（抵扣、实损、来源）；
## 重复事件；中途两轮存读后逐步与一次打完对照。退出码 0（对照不一致时 1）。
extends SceneTree

const H := preload("res://core/run/faith/p07_trial_headstart.gd")

const SWITCHES := [[], [Mod65Keys.HEAD], [Mod65Keys.SEE], [Mod65Keys.HEAD, Mod65Keys.SEE]]


func _init() -> void:
	var out: Array[String] = ["# MOD-65 先手准备与识破（T23 样例事件 + L2-17 原闪避服务；持 01P1、一份识破；来袭掷 99）", "", "## 开关", "",
		"| 键 | 默认 | 牌 | 依赖 | 存档 | 原服务在 |", "|---|---|---|---|---|---|"]
	for e in Mod65Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["default"], e["card"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod65Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod65Fight.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append_array(["", "## 场景 × 洞察 × 开关", "", "| 场景 | 洞察 | 关 | 先手 | 识破份数 | 各次自主命中加成 | 先手合计 | 识破抵扣 | 实际掉血 | 识破已用 | 洞察后 | 持牌（冻结） |",
		"|---|---|---|---|---|---|---|---|---|---|---|---|"])
	for sc in H.SCENES:
		for ins in [1, 2]:
			for off in SWITCHES:
				var r := Mod65Fight.fight(Mod65Config.without(off), Mod65Fight.fresh_rec(), {"scene": sc, "insight": ins})
				out.append("| %s | %d | %s | %s | %d | %s | %d | %d | %d | %s | %d | 01P1 %s · 识破 %d |" % [sc, ins, _off(off), "开" if bool(r["head_on"]) else "关",
					int(r["see_n"]), _arr(r["gains"]), int(r["head_total"]), int(r["absorbed"]), int(r["lost"]), "是" if bool(r["see_used"]) else "否",
					int(r["insight_after"]), "持" if bool(r["held"]["head"]) else "无", int(r["held"]["see"])])
	out.append_array(["", "## 主线逐次账", ""])
	for ins in [1, 2]:
		for off in SWITCHES:
			var r := Mod65Fight.fight(Mod65Config.without(off), Mod65Fight.fresh_rec(), {"insight": ins})
			out.append_array(["### 洞察 %d · 关 %s" % [ins, _off(off)], ""])
			out.append_array(_lines(r))
	out.append_array(["## 重复事件（m1、f1 ×2、m2 再送）", ""])
	out.append_array(_lines(Mod65Fight.fight(Mod65Config.from({}), Mod65Fight.fresh_rec(), {"insight": 2, "resend": ["m1", "f1", "f1", "m2"]})))
	var same := _resume(out)
	print("\n".join(out))
	quit(0 if same else 1)


## 中途两轮存读（存档时开关改成全关，开战快照不变）后逐步对照
static func _resume(out: Array[String]) -> bool:
	out.append_array(["## 中途存读两轮 vs 一次打完（洞察 2）", "", "| 步 | 事件 | 一次打完：抵扣 / 实损 / 加成 | 分步 + 存读：抵扣 / 实损 / 加成 | 一致 |", "|---|---|---|---|---|"])
	var one := Mod65Fight.fight(Mod65Config.from({}), Mod65Fight.fresh_rec(), {"id": "a", "insight": 2})
	var cfg := Mod65Config.from({})
	var rec := Mod65Fight.fresh_rec()
	var f: Dictionary = Mod65Fight.open(cfg, rec, {"id": "a", "insight": 2})["fight"]
	var all_same := true
	for i in int(f["count"]):
		f = Mod65Fight.next(rec, f)["fight"]
		var back := Mod65Run.round_trip(Mod65Config.without([Mod65Keys.HEAD, Mod65Keys.SEE]), rec)
		back = Mod65Run.round_trip(back[0], back[1])
		rec = back[1]
		f = rec["open"]["a"]
		var x: Dictionary = one["lines"][i]
		var y: Dictionary = f["lines"][i]
		var same := [x["absorbed"], x["loss"], x["head"]] == [y["absorbed"], y["loss"], y["head"]]
		all_same = all_same and same
		out.append("| %d | %s | %d / %d / +%d | %d / %d / +%d | %s |" % [i + 1, x["id"], int(x["absorbed"]), int(x["loss"]), int(x["head"]),
			int(y["absorbed"]), int(y["loss"]), int(y["head"]), "是" if same else "否"])
	var fin := Mod65Fight.finish(rec, f)
	out.append_array(["", "分步合计：加成 %s，抵扣 %d，掉血 %d；一次打完：加成 %s，抵扣 %d，掉血 %d。" % [_arr(fin["gains"]), int(fin["absorbed"]), int(fin["lost"]),
		_arr(one["gains"]), int(one["absorbed"]), int(one["lost"])], ""])
	return all_same and fin["gains"] == one["gains"] and int(fin["lost"]) == int(one["lost"])


static func _lines(r: Dictionary) -> Array[String]:
	var out: Array[String] = ["| # | 事件 | 种类 | 来袭 | 掷 | 识破抵扣 | 实损 | 先手加成 | 来源 | 重发 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for l in r["lines"]:
		out.append("| %d | %s | %s | %d | %s | %d | %d | %s | %s | %s |" % [int(l["n"]) + 1, l["id"], l["kind"], int(l["loss_in"]),
			str(l["roll"]) if int(l["roll"]) >= 0 else "—", int(l["absorbed"]), int(l["loss"]), ("+%d（第 %d 次）" % [int(l["head"]), int(l["head_n"])]) if int(l["head"]) > 0 else "—",
			"、".join(l["from"]) if not (l["from"] as Array).is_empty() else (String(l["src"]) if String(l["src"]) != "" else "—"), "是" if bool(l["replay"]) else ""])
	out.append("")
	return out


static func _off(off: Array) -> String:
	if off.is_empty():
		return "无"
	var s: Array[String] = []
	for k in off:
		s.append(String(k))
	return " + ".join(s)


static func _arr(a: Array) -> String:
	var s: Array[String] = []
	for x in a:
		s.append("+%d" % int(x))
	return " / ".join(s) if not s.is_empty() else "—"

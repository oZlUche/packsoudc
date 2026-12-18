## MOD-67 路标行走前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_67_waymark.gd > table.md
## 开关清单与调用点；T34 样例（L2-07 FULL，起点 0，持 04P2、04S2）× 改星顺序 × 开关，逐步列报价与实扣（耗时、路标、
## 进战斗点）、时钟、剩余路标与次数；首步后改键、读回、折返、换章。退出码 0（报价与实扣不一致时 1）。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")

const PLANS := {
	"改 6 → 改 9（扩距）· 走 3、6": [[6, false], [9, true], [3, 6]],
	"改 9（扩距）→ 改 6 · 走 3、6": [[9, true], [6, false], [3, 6]],
	"只改 6 · 走 3、6": [[6, false], [3, 6]],
	"只改 1 · 走 3、6": [[1, false], [3, 6]],
	"只改 6 · 折返 2、0": [[6, false], [2, 0]],
}
const CONFIGS := {
	"全开": {},
	"关扩距（MOD-24）": {"reroll.far": false},
	"关新改星（MOD-24）": {"reroll.start": false},
	"关路标（MOD-24）": {"arrive.marker": false},
	"关报价": {"route.quote": false},
}

static var all_same := true


func _init() -> void:
	var out: Array[String] = ["# MOD-67 路标行走的预览与实际扣时（T34 样例：L2-07 FULL，起点 0，持 04P2 与 04S2；MOD-24 %s）" % ("在（临时配测）" if Mod67Keys.m24_present() else "不在，照原演练"), "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod67Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod67Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod67Route.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append("")
	for cn in CONFIGS:
		var cfg := Mod67Config.from(CONFIGS[cn])
		out.append_array(["## %s（关：%s；待接：%s）" % [cn, ", ".join(cfg.off_keys()) if not cfg.off_keys().is_empty() else "无", str(cfg.pending()) if not cfg.pending().is_empty() else "无"], "",
			"| 方案 | 动作 | 结果 | 报价（耗时 / 路标 / 战斗点） | 实扣（耗时 / 路标 / 战斗点） | 一致 | 位置 | 时钟 | 剩余路标 | 次数 |", "|---|---|---|---|---|---|---|---|---|---|"])
		for pn in PLANS:
			var plan: Array = PLANS[pn]
			var p := T.base(T.SM_MAIN)
			var rec := Mod67Route.fresh_rec()
			for c in plan.slice(0, plan.size() - 1):
				var r := Mod67Route.change(p, cfg, rec, {"req": "c%d" % int(c[0]), "id": int(c[0]), "far": bool(c[1])})
				out.append(_row(pn, "改 %d%s" % [int(c[0]), "（扩距）" if bool(c[1]) else ""], "确认" if bool(r["ok"]) else "拒绝：" + String(r["why"]), {}, {}, true, p))
			var path: Array = plan.back()
			var q := Mod67Route.quote(p, cfg, path)
			out.append(_row(pn, "报价 %s" % " → ".join(PackedStringArray(path.map(func(x: Variant) -> String: return str(x)))),
				("合计 %d" % int(q["total"])) if bool(q["ok"]) else "不报价：" + String(q["why"]), {}, {}, true, p))
			for to in path:
				var s := Mod67Route.step(p, cfg, rec, {"req": "s%d" % int(to), "stamp": Mod67Route.stamp(p), "to": int(to)})
				all_same = all_same and (not bool(s["ok"]) or bool(s["same"]))
				out.append(_row(pn, "走 %d" % int(to), "确认" if bool(s["ok"]) else "拒绝：" + String(s["why"]), s["quoted"], s["actual"], bool(s["same"]), p))
		out.append("")
	out.append_array(_extra())
	print("\n".join(out))
	quit(0 if all_same else 1)


static func _cell(r: Dictionary) -> String:
	if r.is_empty():
		return "—"
	return "%d / %s / %s" % [int(r["time"]), str(r["marker"]) if int(r["marker"]) >= 0 else "—", "是" if bool(r["fight"]) else "否"]


static func _row(pn: String, act: String, res: String, qt: Dictionary, ac: Dictionary, same: bool, p: P07StarRerollPractice) -> String:
	var b := Mod67Route.brief(p)
	return "| %s | %s | %s | %s | %s | %s | %d | %d | %s | %d |" % [pn, act, res, _cell(qt), _cell(ac), ("是" if same else "否") if not ac.is_empty() else "",
		int(b["here"]), int(b["clock"]), str(b["markers"]), int(b["left"])]


## 首步后改键、读回、换章、旧报价
static func _extra() -> Array[String]:
	var out: Array[String] = ["## 首步后改键、读回、换章、旧报价", "", "| 情形 | 报价 | 实扣 | 结果 | 位置 | 时钟 | 剩余路标 | 次数 |", "|---|---|---|---|---|---|---|---|"]
	var full := Mod67Config.from({})
	var off := Mod67Config.from({"arrive.marker": false})
	var p := T.base(T.SM_MAIN)
	var rec := Mod67Route.fresh_rec()
	Mod67Route.change(p, full, rec, {"req": "c6", "id": 6})
	Mod67Route.change(p, full, rec, {"req": "c9", "id": 9, "far": true})
	var st0 := Mod67Route.stamp(p)
	var s1 := Mod67Route.step(p, full, rec, {"req": "s3", "stamp": st0, "to": 3})
	out.append(_x("首步（全开）走 3", s1, p))
	var again := Mod67Route.step(p, full, rec, {"req": "s3", "stamp": st0, "to": 3})
	out.append(_x("连按同一确认", again, p))
	var stale := Mod67Route.step(p, full, rec, {"req": "s6x", "stamp": st0, "to": 6})
	out.append(_x("走过后用旧报价走 6", stale, p))
	var p2 := P.restore(JSON.parse_string(JSON.stringify(P.restore(JSON.parse_string(JSON.stringify(p.to_dict()))).to_dict())))
	var back := Mod67Run.round_trip(full, rec)
	back = Mod67Run.round_trip(back[0], back[1])
	var s2 := Mod67Route.step(p2, off, back[1], {"req": "s6", "stamp": Mod67Route.stamp(p2), "to": 6})
	all_same = all_same and bool(s2["same"])
	out.append(_x("读回两次后、关路标（MOD-24）走 6", s2, p2))
	var c := T.base(T.SM_MAIN)
	var rc := Mod67Route.fresh_rec()
	Mod67Route.change(c, full, rc, {"req": "c6", "id": 6})
	var stc := Mod67Route.stamp(c)
	Mod67Route.next_chapter(c, full)
	out.append(_x("换章后用上一章报价走 3", Mod67Route.step(c, full, rc, {"req": "n3", "stamp": stc, "to": 3}), c))
	out.append(_x("换章后重新报价走 3", Mod67Route.step(c, full, rc, {"req": "n3b", "stamp": Mod67Route.stamp(c), "to": 3}), c))
	out.append("")
	return out


static func _x(label: String, s: Dictionary, p: P07StarRerollPractice) -> String:
	var b := Mod67Route.brief(p)
	var res := "重放首次回执" if bool(s["replay"]) else ("确认" if bool(s["ok"]) else "拒绝：" + String(s["why"]))
	return "| %s | %s | %s | %s | %d | %d | %s | %d |" % [label, _cell(s["quoted"]), _cell(s["actual"]), res, int(b["here"]), int(b["clock"]), str(b["markers"]), int(b["left"])]

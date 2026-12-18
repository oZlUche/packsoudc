## MOD-68 鉴定换一件前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_68_redraw.gd > table.md
## 开关清单与调用点；T31 样例（main / full / no_s3 / alone）× 四条路线 × 开关，逐步列结果、状态、次数、
## 可另看的件、A 与 C 的词条；再列中途关换件与读回。退出码 0。
extends SceneTree

const T := preload("res://core/run/faith/p07_trial_redraw.gd")

const CONFIGS := {
	"全开": {},
	"关换件": {"appraiser.redraw": false},
	"换件坏值": {"appraiser.redraw": "x"},
	"关鉴定总键（MOD-22）": {"appraiser.appraise": false},
}


func _init() -> void:
	var out: Array[String] = ["# MOD-68 鉴定后放弃初选与另看一件（T31 样例：L2-12 演练，同名骨刃 A、B、C 与锁子甲；MOD-22 %s）" % ("在（临时配测）" if Mod68Keys.m22_present() else "不在，照原演练"), "",
		"## 开关", "", "| 键 | 归属 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|"]
	for e in Mod68Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for p in Mod68Run.HOST_POINTS:
		out.append("- %s → `%s`" % [p["at"], p["use"]])
	for b in Mod68Redraw.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	out.append("")
	for cn in CONFIGS:
		var cfg := Mod68Config.from(CONFIGS[cn])
		out.append_array(["## %s（关：%s；待接：%s）" % [cn, ", ".join(cfg.off_keys()) if not cfg.off_keys().is_empty() else "无", str(cfg.pending()) if not cfg.pending().is_empty() else "无"], "",
			"| 样例 | 路线 | 动作 | 结果 | 状态 | 已用 | 剩余 | 可另看 | A 词条 | C 词条 |", "|---|---|---|---|---|---|---|---|---|---|"])
		for sm in T.SAMPLES:
			for rn in T.ROUTE_ORDER:
				var p := T.base(sm)
				var rec := Mod68Redraw.fresh_rec()
				for a in T.ROUTES[rn]:
					var q := {"req": "r%d" % rec["done"].size(), "stamp": Mod68Redraw.stamp(p), "do": String(a[0])}
					var act := String(a[0])
					match act:
						"appraise", "other":
							q.merge({"uid": p.uid_of(String(a[1])), "slot": int(a[2]), "opts": T.first_opts(sm)})
							act += " %s %d" % [String(a[1]), int(a[2])]
						"take":
							q["k"] = int(a[1])
							act += " %d" % int(a[1])
					var r := Mod68Redraw.go(p, cfg, rec, q)
					out.append(_row(sm, rn, act, "确认" if bool(r["ok"]) else "拒绝：" + String(r["why"]), p, cfg))
		out.append("")
	out.append_array(_extra())
	print("\n".join(out))
	quit(0)


static func _others(p: P07AppraiserCheckPractice, cfg: Mod68Config) -> String:
	var parts: Array[String] = []
	for o in Mod68Redraw.others(p, cfg):
		parts.append("%s%s" % [String(o["key"]), str(o["slots"]) if String(o["why"]) == "" else "（%s）" % String(o["why"])])
	return "、".join(parts) if not parts.is_empty() else "—"


static func _ids(p: P07AppraiserCheckPractice, key: String) -> String:
	var f := Mod68Redraw.facts(p)
	var ids: Array = f["pieces"][str(p.uid_of(key))]["ids"]
	return ",".join(PackedStringArray(ids.map(func(x: Variant) -> String: return String(x) if String(x) != "" else "空"))) if not ids.is_empty() else "—"


static func _row(sm: String, rn: String, act: String, res: String, p: P07AppraiserCheckPractice, cfg: Mod68Config) -> String:
	var pg := Mod68Redraw.page(p, cfg)
	return "| %s | %s | %s | %s | %s | %d | %d | %s | %s | %s |" % [sm, rn, act, res, String(pg["state"]), int(pg["used"]), int(pg["left"]),
		_others(p, cfg), _ids(p, "sw_a"), _ids(p, "sw_c")]


## 中途关换件与读回：main 样例，放弃后关、读回后再开
static func _extra() -> Array[String]:
	var out: Array[String] = ["## 中途关换件与读回（main）", "", "| 情形 | 结果 | 状态 | 已用 | 剩余 | 可另看 |", "|---|---|---|---|---|---|"]
	var on := Mod68Config.from({})
	var p := T.base(T.SM_MAIN)
	var rec := Mod68Redraw.fresh_rec()
	var a := p.uid_of("sw_a")
	var c := p.uid_of("sw_c")
	Mod68Redraw.go(p, on, rec, {"req": "a", "stamp": Mod68Redraw.stamp(p), "do": "appraise", "uid": a, "slot": 0})
	Mod68Redraw.go(p, on, rec, {"req": "k", "stamp": Mod68Redraw.stamp(p), "do": "take", "k": -1})
	var pair := Mod68Run.round_trip(Mod68Config.from({"appraiser.redraw": false}), rec)
	var off: Mod68Config = pair[0]
	var r1 := Mod68Redraw.go(p, off, pair[1], {"req": "o", "stamp": Mod68Redraw.stamp(p), "do": "other", "uid": c, "slot": 0})
	out.append(_r("放弃后关换件（读回）· 另看 C 0", r1, p, off))
	var r2 := Mod68Redraw.go(p, off, pair[1], {"req": "e", "stamp": Mod68Redraw.stamp(p), "do": "end"})
	out.append(_r("关着 · 结束拒绝", r2, p, off))
	var p2 := T.base(T.SM_MAIN)
	var rec2 := Mod68Redraw.fresh_rec()
	Mod68Redraw.go(p2, on, rec2, {"req": "a", "stamp": Mod68Redraw.stamp(p2), "do": "appraise", "uid": a, "slot": 0})
	Mod68Redraw.go(p2, on, rec2, {"req": "k", "stamp": Mod68Redraw.stamp(p2), "do": "take", "k": -1})
	var old := Mod68Redraw.stamp(p2)
	Mod68Redraw.go(p2, on, rec2, {"req": "o", "stamp": old, "do": "other", "uid": c, "slot": 0})
	out.append(_r("开着 · 另看 C 0", rec2["done"]["o"], p2, on))
	out.append(_r("同一确认再按", Mod68Redraw.go(p2, on, rec2, {"req": "o", "stamp": old, "do": "other", "uid": c, "slot": 0}), p2, on))
	out.append(_r("旧页回调（新确认号）", Mod68Redraw.go(p2, on, rec2, {"req": "o2", "stamp": old, "do": "other", "uid": c, "slot": 0}), p2, on))
	out.append("")
	return out


static func _r(what: String, r: Dictionary, p: P07AppraiserCheckPractice, cfg: Mod68Config) -> String:
	var pg := Mod68Redraw.page(p, cfg)
	return "| %s | %s | %s | %d | %d | %s |" % [what, ("确认" if bool(r["ok"]) else "拒绝：" + String(r["why"])) + ("（重放）" if bool(r["replay"]) else ""),
		String(pg["state"]), int(pg["used"]), int(pg["left"]), _others(p, cfg)]

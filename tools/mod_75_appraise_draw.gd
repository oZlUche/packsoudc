## MOD-75 对照表：sw_a 槽 0、同一趟种子，四组合（无 / 08S1 空间 / 08S2 / 两项）× 三组开关，各选项的原概率、有效概率与实际抽取。
## 用法：godot --headless --path . --script res://tools/mod_75_appraise_draw.gd [-- --out 路径]
extends SceneTree

const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const D := preload("res://core/run/mod_75/mod75_draw.gd")


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var i := args.find("--out")
	var out_path := args[i + 1] if i >= 0 and i + 1 < args.size() else ""
	var asks := [["无", {}], ["08S1 空间", {"s1": "space"}], ["08S2", {"s2": true}], ["两项", {"s1": "space", "s2": true}]]
	var cfgs := [["全开", {}], ["加权关", {Mod75Keys.PREFER_KEY: false}], ["双选关", {Mod75Keys.PAIR_KEY: false}]]
	var lines: Array[String] = ["| 开关 | 请求 | 原因 | 原概率 pct / edge / room | 有效概率 | 抽到（原序） | 占本趟 |", "|---|---|---|---|---|---|---|"]
	for c in cfgs:
		for a in asks:
			var p := P.open(["08S1", "08S2"])
			var st := D.new_state()
			var cfg := D.cfg({}, c[1])
			var q := D.quote(p, cfg, p.uid_of("sw_a"), 0, a[1])
			var r := D.reveal(p, cfg, st, "a1", q)
			var drawn: Array = []
			for d in r.get("drawn", []):
				drawn.append(String(d["id"]))
			lines.append("| %s | %s | %s | %s | %s | %s | %s |" % [c[0], a[0], "成交" if String(r["why"]) == "" else String(r["why"]),
				_ps(q["plain"]), _ps(r.get("effective", [])) if String(r["why"]) == "" else "—", ", ".join(PackedStringArray(drawn)) if not drawn.is_empty() else "—",
				"是" if P07AppraiserCheckAppraise.used(p.record) else "否"])
	var text := "\n".join(lines)
	print(text)
	if out_path != "":
		var f := FileAccess.open(out_path, FileAccess.WRITE)
		f.store_string(text + "\n")
	quit(0)


static func _ps(rows: Array) -> String:
	var out: Array = []
	for r in rows:
		out.append("%.3f" % float(r["p"]))
	return " / ".join(PackedStringArray(out))

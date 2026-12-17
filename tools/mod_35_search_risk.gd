## MOD-35 预查后搜索风险前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_35_search_risk.gd > table.md
## 每条路线逐步：动作、实例 UID、章、余次、有效件数、基值、开 / 关修正的遇敌率与实降百分点。另列换章与已结算搜索。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")


func _init() -> void:
	var c := R.curve()
	var k := 0
	for i in c.size():
		if is_equal_approx(c[i], 10.0):
			k = i
	var on := Mod35Config.from({})
	var off := Mod35Config.without([Mod35Keys.CUT])
	var out: Array[String] = ["# MOD-35 预查后搜索风险前后表（L2-12 预查服务，真实普通搜索曲线 %s，取 k = %d）" % [JSON.stringify(c), k], "",
		"| 路线 | 步 | 动作 | 实例 UID | 结果 | 章 | 余次 | 有效件数 | 基值 | 开：率 / 实降 | 关：率 / 实降 |", "|---|---|---|---|---|---|---|---|---|---|---|"]
	var routes := [["未查（08P4）", [R.P4], []],
		["甲乙各一件再查乙另一槽", [R.P4], [["sw_a", [0]], ["sw_b", [0]], ["sw_b", [1]]]],
		["甲回看再查乙", [R.P4], [["sw_a", [0]], ["sw_a", [0]], ["sw_b", [1]]]],
		["三件各一次", [R.P4], [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]]],
		["08P2 一次两槽", [R.P4, R.P2], [["sw_b", [0, 1]]]],
		["非法槽", [R.P4], [["sw_a", [9]]]],
		["无 08P4", [], [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]]],
		["禁新预查（MOD-22 输入）", [R.P4], [["sw_a", [0]], ["!sw_b", [0]], ["!sw_a", [0]]]],
		["三件后换章", [R.P4], [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]], ["chapter", []]]]]
	for rt in routes:
		var p := P.open(rt[1])
		out.append(_row(rt[0], 0, "开局", "—", "—", p, on, off, k))
		var i := 0
		for a in rt[2]:
			i += 1
			var key := String(a[0])
			var why := ""
			var uid_txt := "—"
			if key == "chapter":
				why = p.next_chapter()
			else:
				var gate := {"check": not key.begins_with("!")}
				key = key.trim_prefix("!")
				uid_txt = str(p.uid_of(key))
				why = Mod35Risk.check(p, p.uid_of(key), a[1], gate)
			out.append(_row(rt[0], i, "%s %s" % [key, JSON.stringify(a[1])] if key != "chapter" else "换章", uid_txt, "成" if why == "" else "拒 " + why, p, on, off, k))
	out.append_array(["", "## 已结算搜索（三件各一次之后）", "", "| 搜索号 | 开关 | 掷点 | 率 | 遇敌 | 重发 |", "|---|---|---|---|---|---|"])
	var q := P.open([R.P4])
	for a in [["sw_a", [0]], ["sw_b", [1]], ["kite", [1]]]:
		q.check(q.uid_of(String(a[0])), a[1])
	var rec := Mod35Risk.fresh_rec()
	for st in [["s1", on, 8], ["s1", off, 8], ["s2", off, 8], ["s2", on, 8]]:
		var r := Mod35Risk.settle(rec, q, st[1], String(st[0]), k, int(st[2]))
		rec = r["rec"]
		out.append("| %s | %s | %d | %.1f%% | %s | %s |" % [st[0], "开" if (st[1] as Mod35Config).on(Mod35Keys.CUT) else "关", int(st[2]),
			float(r["res"]["pct"]), "是" if bool(r["res"]["met"]) else "否", "是（原结果）" if bool(r["replay"]) else "否"])
	print("\n".join(out))
	quit(0)


static func _row(name: String, i: int, act: String, uid: String, res: String, p: P07AppraiserCheckPractice, on: Mod35Config, off: Mod35Config, k: int) -> String:
	var a := Mod35Risk.preview(p, on, k)
	var b := Mod35Risk.preview(p, off, k)
	return "| %s | %d | %s | %s | %s | %d | %d | %d | %.1f%% | %.1f%% / %.1f | %.1f%% / %.1f |" % [name, i, act, uid, res, int(a["ch"]), int(a["left"]),
		int(a["counted"]), float(a["base"]), float(a["now"]), float(a["fall"]), float(b["now"]), float(b["fall"])]

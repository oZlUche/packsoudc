## P07-L2-17 A2 · 侦察地图对照：设计表七行、可达性 2/1/1/0、A—E—B 回头、探头的拒绝
extends RefCounted

const S := preload("res://core/run/faith/p07_andreus_combos_scout.gd")


static func run_table(t) -> void:
	var want := {
		"plain": [0, 0, 140, 12], "mark_a": [0, 1, 130, 16], "mark_a_probe3": [3, 4, 130, 28], "two_marks": [2, 2, 120, 20],
		"probe3": [3, 3, 140, 24], "two_marks_probe2": [4, 4, 120, 28], "two_marks_probe3": [5, 5, 120, 32],
		"probe3_then_detour": [5, 5, 120, 32],
	}
	var rows := S.table()
	t.eq(rows.size(), 8, "seven design rows plus peek-then-detour")
	for r in rows:
		t.eq([r["ok"], r["extra"], r["insight"], r["left"], r["foe"]], [true] + want[String(r["id"])], "row %s" % r["id"])
	# 同秒：仅探头 3 时敌方首动 2.4 秒，与己方 2.4 秒同秒（沿用原执行顺序，这里只标出来）
	var p3: Dictionary = rows.filter(func(r): return r["id"] == "probe3")[0]
	t.eq([p3["foe"], p3["me"], p3["same"]], [24, 24, true], "same second is marked")
	var rush := S.compare("two_ways", {"mark": true}, ["A", "E"], 200, 12, 24, true)
	t.eq([rush["pct"], rush["left"], rush["me"]], [25, 150, 9], "Rush with one Mark: 25% and own first strike 0.9 s")


static func run_reach(t) -> void:
	var want := {"two_ways": [2, true], "second_past": [1, true], "dead_end": [1, true], "no_way": [0, false], "bad_entry": [0, true]}
	for id in S.MAP_ORDER:
		var r := S.reach(S.map_of(id))
		t.eq([r["marks"], r["probe"]], want[id], "reach %s" % id)
	# 实走：能拿到的就是可达数
	t.eq((S.run("two_ways", {"mark": true}, ["A", "C", "B", "E"])["state"]["marks"] as Array).size(), 2, "two ways: 2 walked")
	t.eq((S.run("second_past", {"mark": true}, ["A", "E"])["state"]["marks"] as Array).size(), 1, "second past: 1 walked")
	t.eq((S.run("dead_end", {"mark": true}, ["A", "E"])["state"]["marks"] as Array).size(), 1, "dead end: 1 walked")
	var nw := S.run("no_way", {"mark": true, "probe": true}, ["A", "E"])
	t.eq([nw["ok"], nw["why"], (nw["state"]["marks"] as Array).size()], [false, S.X_NOT_NEXT, 0], "no way in: 0")
	var bad := S.run("bad_entry", {"mark": true, "probe": true}, ["X", 3, "E"])
	t.eq([bad["ok"], (bad["state"]["marks"] as Array).size(), S.insight(bad["state"])], [true, 0, 3], "bad entry: no Mark, peek 3")


static func run_late_card(t) -> void:
	var s: Dictionary = S.walk(S.fresh("dead_end", {}), "A")["state"]
	s = S.take_mark(s)["state"]
	var r := S.walk(s, "E")
	t.eq((r["state"]["marks"] as Array).size(), 0, "card taken after arriving: no Mark")
	var s2: Dictionary = S.run("two_ways", {"mark": true}, ["A", "C", "A", "C", "B"])["state"]
	t.eq([(s2["marks"] as Array).size(), s2["steps"]], [2, 5], "walking back and forth: each place once")


static func run_back_and_forth(t) -> void:
	var rows := S.back_and_forth()
	var marks: Array = rows.map(func(r): return r["marks"])
	t.eq(marks, [1, 1, 1, 2, 2, 2], "A—E—B: 1 before contact, 2 after reaching B")
	t.eq([rows[4]["ok"], rows[4]["why"]], [false, S.X_ACTED], "no peek after the escape")
	t.eq([rows[5]["steps"], rows[5]["insight"]], [4, 2], "E→B→E paid as two steps; insight 2")


static func run_probe_rules(t) -> void:
	var s := S.fresh("two_ways", {"probe": true})
	t.eq(S.probe(s, 1)["why"], S.X_NOT_BESIDE, "peek from the start: not beside")
	s = S.walk(s, "A")["state"]
	t.eq([S.probe(s, 0)["why"], S.probe(s, 4)["why"]], [S.X_RANGE, S.X_RANGE], "pay 1..3 only")
	var r := S.probe(s, 2)
	t.eq([r["ok"], r["res"]["pay"], r["state"]["paid"]], [true, 2, 2], "peek 2 paid 2")
	t.eq(S.probe(r["state"], 1)["why"], S.X_PROBED, "no top-up")
	t.eq(int(s["paid"]), 0, "not confirming costs nothing")
	t.eq(S.probe(S.fresh("two_ways", {}), 1)["why"], S.X_NO_CARD, "no card")
	var f: Dictionary = S.walk(S.walk(S.fresh("two_ways", {"mark": true, "probe": true}), "A")["state"], "E")["state"]
	var won: Dictionary = S.at_enemy(f, S.AT_FIGHT)["state"]
	t.eq([(won["marks"] as Array).size(), won["probe"], won["cleared"]], [0, 0, true], "a formal fight clears the record")
	t.eq(S.at_enemy(S.fresh("two_ways", {}), S.AT_ESCAPE)["why"], S.X_NOT_THERE, "not facing it")


static func run_text(t) -> void:
	for lang in ["zh", "en"]:
		for why in S.REASONS:
			t.check(S.text(why, lang) != why, "%s text %s" % [lang, why])
		for id in S.MAP_ORDER:
			t.check(S.text(id, lang) != id, "%s map %s" % [lang, id])

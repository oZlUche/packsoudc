## P07-L2-10 A2 "keep the goods or stay alive" ([P07BrutusLoad], [P07BrutusLoadEffect], [P07BrutusLoadFight]): 03P4
## (different carried items of 4 cells or more, +1 block each, 3 at most, before 6 s), 03S4 (one common non-fight good
## of 2 cells or more, +2 block before 4 s, still carried and weighed), both at once and the 4 s / 6 s edges, 03P1's
## opening shield in a real fight, 03P3 (exactly 40%, below, a lethal hit, crossing again, layers from a lost fight
## you live through, first and fifth fight), 03S3 (normal / elite only, at least 1, the higher of it and 不屈), the
## eight ids with no card / held but not used / used, the old path, and the practice leaving the uid counter, the
## global random stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const K := preload("res://core/run/faith/p07_brutus_load_cards.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")


static func fx(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## [[seconds, block]] of the hits taken
static func blocks(out: Dictionary) -> Array:
	var rows: Array = []
	for h in out["taken"]:
		rows.append([snappedf(StatMath.to_float(int(h["t"])), 0.01), StatMath.to_float(int(h["block"]))])
	return rows


static func run_ballast(t: TestCase) -> void:
	var p := F.plan_of(F.HEAVY, ["03P4"])
	t.eq(p["counted"], ["maul", "plate", "tower", "mortar", "hide", "cabbage"], "155 carried: six different items of 4 cells or more")
	t.eq(p["p4_block"], 3, "+1 each, 3 at most")
	t.eq(F.plan_of(F.PAIR, ["03P4"])["p4_block"], 2, "the maul (9) and the tower shield (12) only: +2")
	t.eq(F.plan_of(F.LIGHT, ["03P4"])["p4_block"], 0, "nothing of 4 cells: +0")
	t.eq(R.ballast([{"key": "a", "cells": 4}, {"key": "a", "cells": 4}])["block"], 1, "the same item twice counts once")
	t.eq(R.ballast([{"key": "a", "cells": 3}])["block"], 0, "3 cells is not enough")
	var plain := F.play("a2_ballast", {"held": []})
	var out := F.play("a2_ballast")
	t.eq(blocks(plain).slice(0, 4), [[1.5, 5.0], [3.15, 5.0], [4.8, 5.0], [6.44, 5.0]], "no card: the tower shield's 5 on every hit")
	t.eq(blocks(out).slice(0, 4), [[1.5, 8.0], [3.15, 8.0], [4.8, 8.0], [6.44, 5.0]], "03P4: 8 before 6 s, the shield's 5 after")
	t.eq(F.through(plain) - F.through(out), fx(9.0), "three hits each 3 less get past")
	t.eq(int(F.line(out, E.A_OPEN)["p4"]), 3, "the card's line says +3")


static func run_unload(t: TestCase) -> void:
	var out := F.play("a2_unload")
	t.eq(blocks(out).slice(0, 3), [[1.5, 7.0], [3.15, 7.0], [4.8, 5.0]], "03S4 on the steel ingot: 7 before 4 s")
	t.eq(out["plan"]["weight"], F.plan_of(F.HEAVY, [])["weight"], "the unloaded good still weighs in this fight")
	t.eq(R.unload_why(["03S4"], M.good("tower"), F.HEAVY), R.U_FIGHT, "a fight piece is not a good")
	t.eq(F.play("a2_unload_fight")["guards"], [], "so the tower shield gives nothing")
	t.eq(R.unload_why(["03S4"], M.good("keg"), F.HEAVY), R.U_NOT_CARRIED, "a good left behind cannot be picked")
	t.eq(R.unload_why(["03S4"], {"key": "shard", "cells": 1, "fight": false}, ["shard"]), R.U_SMALL, "(constructed) 1 cell is too small")
	t.eq(R.unload_why([], M.good("steel"), F.HEAVY), R.W_NOT_HELD, "not held: refused")
	t.eq(R.unload_why(["03S4"], M.good("ore"), F.HEAVY), R.W_OK, "2 cells is enough")
	t.eq(F.play("a2_unload", {"s4": ""})["guards"], [], "no pick (cancelled): nothing")


static func run_edges(t: TestCase) -> void:
	var out := F.play("a2_edges")
	t.eq(blocks(out), [[2.0, 10.0], [4.0, 8.0], [6.0, 5.0]], "both: 5 + 3 + 2 at 2 s; at exactly 4 s the +2 is gone; at exactly 6 s the +3")
	var both := F.play("a2_both")
	t.eq(blocks(both), [[2.0, 10.0], [4.2, 8.0], [6.4, 5.0]], "with the maul (it slows the foe) the hits come later, the same steps")
	t.eq(out["guards"], [[0, fx(10.0)], [fx(4.0), fx(8.0)], [fx(6.0), fx(5.0)]], "the layer: 10, then 8 at 4 s, then the shield's 5 at 6 s")


static func run_shield(t: TestCase) -> void:
	t.eq(F.plan_of(F.PAIR, ["03P1"])["shield"], 24, "108 of 64: 24")
	t.eq(F.plan_of(F.LIGHT, ["03P1"])["shield"], 0, "24 of 64: 0")
	t.eq(F.plan_of(F.HEAVY, ["03P1"], {}, 100)["shield"], 24, "155 of the card's 100: still 24 (no tier past 100%)")
	var plain := F.play("a2_shield", {"held": []})
	var out := F.play("a2_shield")
	t.eq(F.through(plain) - F.through(out), fx(24.0), "the opening shield takes 24 in all")
	t.eq(int(F.line(out, E.A_SHIELD_UP)["pool"]), fx(24.0), "rebuilt at the start: 24")
	var heavy := F.play("a2_shield", {"kit": "heavy"})
	t.eq(int(F.line(heavy, E.A_END)["pool_left"]), fx(24.0), "with the plate on, the armour takes every hit first: the shield is never touched")


static func run_endure(t: TestCase) -> void:
	var at := F.play("a2_endure_40")
	t.eq([int(at["my_hp"]), at["endure"]], [fx(120.0), {}], "exactly 40% (120 of 300): nothing")
	var below := F.play("a2_endure_below")
	t.eq([String(below["endure"]["act"]), int(below["endure"]["hp"]), int(below["endure"]["got"]), int(below["my_hp"])], [E.A_ENDURE, fx(60.0), fx(10.0), fx(70.0)], "below (60): 2 layers give 10, Health 70")
	var dead := F.play("a2_endure_lethal")
	t.eq([String(dead["endure"]["act"]), int(dead["my_hp"]), int(dead["winner"])], [E.A_ENDURE_DEAD, 0, 1], "from 150 to 0: no Health back, the fight is lost")
	var cross := F.play("a2_endure_cross")
	t.eq([int(cross["endure"]["hp"]), int(cross["endure"]["got"]), int(cross["my_hp"])], [fx(119.0), fx(25.0), fx(114.0)], "119 -> 144 with 5 layers; then 114 below again: only once a fight")
	t.eq(F.line(cross, E.A_ENDURE).is_empty(), false, "one line")
	var lines := 0
	for l in cross["lines"]:
		if String(l["act"]) == E.A_ENDURE:
			lines += 1
	t.eq(lines, 1, "and only one")
	var top := F.play("a2_endure_below", {"layers": 9})
	t.eq(int(top["plan"]["layers"]), 5, "5 layers at most")
	t.eq(F.play("a2_endure_below", {"held": []})["endure"], {}, "not held: nothing")


static func run_breather(t: TestCase) -> void:
	t.eq(R.loss_of(1, true)["lost"], 1, "a normal fight (1): still 1")
	t.eq(R.loss_of(2, true)["lost"], 1, "an elite (2): 1")
	t.eq(R.loss_of(3, true)["lost"], 2, "(constructed) 3: 2")
	t.eq(R.loss_of(3, true, 2), {"cost": 3, "cut": 2, "by": "tech", "lost": 1}, "with 不屈 2 the higher cut only: 1")
	t.eq(R.loss_of(3, true, 1)["by"], "s3", "equal cuts: one of them, not both")
	t.eq(R.loss_of(3, false, 1)["lost"], 2, "不屈 alone")
	t.eq(R.loss_of(0, true)["lost"], 0, "no loss: nothing")
	t.eq(R.breather_why(["03S3"], "battle"), R.W_OK, "before a normal fight")
	t.eq(R.breather_why(["03S3"], "elite"), R.W_OK, "before an elite")
	t.eq(R.breather_why(["03S3"], "hunter"), R.U_NOT_FIGHT, "not before a hunter")
	t.eq(R.breather_why(["03S3"], "core"), R.U_NOT_FIGHT, "nor the core")
	t.eq(R.breather_why([], "battle"), R.W_NOT_HELD, "not held")


static func run_layers(t: TestCase) -> void:
	t.eq(R.layers_after(0, 2, true), 2, "lost 2 and alive: 2 layers")
	t.eq(R.layers_after(4, 2, true), 5, "5 at most")
	t.eq(R.layers_after(1, 2, false), 1, "the run over: no layer")
	t.eq(R.layers_after(1, 0, true), 1, "nothing lost: no layer")
	t.eq(R.heal_of(2), 10, "2 layers heal 10")


static func run_trip(t: TestCase) -> void:
	var fights := [{"scene": "a2_lose", "kind": "elite", "cost": 3, "s3": true}]
	for i in 4:
		fights.append({"scene": "a2_endure_below"})
	var rows := F.trip([{"scene": "a2_endure_below"}] + fights, ["03P3", "03S3"])
	t.eq(rows.size(), 6, "six fights")
	t.eq([rows[0]["layers_in"], rows[0]["endure"]], [0, {}], "the first fight: no layer yet, no Health back")
	t.eq([rows[1]["winner"], rows[1]["cost"], rows[1]["lost"], rows[1]["vit"], rows[1]["layers_out"]], [1, 3, 2, 6, 2], "(constructed 3) an elite lost with 03S3: 2 lost, 8 -> 6, two layers")
	t.eq(rows[1]["endure"], {}, "the layers count from the next fight on")
	for i in range(2, 6):
		t.eq([rows[i]["layers_in"], int(rows[i]["endure"]["got"]), rows[i]["hp"]], [2, fx(10.0), fx(70.0)], "fight %d: 10 back below 40%%" % (i + 1))
	var real := F.trip([{"scene": "a2_lose", "kind": "elite", "s3": true}, {"scene": "a2_lose", "kind": "battle", "s3": true}], ["03P3", "03S3"])
	t.eq([real[0]["cost"], real[0]["lost"], real[0]["layers_out"]], [2, 1, 1], "the real elite loss 2 with 03S3: 1, one layer")
	t.eq([real[1]["cost"], real[1]["lost"], real[1]["layers_out"]], [1, 1, 2], "the real normal loss 1 with 03S3: still 1")
	var no_s3 := F.trip([{"scene": "a2_lose", "kind": "elite", "s3": true}], ["03P3"])
	t.eq([no_s3[0]["booked"], no_s3[0]["why"], no_s3[0]["lost"]], [false, R.W_NOT_HELD, 2], "03S3 not held: not booked, the full 2")
	var hunter := F.trip([{"scene": "a2_lose", "kind": "hunter", "cost": 1, "s3": true}], ["03S3"])
	t.eq([hunter[0]["booked"], hunter[0]["why"]], [false, R.U_NOT_FIGHT], "before a hunter it cannot be booked")
	var dead := F.trip([{"scene": "a2_lose", "kind": "elite"}, {"scene": "a2_endure_below"}], ["03P3"], 2)
	t.eq([dead.size(), dead[0]["vit"], dead[0]["layers_out"]], [1, 0, 0], "the last vitality lost: the run is over, no layer")
	var won := F.trip([{"scene": "a2_endure_40", "kind": "elite", "s3": true}], ["03S3"])
	t.eq([won[0]["booked"], won[0]["lost"]], [true, 0], "booked and not lost: nothing taken")
	var made := F.trip_sample(F.TRIP_MADE, ["03P3", "03S3"])
	t.eq(made, rows, "the made sample is the trip above")
	var unbooked := F.trip_sample(F.TRIP_MADE, ["03P3", "03S3"], false)
	t.eq([unbooked[1]["booked"], unbooked[1]["lost"], unbooked[1]["layers_out"], unbooked[1]["vit"]], [false, 3, 3, 5], "not booked: 3 lost, three layers, 5 left")
	t.eq(int(unbooked[2]["endure"]["got"]), fx(15.0), "three layers: 15 back")
	var real_sample := F.trip_sample(F.TRIP_REAL, ["03P3", "03S3"])
	t.eq([real_sample[0]["lost"], real_sample[1]["lost"], real_sample[2]["layers_in"]], [1, 1, 2], "the real sample: elite 2 -> 1, battle 1 stays 1, two layers")


static func run_eight(t: TestCase) -> void:
	var e := F.eight_ids()
	t.eq(e["expected"], K.ALL, "eight ids expected")
	t.eq(e["diff"], [] as Array[String], "the diff of expected and tested is empty")
	for r in e["rows"]:
		t.check(bool(r["held_same"]), "%s: held but not used = no card (%d / %d)" % [r["card"], int(r["none_unused"]), int(r["held_unused"])])
		t.check(bool(r["used_differs"]), "%s: used differs (%d / %d)" % [r["card"], int(r["none_used"]), int(r["used"])])


static func run_old(t: TestCase) -> void:
	t.eq(E.rule_for({}), null, "nothing plays: no rule (the old path)")
	t.eq(E.rule_for({"shield": 0, "p4_block": 0, "s4_block": 0, "layers": 0}), null, "all zero: no rule")
	var plain := F.play("a2_none")
	t.eq(plain["lines"], [], "no card: the cards say nothing")
	t.eq(blocks(plain)[0][1], 5.0, "and the tower shield blocks its own 5")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	for s in F.SCENE_ORDER:
		F.play(s)
	F.eight_ids()
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")

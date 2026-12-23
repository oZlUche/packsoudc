## P07-L2-17 A2 Andreus' dodge as isolated events ([P07AndreusCombosDodge]): the inherent stack and Light Step (up to
## 8, overflow dropped, hidden when full), Hide's standing percent (0/5/10 free cells at 48/24/0 of 48: 10/20/30;
## cells counted once, disabled ones out, no capacity no load part), the panel line, the shared sample (20% + 5
## stacks, a three-segment hit at 4 s takes one sure dodge, then 45% -> 30% -> 25% -> 20%, zero stacks still dodge and
## still feed Lean In), odd and even halving, Rat Run (three paid own attacks, misses too, not calls, extras or
## counters; 3 s cooldown; a fourth trigger; back to 35%), Lean In (3 a copy, capped by missing stamina), See Through
## (8 and 24 for two copies at 0 and 4 insight, once, down to zero keeps Head Start going), Head Start (+3 x N, 165 over
## ten hits, misses do not count, any real loss ends it), Lie in Wait (8 before the enemy acts, 4 after, once), what is
## not judged, the same id replayed, independent attacks judged one by one, and that nothing outside is touched.
extends RefCounted

const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _foe(s: Dictionary, id: String, more: Dictionary = {}) -> Dictionary:
	var ev := {"id": id, "kind": D.F_HIT, "loss": 10}
	ev.merge(more, true)
	return D.foe(s, ev)


static func _me(s: Dictionary, id: String, more: Dictionary = {}) -> Dictionary:
	var ev := {"id": id, "kind": D.M_OWN, "hit": true}
	ev.merge(more, true)
	return D.mine(s, ev)


static func run_layers(t: TestCase) -> void:
	t.eq([D.fresh()["layers"], D.fresh({"light": 2})["layers"], D.fresh({"light": 7})["layers"], D.fresh({"light": 9})["layers"]],
		[1, 3, 8, 8], "one inherent stack, +1 a Light Step, at most 8")
	t.eq([D.light_hidden(6), D.light_hidden(7)], [false, true], "Light Step hidden once the start is already 8")
	t.eq([D.rat_hidden(2), D.rat_hidden(3)], [false, true], "Rat Run leaves the pool after the third copy")
	var s := D.fresh({"light": 6})
	s = D.mine(D.fresh({"light": 6, "rat": 3}), {"id": "a1", "t": 0})["state"]
	s = _me(s, "a2", {"t": 10})["state"]
	s = _me(s, "a3", {"t": 20})["state"]
	t.eq(s["layers"], 8, "7 stacks + 3 from Rat Run: 8, the rest dropped")


static func run_hide(t: TestCase) -> void:
	var cells10: Array = []
	for i in 10:
		cells10.append(Vector2i(i % 5, floori(i / 5.0)))
	var cells5 := cells10.slice(0, 5)
	t.eq([D.hide_pct([], [], 48, 48)["pct"], D.hide_pct(cells5, [], 24, 48)["pct"], D.hide_pct(cells10, [], 0, 48)["pct"]], [10, 20, 30],
		"0/5/10 free cells at 48/24/0 of 48: 10%, 20%, 30%")
	var h := D.hide_pct(cells5 + cells5 + [Vector2i(6, 0)], [Vector2i(6, 0), Vector2i(0, 0)], 43, 48)
	t.eq([h["cells"], h["by_cells"], h["by_load"], h["pct"]], [4, 4, 1, 15], "the same cell once, disabled cells out; 5 of 48 left: +1")
	t.eq(D.hide_pct(cells10 + [Vector2i(9, 9), Vector2i(8, 8)], [], 0, 0)["pct"], 20, "12 free cells count 10; no capacity: no load part")
	t.eq(D.hide_pct([], [], 60, 48)["by_load"], 0, "overloaded: no load part")


static func run_shared_sample(t: TestCase) -> void:
	var s := D.fresh({"light": 4, "hide": 20, "feint": true, "lean": 1, "stamina": 40, "stamina_max": 100})
	t.eq(D.panel(s)["line"], "必闪 ×2 · 闪避 45%（5 层 25% ＋ 躲藏 20%）", "the panel line")
	var r := _foe(s, "e1", {"t": 40, "segments": 3})
	s = r["state"]
	t.eq([r["res"]["src"], r["res"]["segments"], s["sure"], s["layers"], r["res"]["loss"], r["res"]["stamina"]], [D.SRC_SURE, 3, 1, 5, 0, 3],
		"a three-segment hit at 4 s: one sure dodge, stacks kept, Lean In +3")
	s = _foe(s, "e2", {"t": 60})["state"]
	t.eq([s["sure"], s["layers"]], [0, 5], "the second sure dodge")
	var pcts: Array = []
	var layers: Array = []
	for i in 3:
		r = _foe(s, "c%d" % i, {"roll": 0})
		s = r["state"]
		pcts.append(r["res"]["pct"])
		layers.append(s["layers"])
	t.eq([pcts, layers, D.chance(s)], [[45, 30, 25], [2, 1, 0], 20], "three chance dodges: 45 -> 30 -> 25 -> 20, stacks 5 -> 2 -> 1 -> 0")
	r = _foe(s, "c3", {"roll": 19})
	t.eq([r["res"]["src"], r["state"]["layers"], r["res"]["stamina"]], [D.SRC_CHANCE, 0, 3], "zero stacks: Hide alone still dodges and feeds Lean In")
	r = _foe(r["state"], "c4", {"roll": 20, "loss": 7})
	t.eq([r["res"]["src"], r["res"]["loss"], r["state"]["layers"]], [D.SRC_ROLL_MISS, 7, 0], "20 fails at 20%: the hit lands, stacks unchanged")
	var rat := D.fresh({"hide": 20, "rat": 3})
	rat["layers"] = 0
	for i in 3:
		rat = _me(rat, "m%d" % i, {"t": 50 + 10 * i, "hit": i != 1})["state"]
	t.eq(D.chance(rat), 35, "three Rat Run copies after three attacks (one missed): back to 35%")


static func run_halving(t: TestCase) -> void:
	var got: Array = []
	for n in [8, 5, 4, 3, 2, 1]:
		var s := D.fresh()
		s["layers"] = n
		got.append(_foe(s, "h", {"roll": 0})["state"]["layers"])
	t.eq(got, [4, 2, 2, 1, 1, 0], "odd and even stacks halve rounding down")
	var cap := D.fresh({"light": 7, "hide": 30})
	t.eq(D.chance(cap), 70, "8 stacks and 30%: capped at 70")


static func run_rat(t: TestCase) -> void:
	var s := D.fresh({"rat": 1})
	s["layers"] = 0
	for k in [D.M_CALL, D.M_EXTRA, D.M_COUNTER]:
		s = _me(s, "x_" + k, {"kind": k})["state"]
	t.eq(s["rat_count"], 0, "calls, extras and counters do not count")
	s = _me(s, "u", {"paid": false})["state"]
	t.eq(s["rat_count"], 0, "an unpaid attack does not count")
	var times := [0, 5, 10, 20, 39, 40, 41, 42]
	var fired: Array = []
	for i in times.size():
		var r := _me(s, "r%d" % i, {"t": times[i], "hit": false})
		s = r["state"]
		fired.append([r["res"]["counted"], r["res"]["rat_fired"]])
	t.eq(fired, [[true, false], [true, false], [true, true], [false, false], [false, false], [true, false], [true, false], [true, true]],
		"three at once (no first wait), then nothing counts until 3 s after the trigger")
	var many := D.fresh({"rat": 2})
	for i in 12:
		many = _me(many, "q%d" % i, {"t": 40 * i})["state"]
	t.eq([many["rat_fired"], many["layers"]], [4, 8], "a fourth trigger in one fight; stacks stop at 8")


static func run_lean(t: TestCase) -> void:
	var s := D.fresh({"feint": true, "lean": 2, "stamina": 50, "stamina_max": 60})
	var r := _foe(s, "a")
	t.eq([r["res"]["stamina"], r["state"]["stamina"]], [6, 56], "two copies: 6 back")
	r = _foe(r["state"], "b")
	t.eq([r["res"]["stamina"], r["state"]["stamina"]], [4, 60], "only 4 missing: 4 back")


static func run_see(t: TestCase) -> void:
	var r := _foe(D.fresh({"see": 2}), "a", {"roll": 99, "loss": 20})
	t.eq([r["res"]["absorbed"], r["res"]["loss"]], [8, 12], "two copies, no insight: 8 off")
	r = _foe(r["state"], "b", {"roll": 99, "loss": 20})
	t.eq([r["res"]["absorbed"], r["res"]["loss"]], [0, 20], "once a fight")
	r = _foe(D.fresh({"see": 2, "insight": 4, "head": true}), "c", {"roll": 99, "loss": 20})
	t.eq([r["res"]["absorbed"], r["res"]["loss"], r["state"]["head_over"]], [20, 0, false], "4 insight: up to 24, down to zero; Head Start goes on")
	r = _foe(D.fresh({"see": 1}), "d", {"kind": D.F_DOT, "loss": 9})
	t.eq([r["res"]["absorbed"], r["state"]["see_used"]], [0, false], "a damage over time is not the enemy's hit")
	r = _foe(D.fresh({"see": 1}), "e", {"kind": D.F_UNDODGEABLE, "loss": 9})
	t.eq([r["res"]["src"], r["res"]["absorbed"], r["res"]["loss"]], [D.SRC_SKIP, 4, 5], "an undodgeable hit is not judged but See Through takes 4")


static func run_head(t: TestCase) -> void:
	var s := D.fresh({"head": true})
	var extras: Array = []
	for i in 10:
		var r := _me(s, "h%d" % i)
		s = r["state"]
		extras.append(r["res"]["head"])
	t.eq([extras[9], D.head_total(s)], [30, 165], "ten hits: the tenth +30, 165 in all")
	var m := _me(D.fresh({"head": true}), "x", {"hit": false})
	m = _me(m["state"], "y")
	t.eq(m["res"]["head"], 3, "a miss neither grows nor ends it")
	var c := _me(D.fresh({"head": true}), "z", {"kind": D.M_COUNTER})
	t.eq(c["res"]["head"], 0, "a counter does not count")
	var b := _foe(D.fresh({"head": true}), "f", {"roll": 99, "loss": 0})
	b = _me(b["state"], "g")
	t.eq(b["res"]["head"], 3, "fully blocked: it goes on")
	var d := D.other_loss(D.fresh({"head": true}), {"id": "dot1", "amount": 2})
	d = _me(d["state"], "g")
	t.eq(d["res"]["head"], 0, "any real loss ends it")


static func run_wait(t: TestCase) -> void:
	var early := _me(D.fresh({"wait": 1}), "a")
	t.eq(early["res"]["wait"], 8, "before the enemy acts: 8")
	var dodged := _foe(D.fresh({"wait": 2, "feint": true}), "e")
	var late := _me(dodged["state"], "a")
	t.eq(late["res"]["wait"], 8, "two copies after the enemy acted (dodged still counts): 2 x 4")
	var once := _me(late["state"], "b")
	t.eq(once["res"]["wait"], 0, "only the first hit")
	var missed := _me(D.fresh({"wait": 1}), "m", {"hit": false})
	t.eq(_me(missed["state"], "n")["res"]["wait"], 8, "the first hit, not the first attack")


static func run_skip(t: TestCase) -> void:
	var s := D.fresh({"feint": true})
	for k in [D.F_DOT, D.F_REFLECT, D.F_SELF, D.F_FIELD, D.F_FIXED]:
		var r := _foe(s, "k_" + k, {"kind": k, "loss": 3})
		t.eq([r["res"]["src"], r["state"]["sure"], r["res"]["loss"], r["state"]["foe_acted"]], [D.SRC_SKIP, 2, 3, false], "%s: not judged, no sure dodge used" % k)
	var u := _foe(s, "u", {"kind": D.F_UNDODGEABLE, "loss": 3})
	t.eq([u["res"]["src"], u["state"]["sure"], u["state"]["foe_acted"]], [D.SRC_SKIP, 2, true], "undodgeable: not judged, but the enemy has acted")


static func run_replay(t: TestCase) -> void:
	var s := D.fresh({"seed": 9, "light": 3})
	var first := _foe(s, "e7")
	var again := _foe(first["state"], "e7", {"roll": 0})
	t.eq([again["res"]["replay"], again["res"]["roll"], again["state"] == first["state"]], [true, first["res"]["roll"], true], "the same attack again: the first result, no new roll")
	t.eq(_me(first["state"], "e7")["why"], D.X_ID, "an enemy attack id reused for an own attack is refused")
	t.eq(D.roll_of(s, "e7"), D.roll_of(D.fresh({"seed": 9}), "e7"), "the roll is fixed by the seed and the attack")
	var many := D.fresh({"seed": 3, "light": 7})
	for i in 10:
		many = _foe(many, "f%d" % i, {"t": 5 * i})["state"]
	t.eq(D.snapshot(many).size(), 10, "ten independent attacks, ten judgements")
	t.check(D.snapshot(many).all(func(rec): return rec.has("layers_before") and rec.has("layers_after") and rec.has("src") and rec.has("loss")),
		"each judgement keeps the id, stacks before and after, the source and the real loss")


static func run_clean(t: TestCase) -> void:
	var uid0 := ItemInstance._next_uid
	seed(818181)
	var want := randi()
	seed(818181)
	var s := D.fresh({"seed": 4, "light": 2, "rat": 1, "see": 1, "wait": 1, "head": true})
	for i in 6:
		s = _foe(s, "f%d" % i)["state"]
		s = _me(s, "m%d" % i, {"t": 10 * i})["state"]
	t.eq([randi() == want, ItemInstance._next_uid == uid0], [true, true], "the global random stream and item numbers are untouched")

## P07-L2-13 A1 "who may do what before a fixed fight" ([P07ActionChoice]): the card's check list (a 200-health
## enemy shows 140 after the ambush, stealing is asked for at an ordinary fixed point without hinting at an empty
## pool, ordinary and elite points need no previous step, other heroes show the chapter's chance with its bonus in
## 0..95, Andreus flees free while nothing is stolen, a blocked fight closes only the escapes that can end in one, core
## and forced story fights refuse, search / ambush / hunter fights get no new button, the ambush keeps its old reach),
## the stages, the hands, 01S5's chance by cells and load, what closes after what, the hidden enemy, the switch off,
## the texts, and that nothing outside is touched.
extends RefCounted

const R := preload("res://core/run/faith/p07_action_choice.gd")


static func _ids(rows: Array) -> Array:
	var out: Array = []
	for r in rows:
		out.append(String((r as Dictionary)["id"]))
	return out


static func _why(d: Dictionary, id: String) -> String:
	var row := R.action(d, id)
	return "<none>" if row.is_empty() else String(row["why"])


static func _on(d: Dictionary = {}) -> Dictionary:
	var s := d.duplicate(true)
	s["on"] = true
	return s


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_card(t: TestCase) -> void:
	var a := R.action(_on(), R.A_AMBUSH)
	t.eq([a["why"], a["cost"], a["left_hp"]], [R.X_OK, 1, 140], "a 200-health enemy: the ambush costs 1 and shows 140 left")
	t.eq(R.ambush_left(200), 140, "through the real skill's own cut on a spec")
	var st := R.action(_on(), R.A_STEAL)
	t.eq([st["why"], st["cost"], st["pct"], st["to"]], [R.X_OK, 1, 100, R.TO_STEAL], "an ordinary fixed point: stealing may be asked for, 1 chance, 100 %")
	t.eq(R.actions(_on({"known_empty": false})), R.actions(_on()), "an unknown pool looks exactly like any other: nothing hints at empty")
	for kind in R.FIXED:
		var no_prev := _on({"kind": kind, "prev_step": false})
		t.eq(_why(no_prev, R.A_FREE), R.X_OK, "%s: Andreus escapes with no previous step" % kind)
		no_prev["role"] = "marcus"
		no_prev["has_skill"] = false
		t.eq(_why(no_prev, R.A_FLEE), R.X_OK, "%s: another hero may try with no previous step" % kind)
		no_prev["on"] = false
		t.eq(_ids(R.actions(no_prev)), [R.A_FIGHT], "%s, switch off: the old retreat needs that step" % kind)
	var base := R.chapter_flee("standard")
	t.eq(base, 0.5, "the standard chapter's flee chance from the real node rules")
	var ctx := RunContext.new()
	var fb := FleeBonus.new()
	fb.amount = 0.2
	fb.modify(ctx)
	var marcus := _on({"role": "marcus", "flee_base": base, "flee_bonus": ctx.flee_bonus})
	t.eq(R.action(marcus, R.A_FLEE)["pct"], 70, "50 % plus a real +20 % flee bonus = 70 %")
	fb.modify(ctx)
	fb.modify(ctx)
	marcus["flee_bonus"] = ctx.flee_bonus
	t.eq(R.action(marcus, R.A_FLEE)["pct"], 95, "50 + 60 = 110 is kept at 95")
	marcus["flee_bonus"] = -0.7
	t.eq(R.action(marcus, R.A_FLEE)["pct"], 0, "50 - 70 is kept at 0")
	marcus["flee_bonus"] = 0.0
	var fl := R.action(marcus, R.A_FLEE)
	t.eq([fl["why"], fl["cost"], fl["pct"], fl["to"]], [R.X_OK, 0, 50, R.TO_ROLL], "another hero: one free try at 50 %, a fail is a fight")
	t.eq([R.passes(50, 49), R.passes(50, 50), R.passes(0, 0), R.passes(95, 94), R.passes(95, 95)], [true, false, false, true, false], "rolls 0..99: 49 passes and 50 fails at 50; 0 % never; 94 passes and 95 fails at 95")
	var fr := R.action(_on({"left": 0}), R.A_FREE)
	t.eq([fr["why"], fr["cost"], fr["pct"], fr["to"]], [R.X_OK, 0, 100, R.TO_STAY], "Andreus, nothing stolen: 100 %, free, even with no chances left")
	var blocked := _on({"fight_why": "no_weapon"})
	t.eq([_why(blocked, R.A_FREE), _why(blocked, R.A_FIGHT)], [R.X_OK, R.X_CANT_FIGHT], "fight blocked: the free escape stays, the fight closes")
	var blocked_slip := _on({"fight_why": "no_weapon", "stage": R.ST_BACK, "stolen": 1, "cells": 1, "cards": ["01S5"]})
	t.eq([_why(blocked_slip, R.A_SLIP), _why(blocked_slip, R.A_CHAOS)], [R.X_OK, R.X_CANT_FIGHT], "fight blocked: slip away stays, the 01S5 try that can end in a fight closes")
	t.eq(_why(_on({"role": "marcus", "fight_why": "no_weapon"}), R.A_FLEE), R.X_CANT_FIGHT, "fight blocked: another hero's try closes, nothing rolled or spent")
	for kind in R.SHOWN_REFUSED:
		var why := R.X_CORE if kind == R.K_CORE else R.X_STORY
		t.eq([_why(_on({"kind": kind}), R.A_FREE), _why(_on({"kind": kind, "role": "brutus"}), R.A_FLEE), _why(_on({"kind": kind}), R.A_STEAL)], [why, why, R.X_NO_STEAL], "%s: shown, refused" % kind)
	for kind in R.OWN_FLOW:
		for role in ["andreus", "marcus"]:
			var on := _on({"kind": kind, "role": role, "has_skill": role == "andreus"})
			var off := on.duplicate()
			off["on"] = false
			t.eq(_ids(R.actions(on)), _ids(R.actions(off)), "%s, %s: no new button" % [kind, role])
	t.eq(_ids(R.actions(_on({"kind": R.K_HUNTER}))), [R.A_FIGHT, R.A_AMBUSH], "a hunter: fight and the old ambush only")


## The ambush keeps exactly its old reach: in every encounter, may / may not matches the old page and the real
## [method RunSkills.can_use] over Andreus' real skills (uses 3..0, armed)
static func run_ambush_reach(t: TestCase) -> void:
	var def := load("res://data/characters/andreus.tres") as CharacterDef
	var amb := R.andreus_ambush()
	t.not_null(amb, "Andreus has the pre-fight ambush")
	var bad := 0
	var cases := 0
	for kind in R.KINDS:
		for uses in [3, 1, 0]:
			for armed in [false, true]:
				var sk := RunSkills.new()
				sk.setup(null, def.skills)
				sk.uses_left[String(amb.id)] = uses
				if armed:
					sk.armed.append(String(amb.id))
				var real := sk.can_use(amb.id) == ""
				var skill_why := "armed" if armed else ""
				var d := {"kind": kind, "left": uses, "skill_why": skill_why}
				var off := _why(d, R.A_AMBUSH) == R.X_OK
				var on := _why(_on(d), R.A_AMBUSH) == R.X_OK
				cases += 1
				if real != off or real != on:
					bad += 1
	t.eq([cases, bad], [42, 0], "7 encounters x 3 counts x armed or not: the new page, the old page and the real skill agree")
	var hidden := R.action(_on({"left": 0}), R.A_AMBUSH)
	t.eq(hidden["why"], R.X_LEFT, "no chances left: the ambush says so")
	t.eq(R.action(_on({"role": "marcus", "has_skill": false}), R.A_AMBUSH), {}, "a hero without the skill has no ambush")


static func run_stages(t: TestCase) -> void:
	var cases := [
		[R.ST_ARRIVE, 0, {R.A_FREE: R.X_OK, R.A_CHAOS: R.X_NOT_STOLEN, R.A_FIGHT: R.X_OK, R.A_FEINT: R.X_OK, R.A_AMBUSH: R.X_OK, R.A_STEAL: R.X_OK}],
		[R.ST_PICK, 1, {R.A_SLIP: R.X_PICKING, R.A_CHAOS: R.X_PICKING, R.A_FIGHT: R.X_PICKING, R.A_FEINT: R.X_PICKING, R.A_AMBUSH: R.X_PICKING, R.A_STEAL: R.X_PICKING}],
		[R.ST_TIDY, 1, {R.A_SLIP: R.X_TIDYING, R.A_CHAOS: R.X_TIDYING, R.A_FIGHT: R.X_TIDYING, R.A_FEINT: R.X_TIDYING, R.A_AMBUSH: R.X_TIDYING, R.A_STEAL: R.X_TIDYING}],
		[R.ST_BACK, 1, {R.A_SLIP: R.X_OK, R.A_CHAOS: R.X_OK, R.A_FIGHT: R.X_OK, R.A_FEINT: R.X_OK, R.A_AMBUSH: R.X_STOLEN, R.A_STEAL: R.X_OK}],
		[R.ST_FORCED, 1, {R.A_SLIP: R.X_FORCED, R.A_CHAOS: R.X_FORCED, R.A_FIGHT: R.X_OK, R.A_FEINT: R.X_OK, R.A_AMBUSH: R.X_FORCED, R.A_STEAL: R.X_FORCED}],
		[R.ST_FORCED, 0, {R.A_FREE: R.X_FORCED, R.A_CHAOS: R.X_FORCED, R.A_FIGHT: R.X_OK, R.A_FEINT: R.X_OK, R.A_AMBUSH: R.X_FORCED, R.A_STEAL: R.X_FORCED}],
		[R.ST_DONE, 1, {R.A_SLIP: R.X_ENDED, R.A_CHAOS: R.X_ENDED, R.A_FIGHT: R.X_ENDED, R.A_FEINT: R.X_ENDED, R.A_AMBUSH: R.X_ENDED, R.A_STEAL: R.X_ENDED}],
	]
	for c in cases:
		var d := _on({"stage": c[0], "stolen": c[1], "cells": c[1], "enemy_hands": c[1], "cards": ["01S5", "01S4"]})
		var got := {}
		for r in R.actions(d):
			got[String(r["id"])] = String(r["why"])
		t.eq(got, c[2], "Andreus with 01S4 and 01S5, %s, %d stolen" % [c[0], c[1]])
	var tidy := _on({"stage": R.ST_TIDY, "stolen": 1, "left": 0})
	t.eq(_why(tidy, R.A_SLIP), R.X_TIDYING, "the stage speaks before the count")
	var back0 := _on({"stage": R.ST_BACK, "stolen": 1, "left": 0, "cards": ["01S5"], "cells": 1})
	t.eq([_why(back0, R.A_SLIP), _why(back0, R.A_CHAOS), _why(back0, R.A_STEAL)], [R.X_LEFT, R.X_OK, R.X_LEFT], "no chances left after a theft: slip greyed, 01S5 still free to try")
	var dropped := _on({"stage": R.ST_BACK, "stolen": 1, "cells": 1, "weight": 0})
	t.eq(_ids(R.actions(dropped)).has(R.A_FREE), false, "dropping what was stolen does not give the free escape back")


static func run_hands(t: TestCase) -> void:
	var plain: Array = []
	for h in range(1, 7):
		plain.append(R.steal_pct(h))
	t.eq(plain, [100, 70, 40, 10, 10, 10], "100 / 70 / 40 / 10, then 10 a hand")
	t.eq([R.steal_pct(2, 1), R.steal_pct(2, 1, true), R.steal_pct(2, 3), R.steal_pct(2, 3, true), R.steal_pct(2, 5, true)], [75, 80, 85, 95, 95], "the second hand: +5 a copy, +10 with insight, three copies at most, 95 at most")
	t.eq([R.steal_pct(1, 3, true), R.steal_pct(3, 3, true), R.steal_pct(4, 3)], [100, 40, 10], "the other hands are not lifted")
	var second := _on({"stage": R.ST_BACK, "stolen": 1, "enemy_hands": 1, "tread": 3, "insight": 2})
	t.eq(R.action(second, R.A_STEAL)["pct"], 95, "the page shows the lifted second hand from the snapshot (95)")
	second["insight"] = 0
	t.eq(R.action(second, R.A_STEAL)["pct"], 85, "without insight 85")
	var again := _on({"enemy_hands": 1})
	t.eq(R.action(again, R.A_STEAL)["pct"], 70, "re-entering after one theft: the enemy's second hand, 70, not back to 100")
	t.eq(R.action(again, R.A_FREE)["why"], R.X_OK, "and the free escape is back for the new encounter")
	t.eq(_why(_on({"stage": R.ST_BACK, "stolen": 1, "known_empty": true}), R.A_STEAL), R.X_EMPTY, "known empty: greyed with its reason")


static func run_chaos(t: TestCase) -> void:
	var grid: Array = []
	for w in [57, 58, 76, 77, 105, 106]:
		var row: Array = [w]
		for cells in [1, 2, 3, 4, 7]:
			row.append(R.chaos_pct(cells, w, 48, true, false))
		grid.append(row)
	t.eq(grid, [[57, 75, 60, 60, 45, 45], [58, 65, 50, 50, 35, 35], [76, 65, 50, 50, 35, 35], [77, 50, 35, 35, 20, 20], [105, 50, 35, 35, 20, 20], [106, 50, 35, 35, 20, 20]], "capacity 48: 57 light, 58 and 76 strained, 77 up heavy (the standard levels, not hard-coded)")
	t.eq([R.chaos_pct(1, 0, 60, true, false), R.chaos_pct(1, 73, 60, true, false), R.chaos_pct(1, 72, 60, true, false)], [75, 65, 75], "capacity 60: 72 still light, 73 strained")
	t.eq([R.chaos_pct(1, 200, 48, false, false), R.chaos_pct(1, 200, 0, true, false)], [65, 65], "load off or no capacity: the strained row")
	t.eq([R.chaos_pct(1, 10, 48, true, true), R.chaos_pct(2, 10, 48, true, true), R.chaos_pct(4, 110, 48, true, true)], [85, 70, 30], "a paid probe +10, 85 at most; two single cells light with a probe 70")
	var d := _on({"stage": R.ST_BACK, "stolen": 2, "cells": 2, "weight": 30, "probe": true, "cards": ["01S5"], "left": 0})
	var c := R.action(d, R.A_CHAOS)
	t.eq([c["why"], c["cost"], c["pct"], c["to"]], [R.X_OK, 0, 70, R.TO_ROLL], "on the page: free, 70 %, a fail is a fight, zero chances left")
	t.eq(R.action(_on({"stage": R.ST_BACK, "stolen": 1, "cells": 1}), R.A_CHAOS), {}, "without 01S5 nothing is listed")
	t.eq(R.action(_on({"role": "marcus", "cards": ["01S5"]}), R.A_CHAOS), {}, "only Andreus has it")


static func run_mutex(t: TestCase) -> void:
	var after := {
		"stolen": _on({"stage": R.ST_BACK, "stolen": 1, "cells": 1, "cards": ["01S5", "01S4"]}),
		"steal_miss": _on({"stage": R.ST_FORCED, "enemy_hands": 1, "cards": ["01S5", "01S4"]}),
		"picking": _on({"stage": R.ST_PICK, "stolen": 1, "cards": ["01S5", "01S4"]}),
		"tidying": _on({"stage": R.ST_TIDY, "stolen": 1, "cards": ["01S5", "01S4"]}),
		"no_chances": _on({"left": 0}),
		"cant_fight": _on({"fight_why": "x", "cards": ["01S4"]}),
		"known_empty": _on({"known_empty": true}),
		"ended": _on({"stage": R.ST_DONE, "stolen": 1, "cards": ["01S5", "01S4"]}),
	}
	for m in R.MUTEX:
		var d: Dictionary = after[m[0]]
		var listed := 0
		var wrong: Array = []
		for r in R.actions(d):
			if String(r["id"]) in (m[1] as Array):
				listed += 1
				if String(r["why"]) != String(m[2]):
					wrong.append(r["id"])
		t.eq(wrong, [], "after %s: every listed action it closes says %s" % [m[0], m[2]])
		t.check(listed > 0, "after %s: something it closes is on the page" % m[0])
	var stolen: Dictionary = after["stolen"]
	t.eq([_ids(R.actions(stolen)).has(R.A_FREE), _ids(R.actions(stolen)).has(R.A_SLIP)], [false, true], "after a theft the free escape gives way to slip away")
	var marcus_ended := _on({"role": "marcus", "stage": R.ST_DONE})
	t.eq(_why(marcus_ended, R.A_FLEE), R.X_ENDED, "a failed try ends in the fight: no second choice")


## Codex's nine answers (acceptance action-a1)
static func run_rulings(t: TestCase) -> void:
	var both: Array = ["01S4", "01S5"]
	var blocked := _on({"fight_why": "bag", "cards": both})
	var closed: Array = []
	for r in R.actions(blocked):
		if String(r["why"]) == R.X_CANT_FIGHT:
			closed.append([r["id"], r["block"]])
	t.eq(closed, [[R.A_FIGHT, "bag"], [R.A_FEINT, "bag"], [R.A_AMBUSH, "bag"], [R.A_STEAL, "bag"]], "1 a blocked fight: steal (even at 100 %) and every fight key closed, each with the caller's own reason")
	t.eq([_why(blocked, R.A_FREE), _why(_on({"fight_why": "bag", "stage": R.ST_BACK, "stolen": 1, "cards": both}), R.A_SLIP)], [R.X_OK, R.X_OK], "1 the free escape and slipping away stay open")
	t.eq([_why(_on({"fight_why": "bag", "stage": R.ST_BACK, "stolen": 1, "cards": both}), R.A_CHAOS), _why(_on({"role": "marcus", "fight_why": "bag"}), R.A_FLEE)], [R.X_CANT_FIGHT, R.X_CANT_FIGHT], "1 01S5 and the chance escape closed")
	t.eq(_why(_on({"fight_why": "bag", "known_empty": true}), R.A_STEAL), R.X_CANT_FIGHT, "1 the fight is checked before the steal's own reasons")
	t.eq(R.action(_on(), R.A_STEAL).has("block"), false, "1 no block line while the fight can start")
	var feint: Array = []
	for k in R.KINDS:
		feint.append([k, R.action(_on({"kind": k, "cards": both}), R.A_FEINT).is_empty()])
	t.eq(feint, [[R.K_BATTLE, false], [R.K_ELITE, false], [R.K_CORE, false], [R.K_STORY, true], [R.K_SEARCH, true], [R.K_AMBUSHED, true], [R.K_HUNTER, true]], "3 01S4 where a normal pre-battle page exists (ordinary, elite, core); none for a forced story fight, search, ambush or hunter")
	var miss := _on({"stage": R.ST_FORCED, "enemy_hands": 1, "cards": both})
	var open_now: Array = []
	for r in R.actions(miss):
		if String(r["why"]) == R.X_OK:
			open_now.append(r["id"])
	t.eq(open_now, [R.A_FIGHT, R.A_FEINT], "3/8 after a steal miss: only fight or 01S4")
	var chaos: Array = []
	for k in R.KINDS:
		chaos.append([k, R.action(_on({"kind": k, "cards": both}), R.A_CHAOS).is_empty()])
	t.eq(chaos, [[R.K_BATTLE, false], [R.K_ELITE, true], [R.K_CORE, true], [R.K_STORY, true], [R.K_SEARCH, true], [R.K_AMBUSHED, true], [R.K_HUNTER, true]], "5 01S5 only at ordinary fixed points")
	var early := R.action(_on({"cards": both, "cells": 3, "weight": 90}), R.A_CHAOS)
	t.eq([early["why"], early["pct"]], [R.X_NOT_STOLEN, -1], "5 before a theft: greyed with no rate (nor cells) told ahead")
	t.eq(R.action(_on({"stage": R.ST_BACK, "stolen": 1, "cells": 1, "weight": 10, "cards": both}), R.A_CHAOS)["pct"], 75, "5 stolen and back on the page: the rate shows")
	var steal: Array = []
	for k in R.KINDS:
		var r := R.action(_on({"kind": k}), R.A_STEAL)
		steal.append([k, "-" if r.is_empty() else String(r["why"])])
	t.eq(steal, [[R.K_BATTLE, R.X_OK], [R.K_ELITE, R.X_ELITE], [R.K_CORE, R.X_NO_STEAL], [R.K_STORY, R.X_NO_STEAL], [R.K_SEARCH, "-"], [R.K_AMBUSHED, "-"], [R.K_HUNTER, "-"]], "2 steal asked for at ordinary points, greyed by the encounter at elite / core / story, not listed elsewhere")
	var ambush: Array = []
	for k in [R.K_CORE, R.K_STORY, R.K_HUNTER]:
		ambush.append(_why(_on({"kind": k}), R.A_AMBUSH))
	t.eq(ambush, [R.X_OK, R.X_OK, R.X_OK], "7 the ambush by its own reach: core, story and hunter fights keep it")

static func run_hidden(t: TestCase) -> void:
	var shown := R.action(_on({"foe_hp": 300}), R.A_AMBUSH)
	t.eq(shown["left_hp"], 210, "a shown 300-health enemy: 210")
	var h1 := R.actions(_on({"foe_shown": false, "foe_hp": 200}))
	var h2 := R.actions(_on({"foe_shown": false, "foe_hp": 500}))
	t.eq(h1, h2, "a hidden enemy: the page does not change with its health")
	t.eq(R.action(_on({"foe_shown": false}), R.A_AMBUSH).has("left_hp"), false, "a hidden enemy: no remaining health on the ambush")
	var keys := {}
	for r in R.actions(_on({"stage": R.ST_BACK, "stolen": 1, "cards": ["01S5"]})):
		for k in r:
			keys[k] = true
	t.eq(keys.keys().filter(func(k): return not k in ["id", "group", "why", "cost", "time", "pct", "to", "left_hp"]), [], "rows carry no item and no enemy detail")


static func run_off(t: TestCase) -> void:
	t.eq(R.snap()["on"], false, "the candidate is off by default")
	t.eq(_ids(R.actions({})), [R.A_RETREAT, R.A_FIGHT, R.A_AMBUSH], "off: the old page (retreat with a previous step, fight, ambush)")
	t.eq(R.action({}, R.A_RETREAT)["to"], R.TO_STEP, "off: the old retreat walks one step back")
	t.eq(_ids(R.actions({"kind": R.K_CORE})), [R.A_FIGHT, R.A_AMBUSH], "off, core: no retreat")
	t.eq(_ids(R.actions({"role": "brutus", "has_skill": false})), [R.A_RETREAT, R.A_FIGHT], "off, another hero: retreat and fight")
	for r in R.actions(_on()):
		t.eq(r["time"], 0, "on: %s takes no step by itself" % r["id"])
	t.eq(_ids(R.actions(_on())), [R.A_FREE, R.A_FIGHT, R.A_AMBUSH, R.A_STEAL], "on, Andreus arriving: flee, fight, ambush, steal")
	var v := R.view(_on({"left": 2}))
	t.eq([v["left"], v["cap"], v["acts"], v["chances"]], [2, 3, 2, true], "Andreus' page: Wits 2/3, two in the act menu")
	t.eq(R.view(_on({"role": "marcus", "has_skill": false}))["chances"], false, "another hero: no chances line")
	t.eq([R.note_of(R.action(_on(), R.A_FREE)), R.note_of(R.action(_on({"role": "marcus"}), R.A_FLEE)), R.note_of(R.action({}, R.A_RETREAT))], ["note_stay", "note_roll", "note_step"], "the line under each leave choice")


static func run_text(t: TestCase) -> void:
	var missing: Array = []
	var cjk_en: Array = []
	var keys: Array = R.ORDER.duplicate()
	keys.append_array(R.REASONS)
	keys.append_array(["note_roll", "note_stay", "note_step", "battle", "stay", "roll", "steal_to", "step", "chances", "acts"])
	for lang in ["zh", "en"]:
		for k in keys:
			if not (R.TEXT[lang] as Dictionary).has(k):
				missing.append("%s:%s" % [lang, k])
	for k in (R.TEXT["en"] as Dictionary):
		for ch in String(R.TEXT["en"][k]):
			if ch.unicode_at(0) > 0x2FFF:
				cjk_en.append(k)
				break
	t.eq(missing, [], "every action, reason and line has zh and en")
	t.eq(cjk_en, [], "no Chinese in the en texts")
	t.eq(R.text("chances", "zh") % [2, 3], "随机应变 2/3", "the chances line")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261218)
	var r0 := randi()
	seed(20261218)
	for kind in R.KINDS:
		for stage in R.STAGES:
			R.actions(_on({"kind": kind, "stage": stage, "cards": ["01S5", "01S4"], "stolen": 1}))
	R.ambush_left(200)
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
	var d := {"cards": ["01S5"], "on": true}
	R.actions(d)
	t.eq(d, {"cards": ["01S5"], "on": true}, "the caller's snapshot is not changed")

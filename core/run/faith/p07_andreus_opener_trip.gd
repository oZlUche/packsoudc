## P07-L2-03: Andreus's four opener cards on the same trip as the 1T card pick and the 1V hide / peek (practice only).
## Nothing here writes the account, a real save, the battle / map / skill / save code or the card table; every fight
## runs on copies and settles nothing but this practice copy.
##
## - The pick: the 1T normal qual slots (6 / 12 / 18 / 24 / 30) with 01P1, 01P4, 01S1 and 01S4 settled here as well,
##   next to 1V's 01P3 / 01S3 and 1T's 01P2 / 01S2: one card a slot, any order, a generic card instead; a slot spent
##   on a generic card is not given back (at most five character cards a trip, never the same twice).
## - 01P4 ([method arrive]): a walking arrival on the copy's own map (constructed: the copy does not move). Marks go
##   on adjacent, known, unvisited ordinary battle points as on the practice map.
## - A fight ([method fight_at]): the copy's own bag ([method RunState.compile_player] in preview) against the point's
##   own foe ([method EnemyKit.spec_of]), with no random roll happening (as 01S3's try). The ambush use is spent
##   through the real skill's account, the cut is [method P07AndreusOpener.cut] with the marks; 01P1 / 01S1 / 01S4
##   run as in the single-card practice; 01P3 runs as [method P07AndreusOpenerPractice.hide_rule] when 1V says the
##   bag holds a free 2x2 now ([method P07FaithlessScout.hide_why]). The same fight without 01P3 is run as well and
##   1V's ledger is laid over its hits, to set the stand-in against 1V's own count.
## - 01S3 stays 1V's ([method P07FaithlessScout.scout]): it costs map time and spends no ambush use; the opener never
##   reads what it estimated (the head start follows the fight's own Health).
class_name P07AndreusOpenerTrip
extends P07FaithlessScout

const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const PR := preload("res://core/run/faith/p07_andreus_opener_practice.gd")

## The cards this module settles on top of 1T / 1V
const MINE: Array[String] = ["01P1", "01P4", "01S1", "01S4"]
## A trip fight runs this long
const TRIP_SEC := 12.0
## Item uids a fight's enemy board takes (the global counter is handed back)
const FOE_UID := UID_BASE + 950_000
## A slot taken by a generic card in [method take_path]
const GENERIC := "g"

## The eight ids: who settles each in this practice, where its own cases are, and what the same trip here does not
## cover (constructed or left to another line). [method coverage] adds what a trip measured
const COVER := {
	"01P1": {"by": "L2-03", "ref": "tests/run/test_p07_andreus_opener.gd (A1 / A2)", "gap": ""},
	"01P2": {"by": "1T", "ref": "QA-Faithless-Choice retest (#1530 9fbddaa9e)", "gap": "ransom"},
	"01P3": {"by": "1V", "ref": "tests/run/test_p07_faithless_scout.gd (ledger)", "gap": "stand_in"},
	"01P4": {"by": "L2-03", "ref": "tests/run/test_p07_andreus_opener.gd (routes)", "gap": "walk_built"},
	"01S1": {"by": "L2-03", "ref": "tests/run/test_p07_andreus_opener.gd (A1)", "gap": ""},
	"01S2": {"by": "1T", "ref": "QA-Faithless-Choice retest (#1530 9fbddaa9e)", "gap": "ransom"},
	"01S3": {"by": "1V", "ref": "tests/run/test_p07_faithless_scout.gd (peek); tests/run/test_qa_faithless_scout.gd (QA-Faithless-Scout #1552)", "gap": "estimate"},
	"01S4": {"by": "L2-03", "ref": "tests/run/test_p07_andreus_opener.gd (A2)", "gap": ""},
}

## 01P4 on this trip ([method P07AndreusOpener.marks_new])
var marks: Dictionary = {}
## Arrivals made: [{at, why, added, skipped, cleared}]
var arrivals: Array[Dictionary] = []
## Fights fought: [{node, plan, hide, fight, without, ledger, enter, uses_before, uses_after}]
var fights: Array[Dictionary] = []
## 01S3 looks made (node ids), for [method coverage]
var looked: Array[int] = []


func playable(cid: String) -> bool:
	return cid in MINE or super.playable(cid)


func start() -> Dictionary:
	var got := super.start()
	marks = O.marks_new("c%d" % (record.chapter if record != null else 1))
	arrivals.clear()
	fights.clear()
	looked.clear()
	return got


## Take [param picks] slot by slot from the next slot on ([constant GENERIC] = the first generic card): [{level, took,
## reason}]; stops at the first refusal
func take_path(picks: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid in picks:
		var a := advance()
		var level := int(slot_now()["level"])
		if String(a["reason"]) != "":
			out.append({"level": level, "took": String(cid), "reason": String(a["reason"])})
			return out
		var got := take_generic(0) if String(cid) == GENERIC else take_card(String(cid))
		out.append({"level": level, "took": String(got.get("id", cid)) if String(cid) == GENERIC else String(cid), "reason": String(got["reason"])})
		if String(got["reason"]) != "":
			return out
	return out


## The character cards held now (in effect), in id order
func held_cards() -> Array[String]:
	var out: Array[String] = []
	for cid in card_ids():
		if holds(cid):
			out.append(cid)
	return out


func scout(node_id: int) -> Dictionary:
	var got := super.scout(node_id)
	if String(got.get("reason", "")) == "" and not looked.has(node_id):
		looked.append(node_id)
	return got


## 01P4: a walking arrival at [param id] on the copy's map. {why, at, added, skipped, cleared}
func arrive(id: int) -> Dictionary:
	if _closed_or_none() or run.map == null or not run.map.has_node(id):
		return {"why": X_NO_TRIP, "at": id, "added": [], "skipped": [], "cleared": []}
	if not holds(O.MARKS):
		return {"why": String(O.M_NOT_HELD), "at": id, "added": [], "skipped": [], "cleared": []}
	var r := run
	var known := func(b: int) -> bool: return not NodeTooltip.hides_enemy(r, r.map.get_node(b))
	var got := O.on_arrive(marks, run.map, id, &"step", known)
	got["why"] = String(got["why"])
	got["cleared"] = O.refresh(marks, run.map)
	arrivals.append(got)
	return got


## The fight kind of battle point [param node_id] next to where the copy stands ("" = not one)
func kind_at(node_id: int) -> String:
	for row in targets():
		if int(row["node"]) != node_id:
			continue
		if String(row["state"]) == T_VISITED:
			return O.F_NONE
		match String(row["type"]):
			"elite":
				return O.F_ELITE
			"core":
				return O.F_CORE
		return O.F_NORMAL
	return O.F_NONE


## The copy's side as a fight would start now (preview compile; item uids are the copy's own)
func my_spec() -> CombatantSpec:
	return run.compile_player(true) if run != null else null


## The first weapon of yours that can be picked for 01S1 / 01S4 (0 = none)
func first_pick() -> int:
	for r in O.picks(my_spec()):
		if String(r["why"]) == String(O.W_OK):
			return int(r["uid"])
	return 0


## What the fight at [param node_id] would be with [param want] ([constant P07AndreusOpener.C_FIGHT] ...) and weapon
## [param pick] (0 = [method first_pick]): [method P07AndreusOpener.plan] on this trip's cards, uses and marks
func plan_at(node_id: int, want: String, pick: int = 0) -> Dictionary:
	if _closed_or_none():
		return {"why": O.X_NO_FIGHT}
	var fk := kind_at(node_id)
	var why_of := {}
	for r in O.picks(my_spec()):
		why_of[int(r["uid"])] = StringName(String(r["why"]))
	var uid := pick if pick != 0 else first_pick()
	return O.plan(held_cards(), fk, true, ambush_left(), want, uid, why_of, O.count_on(marks, node_id), "")


## Fight at [param node_id] as [method plan_at] decides. The use is spent, the marks are used or dropped, the point
## counts as walked on the copy. {reason, node, kind, plan, hide (1V's reason now), fight, without (the same fight
## without 01P3), ledger (1V's ledger over [code]without[/code], 01P3 as it stands), enter, uses_before, uses_after}
func fight_at(node_id: int, want: String, pick: int = 0) -> Dictionary:
	if _closed_or_none():
		return {"reason": X_NO_TRIP}
	if not event.is_empty():
		return {"reason": X_EVENT_OPEN}
	var p := plan_at(node_id, want, pick)
	if String(p["why"]) != "":
		return {"reason": String(p["why"]), "plan": p}
	var fk := kind_at(node_id)
	var hide := hide_why()
	var held := held_cards()
	var before := ambush_left()
	var played := fight_copy(node_id, p, held, hide == "")
	var without := fight_copy(node_id, p, held, false)
	var ledger := hide_ledger(hits_on_me(without), hide == "")
	if int(p["use"]) > 0:
		run.skills.consume(AMBUSH)
		run.skills.armed.erase(String(AMBUSH))     # the cut is this practice's (with the marks), not the skill's own
	var enter := O.on_enter(marks, node_id, fk, bool(p["ambush"]))
	run.map.get_node(node_id).state = MapNode.State.VISITED
	var out := {"reason": "", "node": node_id, "kind": fk, "plan": p, "held": held, "hide": hide, "fight": played, "without": without,
		"ledger": ledger, "enter": enter, "uses_before": before, "uses_after": ambush_left()}
	fights.append(out)
	return out


## One fight on copies at [param node_id]: your bag with [param held]'s opener rule for plan [param p] and, when
## [param hide_on], 01P3's stand-in; the point's foe cut by the plan. No random roll happens. Read as
## [method P07AndreusOpenerPractice.read], plus {hide_used ({at, cut, left} or {}), rolls}
func fight_copy(node_id: int, p: Dictionary, held: Array, hide_on: bool) -> Dictionary:
	var node := run.map.get_node(node_id)
	var ev := run.events
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = FOE_UID
	var me := run.compile_player(true)
	var foe := EnemyKit.spec_of(node.content, ev.enemies, ev.pool, ev.items)
	ItemInstance._next_uid = saved
	if me == null or foe == null:
		return {}
	var full := foe.max_hp
	if bool(p.get("ambush", false)):
		foe.max_hp = O.cut(foe.max_hp, int(p["pct"]))
	var opener := O.rule_of(held, p)
	if opener != null:
		me.set_rules.append(opener)
	var hide_rule: AbilityRule = null
	if hide_on:
		hide_rule = PR.hide_rule()
		me.set_rules.append(hide_rule)
	var ctx := Calm.new()
	ctx.sides = [CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1)] as Array[CombatantRuntime]
	ctx.rng = RandomNumberGenerator.new()
	for side in ctx.sides:
		side.bind_context(ctx)
	ctx.refresh_event_index()
	for side in ctx.sides:
		for rule_rt in side.rules:
			ctx.schedule_rule(side, rule_rt as RuleRuntime)
	ctx.overtime = OvertimeRules.or_default(null)
	var result := BattleSim.run_context(ctx, TRIP_SEC)
	var out := PR.read(result, _keys(me), _keys(foe), full, foe.max_hp)
	out["hide_used"] = {}
	for rt in ctx.sides[0].rules:
		var r := rt as RuleRuntime
		if hide_rule != null and r.rule == hide_rule and r.state.has(PR.HideAfterDefense.USED):
			out["hide_used"] = r.state[PR.HideAfterDefense.USED]
	out["rolls"] = ctx.rolls
	return out


## {item key: uid} of [param spec] (the item id; a second one of the same id gets "#2" ...)
static func _keys(spec: CombatantSpec) -> Dictionary:
	var out := {}
	for it in spec.items:
		var k := String(it.def_id)
		var n := 1
		while out.has(k if n == 1 else "%s#%d" % [String(it.def_id), n]):
			n += 1
		out[k if n == 1 else "%s#%d" % [String(it.def_id), n]] = it.source_uid
	return out


## The foe's hits on you in [param f] as 1V's ledger takes them: [{t, dot, hp, uid}] (direct hits from the foe and
## damage over time)
static func hits_on_me(f: Dictionary) -> Array:
	var out: Array = []
	for h in f.get("taken", []):
		var hit := h as Dictionary
		var dot := int(hit["route"]) == DamagePacket.Route.DOT
		if dot or int(hit.get("src", -1)) == 1:
			out.append({"t": int(hit["t"]), "dot": dot, "hp": maxi(0, int(hit["amount"])), "uid": 0})
	return out


## The first time you lost Health in [param f] (-1 = never)
static func first_loss(f: Dictionary) -> int:
	for h in f.get("taken", []):
		if int((h as Dictionary)["amount"]) > 0:
			return int((h as Dictionary)["t"])
	return -1


## The eight ids on this trip: [{id, by, held, measured (what this trip played), ref, gap}]
func coverage() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cid in card_ids():
		var c: Dictionary = COVER[cid]
		out.append({"id": cid, "by": c["by"], "held": record != null and record.chosen.has(cid), "measured": measured(cid), "ref": c["ref"], "gap": c["gap"]})
	return out


## What this trip played of [param cid] ("" = nothing): the count of fights / arrivals / looks it took part in
func measured(cid: String) -> String:
	var n := 0
	match cid:
		O.PREP:
			for f in fights:
				n += 1 if (f["held"] as Array).has(O.PREP) else 0
			return "fights:%d" % n if n > 0 else ""
		O.MARKS:
			for a in arrivals:
				n += (a["added"] as Array).size()
			return "marks:%d" % n if n > 0 else ""
		O.RUSH:
			for f in fights:
				n += 1 if int(f["plan"]["rush"]) != 0 else 0
			return "fights:%d" % n if n > 0 else ""
		O.FEINT:
			for f in fights:
				n += 1 if int(f["plan"]["feint"]) != 0 else 0
			return "fights:%d" % n if n > 0 else ""
		HIDE:
			for f in fights:
				n += 1 if String(f["hide"]) == "" and (f["held"] as Array).has(HIDE) else 0
			return "fights:%d" % n if n > 0 else ""
		SCOUT:
			return "looks:%d" % looked.size() if not looked.is_empty() else ""
	return ""

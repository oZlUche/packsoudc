## P07-T18: a free practice "take two, keep seven in ten" for Andreus (practice only).
##
## The L2-16 practice ([P07EscapeOddsPractice]) alone: the sample enemy E1 at an ordinary fixed point, Andreus holding
## 01S3 and 01S5, capacity 48, 40 already carried, the 3 shared chances. Before the first act the player may spend
## practice time on a probe (1, 2 or 3; it never takes a shared chance; after the first act no probe is sold), then
## steals from the sample loot (two one-cell goods, two short swords), each steal picked and tidied back to the page.
## The steals use the sample's always-landing input: the real steal draw is not simulated.
##
## The goal: keep two different items taken in this encounter, spend at most 1 extra time on probing, and have at least
## 70% to vanish in the fuss once tidied. The verdict reads the real items by instance (their cells and the real weight
## after tidying, the load level), never the names pressed; while picking only an estimate shows. A confirmed try
## ([P07EscapeOddsTry], the real one) is listed apart: a lucky roll never passes the goal.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was (no
## chance, time or roll is spent). The trial keeps the player's acts and replays them on a fresh practice, so an undo,
## a retry, a sample switch or a reopen is the same replay.
class_name P07TrialEscape
extends RefCounted

const P := preload("res://core/run/faith/p07_escape_odds_practice.gd")
const O := preload("res://core/run/faith/p07_escape_odds.gd")
const TRY := preload("res://core/run/faith/p07_escape_odds_try.gd")

const NEED_PCT := 70
const NEED_ITEMS := 2
const TIME_LIMIT := 1
const SALVE := "s1:R1:m1:E1:loot#13"
const BANDAGE := "s1:R1:m1:E1:loot#14"
const SWORD_A := "s1:R1:m1:E1:loot#11"
const SWORD_B := "s1:R1:m1:E1:loot#12"
const LOOT: Array[String] = [SALVE, BANDAGE, SWORD_A, SWORD_B]

## Samples: a constructed extra load (the two one-cell goods weigh 1 each, so 40 + 2 + extra after both)
const S_PLAIN := "plain"
const S_W57 := "w57"
const S_W58 := "w58"
const S_W76 := "w76"
const S_W77 := "w77"
const EXTRA := {S_PLAIN: 0, S_W57: 15, S_W58: 16, S_W76: 34, S_W77: 35}
const SAMPLE_KEYS: Array[String] = [S_PLAIN, S_W58, S_W57, S_W76, S_W77]
## Seeds for the real try: "" = the practice's own (its first encounter gets away below 60); s69 / s70 = the first
## seeds from the practice's start whose first encounter rolls exactly 69 / 70
const SEEDS := {"": 0, "s69": 20261334, "s70": 20261260}
const SEED_KEYS: Array[String] = ["", "s69", "s70"]

#region refusals ("" = done)
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
#endregion

#region gaps and states
const G_TWO := "two"                 # fewer than two different items of this encounter kept
const G_TIME := "time"               # more than 1 extra time on probing
const G_PCT := "pct"                 # under 70%
const G_BUSY := "busy"               # still picking: an estimate only
const ST_NONE := "none"
const ST_PICKING := "picking"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
#endregion

## The plain way (「原样」): the same start, the two one-cell goods, no probe
const PLAIN: Array = [["steal", SALVE], ["take"], ["steal", BANDAGE], ["take"]]


#region the trial
static func fresh(sample := S_PLAIN, seed_key := "") -> Dictionary:
	return {"sample": sample if EXTRA.has(sample) else S_PLAIN, "seed": seed_key if SEEDS.has(seed_key) else "",
		"acts": [], "hint": 0, "goal": false, "asking": false}


## The practice before any act: E1 faced (encounter 1), the sample's extra load, the chosen seed
static func base(t: Dictionary) -> P07EscapeOddsPractice:
	var p := P.open()
	var sd := int(SEEDS.get(String(t["seed"]), 0))
	if sd > 0:
		p.seed_value = sd
		p.try_state = TRY.fresh(P.ENEMY, sd)
	p.extra_weight = int(EXTRA.get(String(t["sample"]), 0))
	p.face()
	return p


## One act on [param p]: {ok, why, res}
static func act_on(p: P07EscapeOddsPractice, a: Array) -> Dictionary:
	match String(a[0]):
		"probe":
			return p.pay_probe(int(a[1]))
		"steal":
			return p.steal(String(a[1]))
		"take":
			return p.take()
		"drop":
			return p.drop(String(a[1]))
		"miss":
			return p.miss()
		"confirm":
			return p.chaos()
		"resend":
			return p.resend_same()
		"reload":
			p.save()
			return p.load_saved()
		"face":
			return p.face()
		"zero":
			p.zero()
			return {"ok": true, "why": "", "res": {}}
		"block":
			return p.toggle("block")
	return {"ok": false, "why": W_BAD, "res": {}}


## Replay the acts on a fresh practice: {p, why (the first refusal), res (the last act's)}
static func play(t: Dictionary, acts: Array) -> Dictionary:
	var p := base(t)
	var res: Variant = null
	for a in acts:
		var r := act_on(p, a)
		if not bool(r["ok"]):
			return {"p": p, "why": String(r["why"]), "res": r.get("res", {})}
		res = r["res"]
	return {"p": p, "why": W_OK, "res": res}


static func copy_of(t: Dictionary) -> P07EscapeOddsPractice:
	return play(t, t["acts"])["p"]


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func _try(t: Dictionary, a: Array, extra := {}) -> Dictionary:
	var acts: Array = (t["acts"] as Array).duplicate(true)
	acts.append(a)
	var out := play(t, acts)
	if String(out["why"]) != W_OK:
		return _no(t, String(out["why"]), out["res"])
	var n := t.duplicate(true)
	n["acts"] = acts
	n.merge(extra, true)
	return _ok(n, out["res"])


## Probe before the first act (1, 2 or 3 practice time; no shared chance)
static func probe(t: Dictionary, points: int) -> Dictionary:
	return _try(t, ["probe", points])


static func steal(t: Dictionary, key: String) -> Dictionary:
	return _try(t, ["steal", key])


## Tidy the picked item back to the page (the real weight and level from now on)
static func take(t: Dictionary) -> Dictionary:
	return _try(t, ["take"])


static func drop(t: Dictionary, key: String) -> Dictionary:
	return _try(t, ["drop", key])


## A sample steal that misses (a shared chance spent, only the fight is left)
static func miss(t: Dictionary) -> Dictionary:
	return _try(t, ["miss"])


## Open the quote (nothing is rolled or spent); [method cancel] closes it
static func ask(t: Dictionary) -> Dictionary:
	var n := t.duplicate(true)
	n["asking"] = true
	return _ok(n, quote(t))


static func cancel(t: Dictionary) -> Dictionary:
	if not bool(t["asking"]):
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	n["asking"] = false
	return _ok(n)


## Confirm the real try (P07EscapeOddsTry.request through the practice); the quote closes
static func confirm(t: Dictionary) -> Dictionary:
	return _try(t, ["confirm"], {"asking": false})


## Send the same confirm again (it comes back with the first result, never a new roll)
static func resend(t: Dictionary) -> Dictionary:
	return _try(t, ["resend"])


## Save and read back the practice (the confirmed result comes back unchanged)
static func read_back(t: Dictionary) -> Dictionary:
	return _try(t, ["reload"])


## Face E1 again (a new encounter: only its own steals count as cells, old items still weigh)
static func face(t: Dictionary) -> Dictionary:
	return _try(t, ["face"])


static func zero(t: Dictionary) -> Dictionary:
	return _try(t, ["zero"])


static func block(t: Dictionary) -> Dictionary:
	return _try(t, ["block"])


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	n["asking"] = false
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]), String(t["seed"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not EXTRA.has(sample):
		return _no(t, W_BAD)
	var n := fresh(sample, String(t["seed"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_seed(t: Dictionary, seed_key: String) -> Dictionary:
	if not SEEDS.has(seed_key):
		return _no(t, W_BAD)
	var n := fresh(String(t["sample"]), seed_key)
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func show_goal(t: Dictionary, on: bool = true) -> Dictionary:
	var n := t.duplicate(true)
	n["goal"] = on
	return _ok(n)


static func hint(t: Dictionary) -> Dictionary:
	if int(t["hint"]) >= 2:
		return _no(t, W_HINTS)
	var n := t.duplicate(true)
	n["hint"] = int(t["hint"]) + 1
	return _ok(n, hints(n))
#endregion


#region reading
## Can the try be asked now ("" = yes; else the real try's reason)
static func quote(t: Dictionary) -> Dictionary:
	var p := copy_of(t)
	var why := TRY.why_not(p.try_state, p.ctx())
	var od := p.odds_now()
	return {"why": why, "pct": int(od["pct"]), "estimate": bool(od.get("estimate", false))}


## This encounter's items still carried (by instance, in the order taken)
static func kept(p: P07EscapeOddsPractice) -> Array:
	var out: Array = []
	for row in p.taken:
		var key := String(row["key"])
		if int(row["enc"]) == p.enc_no and p.bag.has(key) and not out.has(key):
			out.append(key)
	return out


static func summary(p: P07EscapeOddsPractice) -> Dictionary:
	var od := p.odds_now()
	var rows: Array = []
	for row in p.taken:
		var lr := P.loot_row(String(row["key"]))
		rows.append({"key": String(row["key"]), "id": String(lr["id"]), "uid": int(lr["uid"]), "cells": int(row["cells"]),
			"weight": int(row["weight"]), "enc": int(row["enc"]), "carried": p.bag.has(String(row["key"]))})
	var rec := TRY.try_of(p.try_state, p.enc_no)
	return {"enc": p.enc_no, "stage": p.stage, "kept": kept(p), "taken": rows, "cells": p.cells_now(), "weight": p.weight(),
		"pct": int(od["pct"]), "base": int(od["base"]), "bonus": int(od["bonus"]), "row": String(od["row"]),
		"level": int(od["level"]), "estimate": bool(od.get("estimate", false)), "odds_why": String(od["why"]),
		"probe": p.probe, "left": p.left, "candidate": String(p.candidate.get("key", "")), "try": rec,
		"seed": p.seed_value}


static func result(t: Dictionary) -> Dictionary:
	var out := play(t, t["acts"])
	var p: P07EscapeOddsPractice = out["p"]
	var s := summary(p)
	var gaps: Array[String] = []
	if String(s["stage"]) == "picking":
		gaps.append(G_BUSY)
	if (s["kept"] as Array).size() < NEED_ITEMS:
		gaps.append(G_TWO)
	if int(s["probe"]) > TIME_LIMIT:
		gaps.append(G_TIME)
	if int(s["pct"]) < NEED_PCT:
		gaps.append(G_PCT)
	var state := ST_NONE
	if String(s["stage"]) == "picking":
		state = ST_PICKING
	elif not (s["taken"] as Array).is_empty():
		state = ST_MET if gaps.is_empty() else ST_NOT_YET
	var plain := summary(play(fresh(String(t["sample"]), String(t["seed"])), PLAIN)["p"])
	s.merge({"state": state, "met": state == ST_MET, "gaps": gaps, "short": maxi(0, NEED_PCT - int(s["pct"])),
		"time": int(s["probe"]), "plain": {"pct": int(plain["pct"]), "cells": int(plain["cells"]), "weight": int(plain["weight"])},
		"sample": String(t["sample"]), "seed_key": String(t["seed"])}, true)
	return s


static func snapshot(t: Dictionary) -> Dictionary:
	var p := copy_of(t)
	var loot: Array = []
	for key in LOOT:
		var lr := P.loot_row(key)
		var taken_now := false
		for row in p.taken:
			if String(row["key"]) == key:
				taken_now = true
		loot.append({"key": key, "id": String(lr["id"]), "uid": int(lr["uid"]), "cells": int(lr["cells"]),
			"weight": int(lr["weight"]), "taken": taken_now, "carried": p.bag.has(key)})
	return {"loot": loot, "probe_why": p.can_probe(), "stage": p.stage, "result": result(t), "quote": quote(t),
		"asking": bool(t["asking"]), "hint": int(t["hint"]), "goal": bool(t["goal"]), "capacity": P.CAP,
		"base_weight": P.BASE_WEIGHT, "extra": p.extra_weight, "starts": O.level_starts(P.CAP, EncumbranceRules.standard())}


## The hints up to [param level]: [[key, args]]
static func hints(t: Dictionary, level: int = -1) -> Array:
	var lv := int(t["hint"]) if level < 0 else level
	var r := result(t)
	var out: Array = []
	if lv >= 1:
		if bool(r["met"]):
			out.append(["h_met", []])
		for g in r["gaps"]:
			match String(g):
				G_BUSY:
					out.append(["h_busy", []])
				G_TWO:
					out.append(["h_two", [(r["kept"] as Array).size(), NEED_ITEMS]])
				G_TIME:
					out.append(["h_time", [int(r["time"]), TIME_LIMIT]])
				G_PCT:
					out.append(["h_pct", [int(r["pct"]), NEED_PCT]])
	if lv >= 2:
		out.append(["h_cells", [int(r["cells"]), String(O.cell_tier(int(r["cells"]))), int(r["base"])]])
		out.append(["h_load", [int(r["weight"]), String(r["row"])]])
		out.append(["h_probe", [int(r["bonus"])]])
	return out
#endregion

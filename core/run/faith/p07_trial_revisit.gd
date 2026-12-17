## P07-T28: a free practice "challenge again on the spot, walk only one step to B" for Andreus (practice only).
##
## The sample map A - E - B has only neighbouring edges; the hero stands on the ordinary battle point E. Steps are
## counted from the first meeting. The fixed start: [code]P07ActionChoicePractice.open({"left": 3, "countdown": 3})[/code],
## Andreus with no extra card; the first hand [code]request[/code]s a theft (it lands), [code]take[/code],
## [code]tidy_done[/code], then pays [code]A_SLIP[/code] to get away: 1 chance left, countdown 3, 0 steps. The state goes
## through [code]round_trip[/code] (a save read back) and the recovery page is shown before the player decides.
##
## The player then chooses the page actions and the way freely, through the module itself: [code]rechallenge[/code],
## [code]walk[/code], [code]row[/code] / [code]request[/code], [code]take[/code], [code]tidy_done[/code], [code]drop[/code],
## [code]swap_enemy[/code], a save read back. No route is chosen automatically. The original column (walk straight to B)
## and the player's column each run on their own copy of the same saved state.
##
## The goal: still carrying the first item, meet the same enemy once more, keep at least one chance, end on B with at
## most one step. It is read from the module's state (the enemy instance, the encounter number, where the first item
## is, the real place, the steps and the chances), never from the keys pressed.
##
## Every op takes a trial (a Dictionary) and returns {ok, why, trial, res}; a refusal keeps the trial as it was (the
## receipt is in res). The trial keeps its acts and replays them from the fixed saved state, so an undo, a sample switch
## or a retry starts from the same snapshot.
class_name P07TrialRevisit
extends RefCounted

const P := preload("res://core/run/faith/p07_action_choice_practice.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")

## Samples: the main run and the A2 starts
const SM_MAIN := "main"           # the card's start: theft lands, take, tidy, slip (1 left, countdown 3)
const SM_ZERO := "zero"           # the same with 2 chances: 0 left after the slip
const SM_DROP := "drop"           # the first item dropped while tidying, then slip
const SM_PLAIN := "plain"         # Marcus: the probability escape fails (seed 4) and the fight starts at once
const SAMPLES: Array[String] = [SM_MAIN, SM_ZERO, SM_DROP, SM_PLAIN]
const PLAIN_ROLE := "marcus"
const PLAIN_SEED := 4

## The original column: walk straight to B
const ORIGINAL: Array = [["walk", "B"]]
## The card's three ways (for the table)
const ROUTES := {
	"direct": [["walk", "B"]],
	"detour": [["walk", "A"], ["walk", "E"], ["req", R.A_FREE], ["walk", "B"]],
	"again": [["again"], ["req", R.A_FREE], ["walk", "B"]],
}
const ROUTE_ORDER: Array[String] = ["direct", "detour", "again"]

## Refusals of the trial itself (the module's own reasons pass through)
const W_OK := ""
const W_NO_ACT := "no_act"
const W_HINTS := "hints"
const W_BAD := "bad"
const W_NONE := "no_request"      # nothing confirmed yet to send again
const W_REPLAY := "replay"        # a resend answered with the first result: nothing changed

## Verdict
const G_MEET := "meet"            # no new encounter with the original enemy
const G_ENEMY := "enemy"          # another enemy stands there now
const G_ITEM := "item"            # the first item is not carried any more
const G_LEFT := "left"            # no chance left
const G_WHERE := "where"          # not on B
const G_STEPS := "steps"          # more than one step
const ST_NONE := "none"
const ST_MET := "met"
const ST_NOT_YET := "not_yet"
const ST_COMPARE := "compare"


#region start
## The fixed saved state of a sample (read back once, as the recovery page sees it)
static func base(sample: String) -> P07ActionChoicePractice:
	if sample == SM_PLAIN:
		var m := P.open({"role": PLAIN_ROLE, "left": 3, "countdown": 3, "seed": PLAIN_SEED})
		m.request(R.A_FLEE, "s1", m.ver())
		return m.round_trip()
	var p := P.open({"left": 2 if sample == SM_ZERO else 3, "countdown": 3})
	var r := p.request(R.A_STEAL, "s1", p.ver())
	if bool(r["ok"]) and String(r["outcome"]) == "pick":
		p.take()
		if sample == SM_DROP:
			p.drop(String(r["got"]))
		p.tidy_done()
		p.request(R.A_SLIP, "s2", p.ver())
	return p.round_trip()


## What the sample starts from: {got, inst, enc, left, countdown, steps, pos, carried}
static func origin(sample: String) -> Dictionary:
	var p := base(sample)
	var got := ""
	for line in p.st["log"]:
		if String(line[0]) == "take":
			got = String(line[1])
			break
	return {"got": got, "inst": int(p.st["enemy"]["inst"]), "enc": int(p.st["enc"]["no"]), "left": int(p.st["left"]),
		"countdown": int(p.st["countdown"]), "steps": int(p.st["steps"]), "pos": String(p.st["pos"]),
		"carried": (p.st["carried"] as Array).duplicate(), "stay": bool(p.st["stay"]), "stage": p.stage()}
#endregion


#region running
## Run [param acts] on a fresh copy of the sample's saved state: {p, lines: [{a, ok, why, res}], last_req}
static func run(sample: String, acts: Array) -> Dictionary:
	var p := base(sample)
	var lines: Array = []
	var last := {}
	var n := 0
	for a in acts:
		var out := apply(p, a, n, last)
		p = out["p"]
		n = int(out["n"])
		last = out["last"]
		lines.append({"a": a, "ok": bool(out["ok"]), "why": String(out["why"]), "res": out["res"], "after": brief(p)})
	return {"p": p, "lines": lines, "last": last, "n": n}


## Where the copy stands after an act: {pos, countdown, steps, left, enc, inst, stay, stage, carried}
static func brief(p: P07ActionChoicePractice) -> Dictionary:
	return {"pos": String(p.st["pos"]), "countdown": int(p.st["countdown"]), "steps": int(p.st["steps"]),
		"left": int(p.st["left"]), "enc": int(p.st["enc"]["no"]), "inst": int(p.st["enemy"]["inst"]), "stay": bool(p.st["stay"]),
		"stage": p.stage(), "carried": (p.st["carried"] as Array).duplicate()}


## One act on [param p]. [param n] counts the requests made (their ids are q1, q2, …); [param last] is the last
## confirmed request {id, act, at}. Returns {p, ok, why, res, n, last}
static func apply(p: P07ActionChoicePractice, a: Array, n: int, last: Dictionary) -> Dictionary:
	var why := W_BAD
	var res: Variant = null
	var kind := String(a[0]) if a.size() > 0 else ""
	match kind:
		"walk":
			why = p.walk(String(a[1]))
		"again":
			why = p.rechallenge()
		"take":
			why = p.take()
		"tidy":
			why = p.tidy_done()
		"drop":
			why = p.drop(String(a[1]))
		"swap":
			why = p.swap_enemy()
		"save":
			p = p.round_trip()
			why = W_OK
		"req":
			n += 1
			var id := "q%d" % n
			var at := p.ver()
			var r := p.request(String(a[1]), id, at)
			res = r
			why = String(r["why"])
			if bool(r["ok"]):
				last = {"id": id, "act": String(a[1]), "at": at}
		"resend":
			if last.is_empty():
				why = W_NONE
			else:
				var r := p.request(String(last["act"]), String(last["id"]), int(last["at"]))
				res = r
				why = String(r["why"]) if not bool(r["replay"]) else W_REPLAY
		"stale":
			n += 1
			var r := p.request(String(a[1]), "q%d" % n, p.ver() - 1)
			res = r
			why = String(r["why"])
	return {"p": p, "ok": why == W_OK, "why": why, "res": res, "n": n, "last": last}
#endregion


#region trial
static func fresh(sample := SM_MAIN) -> Dictionary:
	return {"sample": sample if SAMPLES.has(sample) else SM_MAIN, "acts": [], "hint": 0, "goal": false}


## Do one act: kept only when the module accepted it (a refusal, a replayed resend or a stale page changes nothing)
static func act(t: Dictionary, a: Array) -> Dictionary:
	var before := run(String(t["sample"]), t["acts"])
	var out := apply(before["p"], a, int(before["n"]), before["last"])
	if not bool(out["ok"]):
		return _no(t, String(out["why"]), {"a": a, "why": String(out["why"]), "res": out["res"]})
	var n := t.duplicate(true)
	(n["acts"] as Array).append(a.duplicate())
	return _ok(n, {"a": a, "why": W_OK, "res": out["res"]})


static func _ok(t: Dictionary, res: Variant = null) -> Dictionary:
	return {"ok": true, "why": W_OK, "trial": t, "res": res}


static func _no(t: Dictionary, why: String, res: Variant = null) -> Dictionary:
	return {"ok": false, "why": why, "trial": t, "res": res}


static func undo(t: Dictionary) -> Dictionary:
	if (t["acts"] as Array).is_empty():
		return _no(t, W_NO_ACT)
	var n := t.duplicate(true)
	(n["acts"] as Array).pop_back()
	return _ok(n)


static func retry(t: Dictionary) -> Dictionary:
	var n := fresh(String(t["sample"]))
	n["goal"] = bool(t["goal"])
	return _ok(n)


static func switch_sample(t: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(t, W_BAD)
	var n := fresh(sample)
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
## One column read from the module's state after [param acts]
static func side(sample: String, acts: Array) -> Dictionary:
	var o := origin(sample)
	var out := run(sample, acts)
	var p: P07ActionChoicePractice = out["p"]
	var rows: Array = []
	for r in p.view()["rows"]:
		var d: Dictionary = r
		rows.append({"id": String(d["id"]), "why": String(d["why"]), "cost": int(d["cost"]), "pct": int(d["pct"])})
	var e: Dictionary = p.st["enemy"]
	var c: Dictionary = p.st["enc"]
	var carried: Array = (p.st["carried"] as Array).duplicate()
	var got := String(o["got"])
	return {"pos": String(p.st["pos"]), "steps": int(p.st["steps"]), "countdown": int(p.st["countdown"]),
		"left": int(p.st["left"]), "carried": carried, "dropped": (p.st["dropped"] as Array).duplicate(),
		"got": got, "got_kept": got != "" and carried.has(got), "inst": int(e["inst"]), "same_enemy": int(e["inst"]) == int(o["inst"]),
		"hands": int(e["hands"]), "pool": (e["pool"] as Array).duplicate(), "enc": int(c["no"]),
		"new_enc": int(c["no"]) - int(o["enc"]), "stage": String(c["stage"]), "stay": bool(p.st["stay"]),
		"hits": int(c["hits"]), "cells": int(c["cells"]), "outcome": String(c["outcome"]), "ver": p.ver(),
		"weight": p.weight(), "rows": rows, "lines": out["lines"], "steal_pct": _pct(rows, R.A_STEAL)}


static func _pct(rows: Array, id: String) -> int:
	for r in rows:
		if String(r["id"]) == id:
			return int(r["pct"])
	return -1


## The main run's verdict on one column, from the module's state
static func judge(sd: Dictionary) -> Dictionary:
	var gaps: Array = []
	if not bool(sd["same_enemy"]):
		gaps.append(G_ENEMY)
	elif int(sd["new_enc"]) < 1:
		gaps.append(G_MEET)
	if not bool(sd["got_kept"]):
		gaps.append(G_ITEM)
	if int(sd["left"]) < 1:
		gaps.append(G_LEFT)
	if String(sd["pos"]) != "B":
		gaps.append(G_WHERE)
	if int(sd["steps"]) > 1:
		gaps.append(G_STEPS)
	return {"state": ST_MET if gaps.is_empty() else ST_NOT_YET, "gaps": gaps}


static func result(t: Dictionary) -> Dictionary:
	var sample := String(t["sample"])
	var orig := side(sample, ORIGINAL)
	var mine := side(sample, t["acts"])
	var out := {"sample": sample, "origin": origin(sample), "original": orig, "mine": mine,
		"acts": (t["acts"] as Array).size()}
	if (t["acts"] as Array).is_empty():
		out["state"] = ST_NONE
		out["gaps"] = []
	elif sample != SM_MAIN:
		out["state"] = ST_COMPARE
		out["gaps"] = []
	else:
		var j := judge(mine)
		out["state"] = String(j["state"])
		out["gaps"] = j["gaps"]
	return out


static func snapshot(t: Dictionary) -> Dictionary:
	var r := result(t)
	r["acts"] = (t["acts"] as Array).duplicate(true)
	r["hint"] = int(t["hint"])
	return r


## One of the card's ways run on the main sample, read the same way
static func route(id: String, sample := SM_MAIN) -> Dictionary:
	var sd := side(sample, ROUTES[id])
	sd["verdict"] = judge(sd)
	return sd


## Hints by level: [[key, args], …]. Level 1 names what is short first: meeting again or the steps; level 2 tells a
## new encounter with the same enemy from a new enemy.
static func hints(t: Dictionary) -> Array:
	var out: Array = []
	if int(t["hint"]) < 1:
		return out
	var r := result(t)
	var sd: Dictionary = r["mine"]
	if String(r["state"]) == ST_MET:
		out.append(["h_met", []])
	elif String(r["sample"]) != SM_MAIN:
		out.append(["h_compare", []])
	elif not bool(sd["same_enemy"]) or int(sd["new_enc"]) < 1:
		out.append(["h_meet", [int(sd["new_enc"])]])
	elif int(sd["steps"]) > 1:
		out.append(["h_steps", [int(sd["steps"])]])
	else:
		var gaps: Array = r["gaps"]
		out.append(["h_rest", [String(gaps[0]) if not gaps.is_empty() else ""]])
	if int(t["hint"]) >= 2:
		out.append(["h_again", []])
	return out
#endregion

## P07-L2-14 the shared chances ledger (A1): what each action charges, when a rest gives one back, and the two records
## kept for the "escape and stay on the point" design: one per enemy, one per encounter. Pure state changes over a plain
## dictionary: every operation takes a state and gives a new one (the old one is never touched), with ok, why and the
## result, so a failed write just keeps the old state. No run, map, save, skill counter or random stream is touched.
##
## Design: main's third P07 batch, 2 (escape), 2.1 (keep one for later) and 4.1 (normal upgrades). A run starts at 3/3.
## Ambush, steal (each hand, a miss too) and slipping away after a theft cost 1; a fight, the free escape before a theft,
## another hero's flee, 01S5 and 01S4 are free; haggling costs 1 only when the deal goes through. A rest gives 1 back up
## to the current cap, once per rest settlement id, with nothing carried over when full.
##
## Records:
## - per enemy (the caller's key: save slot, run, map and enemy instance): hands done, what was taken, known empty. Kept
##   through escapes, page reopening and read-back; dropped when the formal fight ends;
## - per encounter: its number, stage, stolen this time, stolen cells, flee tries, the pending selection. Tidying,
##   staying and reading back keep the number; challenging again or coming back opens a new one, which only resets the
##   stolen mark, the stolen cells and the tries.
## Every request carries an id, the encounter number, the stage version and (for a steal) the hand on that enemy. The
## same id inside the same encounter answers the first result again; any other mismatch is stale and changes nothing.
##
## The L2-13 outcomes (did the steal land, did the flee hold) come in as fixed records with the request: this module
## never rolls.
class_name P07ActionLedger
extends RefCounted

const V := 1
const ANDREUS := "andreus"
const START := 3
const REST_GAIN := 1

# Actions (the same ids as P07-L2-13)
const A_AMBUSH := "ambush"
const A_STEAL := "steal"
const A_SLIP := "slip"
const A_FREE := "free"
const A_FLEE := "flee"
const A_CHAOS := "chaos"
const A_FIGHT := "fight"
const A_FEINT := "feint"
const A_HAGGLE := "haggle"
const ACTS: Array[String] = [A_AMBUSH, A_STEAL, A_SLIP, A_FREE, A_FLEE, A_CHAOS, A_FIGHT, A_FEINT, A_HAGGLE]
## Shared chances each action costs (missing = free). Haggling pays only on a deal
const COST := {A_AMBUSH: 1, A_STEAL: 1, A_SLIP: 1, A_HAGGLE: 1}
## Andreus' own actions; another hero has flee and fight only
const OWN: Array[String] = [A_AMBUSH, A_STEAL, A_SLIP, A_FREE, A_CHAOS, A_FEINT, A_HAGGLE]

# Encounter stages
const ST_NONE := "none"
const ST_ARRIVE := "arrive"
const ST_PICK := "pick"
const ST_TIDY := "tidy"
const ST_BACK := "back"
const ST_FORCED := "forced"
const ST_DONE := "done"
const ST_RANSOM := "ransom"

# Outcomes of a request (the fixed records an L2-13 request brings: hit / miss for a steal, stay / battle for a roll,
# deal / no_deal for haggling)
const O_BATTLE := "battle"
const O_STAY := "stay"
const O_PICK := "pick"
const O_FORCED := "forced"
const O_DEAL := "deal"
const O_REFUSED := "refused"
const IN_HIT := "hit"
const IN_MISS := "miss"
const IN_STAY := "stay"
const IN_BATTLE := "battle"
const IN_DEAL := "deal"
const IN_NO_DEAL := "no_deal"

# Reasons ("" = done)
const X_OK := ""
const X_STALE := "stale"
const X_NO_ENC := "no_encounter"
const X_OPEN := "open"
const X_BUSY := "busy"
const X_ENDED := "ended"
const X_FORCED := "forced"
const X_LEFT := "left"
const X_EMPTY := "empty"
const X_STOLEN := "stolen"
const X_NOT_STOLEN := "not_stolen"
const X_NOT_HERO := "not_hero"
const X_NOT_RANSOM := "not_ransom"
const X_NO_DEAL := "no_deal"
const X_NOT_STAY := "not_stay"
const X_NOT_BATTLE := "not_battle"
const X_BAD := "bad"
const X_WRITE := "write"
const X_REST_SEEN := "rest_seen"
const X_CANCELLED := "cancelled"
const X_NO_SEL := "no_sel"
const REASONS: Array[String] = [X_STALE, X_NO_ENC, X_OPEN, X_BUSY, X_ENDED, X_FORCED, X_LEFT, X_EMPTY, X_STOLEN,
	X_NOT_STOLEN, X_NOT_HERO, X_NOT_RANSOM, X_NO_DEAL, X_NOT_STAY, X_NOT_BATTLE, X_BAD, X_WRITE, X_REST_SEEN,
	X_CANCELLED, X_NO_SEL]


#region state
## A new run: 3/3, nothing kept, no enemy, no encounter
static func fresh(run_id: String, role: String = ANDREUS) -> Dictionary:
	return {"v": V, "run": run_id, "role": role, "left": START, "cap": START, "keep": 0, "spent": 0,
		"first_spend_up": -1, "ups_opened": 0, "enemies": {}, "enc": _no_enc(), "enc_no": 0, "ver": 0, "done": {},
		"rests": [], "ups": {}, "up_order": [], "cards": {}, "map": "", "faith": "", "hist": []}


static func _no_enc() -> Dictionary:
	return {"no": 0, "enemy": "", "stage": ST_NONE, "stolen": 0, "cells": 0, "tried": [], "sel": "", "outcome": ""}


## Another run starts: everything back to 3/3 (stacks of "keep one" included)
static func new_run(s: Dictionary, run_id: String) -> Dictionary:
	var n := fresh(run_id, String(s.get("role", ANDREUS)))
	_log(n, ["new_run", run_id])
	return _done(n, {"run": run_id})


static func is_andreus(s: Dictionary) -> bool:
	return String(s.get("role", ANDREUS)) == ANDREUS


static func enc(s: Dictionary) -> Dictionary:
	return s["enc"]


static func stage(s: Dictionary) -> String:
	return String((s["enc"] as Dictionary)["stage"])


static func enemy(s: Dictionary, key: String = "") -> Dictionary:
	var k := key if key != "" else String((s["enc"] as Dictionary)["enemy"])
	return (s["enemies"] as Dictionary).get(k, {})


## The hand the next steal on this encounter's enemy would be (1 = first)
static func next_hand(s: Dictionary) -> int:
	return int(enemy(s).get("hands", 0)) + 1


static func chances(s: Dictionary) -> Vector2i:
	return Vector2i(int(s["left"]), int(s["cap"]))
#endregion


#region results
static func _done(s: Dictionary, res: Dictionary) -> Dictionary:
	var out := res.duplicate(true)
	out["ok"] = true
	out["why"] = X_OK
	return {"ok": true, "why": X_OK, "state": s, "res": out}


## Refused: the state given back is the one passed in, untouched
static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	var out := res.duplicate(true)
	out["ok"] = false
	out["why"] = why
	return {"ok": false, "why": why, "state": s, "res": out}


static func _log(s: Dictionary, line: Array) -> void:
	(s["hist"] as Array).append(line)


static func _bump(s: Dictionary) -> void:
	s["ver"] = int(s["ver"]) + 1


## The write behind an operation failed: the old state stays, nothing is paid, the same request may be sent again
static func attempt(before: Dictionary, step: Dictionary, write_ok: bool) -> Dictionary:
	if write_ok or not bool(step["ok"]):
		return step
	return _no(before, X_WRITE)
#endregion


#region encounters
## Walk into (or challenge again) an enemy: a new encounter number. Only when none is open, or the last one ended
## with the hero still standing there (an escape)
static func enter(s0: Dictionary, enemy_key: String) -> Dictionary:
	if enemy_key == "":
		return _no(s0, X_BAD)
	var st := stage(s0)
	if not st in [ST_NONE, ST_DONE]:
		return _no(s0, X_OPEN)
	if st == ST_DONE and String(enc(s0)["outcome"]) != O_STAY:
		return _no(s0, X_OPEN)
	var s := s0.duplicate(true)
	var es: Dictionary = s["enemies"]
	if not es.has(enemy_key):
		es[enemy_key] = {"hands": 0, "taken": [], "known_empty": false}
	s["enc_no"] = int(s["enc_no"]) + 1
	var e := _no_enc()
	e["no"] = int(s["enc_no"])
	e["enemy"] = enemy_key
	e["stage"] = ST_ARRIVE
	s["enc"] = e
	_bump(s)
	_log(s, ["enter", int(e["no"]), enemy_key])
	return _done(s, {"enc": int(e["no"]), "hand": next_hand(s)})


## Challenge the same enemy again after an escape (a new encounter, the enemy's hands go on)
static func rechallenge(s0: Dictionary) -> Dictionary:
	if stage(s0) != ST_DONE or String(enc(s0)["outcome"]) != O_STAY:
		return _no(s0, X_NOT_STAY)
	return enter(s0, String(enc(s0)["enemy"]))


## Walk off the point after an escape: the enemy and its record stay, the encounter closes; coming back opens a new one
static func walk_off(s0: Dictionary) -> Dictionary:
	if stage(s0) != ST_DONE or String(enc(s0)["outcome"]) != O_STAY:
		return _no(s0, X_NOT_STAY)
	var s := s0.duplicate(true)
	var e: Dictionary = s["enc"]
	_log(s, ["walk_off", int(e["no"])])
	s["enc"] = _no_enc()
	_bump(s)
	return _done(s, {})


## Pick an action on the page (nothing sent, nothing paid); kept through a save while not confirmed
static func select(s0: Dictionary, act: String) -> Dictionary:
	if not act in ACTS:
		return _no(s0, X_BAD)
	if stage(s0) in [ST_NONE, ST_DONE]:
		return _no(s0, X_NO_ENC)
	var s := s0.duplicate(true)
	(s["enc"] as Dictionary)["sel"] = act
	return _done(s, {"sel": act})


## Withdraw the selection before confirming: nothing paid
static func withdraw(s0: Dictionary) -> Dictionary:
	if String(enc(s0)["sel"]) == "":
		return _no(s0, X_NO_SEL)
	var s := s0.duplicate(true)
	var e: Dictionary = s["enc"]
	_log(s, ["withdraw", int(e["no"]), String(e["sel"])])
	e["sel"] = ""
	return _done(s, {})
#endregion


#region requests
## Why [param act] cannot be confirmed now (X_OK = it can), before the request binding
static func why_not(s: Dictionary, act: String) -> String:
	if not act in ACTS:
		return X_BAD
	var andreus := is_andreus(s)
	if andreus and act == A_FLEE or not andreus and act in OWN:
		return X_NOT_HERO
	var st := stage(s)
	if act == A_HAGGLE:
		if st != ST_RANSOM:
			return X_NOT_RANSOM
		return X_LEFT if int(COST[act]) > int(s["left"]) else X_OK
	if st == ST_NONE:
		return X_NO_ENC
	if st == ST_RANSOM or st == ST_DONE:
		return X_ENDED
	if st in [ST_PICK, ST_TIDY]:
		return X_BUSY
	var stolen := int(enc(s)["stolen"]) > 0
	if st == ST_FORCED and not act in [A_FIGHT, A_FEINT]:
		return X_FORCED
	if act in [A_FREE, A_AMBUSH] and stolen:
		return X_STOLEN
	if act in [A_SLIP, A_CHAOS] and not stolen:
		return X_NOT_STOLEN
	if int(COST.get(act, 0)) > int(s["left"]):
		return X_LEFT
	if act == A_STEAL and bool(enemy(s).get("known_empty", false)):
		return X_EMPTY
	return X_OK


## Confirm a request: [param q] = req (id), enc (encounter number), ver (stage version), act, hand (the steal's hand on
## this enemy), and the fixed L2-13 record: input (hit / miss, stay / battle, deal / no_deal), empty (the pool had
## nothing legal: found out now, nothing paid), item and cells (what a landed steal took). Result: ok, why, act, cost,
## enc, at, hand, outcome (battle / stay / pick / forced / deal / refused), left, cap, replay
static func request(s0: Dictionary, q: Dictionary) -> Dictionary:
	var req := String(q.get("req", ""))
	var act := String(q.get("act", ""))
	var base := {"act": act, "cost": 0, "enc": int(enc(s0)["no"]), "at": int(q.get("ver", -1)), "hand": -1,
		"outcome": O_REFUSED, "left": int(s0["left"]), "cap": int(s0["cap"]), "replay": false}
	if req == "":
		return _no(s0, X_BAD, base)
	var done: Dictionary = s0["done"]
	if done.has(req):
		var first: Dictionary = done[req]
		if int(first["enc"]) != int(enc(s0)["no"]):
			return _no(s0, X_STALE, base)     # an answer from an earlier encounter does not carry over
		var again := first.duplicate(true)
		again["replay"] = true
		return {"ok": bool(again["ok"]), "why": String(again["why"]), "state": s0, "res": again}
	if int(q.get("enc", -1)) != int(enc(s0)["no"]) or int(q.get("ver", -1)) != int(s0["ver"]):
		return _no(s0, X_STALE, base)
	if act == A_STEAL and int(q.get("hand", -1)) != next_hand(s0):
		return _no(s0, X_STALE, base)
	var why := why_not(s0, act)
	if why != X_OK:
		return _no(s0, why, base)
	var input := String(q.get("input", ""))
	if act == A_HAGGLE and input != IN_DEAL:
		return _no(s0, X_NO_DEAL, base)     # withdrawn or not paid: nothing charged, still at the ransom
	var s := s0.duplicate(true)
	var e: Dictionary = s["enc"]
	var foe: Dictionary = (s["enemies"] as Dictionary).get(String(e["enemy"]), {})
	if act == A_STEAL and bool(q.get("empty", false)):
		foe["known_empty"] = true     # nothing legal to take: no chance spent, no roll; the page greys it from now on
		_bump(s)
		_log(s, ["empty", int(e["no"])])
		return _no(s, X_EMPTY, base)
	var cost := int(COST.get(act, 0))
	var res := base.duplicate(true)
	res["cost"] = cost
	if cost > 0:
		if int(s["spent"]) == 0:
			s["first_spend_up"] = int(s["ups_opened"])
		s["left"] = int(s["left"]) - cost
		s["spent"] = int(s["spent"]) + cost
	var out := ""
	match act:
		A_FIGHT, A_FEINT, A_AMBUSH:
			out = O_BATTLE
		A_FREE, A_SLIP:
			out = O_STAY
		A_FLEE, A_CHAOS:
			if not input in [IN_STAY, IN_BATTLE]:
				return _no(s0, X_BAD, base)
			(e["tried"] as Array).append(act)
			out = O_STAY if input == IN_STAY else O_BATTLE
		A_STEAL:
			if not input in [IN_HIT, IN_MISS]:
				return _no(s0, X_BAD, base)
			foe["hands"] = int(foe.get("hands", 0)) + 1
			res["hand"] = int(foe["hands"])
			if input == IN_HIT:
				e["stolen"] = int(e["stolen"]) + 1
				e["cells"] = int(e["cells"]) + int(q.get("cells", 1))
				(foe["taken"] as Array).append(String(q.get("item", "")))
				out = O_PICK
			else:
				out = O_FORCED
		A_HAGGLE:
			out = O_DEAL
	match out:
		O_PICK:
			e["stage"] = ST_PICK
		O_FORCED:
			e["stage"] = ST_FORCED
		_:
			e["stage"] = ST_DONE
			e["outcome"] = out
	e["sel"] = ""
	res["outcome"] = out
	res["left"] = int(s["left"])
	_log(s, [act, int(e["no"]), cost, out, int(s["left"]), int(s["cap"])])
	_bump(s)
	var step := _done(s, res)
	(s["done"] as Dictionary)[req] = (step["res"] as Dictionary).duplicate(true)
	return step


## Take what the landed steal showed (pick → tidy)
static func took(s0: Dictionary) -> Dictionary:
	if stage(s0) != ST_PICK:
		return _no(s0, X_NOT_STOLEN)
	return _move(s0, ST_TIDY, "took")


## Done tidying: back on the page, the next hand may start
static func tidied(s0: Dictionary) -> Dictionary:
	if stage(s0) != ST_TIDY:
		return _no(s0, X_BUSY)
	return _move(s0, ST_BACK, "tidied")


## Drop something while tidying, back on the page or caught: nothing given back, the stolen mark and cells stay
static func dropped(s0: Dictionary, item: String) -> Dictionary:
	if not stage(s0) in [ST_TIDY, ST_BACK, ST_FORCED]:
		return _no(s0, X_BUSY)
	var s := s0.duplicate(true)
	_log(s, ["drop", int(enc(s)["no"]), item])
	_bump(s)
	return _done(s, {"item": item})


static func _move(s0: Dictionary, to: String, tag: String) -> Dictionary:
	var s := s0.duplicate(true)
	(s["enc"] as Dictionary)["stage"] = to
	_log(s, [tag, int(enc(s)["no"])])
	_bump(s)
	return _done(s, {"stage": to})


## The formal fight ended: won = the enemy and its record go; lost = the ransom (haggling may still cost 1 on a deal)
static func battle_over(s0: Dictionary, won: bool) -> Dictionary:
	if stage(s0) != ST_DONE or String(enc(s0)["outcome"]) != O_BATTLE:
		return _no(s0, X_NOT_BATTLE)
	var s := s0.duplicate(true)
	var e: Dictionary = s["enc"]
	_log(s, ["won" if won else "lost", int(e["no"])])
	if won:
		(s["enemies"] as Dictionary).erase(String(e["enemy"]))
		s["enc"] = _no_enc()
	else:
		e["stage"] = ST_RANSOM
	_bump(s)
	return _done(s, {"won": won})


## Settle the ransom without haggling (or after a deal): the encounter closes
static func ransom_done(s0: Dictionary) -> Dictionary:
	if stage(s0) != ST_RANSOM and not (stage(s0) == ST_DONE and String(enc(s0)["outcome"]) == O_DEAL):
		return _no(s0, X_NOT_RANSOM)
	var s := s0.duplicate(true)
	_log(s, ["ransom_done", int(enc(s)["no"])])
	s["enc"] = _no_enc()
	_bump(s)
	return _done(s, {})
#endregion


#region rest
## A rest settlement [param settle_id] gives 1 back, up to the current cap. The same id again gives nothing; a full
## ledger gets nothing and keeps nothing for later; a cancelled rest changes nothing
static func rest(s0: Dictionary, settle_id: String, cancelled: bool = false) -> Dictionary:
	if cancelled:
		return _no(s0, X_CANCELLED)
	if settle_id == "":
		return _no(s0, X_BAD)
	if (s0["rests"] as Array).has(settle_id):
		return _no(s0, X_REST_SEEN, {"gained": 0})
	var s := s0.duplicate(true)
	var before := int(s["left"])
	s["left"] = mini(int(s["cap"]), before + REST_GAIN)
	(s["rests"] as Array).append(settle_id)
	var gained := int(s["left"]) - before
	_log(s, ["rest", settle_id, gained, int(s["left"]), int(s["cap"])])
	return _done(s, {"gained": gained, "left": int(s["left"]), "cap": int(s["cap"])})
#endregion


#region save
## The state as text (what a save holds)
static func to_text(s: Dictionary) -> String:
	return JSON.stringify(s)


## Read back: whole numbers come back as ints, nothing else changes (no new encounter, no new roll)
static func from_text(raw: String) -> Dictionary:
	var v: Variant = JSON.parse_string(raw)
	if not v is Dictionary:
		return {}
	return _ints(v)


static func read_back(s: Dictionary) -> Dictionary:
	return from_text(to_text(s))


static func _ints(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1e15:
		return int(v)
	if v is Array:
		var out: Array = []
		for x in v:
			out.append(_ints(x))
		return out
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints(v[k])
		return out
	return v
#endregion


#region text
const TEXT := {
	"zh": {
		"chances": "随机应变 %d/%d",
		"stale": "这个确认已经过期了", "no_encounter": "现在没有在接敌", "open": "这次接敌还没结束", "busy": "先整理完再回到这一页",
		"ended": "这次接敌已经结束", "forced": "失手了，只能迎战", "left": "随机应变已用完", "empty": "已知它身上没有能偷的",
		"stolen": "这次已经偷到东西了", "not_stolen": "这次还没偷到东西", "not_hero": "这个角色没有这个选择",
		"not_ransom": "只有落败求饶时能讨价", "no_deal": "没有成交，不扣次数", "not_stay": "只有脱身后还站在这里时可以",
		"not_battle": "没有正在打的这一场", "bad": "无效的请求", "write": "没写进去，什么都没变，可以再确认一次",
		"rest_seen": "这次休息已经补过了", "cancelled": "取消了休息，什么都没变", "no_sel": "没有待确认的选择",
	},
	"en": {
		"chances": "Wits %d/%d",
		"stale": "This confirm is out of date", "no_encounter": "No enemy faced right now", "open": "This encounter is not over",
		"busy": "Finish tidying and come back to the page first", "ended": "This encounter is over",
		"forced": "Caught: you must fight", "left": "No Wits left", "empty": "Known: nothing left to steal",
		"stolen": "You already stole this time", "not_stolen": "You have not stolen anything this time",
		"not_hero": "This hero has no such choice", "not_ransom": "Haggling only when begging after a defeat",
		"no_deal": "No deal: nothing spent", "not_stay": "Only after getting away while still standing here",
		"not_battle": "No such fight going on", "bad": "Not a valid request",
		"write": "It did not save; nothing changed, you may confirm again", "rest_seen": "This rest already gave one back",
		"cancelled": "Rest cancelled; nothing changed", "no_sel": "Nothing waiting to be confirmed",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var table: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(table.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

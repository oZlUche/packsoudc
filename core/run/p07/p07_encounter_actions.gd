## P07-L1-16 A1: the choice before a fight on the real map. Wires the L2-13 rules ([P07ActionChoice]) and the L2-14
## records ([P07ActionLedger], [P07ActionLedgerCards]) into a run: escape at a fixed battle point, staying on the point,
## challenging again, the shared chances of Andreus and the normal-upgrade card 「留一手」.
##
## Candidate, off by default: a run gets [member RunState.encounter_actions] only when it starts with the P07 switch on
## (old runs and switch-off runs keep the old 「退回」). On:
## - at an ordinary or elite fixed battle point (not core, not a forced story fight; search, ambush and hunter fights
##   keep their own flee) the old retreat becomes an escape, with or without a previous step;
## - other heroes: one free try at the chapter's flee chance plus the current flee bonus, whole percent 0..95, a roll
##   0..99 below it succeeds; failure starts the fight at once, nothing else is charged;
## - Andreus, nothing stolen this encounter: 100 %, free, even with no chances left;
## - success: the waiting fight and the walk stop, the hero stays on the point (no step, no arrival, no reward), the
##   enemy stays; walk on either way, or challenge it again (a new encounter); walking off and coming back is a new one;
## - the shared chances are the real ambush skill's uses ([RunSkills]): a run starts 3/3, a rest gives 1 back up to the
##   current cap, an old save keeps what it had;
## - after the run's first real spend, every normal upgrade opened from then on also offers 「留一手」 (cap and left +1),
##   one pick together with the normal cards, any faith; qual, seed, earth select and faith-change repicks never.
##
## The roll comes from the node's own stream per encounter, so a read-back, a second press or an old page never rolls
## again: the same request answers the first result (the ledger keeps it).
class_name P07EncounterActions
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const R := preload("res://core/run/faith/p07_action_choice.gd")

const V := 1
const ANDREUS := &"andreus"
## The shared chances live on this skill (Andreus' ambush)
const AMBUSH := &"ambush"
## Role cards whose effect is wired (taking them spends the pick). The other six of L2-14 are offered as a read-only
## preview until their effects are wired (battle: L1-18; case the mark: L1-17): shown, never taken, no pick spent
## P07-L1-18 A2: the five dodge cards are wired into battle ([P07AndreusTenDodge]) and case the mark into the second hand
## (L1-17): all seven can be taken now
const LIVE_CARDS: Array[String] = [C.C_KEEP, C.C_LIGHT, C.C_SCURRY, C.C_MOMENTUM, C.C_SEE, C.C_SEIZE, C.C_CASE, C.C_AFTER, C.C_SOFT, C.C_CLEAR]
## Andreus' inherent opening dodge layers (the light step base); no other opening source exists yet
const OPENING_BASE := 1

# Reasons ("" = done)
const X_OFF := "off"
const X_NOT_FIXED := "not_fixed"
const X_NO_STAY := "no_stay"
const X_STALE := "stale"
const X_NO_UP := "no_up"
const X_NOT_ROLE := "not_role"
const X_PREVIEW := "preview"
## QA-Action-Ledger：成功了但没写成档，已放回原样（可原样重试）
const X_SAVE := "save_failed"


#region state
## A new run with the switch on: an empty ledger at the skill's own count (3/3 for Andreus)
static func start(run: RunState, slot: int) -> void:
	if run == null:
		return
	var s := L.fresh(run.run_id, String(role_of(run)))
	run.encounter_actions = {"v": V, "on": true, "slot": slot, "ledger": s, "stay": -1, "last": {}}


static func on(run: RunState) -> bool:
	return run != null and bool(run.encounter_actions.get("on", false))


static func role_of(run: RunState) -> StringName:
	return ANDREUS if run != null and run.character_id == ANDREUS else &"other"


static func is_andreus(run: RunState) -> bool:
	return role_of(run) == ANDREUS


## The hero has the shared chances (the ambush skill with a count)
static func has_pool(run: RunState) -> bool:
	return run != null and run.skills != null and run.skills.skill(AMBUSH) != null and run.skills.cap_of(AMBUSH) >= 0


## Shared chances now: left, cap (0, 0 without the pool)
static func chances(run: RunState) -> Vector2i:
	if not has_pool(run):
		return Vector2i.ZERO
	return Vector2i(run.skills.uses_of(AMBUSH), run.skills.cap_of(AMBUSH))


## The ledger with left / cap read from the real skill (the skill is the only count). An old record without a ledger
## starts one from what the skill has left
static func ledger(run: RunState) -> Dictionary:
	var s: Dictionary = run.encounter_actions.get("ledger", {})
	if s.is_empty():
		s = C.from_old(run.run_id, chances(run).x)
		s["role"] = String(role_of(run))
	s = s.duplicate(true)
	var ch := chances(run)
	s["left"] = ch.x
	s["cap"] = ch.y
	return s


static func _put(run: RunState, s: Dictionary) -> void:
	run.encounter_actions["ledger"] = s


static func save_of(run: RunState) -> Dictionary:
	return run.encounter_actions.duplicate(true)


## Read back: whole numbers as ints (the ledger's own rule); a missing record stays off
static func load_state(d: Variant) -> Dictionary:
	if not d is Dictionary or (d as Dictionary).is_empty():
		return {}
	var out: Dictionary = L._ints(d)
	out["stay"] = int(out.get("stay", -1))
	return out
#endregion


#region points
## Is [param node] (waiting as [param kind]) an ordinary or elite fixed battle point where the escape replaces the retreat
static func fixed(run: RunState, node: MapNode, kind: String) -> bool:
	if node == null or kind != "node":
		return false
	if run.chapter != null and run.chapter.skip_setup:
		return false     # forced story fights of the prologue
	return NodeEvents.effective_type(node) in [&"battle", &"elite"]


static func enemy_key(run: RunState, node: MapNode) -> String:
	var ch := String(run.chapter.id) if run.chapter != null else ""
	return "%d:%s:%s:%d" % [int(run.encounter_actions.get("slot", 0)), run.run_id, ch, node.id]


## The waiting fight's node when it is a fixed battle point, else null
static func pending_fixed(run: RunState) -> MapNode:
	if not on(run) or run.events == null or run.events.pending_battle.is_empty():
		return null
	var node := run.events.pending_battle_node()
	return node if fixed(run, node, String(run.events.pending_battle.get("kind", "node"))) else null


## A fight is waiting (NodeEvents.battle_pending): a fixed point opens an encounter (a new number unless the same one is
## still open); anything else closes the open one
static func on_pending(run: RunState, node: MapNode) -> void:
	if not on(run):
		return
	var s := ledger(run)
	var kind := String(run.events.pending_battle.get("kind", "node"))
	if not fixed(run, node, kind):
		if L.stage(s) != L.ST_NONE:
			_close(s, false)
			_put(run, s)
		return
	var key := enemy_key(run, node)
	var st := L.stage(s)
	var stayed := st == L.ST_DONE and String(L.enc(s)["outcome"]) == L.O_STAY
	if st != L.ST_NONE and not stayed and String(L.enc(s)["enemy"]) == key:
		return     # the same encounter is still open
	if st != L.ST_NONE and not stayed:
		_close(s, false)
	var step := L.enter(s, key)
	if bool(step["ok"]):
		_put(run, step["state"])
	run.encounter_actions["stay"] = -1


## Close the open encounter (a fight ended, another fight came in, the hero left): the enemy's record goes with it when
## [param drop_enemy]
static func _close(s: Dictionary, drop_enemy: bool) -> void:
	var e: Dictionary = s["enc"]
	if drop_enemy:
		(s["enemies"] as Dictionary).erase(String(e["enemy"]))
	s["enc"] = L._no_enc()
	L._bump(s)
	L._log(s, ["close", int(e["no"])])


## A fight ended (won or lost: the point is used either way)
static func on_battle(run: RunState, node: MapNode) -> void:
	if not on(run) or node == null:
		return
	var s := ledger(run)
	if L.stage(s) != L.ST_NONE and String(L.enc(s)["enemy"]) == enemy_key(run, node):
		_close(s, true)
		_put(run, s)


## The hero moved (RunState.stepped): off the point where they stayed = walked off; an open encounter elsewhere closes
static func on_moved(run: RunState) -> void:
	if not on(run) or run.travel == null:
		return
	var here := run.travel.current_id
	var stay := int(run.encounter_actions.get("stay", -1))
	if stay >= 0 and stay != here:
		run.encounter_actions["stay"] = -1
		var w := L.walk_off(ledger(run))
		if bool(w["ok"]):
			_put(run, w["state"])
	var s := ledger(run)
	var st := L.stage(s)
	if st != L.ST_NONE and st != L.ST_DONE and run.events != null and run.events.pending_battle.is_empty():
		_close(s, false)
		_put(run, s)
#endregion


#region escape
## Why the waiting fight could not start ("" = it could): a probability escape is refused before any roll then
static func fight_why(run: RunState) -> String:
	if run.events == null or run.events.pending_battle.is_empty():
		return UiText.t("pre.no_battle")
	if not run.events._can_fight(run.events.pending_battle.get("content", {})):
		return UiText.t("pre.no_battle")
	return ""


## Other heroes' escape chance in whole percent (chapter base + current flee bonus, 0..95)
static func flee_pct(run: RunState) -> int:
	var base := run.node_rules.flee_chance() if run.node_rules != null else 0.5
	return R.flee_pct(base, run.buff_context().flee_bonus)


## What the pre-battle page shows instead of 「退回」: {shown, act, pct, why, req, enc, ver, sure}. Not shown = keep the
## old page (switch off, not a fixed point, the encounter is no longer at its first choice)
static func escape_view(run: RunState) -> Dictionary:
	var out := {"shown": false, "act": "", "pct": 0, "why": "", "req": "", "enc": 0, "ver": 0, "sure": false, "cost": 0}
	var node := pending_fixed(run)
	if node == null:
		return out
	var s := ledger(run)
	if not L.stage(s) in [L.ST_ARRIVE, L.ST_BACK] or String(L.enc(s)["enemy"]) != enemy_key(run, node):
		return out     # caught after a missed steal, picking or tidying: no way out from this page
	var andreus := is_andreus(run)
	var stolen := int(L.enc(s)["stolen"]) > 0
	out["shown"] = true
	out["sure"] = andreus
	out["act"] = (L.A_SLIP if stolen else L.A_FREE) if andreus else L.A_FLEE
	out["pct"] = 100 if andreus else flee_pct(run)
	out["cost"] = int(L.COST.get(String(out["act"]), 0))
	var why := L.why_not(s, String(out["act"]))
	if why != L.X_OK:
		out["why"] = L.text(why, UiText.lang)
	elif not andreus:
		out["why"] = fight_why(run)     # a failed try is a fight: refused before rolling when no fight could start
	out["enc"] = int(L.enc(s)["no"])
	out["ver"] = int(s["ver"])
	out["req"] = "esc:%d:%d" % [int(out["enc"]), int(out["ver"])]
	return out


## Confirm the escape shown on [param view] (the page's [method escape_view] when it was built). Result: ok, why, act,
## outcome (stay / battle), pct, roll, replay. Stay: the waiting fight is cleared and the hero stays. Battle: the caller
## starts the fight at once. The same request again answers the first result and changes nothing
static func escape(run: RunState, view: Dictionary) -> Dictionary:
	var out := {"ok": false, "why": X_OFF, "act": String(view.get("act", "")), "outcome": "", "pct": int(view.get("pct", 0)),
		"roll": -1, "replay": false}
	if not on(run):
		return out
	var s := ledger(run)
	var req := String(view.get("req", ""))
	var last: Dictionary = run.encounter_actions.get("last", {})
	if (s["done"] as Dictionary).has(req):
		var was: Dictionary = (s["done"] as Dictionary)[req]
		if String(was.get("act", "")) != String(view.get("act", "")) or int(was.get("enc", -1)) != int(view.get("enc", -2)) \
				or int(was.get("at", -1)) != int(view.get("ver", -2)):
			out["why"] = L.X_STALE     # QA-Action-Ledger：同一个号换了动作、遭遇或页版本，不借第一次的结果
			return out
		var first := L.request(s, {"req": req})
		out["ok"] = bool(first["ok"])
		out["why"] = String(first["why"])
		out["replay"] = true
		out["outcome"] = String((first["res"] as Dictionary).get("outcome", ""))
		if String(last.get("req", "")) == req:
			out["pct"] = int(last["pct"])
			out["roll"] = int(last["roll"])
		return out
	var node := pending_fixed(run)
	if node == null:
		out["why"] = X_NOT_FIXED
		return out
	var act := String(view.get("act", ""))
	var input := L.IN_STAY
	var roll := -1
	var pct := 100
	if act == L.A_FLEE:
		var why := fight_why(run)
		if why != "":
			out["why"] = why
			return out
		var pre := L.why_not(s, act)
		if pre != L.X_OK or int(view.get("enc", -1)) != int(L.enc(s)["no"]) or int(view.get("ver", -1)) != int(s["ver"]):
			out["why"] = pre if pre != L.X_OK else L.X_STALE
			return out
		pct = flee_pct(run)
		var rng := run.events._rng_for(node, "p07_escape:%d" % int(L.enc(s)["no"]))
		roll = rng.randi_range(0, 99)
		input = L.IN_STAY if R.passes(pct, roll) else L.IN_BATTLE
	var step := L.request(s, {"req": req, "enc": int(view.get("enc", -1)), "ver": int(view.get("ver", -1)), "act": act,
		"input": input})
	out["ok"] = bool(step["ok"])
	out["why"] = String(step["why"])
	out["pct"] = pct
	out["roll"] = roll
	if not bool(step["ok"]):
		return out
	if int((step["res"] as Dictionary)["cost"]) > 0:
		run.skills.spend_use(AMBUSH)     # slipping away after a theft: the shared chance, counted as a real spend
	_put(run, step["state"])
	var outcome := String((step["res"] as Dictionary)["outcome"])
	out["outcome"] = outcome
	run.encounter_actions["last"] = {"req": req, "act": act, "pct": pct, "roll": roll, "outcome": outcome, "node": node.id,
		"enc": int(L.enc(s)["no"])}
	if outcome == L.O_STAY:
		run.events.pending_battle = {}
		run.encounter_actions["stay"] = node.id
	return out


## QA-Action-Ledger（L1-16 脱身保存）：一次脱身会改到的局内状态 —— 本系统的账与停留点、待战、技能次数。写档没成功时按它放回
static func snapshot(run: RunState) -> Dictionary:
	var out := {"actions": run.encounter_actions.duplicate(true)}
	if run.events != null:
		out["pending"] = run.events.pending_battle.duplicate(true)
	if run.skills != null:
		out["uses"] = run.skills.uses_left.duplicate(true)
		out["spent"] = run.skills.spent.duplicate(true)
	return out


static func restore(run: RunState, snap: Dictionary) -> void:
	run.encounter_actions = (snap["actions"] as Dictionary).duplicate(true)
	if run.events != null and snap.has("pending"):
		run.events.pending_battle = (snap["pending"] as Dictionary).duplicate(true)
	if run.skills != null and snap.has("uses"):
		run.skills.uses_left = (snap["uses"] as Dictionary).duplicate(true)
		run.skills.spent = (snap["spent"] as Dictionary).duplicate(true)
		run.skills.changed.emit()


## Why the old ambush cannot be used on this encounter ("" = its own rules decide): once something was stolen here,
## or caught after a miss, no ambush this time (ruling action-a1 7)
static func ambush_why(run: RunState) -> String:
	if pending_fixed(run) == null:
		return ""
	var s := ledger(run)
	if int(L.enc(s)["stolen"]) > 0:
		return L.text(L.X_STOLEN, UiText.lang)
	if L.stage(s) == L.ST_FORCED:
		return L.text(L.X_FORCED, UiText.lang)
	return ""


#region hand-off to L1-17 (stealing)
## Submit one steal hand on the open encounter: [param q] = req, enc, ver, hand and the fixed L2-13 record (input hit /
## miss, empty, item, cells). Pays the shared chance on a real try (a miss too), never on a known-empty pool. Result:
## the ledger's (ok, why, cost, outcome pick / forced, hand, left, cap, replay)
static func steal(run: RunState, q: Dictionary) -> Dictionary:
	if not on(run) or pending_fixed(run) == null:
		return {"ok": false, "why": X_NOT_FIXED}
	var qq := q.duplicate()
	qq["act"] = L.A_STEAL
	var step := L.request(ledger(run), qq)
	var res: Dictionary = step["res"]
	if bool(step["ok"]) and not bool(res.get("replay", false)) and int(res.get("cost", 0)) > 0:
		run.skills.spend_use(AMBUSH)
	if bool(step["ok"]) or String(step["why"]) == L.X_EMPTY:
		_put(run, step["state"])     # a known-empty pool is remembered (nothing paid)
	return res


## Took what the landed hand showed (pick → tidy), done tidying (tidy → back on the page), dropped something: nothing
## is given back, the stolen mark and cells stay. "" = done
static func took(run: RunState) -> String:
	return _move(run, L.took(ledger(run)))


static func tidied(run: RunState) -> String:
	return _move(run, L.tidied(ledger(run)))


static func dropped(run: RunState, item: String) -> String:
	return _move(run, L.dropped(ledger(run), item))


static func _move(run: RunState, step: Dictionary) -> String:
	if bool(step["ok"]):
		_put(run, step["state"])
	return String(step["why"])


## The encounter as L1-17 / QA read it: enemy key, encounter number, stage and its version, next hand on this enemy,
## stolen / cells / tries this encounter, chances, the last escape and where the hero stays
static func handoff(run: RunState) -> Dictionary:
	if not on(run):
		return {}
	var s := ledger(run)
	var e := L.enc(s)
	return {"enemy": String(e["enemy"]), "enc": int(e["no"]), "stage": String(e["stage"]), "ver": int(s["ver"]),
		"hand": L.next_hand(s), "stolen": int(e["stolen"]), "cells": int(e["cells"]), "tried": (e["tried"] as Array).duplicate(),
		"left": int(s["left"]), "cap": int(s["cap"]), "last": (run.encounter_actions.get("last", {}) as Dictionary).duplicate(),
		"stay": int(run.encounter_actions.get("stay", -1))}
#endregion


## The point the hero escaped from and still stands on (unused, nothing waiting, on the map), else null
static func stay_node(run: RunState) -> MapNode:
	if not on(run) or run.travel == null or run.events == null:
		return null
	var id := int(run.encounter_actions.get("stay", -1))
	if id < 0 or id != run.travel.current_id or not run.events.pending_battle.is_empty():
		return null
	if run.phase != RunState.Phase.ON_MAP or run.is_over():
		return null
	var node := run.map.get_node(id) if run.map != null and run.map.has_node(id) else null
	return node if node != null and not node.is_visited() else null


## Challenge the enemy of the point again: the fight waits again (the pre-battle page opens through battle_pending, a
## new encounter). "" = done
static func rechallenge(run: RunState) -> String:
	var node := stay_node(run)
	if node == null:
		return X_NO_STAY
	if not run.events.rechallenge(node):
		return X_NO_STAY
	return ""
#endregion


#region normal upgrades
## The identity of the normal pick on show ("" = not a normal pick: qual, seed, earth select, faith-change repick)
static func up_id(level: LevelModule) -> String:
	if level == null or level.pending() <= 0:
		return ""
	var cur := level.current_pick()
	if cur.is_empty() or bool(cur.get("qual", false)) or bool(cur.get("seed", false)) or bool(cur.get("convert", false)):
		return ""
	return "n%d" % level.picks_done


static func _up_ctx(run: RunState, level: LevelModule) -> Dictionary:
	var ids: Array = []
	for cid in level.offer():
		ids.append(String(cid))
	return {"generic": ids, "faith": String(run.active_faith_id()), "base": opening_base(run), "own": P07AndreusTen.own_active(run)}


## The opening dodge layers the hero's next fight is sure to start with before light step (ruling ledger-a2 7): Andreus'
## inherent 1 plus any other opening source in effect (none yet); never the light step itself or what a fight left
static func opening_base(run: RunState) -> int:
	return OPENING_BASE if is_andreus(run) else 0


static func live(card: String) -> bool:
	return card in LIVE_CARDS


## Open the role offer of the normal pick on show (once per pick: opening again gives the first offer back). The first
## real spend is noted here: the upgrade opened right now is the first that may offer 「留一手」
static func _open(run: RunState, level: LevelModule) -> Dictionary:
	var id := up_id(level)
	if id == "" or not on(run) or not has_pool(run):
		return {}
	var s := ledger(run)
	if not (s["ups"] as Dictionary).has(id) and int(s["first_spend_up"]) < 0 and run.skills.spent_of(AMBUSH) > 0:
		s["first_spend_up"] = int(s["ups_opened"])
	var step := C.open_up(s, id, _up_ctx(run, level))
	if bool(step["ok"]):
		_put(run, step["state"])     # a replay gives back the same state: nothing new written
	return step["res"]


## The role cards offered on the normal pick on show (the offer as it opened: 「留一手」 after the first real spend, the
## six from the first upgrade on, each while still legal), [] when none. Only [constant LIVE_CARDS] can be taken
static func role_offer(level: LevelModule) -> Array[String]:
	var out: Array[String] = []
	var run := level.run_state() if level != null else null
	var rec := _open(run, level) if run != null else {}
	if rec.is_empty() or String(rec.get("state", "")) != C.UP_OPEN:
		return out
	var own := {"own": P07AndreusTen.own_active(run)}
	for card in rec["offer"]:
		if not C.NEEDS.has(card) or C.why_hidden(ledger(run), String(card), int(rec["k"]), own) == C.X_OK:     # its own card stopped since: not shown, as it cannot be taken
			out.append(String(card))
	return out


## Take role card [param card] on normal pick [param id] (the page's): the ledger notes it, the skill gets its cap and
## a use, the level counts the pick as made (no normal card). "" = taken
static func take(level: LevelModule, id: String, card: String) -> String:
	var run := level.run_state() if level != null else null
	if not on(run) or not has_pool(run):
		return X_OFF
	if id == "" or id != up_id(level):
		return X_STALE     # an old page: the pick it showed is gone
	if not card in role_offer(level):
		return X_NOT_ROLE
	if not live(card):
		return X_PREVIEW     # effect not wired yet: a preview, the pick is not spent
	if level.offer().is_empty():
		return X_NO_UP
	var step := C.pick(ledger(run), id, card, "role:%s:%s" % [id, card], _up_ctx(run, level))
	if not bool(step["ok"]):
		return String(step["why"])
	if card == C.C_KEEP and not run.skills.raise_cap(AMBUSH, 1):
		return X_OFF
	level.settle_outside()     # a normal pick with cards on show (checked above): counted as made, no normal card
	_put(run, step["state"])
	return ""


## A normal card [param i] is about to be taken on the pick on show: the ledger notes the upgrade as picked (generic)
static func note_generic(level: LevelModule, i: int) -> void:
	var run := level.run_state() if level != null else null
	var id := up_id(level)
	if id == "" or not on(run) or not has_pool(run):
		return
	var s := ledger(run)
	if not (s["ups"] as Dictionary).has(id):
		return
	var ids := level.offer()
	if i < 0 or i >= ids.size():
		return
	var rec: Dictionary = (s["ups"] as Dictionary)[id]
	rec["generic"] = _up_ctx(run, level)["generic"]     # rerolled / removed since it opened: the cards on show now
	var step := C.pick(s, id, String(ids[i]), "gen:%s" % id)
	if bool(step["ok"]):
		_put(run, step["state"])


## The pick on show is about to be skipped (the level's own skip rule decides; call after it succeeded)
static func note_skip(run: RunState, id: String) -> void:
	if id == "" or not on(run) or not has_pool(run):
		return
	var step := C.skip(ledger(run), id)
	if bool(step["ok"]):
		_put(run, step["state"])


## The preview of a role card: {name, body, live} for the page
static func card_face(run: RunState, card: String) -> Dictionary:
	var s := ledger(run)
	if card == C.C_KEEP:
		return {"name": tx(card), "body": tx("keep_body") % [int(s["left"]), int(s["cap"]), int(s["left"]) + 1, int(s["cap"]) + 1],
			"live": true}
	return {"name": tx(card), "body": C.preview_text(s, card, UiText.lang, {"base": opening_base(run)}), "live": live(card)}


## What L1-18 reads: the run's copies of each card, chances, first spend and every upgrade (identity, pick, before /
## after); {} when off
static func cards_snapshot(run: RunState) -> Dictionary:
	if not on(run):
		return {}
	return C.snapshot(ledger(run))
#endregion


#region text
const TEXT := {
	"zh": {
		"escape": "逃跑 %d%%", "escape_tip": "成功后可继续移动，敌人仍在。失败立即开战",
		"slip": "溜走 %d%%", "slip_tip": "带着已拿到的东西离开，耗 1 次随机应变。敌人仍在",
		"escape_sure_tip": "必定脱身，不耗随机应变。成功后可继续移动，敌人仍在",
		"stayed": "已脱身 · 敌人仍在", "again": "再次挑战", "chances": "随机应变 %d/%d",
		"keep": "留一手", "keep_body": "随机应变上限和剩余各加一\n%d/%d → %d/%d",
		"role_key": "角色牌", "role_ribbon": "角色", "role_note": "和普通牌合选一张",
		"light_step": "轻步", "scurry": "游走", "momentum": "借势", "see_through": "识破", "seize": "乘机", "case_mark": "踩点",
		"afterimage": "残影", "soft_hands": "轻手轻脚", "clear_eye": "洞若观火",
		"preview": "仅预览，暂不能选",
		"failed": "没逃掉，直接开战",
	},
	"en": {
		"slip": "Slip %d%%", "slip_tip": "Leave with what you took for 1 Wits. The enemy stays",
		"escape": "Flee %d%%", "escape_tip": "Get away and keep moving; the enemy stays. Fail and the fight starts at once",
		"escape_sure_tip": "A sure escape, no Wits spent. Keep moving after; the enemy stays",
		"stayed": "Got away · the enemy is still here", "again": "Challenge again", "chances": "Wits %d/%d",
		"keep": "Keep One Back", "keep_body": "Wits cap and Wits left +1 each\n%d/%d → %d/%d",
		"role_key": "Hero cards", "role_ribbon": "Hero", "role_note": "One pick together with the normal cards",
		"light_step": "Light Step", "scurry": "Scurry", "momentum": "Momentum", "see_through": "See Through",
		"seize": "Seize the Moment", "case_mark": "Case the Mark", "afterimage": "Afterimage", "soft_hands": "Soft Hands", "clear_eye": "Clear Eye", "preview": "Preview only: not yet available",
		"failed": "Could not get away: the fight starts",
	},
}


static func tx(key: String) -> String:
	var table: Dictionary = TEXT.get(UiText.lang, TEXT["zh"])
	return String(table.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

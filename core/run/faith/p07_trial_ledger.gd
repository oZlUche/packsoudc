## P07-T21 A1: a challenge on L2-14's shared chances ledger, "steal two, slip away, keep one". Andreus starts a new
## trip at 3/3; the first fight is an ambush (1 spent) and is won (a constructed win), which opens a normal upgrade.
## The player takes "keep one back", another legal card or skips, then uses the one rest or skips it. The second
## enemy carries two real things to take, X and Y. Both hands get a fixed landing input (practice: nothing is rolled).
## Each hand is confirmed, the thing taken, tidied, back on the page. The player may leave at any time.
##
## Goal: two different real things taken in the same encounter, then the paid slip away, with at least one chance
## left. Judged from the ledger state and the request receipts: hand order, what is actually carried, how the point
## was left and the chances left. The fight and the rest spot are constructed. The same start with another card and
## the rest is run as the comparison.
##
## Everything goes through [P07ActionLedger] and [P07ActionLedgerCards] on a copy: no real run, map, shop, loot pool,
## battle, save, item uid or random stream is touched.
##
## State: {"v", "sample", "led" (the L2-14 ledger), "phase", "rest" ("" / rest / skip), "steps" (receipts), "carried",
## "dropped", "q" (the last request sent), "fail" (the next write fails once), "n" (request counter), "locked" (what the
## first paid slip settled: enc, held, cost, left, cap)}. Every operation
## answers {"ok", "why", "state", "res"} and never changes the state it was given.
class_name P07TrialLedger
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")

const V := 1
const RUN := "T21"
const E1 := "t21:E1"
const E2 := "t21:E2"
const UP := "t21:up1"
const REST_ID := "t21:rest1"
const GENERIC: Array[String] = ["card_hp_flat", "card_stamina_flat", "card_weapon_damage"]
const NEED_LEFT := 1

#region samples
const S_BASE := "base"      # the challenge: ambush first, both hands land
const S_ORDER := "order"    # the same, the second enemy lists its two things the other way round
const S_MISS := "miss"      # practice: the second hand misses (caught, forced to fight)
const S_EMPTY := "empty"    # practice: the second enemy carries one thing only (the second hand finds nothing)
const S_PLAIN := "plain"    # practice: the first fight spends nothing (no ambush): keep one back is not offered
const ORDER: Array[String] = [S_BASE, S_ORDER, S_MISS, S_EMPTY, S_PLAIN]
const GOAL: Array[String] = [S_BASE, S_ORDER]
const SAMPLES := {
	S_BASE: {"ambush": true, "items": ["silver_nugget", "gravestone_shard"], "hands": [L.IN_HIT, L.IN_HIT]},
	S_ORDER: {"ambush": true, "items": ["gravestone_shard", "silver_nugget"], "hands": [L.IN_HIT, L.IN_HIT]},
	S_MISS: {"ambush": true, "items": ["silver_nugget", "gravestone_shard"], "hands": [L.IN_HIT, L.IN_MISS]},
	S_EMPTY: {"ambush": true, "items": ["silver_nugget"], "hands": [L.IN_HIT, L.IN_HIT]},
	S_PLAIN: {"ambush": false, "items": ["silver_nugget", "gravestone_shard"], "hands": [L.IN_HIT, L.IN_HIT]},
}
#endregion

#region phases and reasons
const P_UP := "upgrade"
const P_REST := "rest"
const P_ENEMY := "enemy"
const P_OUT := "out"

const X_OK := ""
const X_PHASE := "phase"     # not now (another step comes first)
const X_SAMPLE := "sample"
const X_WRITE := L.X_WRITE

const G_NONE := ""
const G_ITEMS := "items"     # fewer than two different things carried from one encounter
const G_LEAVE := "leave"     # not left by the paid slip (still on the page, free route, fight)
const G_LEFT := "left"       # left by the slip, but no chance remains
const G_SHORT := "short"     # still on the page with both things, and the slip cannot be paid
const HINT_MAX := 2
#endregion


#region state
static func fresh(sample: String = S_BASE) -> Dictionary:
	var sp: Dictionary = SAMPLES.get(sample, SAMPLES[S_BASE])
	var led := L.fresh(RUN)
	var steps: Array = []
	led = L.enter(led, E1)["state"]
	var first := L.A_AMBUSH if bool(sp["ambush"]) else L.A_FIGHT
	var r := L.request(led, {"req": "t21:first", "enc": int(L.enc(led)["no"]), "ver": int(led["ver"]), "act": first})
	led = r["state"]
	steps.append(_row(first, r["res"], led))
	led = L.battle_over(led, true)["state"]
	steps.append(_row("won", {}, led))
	var up := C.open_up(led, UP, {"generic": GENERIC})
	led = up["state"]
	return {"v": V, "sample": sample if SAMPLES.has(sample) else S_BASE, "led": led, "phase": P_UP, "rest": "",
		"steps": steps, "carried": [], "dropped": [], "q": {}, "fail": false, "n": 0, "locked": {}}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func spec(s: Dictionary) -> Dictionary:
	return SAMPLES[String(s["sample"])]


static func has_goal(s: Dictionary) -> bool:
	return GOAL.has(String(s["sample"]))


static func chances(s: Dictionary) -> Vector2i:
	return L.chances(s["led"])


static func offer(s: Dictionary) -> Array:
	var rec: Dictionary = (s["led"]["ups"] as Dictionary).get(UP, {})
	var out: Array = (rec.get("offer", []) as Array).duplicate()
	out.append_array(rec.get("generic", []))
	return out


## The things the second enemy still holds, in its listed order
static func pool(s: Dictionary) -> Array:
	var taken: Array = L.enemy(s["led"], E2).get("taken", [])
	var out: Array = []
	for k in spec(s)["items"]:
		if not taken.has(k):
			out.append(k)
	return out


## The player name of the thing [param key]
static func item_name(key: String, lang: String = "zh") -> String:
	var d := P07ActionLedgerPractice.item_def(key)
	return Names.of(d, lang) if d != null else key


static func _row(tag: String, res: Dictionary, led: Dictionary) -> Dictionary:
	return {"tag": tag, "cost": int(res.get("cost", 0)), "left": int(led["left"]), "cap": int(led["cap"]),
		"enc": int(res.get("enc", L.enc(led)["no"])), "req": String(res.get("req", "")), "hand": int(res.get("hand", -1)),
		"outcome": String(res.get("outcome", "")), "item": String(res.get("item", "")), "gained": int(res.get("gained", 0))}


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


## Adopt a ledger step into a copy of [param s0]. A pending failed write keeps the old ledger once (nothing paid)
static func _adopt(s0: Dictionary, step: Dictionary) -> Dictionary:
	if bool(s0["fail"]) and step["state"] != s0["led"]:
		var cleared := copy(s0)
		cleared["fail"] = false
		var kept := L.attempt(s0["led"], step, false)
		return _no(cleared, X_WRITE, kept["res"])
	var s := copy(s0)
	s["led"] = step["state"]
	if not bool(step["ok"]):
		return _no(s, String(step["why"]), step["res"])
	return _done(s, step["res"])
#endregion


#region upgrade and rest
## Take [param card] on the upgrade (one of the offered seven or a generic card)
## After the upgrade is decided the ledger answers itself: the same pick again is its first answer (nothing granted
## again), another pick or a skip is refused
static func pick(s0: Dictionary, card: String) -> Dictionary:
	var r := _adopt(s0, C.pick(s0["led"], UP, card, "t21:pick:" + card))
	if not bool(r["ok"]) or String(s0["phase"]) != P_UP:
		return r
	var s: Dictionary = r["state"]
	s["phase"] = P_REST
	(s["steps"] as Array).append(_row("pick:" + card, {}, s["led"]))
	return _done(s, r["res"])


static func skip_up(s0: Dictionary) -> Dictionary:
	var r := _adopt(s0, C.skip(s0["led"], UP))
	if not bool(r["ok"]) or String(s0["phase"]) != P_UP:
		return r
	var s: Dictionary = r["state"]
	s["phase"] = P_REST
	(s["steps"] as Array).append(_row("skip_up", {}, s["led"]))
	return _done(s, r["res"])


## The one rest of this trip; [param cancelled] = opened and cancelled (nothing back, the choice stays open)
static func rest(s0: Dictionary, cancelled: bool = false) -> Dictionary:
	if String(s0["phase"]) != P_REST:
		return _no(s0, X_PHASE)
	var r := _adopt(s0, L.rest(s0["led"], REST_ID, cancelled))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	s["rest"] = "rest"
	(s["steps"] as Array).append(_row("rest", r["res"], s["led"]))
	return _to_enemy(s, r["res"])


## The same rest settlement sent again (a resend): nothing more comes back
static func rest_again(s0: Dictionary) -> Dictionary:
	if String(s0["rest"]) != "rest":
		return _no(s0, X_PHASE)
	return _adopt(s0, L.rest(s0["led"], REST_ID))


static func skip_rest(s0: Dictionary) -> Dictionary:
	if String(s0["phase"]) != P_REST:
		return _no(s0, X_PHASE)
	var s := copy(s0)
	s["rest"] = "skip"
	(s["steps"] as Array).append(_row("skip_rest", {}, s["led"]))
	return _to_enemy(s, {})


static func _to_enemy(s: Dictionary, res: Dictionary) -> Dictionary:
	s["led"] = L.enter(s["led"], E2)["state"]
	s["phase"] = P_ENEMY
	(s["steps"] as Array).append(_row("enter", {}, s["led"]))
	return _done(s, res)
#endregion


#region the second enemy
## Why [param act] cannot be confirmed now (X_OK = it can)
static func why_not(s: Dictionary, act: String) -> String:
	if String(s["phase"]) != P_ENEMY:
		return X_PHASE
	return L.why_not(s["led"], act)


## The request [param act] would send now, with the practice's fixed record (a steal: the next hand's landing input
## and the next thing in the list; nothing left = an empty pool)
static func query(s: Dictionary, act: String, req: String = "") -> Dictionary:
	var led: Dictionary = s["led"]
	var q := {"req": req if req != "" else "t21:q%d" % (int(s["n"]) + 1), "enc": int(L.enc(led)["no"]),
		"ver": int(led["ver"]), "act": act, "hand": L.next_hand(led)}
	if act == L.A_STEAL:
		var hands: Array = spec(s)["hands"]
		var i := L.next_hand(led) - 1
		q["input"] = String(hands[mini(i, hands.size() - 1)])
		var left := pool(s)
		q["empty"] = left.is_empty()
		if not left.is_empty():
			q["item"] = String(left[0])
			q["cells"] = P07ActionLedgerPractice.cells_of(String(left[0]))
	return q


## Confirm [param act] (steal / slip / free / fight) with the query above, or [param q] as given (a resend, a stale
## request)
static func confirm(s0: Dictionary, act: String, q: Dictionary = {}) -> Dictionary:
	if String(s0["phase"]) != P_ENEMY:
		return _no(s0, X_PHASE)
	var sent := q if not q.is_empty() else query(s0, act)
	var step := L.request(s0["led"], sent)
	var r := _adopt(s0, step)
	var s: Dictionary = r["state"]
	if q.is_empty():
		s["n"] = int(s["n"]) + 1
	if bool(r["ok"]):
		s["q"] = sent.duplicate()     # the last request the ledger took (a refused one is never resent)
	var res: Dictionary = r["res"]
	if not bool(r["ok"]) or bool(res.get("replay", false)):
		return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": res}
	var row := _row(act, res, s["led"])
	row["req"] = String(sent["req"])
	if String(res["outcome"]) == L.O_PICK:
		row["item"] = String(sent.get("item", ""))
	(s["steps"] as Array).append(row)
	if String(res["outcome"]) in [L.O_STAY, L.O_BATTLE]:
		s["phase"] = P_OUT
	if act == L.A_SLIP and String(res["outcome"]) == L.O_STAY and (s.get("locked", {}) as Dictionary).is_empty():
		# Codex T21 A1 ruling 3: the paid slip locks its encounter, the two things still carried then, the pay and
		# the chances left; a later encounter neither fills a gap nor overwrites this
		var no := int(res["enc"])
		s["locked"] = {"enc": no, "held": held_from(s, no), "cost": int(res["cost"]), "left": int(s["led"]["left"]),
			"cap": int(s["led"]["cap"])}
	return _done(s, res)


## The last request sent once more (the same id: the first answer again, nothing charged twice)
static func resend(s0: Dictionary) -> Dictionary:
	if (s0["q"] as Dictionary).is_empty():
		return _no(s0, X_PHASE)
	var r := _adopt(s0, L.request(s0["led"], s0["q"]))
	return r


## A request built before the last change, sent now under a new id: stale, nothing changes
static func send_stale(s0: Dictionary, act: String) -> Dictionary:
	var q := query(s0, act, "t21:old%d" % int(s0["n"]))
	q["ver"] = int(q["ver"]) - 1
	return _adopt(s0, L.request(s0["led"], q))


## Take the thing the landed hand showed
static func take(s0: Dictionary) -> Dictionary:
	var r := _adopt(s0, L.took(s0["led"]))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	var item := _last_item(s)
	(s["carried"] as Array).append(item)
	(s["steps"] as Array).append(_row("take", {"item": item}, s["led"]))
	(s["steps"] as Array)[-1]["item"] = item
	return _done(s, {"item": item})


## Done tidying: back on the page
static func tidy(s0: Dictionary) -> Dictionary:
	var r := _adopt(s0, L.tidied(s0["led"]))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	(s["steps"] as Array).append(_row("tidy", {}, s["led"]))
	return _done(s, r["res"])


## Drop a carried thing (tidying, back on the page or caught): nothing comes back
static func drop(s0: Dictionary, item: String) -> Dictionary:
	if not (s0["carried"] as Array).has(item):
		return _no(s0, L.X_BAD)
	var r := _adopt(s0, L.dropped(s0["led"], item))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	(s["carried"] as Array).erase(item)
	(s["dropped"] as Array).append(item)
	var row := _row("drop", {}, s["led"])
	row["item"] = item
	(s["steps"] as Array).append(row)
	return _done(s, {"item": item})


static func _last_item(s: Dictionary) -> String:
	for i in range((s["steps"] as Array).size() - 1, -1, -1):
		var row: Dictionary = s["steps"][i]
		if String(row["tag"]) == L.A_STEAL and String(row["outcome"]) == L.O_PICK:
			return String(row["item"])
	return ""


## After the slip: challenge the same enemy again (a new encounter: this time nothing stolen yet, the free escape is
## open; what was taken stays taken)
static func rechallenge(s0: Dictionary) -> Dictionary:
	var r := _adopt(s0, L.rechallenge(s0["led"]))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	s["phase"] = P_ENEMY
	(s["steps"] as Array).append(_row("rechallenge", {}, s["led"]))
	return _done(s, r["res"])


## A new trip: the ledger starts again at 3/3
static func new_trip(s0: Dictionary) -> Dictionary:
	var r := _adopt(s0, L.new_run(s0["led"], RUN + "b"))
	if not bool(r["ok"]):
		return r
	var s: Dictionary = r["state"]
	s["phase"] = P_OUT
	(s["steps"] as Array).append(_row("new_trip", {}, s["led"]))
	return _done(s, r["res"])


## Arm one failed write: the next change keeps the old ledger and pays nothing
static func fail_next(s0: Dictionary) -> Dictionary:
	var s := copy(s0)
	s["fail"] = true
	return _done(s)


## The trial state saved and read back: nothing changes
static func read_back(s0: Dictionary) -> Dictionary:
	var v: Variant = JSON.parse_string(JSON.stringify(s0))
	if not v is Dictionary:
		return _no(s0, L.X_BAD)
	var s := L._ints(v) as Dictionary
	return _done(s)


## Start again from the same first fight (never on the old ledger)
static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["sample"])))


static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if not SAMPLES.has(sample):
		return _no(s0, X_SAMPLE)
	return _done(fresh(sample))
#endregion


#region judging
## The encounter that counts: the one the slip closed, else the open one
static func _judged_enc(s: Dictionary) -> int:
	for row in s["steps"]:
		if String(row["tag"]) == L.A_SLIP and String(row["outcome"]) == L.O_STAY:
			return int(row["enc"])
	return int(L.enc(s["led"])["no"])


## Things taken in encounter [param no] and still carried, by hand order
static func held_from(s: Dictionary, no: int) -> Array:
	var out: Array = []
	for row in s["steps"]:
		if String(row["tag"]) == L.A_STEAL and String(row["outcome"]) == L.O_PICK and int(row["enc"]) == no:
			var it := String(row["item"])
			if (s["carried"] as Array).has(it) and not out.has(it):
				out.append(it)
	return out


static func left_how(s: Dictionary) -> String:
	for row in s["steps"]:
		if String(row["tag"]) in [L.A_SLIP, L.A_FREE, L.A_FIGHT] and int(row["enc"]) > 1:
			return String(row["tag"])
	if L.stage(s["led"]) == L.ST_FORCED:
		return L.ST_FORCED
	return ""


## {met, gap, held, how, left, cap, short (chances missing for the goal), goal}
static func judge(s: Dictionary) -> Dictionary:
	var lock: Dictionary = s.get("locked", {})
	var no := int(lock["enc"]) if not lock.is_empty() else _judged_enc(s)
	var held: Array = (lock["held"] as Array).duplicate() if not lock.is_empty() else held_from(s, no)
	var how := left_how(s)
	var c := Vector2i(int(lock["left"]), int(lock["cap"])) if not lock.is_empty() else chances(s)
	var gap := G_NONE
	if held.size() < 2:
		gap = G_ITEMS
	elif how == "" and c.x < int(L.COST[L.A_SLIP]):
		gap = G_SHORT
	elif how != L.A_SLIP:
		gap = G_LEAVE
	elif c.x < NEED_LEFT:
		gap = G_LEFT
	var short := 0
	if gap in [G_LEFT, G_SHORT]:
		short = NEED_LEFT - c.x if how == L.A_SLIP else NEED_LEFT + 1 - c.x
	return {"met": gap == G_NONE and has_goal(s), "gap": gap, "held": held, "how": how, "left": c.x, "cap": c.y,
		"short": short, "goal": has_goal(s), "enc": no}


## Hints: level 1 = the key condition, level 2 = the two things that change it (never picks for the player)
static func hint(s: Dictionary, level: int, lang: String = "zh") -> String:
	if level <= 0 or judge(s)["met"]:
		return ""
	if level == 1:
		return text("h_need", lang) % (2 + int(L.COST[L.A_SLIP]) + NEED_LEFT)
	return text("h_vars", lang)


## The gap line for the player (what is missing), "" when met or nothing tried yet
static func gap_text(s: Dictionary, lang: String = "zh") -> String:
	var j := judge(s)
	if not bool(j["goal"]):
		return text("no_goal", lang)
	match String(j["gap"]):
		G_ITEMS:
			return text("g_items", lang) % (j["held"] as Array).size()
		G_SHORT:
			return text("g_short", lang) % int(j["left"])
		G_LEAVE:
			var how := String(j["how"])
			return text("g_leave_" + how, lang) if how != "" else text("g_leave", lang)
		G_LEFT:
			return text("g_left", lang) % int(j["short"])
	return text("met", lang)
#endregion


#region plans (the comparison and the table)
const K_KEEP := "keep"
const K_OTHER := "other"
const K_SKIP := "skip"
const PLAN_OTHER := C.C_LIGHT

## Run one plan from the start of [param sample]: upgrade [param up] (keep / other / skip), rest or not, then the two
## hands with take and tidy, then the slip when it can be paid. Returns {before, after_two, after, how, met, state}
static func plan(sample: String, up: String, rested: bool) -> Dictionary:
	var s := fresh(sample)
	match up:
		K_KEEP:
			s = pick(s, C.C_KEEP)["state"] if offer(s).has(C.C_KEEP) else skip_up(s)["state"]
		K_OTHER:
			s = pick(s, PLAN_OTHER)["state"]
		_:
			s = skip_up(s)["state"]
	s = (rest(s) if rested else skip_rest(s))["state"]
	var before := chances(s)
	for _i in 2:
		if why_not(s, L.A_STEAL) != X_OK:
			break
		var r := confirm(s, L.A_STEAL)
		s = r["state"]
		if String(r["res"].get("outcome", "")) != L.O_PICK:
			break
		s = take(s)["state"]
		s = tidy(s)["state"]
	var two := chances(s)
	if why_not(s, L.A_SLIP) == X_OK:
		s = confirm(s, L.A_SLIP)["state"]
	var j := judge(s)
	return {"before": before, "after_two": two, "after": chances(s), "how": String(j["how"]), "met": bool(j["met"]),
		"gap": String(j["gap"]), "gap_text": gap_text(s), "held": j["held"], "state": s}


## The four rows of the card's table for [param sample]
static func table(sample: String = S_BASE) -> Array:
	var out: Array = []
	for row in [[K_OTHER, false], [K_OTHER, true], [K_KEEP, false], [K_KEEP, true]]:
		var p := plan(sample, String(row[0]), bool(row[1]))
		p.erase("state")
		p["up"] = row[0]
		p["rest"] = row[1]
		out.append(p)
	return out


## The comparison for the player's run: the same first fight with another card and the rest, step for step
static func compare(s: Dictionary) -> Dictionary:
	var base := plan(String(s["sample"]), K_OTHER, true)
	var mine := judge(s)
	var b: Dictionary = base["state"]
	return {"base": {"before": base["before"], "after_two": base["after_two"], "after": base["after"],
		"how": base["how"], "met": base["met"], "steps": (b["steps"] as Array).duplicate(true)},
		"mine": {"left": mine["left"], "cap": mine["cap"], "how": mine["how"], "met": mine["met"],
			"steps": (s["steps"] as Array).duplicate(true)}}
#endregion


#region text
const TEXT := {
	"zh": {
		"goal": "同一次遭遇里拿到两件不同的东西，付费溜走后还剩至少 1 次机会",
		"no_goal": "仅演练，不设目标",
		"practice": "演练：每一手都按成功处理，不掷概率",
		"met": "达成：两件都在身上，溜走后还剩机会",
		"g_items": "这次遭遇只带走了 %d 件，要两件不同的",
		"g_short": "两件都在，可余量只剩 %d，付不起溜走",
		"g_leave": "还没离开：要付费溜走",
		"g_leave_free": "免费逃开不算溜走",
		"g_leave_fight": "迎战不算溜走",
		"g_leave_forced": "失手被抓，只能迎战",
		"g_left": "溜走后没有剩余，还差 %d 次",
		"h_need": "到第二个敌人前要有 %d 次：两手各 1 次，溜走 1 次，再留 1 次",
		"h_vars": "留一手：上限和余量各加 1。休息：补 1 次，但不超过上限，满了不存",
		"phase": "先完成上一步", "sample": "没有这个样本", "write": "没有存上，什么也没扣，可以再试",
	},
	"en": {
		"goal": "Take two different things in one encounter, slip away paid, and keep at least 1 chance",
		"no_goal": "Practice only, no goal",
		"practice": "Practice: every hand lands, nothing is rolled",
		"met": "Done: both things carried, a chance left after the slip",
		"g_items": "Only %d thing taken this encounter; two different ones are needed",
		"g_short": "Both things carried, but only %d chance left: the slip cannot be paid",
		"g_leave": "Not left yet: slip away (paid)",
		"g_leave_free": "The free escape is not the slip",
		"g_leave_fight": "Fighting is not the slip",
		"g_leave_forced": "Caught: only a fight is left",
		"g_left": "Nothing left after the slip: %d short",
		"h_need": "Before the second foe you need %d: 1 per hand, 1 for the slip, 1 to keep",
		"h_vars": "Keep One Back: cap and chances +1 each. Rest: 1 back, never above the cap, nothing kept when full",
		"phase": "Finish the step before", "sample": "No such sample", "write": "Not saved; nothing spent; try again",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

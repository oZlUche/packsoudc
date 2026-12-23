## P07-T27 A1: a challenge on L2-15's theft pool, "the fewest Case the Mark for a 90% second hand". On one enemy the
## first thing is taken; the player is about to steal again. Goal: the second hand's rate at least 90% with the fewest
## copies of Case the Mark. Insight on the target is a constructed pre-fight condition: it comes with the sample and
## cannot be switched in the fight. The player picks 0..3 copies on the opening copy; the first hand goes through the
## real flow (100%) and the player picks one thing; the second hand shows its rate first and rolls only on the
## confirm. Neither the seed, the unrevealed things nor the next roll is shown.
##
## E1 of [method P07TheftPoolPractice.open] (its loot copy, batch and seed), 3 chances, no Eye for Loot, no mark.
## Rates and rolls are [method P07TheftPoolHand.request] / [method P07TheftPoolHand.pick] receipts on a copy of the
## locked pool; [method P07TheftPoolHand.snapshot] / [method P07TheftPoolHand.pct] give the quote. The plain start and
## the chosen one share the batch, the seed and the first thing. Every change of copies replays from the start.
##
## Judged on the confirmed second hand's receipt: its rate (at least 90), the copies spent (the fewest that reach 90 by
## the same rates) and whether insight was there; the steal's success is listed apart (a miss still pays 1 and does
## not change the rate goal). Nothing is met before the second hand is confirmed.
##
## A state: {"v", "sample", "insight", "case", "pool" (L2-15 pool state), "left", "enc", "phase", "q" (the last
## request sent), "receipts", "picked", "log"}. Every operation answers {"ok", "why", "state", "res"} and never
## changes the state it was given.
class_name P07TrialCasework
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")

const V := 1
const ENEMY := "E1"
const OTHER := "E2"
const LEFT := 3
const MAX_CASE := 3
const GOAL := 90

#region samples
const S_INSIGHT := "insight"    # the trial: the target has insight
const S_PLAIN := "plain"        # contrast: no insight (85% at most), no goal
## A2: local seeds whose second-hand roll is 89 / 90 / 94 / 95 (the target has insight)
const S_R89 := "r89"
const S_R90 := "r90"
const S_R94 := "r94"
const S_R95 := "r95"
const ROLL_SAMPLES := {S_R89: 89, S_R90: 90, S_R94: 94, S_R95: 95}
const ORDER: Array[String] = [S_INSIGHT, S_PLAIN, S_R89, S_R90, S_R94, S_R95]
const GOAL_SAMPLES: Array[String] = [S_INSIGHT, S_R89, S_R90, S_R94, S_R95]
## Local seeds are searched from here, at most this many
const SEED_FROM := 20261227
const SEED_TRIES := 20000
#endregion

const P_CONFIG := "config"   # choosing copies (nothing sent)
const P_FIRST := "first"     # the first hand landed: pick a thing
const P_QUOTE := "quote"     # the second hand's rate is shown; confirm to roll
const P_PICK2 := "pick2"     # the second hand landed: pick a thing
const P_DONE := "done"       # the second hand is settled (picked or missed)

const X_OK := ""
const X_PHASE := "phase"
const X_SAMPLE := "sample"
const X_CASE := "case"
const X_WRITE := "write"

const G_NONE := ""
const G_UNTRIED := "untried"   # the second hand is not confirmed
const G_SHORT := "short"       # below 90
const G_SPENT := "spent"       # reached, with more copies than needed
const HINT_MAX := 2


#region samples and seeds
static func entries() -> Array:
	return P07TheftPoolPractice.entries_of(ENEMY)


static func base_seed() -> int:
	return P07TheftPoolPractice.find_seed(ENEMY)


## The first local seed from [constant SEED_FROM] whose second-hand roll on E1's batch is [param roll] (-1 = none
## within [constant SEED_TRIES])
static func seed_for_roll(roll: int) -> int:
	var es := entries()
	for i in SEED_TRIES:
		var sd := SEED_FROM + i
		if H.roll_of(P.lock(P07TheftPoolPractice.enemy_key(ENEMY), P07TheftPoolPractice.batch_of(ENEMY), es, sd), 2) == roll:
			return sd
	return -1


static func sample_seed(sample: String) -> int:
	if ROLL_SAMPLES.has(sample):
		return seed_for_roll(int(ROLL_SAMPLES[sample]))
	return base_seed()


## A pool key's item name (in [param lang])
static func item_name(s: Dictionary, k: String, lang: String = "zh") -> String:
	var e := P.entry(pool_of(s), k)
	var d := P07TheftPoolPractice.item_def(String(e.get("id", ""))) if not e.is_empty() else null
	return Names.of(d, lang) if d != null else k


static func has_goal(sample: String) -> bool:
	return GOAL_SAMPLES.has(sample)


static func insight_of(sample: String) -> bool:
	return sample != S_PLAIN
#endregion


#region state
static func fresh(sample: String = S_INSIGHT, copies: int = 0, sd: int = -2) -> Dictionary:
	var at := sample if sample in ORDER else S_INSIGHT
	var seed_used := sd if sd != -2 else sample_seed(at)
	var pool := P.lock(P07TheftPoolPractice.enemy_key(ENEMY), P07TheftPoolPractice.batch_of(ENEMY), entries(), maxi(seed_used, 0))
	return {"v": V, "sample": at, "seed": seed_used, "insight": insight_of(at), "case": clampi(copies, 0, MAX_CASE),
		"pool": pool, "others": {}, "facing": ENEMY, "left": LEFT, "enc": 1, "phase": P_CONFIG, "q": {}, "receipts": [],
		"picked": [], "fail": false, "n": 0, "log": []}


static func copy(s: Dictionary) -> Dictionary:
	return s.duplicate(true)


static func _done(s: Dictionary, res: Dictionary = {}) -> Dictionary:
	return {"ok": true, "why": X_OK, "state": s, "res": res}


static func _no(s: Dictionary, why: String, res: Dictionary = {}) -> Dictionary:
	return {"ok": false, "why": why, "state": s, "res": res}


static func pool_of(s: Dictionary) -> Dictionary:
	return s["pool"] if String(s["facing"]) == ENEMY else s["others"][String(s["facing"])]


## The rate the next hand would have now (L2-15's own pct with the chosen copies and insight)
static func quote(s: Dictionary) -> int:
	return int(H.snapshot(pool_of(s), int(s["case"]), bool(s["insight"]))["next_pct"])


## The fewest copies whose second-hand rate reaches [param goal] with [param insight] (-1 = none of 0..3)
static func fewest(insight: bool, goal: int = GOAL) -> int:
	for n in MAX_CASE + 1:
		if H.pct(2, n, insight) >= goal:
			return n
	return -1
#endregion


#region actions
## Choose [param n] copies: only before the first hand; the start is replayed
static func set_case(s0: Dictionary, n: int) -> Dictionary:
	if n < 0 or n > MAX_CASE:
		return _no(s0, X_CASE)
	if String(s0["phase"]) != P_CONFIG:
		return _no(s0, X_PHASE)
	return _done(fresh(String(s0["sample"]), n, int(s0["seed"])))


## Send the next hand on the enemy faced (the first hand right away; the second only from its quote)
static func steal(s0: Dictionary, req: String = "") -> Dictionary:
	var ph := String(s0["phase"])
	if String(s0["facing"]) == ENEMY and not ph in [P_CONFIG, P_QUOTE, P_DONE]:
		return _no(s0, H.X_BUSY)
	var pool := pool_of(s0)
	var q := {"req": req if req != "" else "t27:%s:%d" % [String(s0["facing"]), H.next_hand(pool)], "enc": int(s0["enc"]),
		"hand": H.next_hand(pool), "left": int(s0["left"]), "eye": false, "case": int(s0["case"]), "insight": bool(s0["insight"])}
	return send(s0, q)


## Send [param q] as given (a resend, a stale hand)
static func send(s0: Dictionary, q: Dictionary) -> Dictionary:
	var r := H.request(pool_of(s0), q)
	var res: Dictionary = r["res"]
	if bool(s0["fail"]) and bool(r["ok"]) and not bool(res.get("replay", false)):
		var kept := copy(s0)
		kept["fail"] = false
		return _no(kept, X_WRITE)
	var s := copy(s0)
	if String(r["why"]) == H.X_EMPTY or bool(r["ok"]):
		_set_pool(s, r["state"])
	if not bool(r["ok"]) or bool(res.get("replay", false)):
		return {"ok": bool(r["ok"]), "why": String(r["why"]), "state": s, "res": res}
	s["left"] = int(s["left"]) - int(res.get("pay", 1))
	s["q"] = q.duplicate()
	var rec := {"enemy": String(s["facing"]), "hand": int(res["hand"]), "pct": int(res["pct"]), "hit": bool(res["hit"]),
		"pay": int(res.get("pay", 1)), "left": int(s["left"]), "req": String(q["req"]), "case": int(q["case"]),
		"insight": bool(q["insight"])}
	(s["receipts"] as Array).append(rec)
	if String(s["facing"]) == ENEMY:
		match int(res["hand"]):
			1:
				s["phase"] = P_FIRST
			2:
				s["phase"] = P_PICK2 if bool(res["hit"]) else P_DONE
			_:
				s["phase"] = P_PICK2 if bool(res["hit"]) else P_DONE
	return _done(s, rec)


## The offered things of the open hand (what the player may pick)
static func offer(s: Dictionary) -> Array:
	var pool := pool_of(s)
	var h := H.open_hand(pool)
	return (H.hand_rec(pool, h).get("offer", []) as Array).duplicate() if h > 0 else []


static func pick(s0: Dictionary, k: String) -> Dictionary:
	var pool := pool_of(s0)
	var h := H.open_hand(pool)
	if h == 0:
		h = int(pool["hand"])
	var r := H.pick(pool, h, k)
	if not bool(r["ok"]):
		return _no(s0, String(r["why"]), r["res"])
	if bool((r["res"] as Dictionary).get("replay", false)):
		return _done(s0, r["res"])
	var s := copy(s0)
	_set_pool(s, r["state"])
	(s["picked"] as Array).append([String(s["facing"]), h, k])
	if String(s["facing"]) == ENEMY:
		s["phase"] = P_QUOTE if h == 1 else P_DONE
	return _done(s, r["res"])


## The last request sent once more: the first answer, no second charge, no new roll
static func resend(s0: Dictionary) -> Dictionary:
	if (s0["q"] as Dictionary).is_empty():
		return _no(s0, X_PHASE)
	return send(s0, s0["q"])


## A hand built for the order before the last one (stale)
static func send_stale(s0: Dictionary) -> Dictionary:
	var pool := pool_of(s0)
	var q := {"req": "t27:old:%d" % int(s0["n"]), "enc": int(s0["enc"]), "hand": int(pool["hand"]), "left": int(s0["left"]),
		"eye": false, "case": int(s0["case"]), "insight": bool(s0["insight"])}
	return send(s0, q)


static func _set_pool(s: Dictionary, pool: Dictionary) -> void:
	if String(s["facing"]) == ENEMY:
		s["pool"] = pool
	else:
		s["others"][String(s["facing"])] = pool


## Face another enemy of the practice (its own pool from hand 1) or come back to E1 (its hand order goes on)
static func face(s0: Dictionary, which: String) -> Dictionary:
	if not which in P07TheftPoolPractice.ENEMIES:
		return _no(s0, X_SAMPLE)
	if H.open_hand(pool_of(s0)) > 0:
		return _no(s0, H.X_BUSY)
	var s := copy(s0)
	if which != ENEMY and not (s["others"] as Dictionary).has(which):
		s["others"][which] = P.lock(P07TheftPoolPractice.enemy_key(which), P07TheftPoolPractice.batch_of(which),
			P07TheftPoolPractice.entries_of(which), P07TheftPoolPractice.find_seed(which))
	s["facing"] = which
	s["enc"] = int(s["enc"]) + 1
	return _done(s, {"facing": which, "next_hand": H.next_hand(pool_of(s))})


static func fail_next(s0: Dictionary) -> Dictionary:
	var s := copy(s0)
	s["fail"] = true
	return _done(s)


## Saved and read back (the pool through L2-15's own text form): nothing changes
static func read_back(s0: Dictionary) -> Dictionary:
	var s := copy(s0)
	s["pool"] = P.read_back(s0["pool"])
	for k in s0["others"]:
		s["others"][k] = P.read_back(s0["others"][k])
	var v: Variant = JSON.parse_string(JSON.stringify({"q": s["q"], "receipts": s["receipts"], "picked": s["picked"]}))
	for k in ["q", "receipts", "picked"]:
		s[k] = _nums(v[k])
	return _done(s)


## JSON gives every number back as a float: all numbers here are whole
static func _nums(v: Variant) -> Variant:
	if v is float:
		return int(v)
	if v is Array:
		var a: Array = []
		for x in v:
			a.append(_nums(x))
		return a
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = _nums(v[k])
		return d
	return v


## Start again with the same copies (no first success carried over)
static func reset(s0: Dictionary) -> Dictionary:
	return _done(fresh(String(s0["sample"]), int(s0["case"]), int(s0["seed"])))


static func switch(s0: Dictionary, sample: String) -> Dictionary:
	if not sample in ORDER:
		return _no(s0, X_SAMPLE)
	return _done(fresh(sample, int(s0["case"])))
#endregion


#region judging
## The confirmed second hand on E1 ({} = none)
static func second(s: Dictionary) -> Dictionary:
	for r in s["receipts"]:
		if String(r["enemy"]) == ENEMY and int(r["hand"]) == 2:
			return r
	return {}


## {met, gap, pct, case, need, short, over, hit, goal}
static func judge(s: Dictionary) -> Dictionary:
	var r := second(s)
	var ins := bool(s["insight"])
	var need := fewest(ins)
	var out := {"met": false, "gap": G_UNTRIED, "pct": -1, "case": int(s["case"]), "need": need, "short": 0, "over": 0,
		"hit": false, "goal": has_goal(String(s["sample"]))}
	if r.is_empty():
		return out
	out["pct"] = int(r["pct"])
	out["case"] = int(r["case"])
	out["hit"] = bool(r["hit"])
	if int(r["pct"]) < GOAL:
		out["gap"] = G_SHORT
		out["short"] = GOAL - int(r["pct"])
	elif need >= 0 and int(r["case"]) > need:
		out["gap"] = G_SPENT
		out["over"] = int(r["case"]) - need
	else:
		out["gap"] = G_NONE
	out["met"] = out["gap"] == G_NONE and bool(out["goal"])
	return out


static func gap_text(s: Dictionary, lang: String = "zh") -> String:
	var j := judge(s)
	if not bool(j["goal"]):
		return text("no_goal", lang)
	match String(j["gap"]):
		G_UNTRIED:
			return text("untried", lang)
		G_SHORT:
			return text("g_short", lang) % [int(j["pct"]), int(j["short"])]
		G_SPENT:
			return text("g_spent", lang) % [int(j["pct"]), int(j["over"])]
	return text("met", lang) % [int(j["pct"]), int(j["case"])]


## The steal's own outcome, apart from the goal
static func hit_text(s: Dictionary, lang: String = "zh") -> String:
	var r := second(s)
	if r.is_empty():
		return ""
	return text("hit" if bool(r["hit"]) else "miss", lang)


## Level 1: how far off (points short / copies spent); level 2: each copy's bonus and the cap
static func hint(s: Dictionary, level: int, lang: String = "zh") -> String:
	var j := judge(s)
	if level <= 0 or bool(j["met"]) or not bool(j["goal"]):
		return ""
	if level == 1:
		match String(j["gap"]):
			G_SHORT:
				return text("h_short", lang) % [int(j["short"]), GOAL]
			G_SPENT:
				return text("h_spent", lang) % int(j["over"])
		return text("h_untried", lang)
	return text("h_step", lang) % [H.base_pct(2), H.CASE_STEP_INSIGHT, H.CASE_STEP, H.CASE_CAP]


## The plain start (0 copies) beside the chosen copies: same batch, seed and first thing. {plain, chosen} of [method plan]
## rows; the chosen row is the state's own receipts (empty before its second hand)
static func compare(s: Dictionary) -> Dictionary:
	var base := plan(String(s["sample"]), 0)
	base.erase("state")
	var r := second(s)
	var first: Array = (s["picked"] as Array).filter(func(x): return String(x[0]) == ENEMY and int(x[1]) == 1)
	var mine := {"case": int(s["case"]), "quote": H.pct(2, int(s["case"]), bool(s["insight"])), "pct": int(r.get("pct", -1)),
		"hit": bool(r.get("hit", false)), "done": not r.is_empty(), "first": String(first[0][2]) if not first.is_empty() else ""}
	return {"plain": base, "chosen": mine}
#endregion


#region the plans (the table)
## Run [param n] copies on [param sample] from the start: first hand, pick the first offered thing, the second hand
## confirmed, pick when it lands. Returns {case, quote, pct, hit, left, gap, met, first}
static func plan(sample: String, n: int) -> Dictionary:
	var s := fresh(sample, n)
	s = steal(s)["state"]
	var first := String(offer(s)[0]) if not offer(s).is_empty() else ""
	s = pick(s, first)["state"]
	var q := quote(s)
	s = steal(s)["state"]
	if String(s["phase"]) == P_PICK2:
		s = pick(s, String(offer(s)[0]))["state"]
	var j := judge(s)
	return {"case": n, "quote": q, "pct": int(j["pct"]), "hit": bool(j["hit"]), "left": int(s["left"]), "gap": String(j["gap"]),
		"met": bool(j["met"]), "first": first, "state": s}


static func table(sample: String) -> Array:
	var out: Array = []
	for n in MAX_CASE + 1:
		var p := plan(sample, n)
		p.erase("state")
		out.append(p)
	return out
#endregion


#region text
const TEXT := {
	"zh": {
		"goal": "第二手成功率至少 90%，踩点用得最少",
		"no_goal": "对照：没有洞察，最多 85%，不设目标",
		"untried": "第二手还没确认",
		"met": "达成：第二手 %d%%，只用 %d 份踩点",
		"g_short": "第二手 %d%%，还差 %d 个百分点",
		"g_spent": "第二手 %d%% 够了，但多花了 %d 份踩点",
		"hit": "这一手偷到了", "miss": "这一手失手了，照扣 1 次",
		"h_short": "第二手还差 %d 个百分点才到 %d%%",
		"h_spent": "少带 %d 份踩点也够",
		"h_untried": "先把第二手偷出去，再看差多少",
		"h_step": "第二手本是 %d%%；有洞察时每份踩点 +%d，没洞察 +%d，最高 %d%%",
		"phase": "先完成上一步", "case": "踩点只能选 0～3 份", "sample": "没有这个样本", "write": "没有存上，什么也没扣，可以再试",
	},
	"en": {
		"goal": "Second hand at least 90%, with the fewest Case the Mark",
		"no_goal": "Contrast: no insight, 85% at most, no goal",
		"untried": "Second hand not confirmed yet",
		"met": "Done: second hand %d%% with only %d Case the Mark",
		"g_short": "Second hand %d%%, %d points short",
		"g_spent": "Second hand %d%% is enough, but %d Case the Mark more than needed",
		"hit": "This hand landed", "miss": "This hand missed; 1 chance spent anyway",
		"h_short": "The second hand is %d points short of %d%%",
		"h_spent": "%d Case the Mark fewer would do",
		"h_untried": "Send the second hand first, then see how far off it is",
		"h_step": "The second hand is %d%%; each Case the Mark adds +%d with insight, +%d without, %d%% at most",
		"phase": "Finish the step before", "case": "0 to 3 copies only", "sample": "No such sample", "write": "Not saved; nothing spent; try again",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, (TEXT["zh"] as Dictionary).get(key, key)))
#endregion

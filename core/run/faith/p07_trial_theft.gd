## P07-T19 trial "take two, leave the salve for after the fight": one sample enemy of the L2-15 theft pool practice
## ([P07TheftPoolPractice], an isolated copy), Eye for Loot on, no Case the Mark / insight / mark, 3 shared chances.
## The player steals hand by hand, picks, may drop, and ends with a simulated win (the copy's own settle).
## The judge reads only what happened (hands, picks, drops, the win's loot), by full instance key:
## - the same batch; exactly [constant NEED_PAID] paid steals, every one landed and kept one item ([constant NEED_KEPT]
##   different instances kept); the salve ([constant TARGET_ID]) never taken and in the win's loot; nothing both taken and won
## - the original batch = kept + dropped + won, the three disjoint; the paid count agrees with the chances spent and the
##   hand log; any record missing or out of line: no success
## Nothing outside the copy changes: no real progress, reward, save, uid or global random draw.
class_name P07TrialTheft
extends RefCounted

const P := preload("res://core/run/faith/p07_theft_pool.gd")
const H := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const R := preload("res://core/run/faith/p07_theft_pool_practice.gd")

const TARGET_ID := "salve"
const NEED_PAID := 2
const NEED_KEPT := 2
const START_LEFT := 3
const SAMPLES: Array[String] = ["E1", "E2", "E3"]

## Gaps the judge can report (first-level hint groups: chances / kept / where the salve went)
const G_SETTLE := "settle"
const G_RECORD := "record"
const G_PAID := "paid"
const G_MISS := "miss"
const G_KEPT := "kept"
const G_TARGET := "target"
const G_NO_TARGET := "no_target"
const G_OVERLAP := "overlap"
const HINT_GROUP := {G_PAID: "chances", G_MISS: "chances", G_KEPT: "kept", G_TARGET: "where", G_NO_TARGET: "where",
	G_OVERLAP: "where", G_RECORD: "record", G_SETTLE: "settle"}

## Where an item of the original batch ended up
const D_KEPT := "kept"
const D_DROPPED := "dropped"
const D_WON := "won"

const X_SETTLED := "settled"
const X_NOT_SETTLED := "not_settled"
const X_SAMPLE := "sample"

## The sample seeds, found once (the same as [method P07TheftPoolPractice.open] finds)
static var _seeds: Dictionary = {}

var practice: P07TheftPoolPractice = null
var enemy := "E1"
var eye := true
var start_left := START_LEFT
var tries := 0
var verdict: Dictionary = {}
var hint_level := 0


## A fresh trial on [param which]. [param opts]: `eye` (default on), `left` (default 3) for the boundary checks
static func open(which: String = "E1", opts: Dictionary = {}) -> P07TrialTheft:
	var t := P07TrialTheft.new()
	t.eye = bool(opts.get("eye", true))
	t.start_left = int(opts.get("left", START_LEFT))
	t._build(which)
	return t


func _build(which: String) -> void:
	enemy = which
	if _seeds.is_empty():
		for w in R.ENEMIES:
			_seeds[w] = R.find_seed(w)
	practice = R.new()
	practice.seeds = _seeds.duplicate()
	practice.eye = eye
	practice.left = start_left
	practice.face(which)
	verdict = {}
	hint_level = 0


func settled() -> bool:
	return not verdict.is_empty()


func pool() -> Dictionary:
	return practice.cur()


func batch() -> String:
	return R.batch_of(enemy)


func key_of(uid: int) -> String:
	return P.key_of(batch(), uid)


func _no(why: String) -> Dictionary:
	return {"ok": false, "why": why, "res": {}}


#region actions
func steal() -> Dictionary:
	return _no(X_SETTLED) if settled() else practice.steal()


## The last request sent again: the first answer back, nothing paid
func resend() -> Dictionary:
	return _no(X_SETTLED) if settled() else practice.resend_same()


## Pick [param k] in the open hand; on a hand already picked: the same item gives its answer back, another is refused
func pick(k: String) -> Dictionary:
	return _no(X_SETTLED) if settled() else practice.pick(k)


## Drop a kept item: it does not go back to the pool
func drop(k: String) -> Dictionary:
	if settled():
		return _no(X_SETTLED)
	var r := P.drop(pool(), k)
	if bool(r["ok"]):
		practice.pools[enemy] = r["state"]
		practice._note(["drop", int(practice.enc["no"]), k])
	return r


## Simulate the win on the copy and judge. Refused while a hand waits for its pick
func finish() -> Dictionary:
	if settled():
		return _no(X_SETTLED)
	var r := practice.win()
	if not bool(r["ok"]):
		return r
	verdict = judge()
	return {"ok": true, "why": "", "res": verdict}


## Same conditions again: the whole copy is rebuilt (the same seed gives the same hands, so a bad roll is not rerolled)
func retry() -> void:
	tries += 1
	_build(enemy)


func switch_to(which: String) -> Dictionary:
	if not which in SAMPLES:
		return _no(X_SAMPLE)
	tries = 0
	_build(which)
	return {"ok": true, "why": "", "res": {}}


func next_hint() -> int:
	if settled() and not bool(verdict["ok"]):
		hint_level = mini(2, hint_level + 1)
	return hint_level
#endregion


#region reads for the page (nothing unrevealed)
## The hand waiting for its pick and its offer ([] when none)
func offer() -> Array:
	var h := H.open_hand(pool())
	return (H.hand_rec(pool(), h)["offer"] as Array).duplicate() if h > 0 else []


func kept() -> Array:
	var out: Array = []
	for raw in pool()["taken"]:
		var k := String((raw as Dictionary)["key"])
		if not k in (pool()["dropped"] as Array):
			out.append(k)
	return out


func dropped() -> Array:
	return (pool()["dropped"] as Array).duplicate()


## Hands played so far: [{hand, hit, offer, pick}] (offers are what the player saw)
func hands() -> Array:
	var out: Array = []
	for i in range(1, int(pool()["hand"]) + 1):
		var rec := H.hand_rec(pool(), i)
		out.append({"hand": i, "hit": bool(rec["hit"]), "offer": (rec["offer"] as Array).duplicate(), "pick": String(rec["pick"])})
	return out


func forced() -> bool:
	return practice.stage() == "forced"


func entry(k: String) -> Dictionary:
	return P.entry(pool(), k)
#endregion


#region judge
## Judge what happened. Before the win: not settled
func judge() -> Dictionary:
	var s := pool()
	var gaps: Array = []
	if practice.stage() != "won":
		return {"ok": false, "gaps": [G_SETTLE], "rows": [], "paid": 0, "kept": 0, "dropped": 0, "won": 0}
	var original: Array = (s["order"] as Array).duplicate()
	var won: Array = []
	for row in practice.won_loot:
		won.append(String((row as Dictionary)["key"]))
	var taken: Array = []
	for raw in s["taken"]:
		taken.append(String((raw as Dictionary)["key"]))
	var drops: Array = (s["dropped"] as Array).duplicate()
	var keep: Array = taken.filter(func(k): return not k in drops)
	# records: one batch, every key from it, the three groups disjoint and together the original batch
	var ok_rec := String(s["batch"]) == batch() and String(s["enemy"]) == R.enemy_key(enemy)
	var seen := {}
	for k in keep + drops + won:
		if seen.has(k) or not String(k).begins_with(batch() + "#"):
			ok_rec = false
		seen[k] = true
	for k in drops:
		ok_rec = ok_rec and k in taken
	var all_in := seen.size() == original.size()
	for k in original:
		all_in = all_in and seen.has(k)
	ok_rec = ok_rec and all_in
	var paid := int(s["hand"])
	var steals := practice.log_lines.filter(func(l): return String((l as Array)[0]) == "steal").size()
	ok_rec = ok_rec and paid == steals and start_left - practice.left == paid
	for h in range(1, paid + 1):
		var rec := H.hand_rec(s, h)
		ok_rec = ok_rec and not rec.is_empty() and int(rec["hand"]) == h
	if not ok_rec:
		gaps.append(G_RECORD)
	if paid != NEED_PAID:
		gaps.append(G_PAID)
	var landed := 0
	for h in range(1, paid + 1):
		var rec := H.hand_rec(s, h)
		if not rec.is_empty() and bool(rec["hit"]) and String(rec["pick"]) != "":
			landed += 1
	if landed < paid:
		gaps.append(G_MISS)
	if keep.size() != NEED_KEPT:
		gaps.append(G_KEPT)
	var targets: Array = original.filter(func(k): return String(P.entry(s, k)["id"]) == TARGET_ID)
	if targets.is_empty():
		gaps.append(G_NO_TARGET)
	elif targets.any(func(k): return k in taken) or not targets.any(func(k): return k in won):
		gaps.append(G_TARGET)
	if taken.any(func(k): return k in won):
		gaps.append(G_OVERLAP)
	return {"ok": gaps.is_empty(), "gaps": gaps, "rows": rows(), "paid": paid, "kept": keep.size(), "dropped": drops.size(),
		"won": won.size(), "left": practice.left}


## After the win: every item of the original batch, in batch order, with where it went and what it cost
func rows() -> Array:
	var s := pool()
	var out: Array = []
	var won: Array = practice.won_loot.map(func(row): return String((row as Dictionary)["key"]))
	for raw in s["order"]:
		var k := String(raw)
		var e := P.entry(s, k)
		var row := {"key": k, "id": String(e["id"]), "uid": int(e["uid"]), "dest": "", "hand": 0, "cost": 0, "seen": [], "out": String(e["why"])}
		for t in s["taken"]:
			if String((t as Dictionary)["key"]) == k:
				row["hand"] = int((t as Dictionary)["hand"])
				row["cost"] = 1
		if row["hand"] > 0:
			row["dest"] = D_DROPPED if k in (s["dropped"] as Array) else D_KEPT
		elif k in won:
			row["dest"] = D_WON
		for h in range(1, int(s["hand"]) + 1):
			var rec := H.hand_rec(s, h)
			if k in (rec["offer"] as Array) and String(rec["pick"]) != k:
				(row["seen"] as Array).append(h)
		out.append(row)
	return out


## First-level hint groups for the gaps, in order, once each
static func hint_groups(v: Dictionary) -> Array:
	var out: Array = []
	for g in v.get("gaps", []):
		var grp := String(HINT_GROUP.get(String(g), "record"))
		if not grp in out:
			out.append(grp)
	return out
#endregion


#region A1 tables
## Run [param steps] on a fresh trial: ["steal"], ["resend"], ["pick", uid], ["drop", uid], ["finish"]
static func route(which: String, steps: Array, opts: Dictionary = {}) -> P07TrialTheft:
	var t := open(which, opts)
	for raw in steps:
		var st := raw as Array
		match String(st[0]):
			"steal":
				t.steal()
			"resend":
				t.resend()
			"pick":
				t.pick(t.key_of(int(st[1])))
			"drop":
				t.drop(t.key_of(int(st[1])))
			"finish":
				t.finish()
	return t


## Every legal two-hand branch with Eye for Loot on the sample's seed: pick each offered item in hand 1, steal, pick
## each offered item in hand 2, win. Only offers that actually come up are listed
static func branches(which: String = "E1") -> Array:
	var out: Array = []
	var first := route(which, [["steal"]])
	if first.offer().is_empty():
		return out
	for a in first.offer():
		var ua := int(first.entry(String(a))["uid"])
		var second := route(which, [["steal"], ["pick", ua], ["steal"]])
		var hit2 := not second.offer().is_empty()
		var picks: Array = second.offer() if hit2 else [""]
		for b in picks:
			var steps: Array = [["steal"], ["pick", ua], ["steal"]]
			var ub := 0
			if hit2:
				ub = int(second.entry(String(b))["uid"])
				steps.append(["pick", ub])
			steps.append(["finish"])
			var t := route(which, steps)
			out.append({"picks": [ua, ub], "offers": [first.offer().map(func(k): return int(first.entry(String(k))["uid"])),
				second.offer().map(func(k): return int(second.entry(String(k))["uid"]))], "hit2": hit2, "left": t.practice.left,
				"won": t.practice.won_loot.map(func(r): return int((r as Dictionary)["uid"])), "ok": bool(t.verdict.get("ok", false)),
				"gaps": t.verdict.get("gaps", [])})
	return out
#endregion


#region text
const TEXT := {
	"title": {"zh": "试偷：拿走两件，把伤药留到战后", "en": "Trial: take two, leave the salve for after the fight"},
	"goal": {"zh": "用两次机会，保留两件不同的战前所得，让伤药出现在战后战利品中", "en": "Use two chances to keep two different pre-fight takes, and let the salve show up in the loot after the fight"},
	"pass": {"zh": "达成", "en": "Done"},
	"fail": {"zh": "未达成", "en": "Not yet"},
	"d_kept": {"zh": "战前拿走并保留（第 %d 手）", "en": "Taken before the fight, kept (steal %d)"},
	"d_dropped": {"zh": "战前拿走后丢掉（第 %d 手），不回池", "en": "Taken before the fight, then dropped (steal %d); not back in the pool"},
	"d_won": {"zh": "战后战利品", "en": "Loot after the fight"},
	"seen": {"zh": "第 %s 手给过，没拿", "en": "Shown in steal %s, not taken"},
	"cost": {"zh": "花 1 次机会", "en": "1 chance"},
	"never": {"zh": "不进偷取池，照原样结算", "en": "Never in the theft pool; settles as usual"},
	"sum": {"zh": "共花 %d 次机会，剩 %d 次；保留 %d 件，丢掉 %d 件，战后 %d 件", "en": "Chances spent: %d, left: %d; kept: %d, dropped: %d, after the fight: %d"},
	"h_chances": {"zh": "差在机会：这次花了 %d 次，每次都要偷到并留下一件，恰好 2 次", "en": "Chances: %d spent here; it takes exactly 2, each one landing and keeping an item"},
	"h_kept": {"zh": "差在保留件数：留下 %d 件，要 2 件不同的", "en": "Kept items: %d kept; it takes 2 different ones"},
	"h_where": {"zh": "差在伤药的去向：它要留在战后战利品里，不能在战前拿走", "en": "Where the salve went: it has to stay for the loot after the fight, not be taken before it"},
	"h_record": {"zh": "记录对不上，这次不算", "en": "The records do not add up; this one does not count"},
	"h_settle": {"zh": "还没模拟获胜", "en": "The win is not simulated yet"},
	"h2_same": {"zh": "同名的东西按各自编号算：两把短剑是两件不同的所得", "en": "Items with the same name count by their own number: two shortswords are two different takes"},
	"h2_seen": {"zh": "给过却没拿的那件还留在池里，之后可能再给，打赢后也还在", "en": "An item shown but not taken stays in the pool: it can be shown again and is still there after the win"},
	"h2_drop": {"zh": "拿到后丢掉的不回池：机会已花，战后也没有它", "en": "An item dropped after taking does not go back: the chance is spent and it is not in the loot either"},
	"x_settled": {"zh": "已经结算，重试或换样本再来", "en": "Already settled: retry or switch the sample"},
	"x_sample": {"zh": "没有这个样本", "en": "No such sample"},
}


static func text(key: String, lang: String = "zh") -> String:
	var row: Dictionary = TEXT.get(key, {})
	return String(row.get(lang, row.get("zh", key)))


## The first-level hint lines for [param v]
static func hint_lines(v: Dictionary, lang: String = "zh") -> Array[String]:
	var out: Array[String] = []
	for grp in hint_groups(v):
		match String(grp):
			"chances":
				out.append(text("h_chances", lang) % int(v.get("paid", 0)))
			"kept":
				out.append(text("h_kept", lang) % int(v.get("kept", 0)))
			"where":
				out.append(text("h_where", lang))
			"settle":
				out.append(text("h_settle", lang))
			_:
				out.append(text("h_record", lang))
	return out


## The second-level lines: explain, never pick for the player
static func deep_lines(v: Dictionary, lang: String = "zh") -> Array[String]:
	var out: Array[String] = [text("h2_same", lang)]
	var rows_v: Array = v.get("rows", [])
	if rows_v.any(func(r): return not ((r as Dictionary)["seen"] as Array).is_empty()):
		out.append(text("h2_seen", lang))
	if int(v.get("dropped", 0)) > 0:
		out.append(text("h2_drop", lang))
	return out


## One line for a row of [method rows]
static func row_text(row: Dictionary, lang: String = "zh") -> String:
	var parts: Array[String] = []
	match String(row["dest"]):
		D_KEPT:
			parts.append(text("d_kept", lang) % int(row["hand"]))
		D_DROPPED:
			parts.append(text("d_dropped", lang) % int(row["hand"]))
		D_WON:
			parts.append(text("d_won", lang))
	if int(row["cost"]) > 0:
		parts.append(text("cost", lang))
	var seen_h: Array = row["seen"]
	if not seen_h.is_empty():
		parts.append(text("seen", lang) % ("、" if lang == "zh" else ", ").join(seen_h.map(func(h): return str(h))))
	if String(row["out"]) != "":
		parts.append(text("never", lang))
	return ("；" if lang == "zh" else "; ").join(parts)
#endregion

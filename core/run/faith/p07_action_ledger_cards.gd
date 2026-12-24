## P07-L2-14 A2: Andreus' seven normal character cards on a normal upgrade ("keep one for later" and the six of 4.1),
## over the same ledger state as [P07ActionLedger]: which are offered, what each preview says, one pick per upgrade
## (by its id), the copies, and what L1-16 / L1-18 / L2-15 read. Pure state changes like the ledger: a new state each
## time, the old one untouched. Battle effects are not this card's: the six give their counts and a preview only.
##
## Rules (main's third batch 2.1 and 4.1):
## - every upgrade shows all legal cards of the seven together with the normal (generic) cards; one is taken in all;
##   skipping keeps every card for later; any faith;
## - keep one for later: only on upgrades opened after the run's first real spend; cap and left +1 each, no limit;
## - light step: +1 opening dodge layer; hidden once the expected opening is already 8 (1 inherent + seven);
## - scurry and case the mark: at most three copies, hidden after the third;
## - momentum, see through, seize: repeatable;
## - the same upgrade cannot be picked twice; the same request answers the same; a map or faith change, a read-back
##   or reopening an upgrade never grants again; a new run starts empty at 3/3; an old save keeps what it had left.
class_name P07ActionLedgerCards
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")

const C_KEEP := "keep"
const C_LIGHT := "light_step"
const C_SCURRY := "scurry"
const C_MOMENTUM := "momentum"
const C_SEE := "see_through"
const C_SEIZE := "seize"
const C_CASE := "case_mark"
const C_AFTER := "afterimage"
const C_SOFT := "soft_hands"
const C_CLEAR := "clear_eye"
## The seven, in the order the offer lists them
const CARDS: Array[String] = [C_KEEP, C_LIGHT, C_SCURRY, C_MOMENTUM, C_SEE, C_SEIZE, C_CASE, C_AFTER, C_SOFT, C_CLEAR]
## ANDREUS-02: the three that follow an own card: card → the own card it needs (hidden until that one is held and in
## effect: ctx "own"). Taken copies stay in the ledger; they work only while the own card does
const NEEDS := {C_AFTER: "01P3", C_SOFT: "01S5", C_CLEAR: "01S3"}
## Cards with at most this many copies (then they leave the offer)
const MAX_COPIES := {C_SCURRY: 3, C_CASE: 3, C_AFTER: 5, C_SOFT: 5, C_CLEAR: 3}
## Dodge layers: Andreus' inherent one and the cap
const LAYERS_BASE := 1
const LAYERS_MAX := 8
const MOMENTUM_STAMINA := 3
const SEE_BASE := 4
const SEE_PER_INSIGHT := 2
const SEIZE_HIT := 4
const SEIZE_FIRST := 8
const CASE_STEP := 5
const CASE_STEP_INSIGHT := 10
const CASE_SECOND := 70
const CASE_CAP := 95
## Afterimage: % a copy to keep the dodge layers after a chance dodge; clear eye: tenths of a second a copy adds to
## what each insight layer delays
const AFTER_STEP := 15
const CLEAR_STEP := 1

const UP_OPEN := "open"
const UP_PICKED := "picked"
const UP_SKIPPED := "skipped"

const X_OK := ""
const X_SEEN := "seen"
const X_NO_UP := "no_up"
const X_PICKED := "picked"
const X_SKIPPED := "skipped"
const X_NOT_OFFERED := "not_offered"
const X_GONE := "gone"
const X_BAD := "bad"
const REASONS: Array[String] = [X_SEEN, X_NO_UP, X_PICKED, X_SKIPPED, X_NOT_OFFERED, X_GONE, X_BAD]


#region counts
static func copies(s: Dictionary, card: String) -> int:
	if card == C_KEEP:
		return int(s.get("keep", 0))
	return int((s.get("cards", {}) as Dictionary).get(card, 0))


## L2-15 reads this: how many copies of case the mark the run holds
static func case_count(s: Dictionary) -> int:
	return copies(s, C_CASE)


static func opening_layers(s: Dictionary, base: int = LAYERS_BASE) -> int:
	return mini(LAYERS_MAX, base + copies(s, C_LIGHT))


## Second-hand steal chance with [param n] copies of case the mark: 70 + 5 a copy (+10 when the target has insight)
static func case_pct(n: int, insight: bool) -> int:
	return mini(CASE_CAP, CASE_SECOND + n * (CASE_STEP_INSIGHT if insight else CASE_STEP))


static func see_block(n: int, insight: int) -> int:
	return n * (SEE_BASE + SEE_PER_INSIGHT * insight)


## Keep one for later is offered on an upgrade opened as the k-th (from 0) only after the first real spend
static func keep_open(s: Dictionary, k: int) -> bool:
	var at := int(s.get("first_spend_up", -1))
	return at >= 0 and k >= at
#endregion


#region offer
## Why [param card] is not in an offer opened now as the k-th upgrade (X_OK = it is). ctx: base (opening layers
## before light step, default 1)
static func why_hidden(s: Dictionary, card: String, k: int, ctx: Dictionary = {}) -> String:
	if not card in CARDS:
		return X_BAD
	if card == C_KEEP:
		return X_OK if keep_open(s, k) else X_NOT_OFFERED
	if NEEDS.has(card) and not String(NEEDS[card]) in (ctx.get("own", []) as Array):
		return X_NOT_OFFERED
	if card == C_LIGHT and int(ctx.get("base", LAYERS_BASE)) + copies(s, C_LIGHT) >= LAYERS_MAX:
		return X_GONE
	if MAX_COPIES.has(card) and copies(s, card) >= int(MAX_COPIES[card]):
		return X_GONE
	return X_OK


## The preview of taking one more [param card]: {card, now, then, unit} plus what the card needs to show
## ctx: base (opening layers before light step), insight (the target's insight, for see through and case the mark)
static func preview(s: Dictionary, card: String, ctx: Dictionary = {}) -> Dictionary:
	var n := copies(s, card)
	var insight := int(ctx.get("insight", 0))
	match card:
		C_KEEP:
			return {"card": card, "now": [int(s["left"]), int(s["cap"])], "then": [int(s["left"]) + 1, int(s["cap"]) + 1]}
		C_LIGHT:
			var base := int(ctx.get("base", LAYERS_BASE))
			return {"card": card, "now": mini(LAYERS_MAX, base + n), "then": mini(LAYERS_MAX, base + n + 1)}
		C_SCURRY:
			return {"card": card, "now": n, "then": n + 1, "left": int(MAX_COPIES[C_SCURRY]) - n - 1}
		C_MOMENTUM:
			return {"card": card, "now": n * MOMENTUM_STAMINA, "then": (n + 1) * MOMENTUM_STAMINA}
		C_SEE:
			return {"card": card, "now": see_block(n, insight), "then": see_block(n + 1, insight), "insight": insight}
		C_SEIZE:
			return {"card": card, "now": [n * SEIZE_HIT, n * SEIZE_FIRST], "then": [(n + 1) * SEIZE_HIT, (n + 1) * SEIZE_FIRST]}
		C_CASE:
			return {"card": card, "now": [case_pct(n, false), case_pct(n, true)], "then": [case_pct(n + 1, false), case_pct(n + 1, true)],
				"left": int(MAX_COPIES[C_CASE]) - n - 1}
		C_AFTER:
			return {"card": card, "now": n * AFTER_STEP, "then": (n + 1) * AFTER_STEP, "left": int(MAX_COPIES[card]) - n - 1}
		C_SOFT:
			return {"card": card, "now": n, "then": n + 1, "left": int(MAX_COPIES[card]) - n - 1}
		C_CLEAR:
			var step := int(ctx.get("step", 4))
			return {"card": card, "now": step + n * CLEAR_STEP, "then": step + (n + 1) * CLEAR_STEP, "left": int(MAX_COPIES[card]) - n - 1}
	return {}


## Open upgrade [param up_id] (the caller's identity: run, level, which pick). ctx: generic (normal card ids offered
## alongside), base, insight, faith. Opening the same id again gives back the first offer and changes nothing
static func open_up(s0: Dictionary, up_id: String, ctx: Dictionary = {}) -> Dictionary:
	if up_id == "":
		return L._no(s0, X_BAD)
	var ups: Dictionary = s0["ups"]
	if ups.has(up_id):
		var again := (ups[up_id] as Dictionary).duplicate(true)
		again["replay"] = true
		return {"ok": true, "why": X_OK, "state": s0, "res": again}
	var s := s0.duplicate(true)
	var k := int(s["ups_opened"])
	var offer: Array = []
	for card in CARDS:
		if why_hidden(s, card, k, ctx) == X_OK:
			offer.append(card)
	var rec := {"id": up_id, "k": k, "state": UP_OPEN, "offer": offer, "generic": (ctx.get("generic", []) as Array).duplicate(),
		"faith": String(ctx.get("faith", "")), "pick": "", "req": "", "before": {}, "after": {}, "replay": false}
	(s["ups"] as Dictionary)[up_id] = rec
	(s["up_order"] as Array).append(up_id)
	s["ups_opened"] = k + 1
	L._log(s, ["up", up_id, k, offer.size()])
	return L._done(s, rec)


static func _counts(s: Dictionary) -> Dictionary:
	var out := {"left": int(s["left"]), "cap": int(s["cap"])}
	for card in CARDS:
		out[card] = copies(s, card)
	return out


## Take [param card] (one of the seven or a generic id the offer listed) on upgrade [param up_id], request [param req].
## The same request answers the first result; another pick on the same upgrade is refused; a card that left the offer
## since it opened (another upgrade took the last copy) is refused, nothing spent
static func pick(s0: Dictionary, up_id: String, card: String, req: String, ctx: Dictionary = {}) -> Dictionary:
	var ups: Dictionary = s0["ups"]
	if not ups.has(up_id):
		return L._no(s0, X_NO_UP)
	var rec: Dictionary = ups[up_id]
	if String(rec["state"]) == UP_PICKED:
		if req != "" and String(rec["req"]) == req:
			var again := rec.duplicate(true)
			again["replay"] = true
			return {"ok": true, "why": X_OK, "state": s0, "res": again}
		return L._no(s0, X_PICKED, rec)
	if String(rec["state"]) == UP_SKIPPED:
		return L._no(s0, X_SKIPPED, rec)
	var generic := (rec["generic"] as Array).has(card)
	if not generic and not (rec["offer"] as Array).has(card):
		return L._no(s0, X_NOT_OFFERED, rec)
	if not generic and card != C_KEEP and why_hidden(s0, card, int(rec["k"]), ctx) != X_OK:
		return L._no(s0, X_GONE, rec)
	var s := s0.duplicate(true)
	var r: Dictionary = (s["ups"] as Dictionary)[up_id]
	r["before"] = _counts(s)
	if card == C_KEEP:
		s["keep"] = int(s["keep"]) + 1
		s["cap"] = int(s["cap"]) + 1
		s["left"] = int(s["left"]) + 1
	elif not generic:
		var cs: Dictionary = s["cards"]
		cs[card] = int(cs.get(card, 0)) + 1
	r["state"] = UP_PICKED
	r["pick"] = card
	r["req"] = req
	r["after"] = _counts(s)
	L._log(s, ["pick", up_id, card, int(s["left"]), int(s["cap"])])
	return L._done(s, r)


## Skip upgrade [param up_id]: nothing taken, every card stays for later upgrades
static func skip(s0: Dictionary, up_id: String) -> Dictionary:
	var ups: Dictionary = s0["ups"]
	if not ups.has(up_id):
		return L._no(s0, X_NO_UP)
	var rec: Dictionary = ups[up_id]
	if String(rec["state"]) != UP_OPEN:
		return L._no(s0, X_PICKED if String(rec["state"]) == UP_PICKED else X_SKIPPED, rec)
	var s := s0.duplicate(true)
	var r: Dictionary = (s["ups"] as Dictionary)[up_id]
	r["state"] = UP_SKIPPED
	L._log(s, ["skip", up_id])
	return L._done(s, r)


## A map change or a faith change: noted, nothing granted again, nothing lost
static func switch(s0: Dictionary, what: String, to: String) -> Dictionary:
	if not what in ["map", "faith"]:
		return L._no(s0, X_BAD)
	var s := s0.duplicate(true)
	s[what] = to
	L._log(s, ["switch", what, to])
	return L._done(s, {what: to})
#endregion


#region old saves and hand-offs
## An old save with no ledger: the chances it had left (the real skill's remaining uses) stay as they are, the cap is
## 3, nothing is topped up, no card, no upgrade
static func from_old(run_id: String, left_now: int) -> Dictionary:
	var s := L.fresh(run_id)
	s["left"] = clampi(left_now, 0, L.START)
	L._log(s, ["old_save", int(s["left"])])
	return s


## What L1-16 / L1-18 read: chances, copies, and every upgrade with its identity, state, pick and before / after
static func snapshot(s: Dictionary) -> Dictionary:
	var ups: Array = []
	for id in s["up_order"]:
		var r: Dictionary = (s["ups"] as Dictionary)[id]
		ups.append({"id": id, "k": int(r["k"]), "state": String(r["state"]), "pick": String(r["pick"]),
			"before": (r["before"] as Dictionary).duplicate(), "after": (r["after"] as Dictionary).duplicate()})
	return {"run": String(s["run"]), "left": int(s["left"]), "cap": int(s["cap"]), "counts": _counts(s),
		"first_spend_up": int(s["first_spend_up"]), "ups": ups}
#endregion


#region text
## The font lacks two glyphs of the design names of scurry and seize: player names use 游走 and 乘机 until they come
## (asked Codex)
const TEXT := {
	"zh": {
		"keep": "留一手", "light_step": "轻步", "scurry": "游走", "momentum": "借势", "see_through": "识破", "seize": "乘机",
		"case_mark": "踩点", "afterimage": "残影", "soft_hands": "轻手轻脚", "clear_eye": "洞若观火",
		"p_afterimage": "概率闪避成功后，不减闪避层的概率 %d%% → %d%%（还可再选 %d 次）",
		"p_soft_hands": "趁乱脱身时偷来的东西少算 %d → %d 格，最少算 1 格（还可再选 %d 次）",
		"p_clear_eye": "每层洞察让敌方首次出手晚 %s → %s 秒（还可再选 %d 次）",
		"p_keep": "随机应变 %d/%d → %d/%d", "p_light_step": "开场闪避 %d → %d 层",
		"p_scurry": "每攻击三次回 %d → %d 层闪避（还可再选 %d 次）", "p_momentum": "每次成功闪避回 %d → %d 耐力",
		"p_see_through": "敌人首次要扣你生命时抵消 %d → %d 点（洞察 %d 层）",
		"p_seize": "第一次自己命中多 %d → %d 点（敌人还没出手时 %d → %d）",
		"p_case_mark": "同一敌人第二手偷取 %d%% → %d%%（有洞察 %d%% → %d%%，还可再选 %d 次）",
		"seen": "这次升级已经开过", "no_up": "没有这次升级", "picked": "这次升级已经选过了", "skipped": "这次升级已经跳过",
		"not_offered": "这次升级没有这张", "gone": "这张已经选满或已满层", "bad": "无效的请求",
		"sample": "战斗效果只是样例，实战未接",
	},
	"en": {
		"keep": "Keep One Back", "light_step": "Light Step", "scurry": "Scurry", "momentum": "Momentum", "see_through": "See Through",
		"seize": "Seize the Moment", "case_mark": "Case the Mark",
		"afterimage": "Afterimage", "soft_hands": "Soft Hands", "clear_eye": "Clear Eye",
		"p_afterimage": "After a chance dodge, chance to keep all Dodge layers: %d%% → %d%% (%d more picks)",
		"p_soft_hands": "For Vanish, stolen goods count %d → %d cells less, never below 1 (%d more picks)",
		"p_clear_eye": "Each insight delays the foe's first strike by %s → %s s (%d more picks)",
		"p_keep": "Wits %d/%d → %d/%d", "p_light_step": "Opening Dodge %d → %d layers",
		"p_scurry": "Every three attacks: %d → %d Dodge layers back (%d more picks)", "p_momentum": "Each dodge: %d → %d Stamina back",
		"p_see_through": "The foe's first hit on your health: %d → %d blocked (insight %d)",
		"p_seize": "Your first hit: +%d → +%d (before the foe acts: +%d → +%d)",
		"p_case_mark": "Second steal on one foe: %d%% → %d%% (with insight %d%% → %d%%, %d more picks)",
		"seen": "This upgrade is already open", "no_up": "No such upgrade", "picked": "This upgrade is already taken",
		"skipped": "This upgrade was skipped", "not_offered": "Not on this upgrade", "gone": "No more copies or layers to gain",
		"bad": "Not a valid request", "sample": "Battle effect is a sample only; not wired into fights",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var table: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(table.get(key, (TEXT["zh"] as Dictionary).get(key, key)))


static func name_of(card: String, lang: String = "zh") -> String:
	return text(card, lang)


## The preview line of [param card] for the offer
static func preview_text(s: Dictionary, card: String, lang: String = "zh", ctx: Dictionary = {}) -> String:
	var p := preview(s, card, ctx)
	if p.is_empty():
		return ""
	var fmt := text("p_" + card, lang)
	match card:
		C_KEEP:
			return fmt % [p["now"][0], p["now"][1], p["then"][0], p["then"][1]]
		C_LIGHT, C_MOMENTUM:
			return fmt % [p["now"], p["then"]]
		C_SCURRY, C_AFTER, C_SOFT:
			return fmt % [p["now"], p["then"], p["left"]]
		C_CLEAR:
			return fmt % [String.num(float(int(p["now"])) / 10.0, 1), String.num(float(int(p["then"])) / 10.0, 1), p["left"]]
		C_SEE:
			return fmt % [p["now"], p["then"], p["insight"]]
		C_SEIZE:
			return fmt % [p["now"][0], p["then"][0], p["now"][1], p["then"][1]]
		C_CASE:
			return fmt % [p["now"][0], p["then"][0], p["now"][1], p["then"][1], p["left"]]
	return ""
#endregion

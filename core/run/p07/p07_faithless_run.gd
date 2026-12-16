## P07-L1-04: the faithless Andreus in a real run.
##
## - Who counts as faithless: only the departure's own explicit choice. The player picked 「无信者」 in the pantheon
##   picker ([constant FLAG], set by [method note_choice] from [method GameFlow.choose_god]), no god resolved at
##   departure, no temple visit, faith open, not a tutorial chapter. [method start] writes that into
##   [member RunState.faithless_run] once, at departure. A run without the record (an older save) or with the field
##   left at its default is not guessed faithless.
## - Slots: only the normal qual slots after the opening one (6 / 12 / 18 / 24 / 30, as the level module queues them)
##   offer Andreus's own cards, next to the real generic fallback cards of that slot. One card per slot, a slot is
##   spent by whatever is taken there. The opening slot, sacrificed / faith-change repicks and seed / select picks keep
##   the original path. The rules and the slot reading come from the 1T module ([P07FaithlessChoice], 9fbddaa9e).
## - Only the cards whose effect is wired into the real run are offered ([constant WIRED]); the others of the table are
##   not shown and never take a slot.
##
## The record: {v, declared, slots: [{level, took, card}], chosen: [card id]}.
class_name P07FaithlessRun
extends RefCounted

const VERSION := 1
## MetaState flag: the pantheon picker's 「无信者」 was the last explicit pick (a god pick clears it)
const FLAG := &"p07_faithless_pick"
## Cards of Andreus's table the real run settles (01P2 Negotiation, 01S2 Haggle); in table order
const WIRED: Array[String] = ["01P2", "01S2"]
## Why: no record on this run (an older save, or a run started before this card)
const R_OLD := "old_save"

const TEXT := {
	"c_01P2": {"zh": "谈判", "en": "Negotiation"},
	"c_01S2": {"zh": "讨个价", "en": "Haggle"},
	"r_01P2": {"zh": "每次求饶，托盘上原估价最高的一件合法普通实物按 1.5 倍抵价；多抵的部分最多为原总报价的 25%。不改售价，不找零",
		"en": "On every ransom, the tray item of the highest value counts 1.5 times; the extra is at most 25% of the original total. Sale prices stay; no change"},
	"r_01S2": {"zh": "求饶天平打开时：可交出 1 次剩余偷袭，抵原总报价的 40%。成交才扣；不足、撤回或拒绝不扣",
		"en": "When the ransom scale opens: give up one ambush use left to cover 40% of the original total. Spent only on a deal; not when short, withdrawn or refused"},
	"ribbon": {"zh": "专属", "en": "Own"},
	"note_slot": {"zh": "无信者：选一张安德烈乌斯的专属牌，或照原样选一张通用牌", "en": "Faithless: take one of Andreus's own cards, or a general card as usual"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


#region who is faithless
## [method GameFlow.choose_god] went through: remember whether the pick was 「无信者」
static func note_choice(meta: MetaState, faith_id: StringName) -> void:
	if meta != null:
		meta.set_flag(FLAG, 1 if faith_id == &"" else 0)


## At departure: is this an explicit faithless choice. [param faith] = the god the departure resolved,
## [param faith_on] = faith exists in this save, [param tutorial] = a tutorial chapter
static func declared(meta: MetaState, faith: StringName, faith_on: bool, tutorial: bool) -> bool:
	return meta != null and faith_on and not tutorial and faith == &"" and meta.flag(FLAG) != 0 \
		and meta.pantheon_choice == &"" and meta.visiting == &""


## Departure: write the run's record once (an existing record is kept)
static func start(run: RunState, is_declared: bool) -> void:
	if run == null or has_record(run):
		return
	run.faithless_run = {"v": VERSION, "declared": is_declared, "slots": [], "chosen": []}


## A saved record read back (numbers come back from the save text as floats): the same shape with ints; anything
## unreadable = {} (no record: not guessed faithless)
static func restore(raw: Variant) -> Dictionary:
	if not (raw is Dictionary) or int((raw as Dictionary).get("v", 0)) != VERSION:
		return {}
	var d := raw as Dictionary
	var rows: Array = []
	for s in d.get("slots", []):
		if s is Dictionary:
			rows.append({"level": int(s.get("level", 0)), "took": String(s.get("took", "")), "card": bool(s.get("card", false))})
	var picked: Array = []
	for c in d.get("chosen", []):
		if WIRED.has(String(c)) and not picked.has(String(c)):
			picked.append(String(c))
	return {"v": VERSION, "declared": bool(d.get("declared", false)), "slots": rows, "chosen": picked}


static func has_record(run: RunState) -> bool:
	return run != null and int(run.faithless_run.get("v", 0)) == VERSION


## "" = faithless Andreus now; otherwise [constant R_OLD] or a [P07FaithlessChoice] F_* reason
static func why(run: RunState) -> String:
	if run == null:
		return P07FaithlessChoice.F_UNDECLARED
	if not has_record(run):
		return R_OLD
	return P07FaithlessChoice.faithless_why(run, bool(run.faithless_run.get("declared", false)))


static func chosen(run: RunState) -> Array[String]:
	var out: Array[String] = []
	if has_record(run):
		for c in run.faithless_run.get("chosen", []):
			out.append(String(c))
	return out


static func slots(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if has_record(run):
		for s in run.faithless_run.get("slots", []):
			if s is Dictionary:
				out.append(s)
	return out


## Holds card [param cid] and it is in effect now (a faith taken later pauses it)
static func holds(run: RunState, cid: String) -> bool:
	return why(run) == "" and chosen(run).has(cid)
#endregion


#region slots
## The pick on show: {kind (P07FaithlessChoice K_*), level, open (own cards offered), reason (why not)}
static func slot(run: RunState) -> Dictionary:
	var lv := LevelModule.of(run) if run != null else null
	if lv == null:
		return {"kind": P07FaithlessChoice.K_NONE, "level": 0, "open": false, "reason": P07FaithlessChoice.X_NO_TRIP}
	var out := P07FaithlessChoice.pick_kind(lv)
	out["open"] = false
	out["reason"] = ""
	if String(out["kind"]) != P07FaithlessChoice.K_SLOT:
		return out
	var r := why(run)
	if r == "" and slots(run).any(func(x: Dictionary) -> bool: return int(x.get("level", 0)) == int(out["level"])):
		r = P07FaithlessChoice.X_NOT_SLOT     # this level's slot is spent already
	if r == "" and chosen(run).size() >= P07FaithlessChoice.MAX_CARDS:
		r = P07FaithlessChoice.S_FULL
	if r == "" and open_cards(run).is_empty():
		r = P07FaithlessChoice.S_ALL_TAKEN
	out["open"] = r == ""
	out["reason"] = r
	return out


## Own cards that could be taken on an open slot: wired, the system they work on present, not taken
static func open_cards(run: RunState) -> Array[String]:
	var out: Array[String] = []
	var have := chosen(run)
	for cid in WIRED:
		if P07FaithlessChoice.has_system(run, cid) and not have.has(cid):
			out.append(cid)
	return out


## Cards to show on the pick on show ([] = none: not an open slot)
static func shown(run: RunState) -> Array[String]:
	return open_cards(run) if bool(slot(run)["open"]) else ([] as Array[String])


## Take own card [param cid] on the slot on show: the slot is spent (the general cards on display go) and the card is
## recorded. Returns the reason it cannot ("" = taken)
static func take(run: RunState, cid: String) -> String:
	var st := slot(run)
	if String(st["kind"]) != P07FaithlessChoice.K_SLOT:
		return P07FaithlessChoice.X_NOT_SLOT
	if not bool(st["open"]):
		return String(st["reason"])
	if not open_cards(run).has(cid):
		return P07FaithlessChoice.X_CARD
	var lv := LevelModule.of(run)
	lv.offer()     # the batch on show (already drawn when the panel is open)
	P07FaithlessChoice.spend_slot(lv)
	(run.faithless_run["chosen"] as Array).append(cid)
	(run.faithless_run["slots"] as Array).append({"level": int(st["level"]), "took": cid, "card": true})
	lv.level_changed.emit()
	return ""


## The general card [param i] of the pick on show, through the real pick. On an open own-card slot it is recorded as
## the slot's choice. Returns the card taken (&"" = none)
static func pick_generic(lv: LevelModule, i: int) -> StringName:
	if lv == null:
		return &""
	var run := lv.run_state()
	var st := slot(run) if run != null else {}
	var got := lv.pick(i)
	if got != &"" and bool(st.get("open", false)):
		(run.faithless_run["slots"] as Array).append({"level": int(st["level"]), "took": String(got), "card": false})
	return got


## The real skip on the pick on show. On an open own-card slot it is recorded (nothing comes back for it)
static func skip(lv: LevelModule) -> bool:
	if lv == null:
		return false
	var run := lv.run_state()
	var st := slot(run) if run != null else {}
	if not lv.skip():
		return false
	if bool(st.get("open", false)):
		(run.faithless_run["slots"] as Array).append({"level": int(st["level"]), "took": "", "card": false})
	return true
#endregion


#region text
static func card_name(cid: String) -> String:
	return tx("c_" + cid)


static func card_rules(cid: String) -> String:
	return tx("r_" + cid)
#endregion

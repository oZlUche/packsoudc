## P07-1T: the faithless Andreus picks his own character cards at the normal qual slots (practice only).
## Nothing here writes the account, a real save, the level / character / battle / economy code or the card table.
##
## Layers, kept apart:
## - the run (a save-format copy of a real new run, [method start]): character, faith, level, the pick on show,
##   wallet and the ransom offer are the real modules' own.
## - the practice record ([Record]): explicit faithless (the run's own field cannot tell an explicit choice from
##   "not chosen yet", so the practice is told), the slots spent here, the character cards chosen, accepted ransoms
##   (by event) and the haggle used per event, the practice chapter number. Saved next to the run, never in it.
## - slots ([method slot_now]): only the normal qual slots after the opening one (6 / 12 / 18 / 24 / 30, read from
##   the card table) offer character cards, next to the real generic fallback cards of that slot. The opening slot,
##   sacrificed / faith-change repicks and anything else keep the original path.
## - the ransom ([method offer_quote], the 2026-12-16 revision of the card): the real offer (merged total when a
##   second loss joins the same balance), the goods put on the tray at their real ransom value, then 01P2 (passive,
##   automatic: the one tray item of the highest value counts 1.5 times, the extra capped at 25 % of the original
##   total) and 01S2 (once an event, by choice: one ambush use left covers 40 % of the original total; spent only
##   when the deal is done). All three round down; no change is given; sale prices are not touched.
## - history: [method layer_quote] keeps the 2026-12-15 layer discount for comparison only.
##
## Card ids follow the design table (01P1..01P4 passives, 01S1..01S4 event cards). Only 01P2 and 01S2 are wired;
## the rest are shown with their rules and cannot be chosen here.
class_name P07FaithlessChoice
extends RefCounted

const CHAR := &"andreus"
## Character cards a whole trip may take (one per slot)
const MAX_CARDS := 5
## Item uids the copies and the cards' gifts take (the global counter is handed back)
const UID_BASE := 1_750_000_000
const NEG := "01P2"
const HAGGLE := "01S2"
## 01P2: the extra on the tray's top item (half its value = 1.5 times) and its cap (of the original total)
const NEG_EXTRA_PCT := 50
const NEG_CAP_PCT := 25
## 01S2: one ambush use covers this much of the original total
const HAGGLE_OFF_PCT := 40
const AMBUSH := &"ambush"
## 2026-12-15 version (history only, [method layer_quote])
const OLD_NEG_PCT := 8
const OLD_NEG_MAX := 3
const OLD_HAGGLE_PCT := 15
const OLD_HAGGLE_MIN := 1

#region the eight cards
const PASSIVE := "passive"
const SPECIAL := "special"
const PLAY := "play"        # chosen here and settled here
const RULES := "rules"      # rules shown only (the effect is not wired into the practice)
## {id: [kind, wired (PLAY / RULES), system it needs]}
const CARDS := {
	"01P1": [PASSIVE, RULES, &"ambush"],
	"01P2": [PASSIVE, PLAY, &"ransom"],
	"01P3": [PASSIVE, RULES, &"ambush"],
	"01P4": [PASSIVE, RULES, &"ambush"],
	"01S1": [SPECIAL, RULES, &"ambush"],
	"01S2": [SPECIAL, PLAY, &"ransom"],
	"01S3": [SPECIAL, RULES, &"ambush"],
	"01S4": [SPECIAL, RULES, &"ambush"],
}
## Card rows: state
const C_OPEN := "open"          # can be chosen now
const C_RULES := "rules"        # shown, rules only
const C_TAKEN := "taken"
const C_HIDDEN := "hidden"      # the system it needs is not in this run
const C_CLOSED := "closed"      # the slot does not offer character cards (reason on the slot)
#endregion

#region who may take character cards (reason "" = may)
const F_FAITH := "has_faith"          # a god is chosen and in effect
const F_LAPSED := "lapsed"            # a god is chosen but out of effect for now
const F_UNDECLARED := "undeclared"    # no god, but no explicit faithless choice (the run's own field cannot tell)
const F_TUTORIAL := "tutorial"
const F_OTHER := "other_character"
const F_SUSPENDED := "suspended"      # constructed pause (a future faith switch)
#endregion

#region the pick on show
const K_NONE := ""
const K_NORMAL := "normal"
const K_OPENING := "opening"      # the opening qual slot: original path
const K_EXTRA := "extra"          # sacrificed / faith-change repick, seed or earth select: original path
const K_SLOT := "slot"            # a normal qual slot (6 / 12 / ...)
## Slot reasons when a K_SLOT offers no character card
const S_FULL := "full"            # [constant MAX_CARDS] already taken
const S_ALL_TAKEN := "all_taken"  # every card this practice can settle is taken
#endregion

#region refusals
const X_CLOSED := "closed"
const X_NO_TRIP := "no_trip"
const X_NOT_SLOT := "not_slot"
const X_ON_SLOT := "on_slot"          # choose on this slot first
const X_LAST := "last_slot"           # no qual slot left
const X_CARD := "not_open"            # that card cannot be chosen now (reason in the row)
const X_BAD_INDEX := "bad_index"
const X_NO_SKIP := "no_skip"          # the real skip refused (no skip left)
const X_NO_EVENT := "no_event"
const X_EVENT_OPEN := "event_open"    # a ransom is waiting: pay or refuse first
const X_NO_OFFER := "no_offer"        # the real offer did not open (core, free, no ransom)
const X_SHORT := "short"              # not enough coins
const X_PAID := "paid"                # this event is settled already
const X_LOCKED := "faith_locked"      # the explicit faithless cannot change faith
const X_BAD_SAVE := "bad_save"
#endregion

#region quotes
const Q_NONE := ""
const Q_NEG := "neg"
const Q_HAGGLE := "haggle"
## why the haggle is not offered on an event
const H_NOT_HELD := "not_held"
const H_USED := "used"
const H_FREE := "free"
const H_CORE := "core"
const H_PAUSED := "paused"
const H_NO_AMBUSH := "no_ambush"      # no ambush use left
const H_COVERED := "covered"          # QA-Faithless-Choice: the tray (and Negotiation) already cover the price, nothing left to save
const H_NO_SAVING := "no_saving"      # QA-Faithless-Choice: coins are still owed but the 40 % takes none of them off (rounds to 0)
## why a thing cannot go on the tray
const T_LOCKED := "locked"            # locked by the player or pinned
const T_BAG := "bag_full"             # a bag with things in it
const T_NO_VALUE := "no_value"
const T_NOT_HERE := "not_here"        # not on the copy's board
const T_ON := "on_tray"
#endregion


#region static rules
## Card ids in table order
static func card_ids() -> Array[String]:
	var out: Array[String] = []
	for k in CARDS:
		out.append(String(k))
	return out


static func kind_of(cid: String) -> String:
	return String((CARDS[cid] as Array)[0]) if CARDS.has(cid) else ""


static func wired(cid: String) -> bool:
	return CARDS.has(cid) and String((CARDS[cid] as Array)[1]) == PLAY


## Does [param rs] have the system [param cid] works on (the ambush skill, the ransom passive)
static func has_system(rs: RunState, cid: String) -> bool:
	if rs == null or not CARDS.has(cid):
		return false
	match StringName((CARDS[cid] as Array)[2]):
		&"ambush":
			return rs.skills != null and rs.skills.skill(&"ambush") != null
		&"ransom":
			return rs.buff_context().ransom_mult > 0.0
	return true


## Can this run take character cards: "" or F_*. [param declared] = the explicit faithless choice (given by the
## practice, see the class notes)
static func faithless_why(rs: RunState, declared: bool) -> String:
	if rs == null:
		return F_UNDECLARED
	if rs.character_id != CHAR:
		return F_OTHER
	if rs.chapter != null and rs.chapter.hidden_by_unlock != &"":
		return F_TUTORIAL
	if rs.selected_faith != &"":
		return F_FAITH if rs.active_faith_id() != &"" else F_LAPSED
	if not declared:
		return F_UNDECLARED
	return ""


## The pick on show: {kind (K_*), level (the slot's level for K_SLOT)}
static func pick_kind(lv: LevelModule) -> Dictionary:
	var cp := lv.current_pick()
	if cp.is_empty():
		return {"kind": K_NONE, "level": 0}
	if bool(cp.get("seed", false)) or bool(cp.get("convert", false)):
		return {"kind": K_EXTRA, "level": int(cp.get("level", 0))}
	if not bool(cp.get("qual", false)):
		return {"kind": K_NORMAL, "level": int(cp.get("level", 0))}
	if lv.sacrifice_due() > 0:
		return {"kind": K_EXTRA, "level": int(cp.get("level", 0))}
	var at := int(cp.get("level", 0))
	if not lv.rules().qual_levels.has(at):
		return {"kind": K_OPENING, "level": at}
	return {"kind": K_SLOT, "level": at}


## The ransom on one balance: [param price] = the original total (merged), [param values] = the tray items' ransom
## values, [param neg] = 01P2 held, [param haggle] = 01S2 used on it. {price, items, top, neg_extra, haggle_off,
## due (coins still owed), over (covered beyond the price: no change)}
static func offer_quote(price: int, values: Array, neg: bool, haggle: bool) -> Dictionary:
	var items := 0
	var top := 0
	for v in values:
		items += maxi(0, int(v))
		top = maxi(top, int(v))
	var neg_extra := 0
	if neg and top > 0 and price > 0:
		neg_extra = mini(floori(float(top * NEG_EXTRA_PCT) / 100.0), floori(float(price * NEG_CAP_PCT) / 100.0))
	var haggle_off := floori(float(price * HAGGLE_OFF_PCT) / 100.0) if haggle and price > 0 else 0
	var covered := items + neg_extra + haggle_off
	return {"price": price, "items": items, "top": top, "neg_extra": neg_extra, "haggle_off": haggle_off,
		"due": maxi(0, price - covered), "over": maxi(0, covered - price)}


## History only (the 2026-12-15 version of the card): 8 % a layer (at most 3) or 15 % (at least 1 coin), the higher.
## {base, neg_pct, haggle_pct, used (Q_*), pay}
static func layer_quote(base: int, n_layers: int, haggle: bool) -> Dictionary:
	var neg := OLD_NEG_PCT * clampi(n_layers, 0, OLD_NEG_MAX)
	var hg := OLD_HAGGLE_PCT if haggle and base > 0 else 0
	var out := {"base": base, "neg_pct": neg, "haggle_pct": hg, "used": Q_NONE, "pay": maxi(0, base)}
	if base <= 0 or (neg <= 0 and hg <= 0):
		return out
	out["used"] = Q_HAGGLE if hg > neg else Q_NEG
	var due := base - floori(float(base * maxi(neg, hg)) / 100.0)
	out["pay"] = maxi(OLD_HAGGLE_MIN, due) if out["used"] == Q_HAGGLE else maxi(0, due)
	return out


## Why [param inst] cannot go on a ransom tray of [param r] ("" = it can): the ransom screen's own rule (locked,
## pinned, a bag with things in it) and no value
static func offer_why(r: RunState, inst: ItemInstance) -> String:
	if r == null or inst == null or r.board.get_item(inst.uid) == null:
		return T_NOT_HERE
	if inst.is_locked_by_player() or inst.is_pinned() or P07ExpeditionBags.is_loan(inst):     # P07-L1-19：借包本体不交出去
		return T_LOCKED
	if r.board.acts_as_bag(inst.def) and not r.board.contents_of(inst.uid).is_empty():
		return T_BAG
	if r.events.ransom_value_of(inst) <= 0:
		return T_NO_VALUE
	return ""
#endregion


## The practice's own record (saved as text next to the practice run)
class Record:
	extends RefCounted
	const VERSION := 1
	## The explicit faithless choice (given by the practice)
	var declared := true
	## Practice chapter number (a trip has one chapter today; [method P07FaithlessChoice.change_chapter] is constructed)
	var chapter := 1
	## Slots spent: [{level, took, card (true = a character card)}]
	var slots: Array[Dictionary] = []
	## Character cards taken, in order
	var chosen: Array[String] = []
	## Accepted ransoms: event ids (one per event, a second pay callback adds nothing)
	var paid: Array[String] = []
	## Events 01S2 was used on (an ambush use given): {event id: true}
	var haggled: Dictionary = {}
	## Constructed pause (a future faith switch): counting and the cards' effects stop
	var suspended := false
	## Constructed events made so far (event ids are "c<chapter>:e<n>")
	var made := 0
	## Notes on a restored record: [{why}]
	var notes: Array[String] = []

	func to_dict() -> Dictionary:
		return {"v": VERSION, "declared": declared, "chapter": chapter, "slots": slots.duplicate(true), "chosen": chosen.duplicate(),
			"paid": paid.duplicate(), "haggled": haggled.duplicate(), "suspended": suspended, "made": made}

	static func restore(d: Variant) -> Record:
		var r := Record.new()
		if not (d is Dictionary) or int((d as Dictionary).get("v", 0)) != VERSION:
			r.notes.append("bad_data")
			return r
		var dd := d as Dictionary
		r.declared = bool(dd.get("declared", false))
		r.chapter = int(dd.get("chapter", 1))
		for s in dd.get("slots", []):
			if s is Dictionary:
				r.slots.append({"level": int(s.get("level", 0)), "took": String(s.get("took", "")), "card": bool(s.get("card", false))})
		for c in dd.get("chosen", []):
			if CARDS.has(String(c)) and not r.chosen.has(String(c)):
				r.chosen.append(String(c))
		if not dd.has("paid"):
			r.notes.append("no_history")     # an older record: accepted ransoms count from now on
		for e in dd.get("paid", []):
			if not r.paid.has(String(e)):
				r.paid.append(String(e))
		var h: Variant = dd.get("haggled", {})
		if h is Dictionary:
			for k in h:
				r.haggled[String(k)] = true
		r.suspended = bool(dd.get("suspended", false))
		r.made = int(dd.get("made", 0))
		return r


#region practice session
var record: Record = null
## The practice copy (null before [method start])
var run: RunState = null
## The ransom on the balance now: {id, node, type, base (the original total), parts} ({} = none)
var event: Dictionary = {}
## Uids of the copy's items put on the tray (they stay in the bag until the deal is done)
var tray: Array[int] = []
## Haggle switched on for the event on the balance (not spent until paid)
var haggle_on := false
var _src: RunState = null
var _declared := true
var _closed := false
var _uid_at := UID_BASE + 500_000


## [param sample] is only read; [param declared] = the run's explicit faithless choice
func _init(sample: RunState, declared: bool = true) -> void:
	_src = sample
	_declared = declared


func source() -> RunState:
	return _src


func practice_level() -> LevelModule:
	return LevelModule.of(run) if run != null else null


func is_closed() -> bool:
	return _closed


## A fresh copy of the sample and a fresh record
func start() -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	_drop_run()
	run = copy_run(_src)
	if run == null:
		return {"reason": X_NO_TRIP}
	_wire(run)
	record = Record.new()
	record.declared = _declared
	event = {}
	tray.clear()
	haggle_on = false
	return {"reason": ""}


## "" or F_*
func faithless() -> String:
	if run == null:
		return F_UNDECLARED
	var why := faithless_why(run, record.declared)
	if why == "" and record.suspended:
		return F_SUSPENDED
	return why


func holds(cid: String) -> bool:
	return record != null and record.chosen.has(cid) and faithless() == ""


## The pick on show: {kind, level, open (character cards offered), reason (why not)}
func slot_now() -> Dictionary:
	if run == null:
		return {"kind": K_NONE, "level": 0, "open": false, "reason": X_NO_TRIP}
	var out := pick_kind(practice_level())
	out["open"] = false
	out["reason"] = ""
	if String(out["kind"]) != K_SLOT:
		return out
	var why := faithless()
	if why == "" and record.chosen.size() >= MAX_CARDS:
		why = S_FULL
	if why == "":
		var any := false
		for cid in card_ids():
			if playable(cid) and has_system(run, cid) and not record.chosen.has(cid):
				any = true
		if not any:
			why = S_ALL_TAKEN
	out["open"] = why == ""
	out["reason"] = why
	return out


## The eight cards for the slot on show: [{id, kind, state (C_*), why}]
func card_rows() -> Array[Dictionary]:
	var st := slot_now()
	var out: Array[Dictionary] = []
	for cid in card_ids():
		var row := {"id": cid, "kind": kind_of(cid), "state": C_OPEN, "why": ""}
		if run == null or not has_system(run, cid):
			row["state"] = C_HIDDEN
		elif record.chosen.has(cid):
			row["state"] = C_TAKEN
		elif not playable(cid):
			row["state"] = C_RULES
			row["why"] = _waiting(cid)
		elif not bool(st["open"]):
			row["state"] = C_CLOSED
			row["why"] = String(st["reason"]) if String(st["kind"]) == K_SLOT else String(st["kind"])
		else:
			row["why"] = _waiting(cid)
		out.append(row)
	return out


## Can this practice settle [param cid] (a practice that wires more cards says so here)
func playable(cid: String) -> bool:
	return wired(cid)


## A condition a card is missing right now ("" = none). 01S3 (the 2026-12-16 version) spends no ambush use
func _waiting(cid: String) -> String:
	if cid in ["01S1", "01S2"] and ambush_left() <= 0:
		return H_NO_AMBUSH
	return ""


func ambush_left() -> int:
	return run.skills.uses_of(AMBUSH) if run != null and run.skills != null else 0


## What choosing [param cid] gives now and when it is next usable (read only): {id, ambush (uses left), event (a
## ransom is on the balance), why (a condition missing now)}
func preview(cid: String) -> Dictionary:
	return {"id": cid, "ambush": ambush_left(), "event": not event.is_empty(), "why": _waiting(cid) if run != null else ""}


## The real generic fallback cards of the slot on show (the module deals them if not on display)
func generic_ids() -> Array[String]:
	if run == null or practice_level().pending() <= 0:
		return [] as Array[String]
	var out: Array[String] = []
	for x in practice_level().offer():
		out.append(String(x))
	return out


## Take character card [param cid] on the slot on show: the slot is spent (the generic cards on display go), the
## card is recorded. {reason}
func take_card(cid: String) -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP}
	var st := slot_now()
	if String(st["kind"]) != K_SLOT or record.slots.any(func(x): return int(x["level"]) == int(st["level"])):
		return {"reason": X_NOT_SLOT}
	var row := {}
	for r in card_rows():
		if String(r["id"]) == cid:
			row = r
	if row.is_empty() or String(row["state"]) != C_OPEN:
		return {"reason": X_CARD}
	var lv := practice_level()
	lv.offer()
	spend_slot(lv)
	record.chosen.append(cid)
	record.slots.append({"level": int(st["level"]), "took": cid, "card": true})
	return {"reason": ""}


## Take generic card [param i] of the pick on show through the real module. On a qual slot it is recorded as the
## slot's choice. {reason, id}
func take_generic(i: int) -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP, "id": ""}
	var st := pick_kind(practice_level())
	var ids := generic_ids()
	if i < 0 or i >= ids.size():
		return {"reason": X_BAD_INDEX, "id": ""}
	var got := _pick(i)
	if got != &"" and String(st["kind"]) == K_SLOT:
		record.slots.append({"level": int(st["level"]), "took": String(got), "card": false})
	return {"reason": "" if got != &"" else X_BAD_INDEX, "id": String(got)}


## Skip the slot on show through the real skip (it needs a skip left: the pantheon gives them; the practice can
## construct one). The slot is spent, nothing comes back for it. {reason}
func skip_slot() -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP}
	var st := slot_now()
	if String(st["kind"]) != K_SLOT:
		return {"reason": X_NOT_SLOT}
	if not practice_level().skip():
		return {"reason": X_NO_SKIP}
	record.slots.append({"level": int(st["level"]), "took": "", "card": false})
	return {"reason": ""}


## Go on to the next normal qual slot: levels up when nothing is owed; normal picks, the opening slot and
## repicks on the way take their first card (the practice's policy). {reason, auto: [{level, kind, id}]}
func advance() -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP, "auto": []}
	if not event.is_empty():
		return {"reason": X_EVENT_OPEN, "auto": []}
	var lv := practice_level()
	var auto: Array[Dictionary] = []
	if String(pick_kind(lv)["kind"]) == K_SLOT:
		return {"reason": X_ON_SLOT, "auto": auto}
	var last: int = lv.rules().qual_levels.max()
	for _i in 400:
		var k := pick_kind(lv)
		if String(k["kind"]) == K_SLOT:
			return {"reason": "", "auto": auto}
		if lv.pending() <= 0:
			if lv.level() >= last:
				return {"reason": X_LAST, "auto": auto}
			level_up(lv)
			continue
		lv.offer()
		var got := _pick(0)
		if got == &"":
			break
		auto.append({"level": int(k["level"]), "kind": String(k["kind"]), "id": String(got)})
	return {"reason": X_LAST, "auto": auto}


func _pick(i: int) -> StringName:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = _uid_at
	var got := practice_level().pick(i)
	_uid_at = ItemInstance._next_uid
	ItemInstance._next_uid = saved
	return got
#endregion


#region ransom
## Open a ransom on the copy: a lost fight at battle node [param node_id] (constructed; -1 = the first battle node)
## put through the real offer. {reason, event}
func open_event(node_id: int = -1) -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP}
	if not event.is_empty():
		return {"reason": X_EVENT_OPEN}
	var ev := run.events
	var node := ev.graph.get_node(node_id) if node_id >= 0 and ev.graph.has_node(node_id) else battle_node(run)
	if node == null:
		return {"reason": X_NO_OFFER}
	var type := node.type
	var cost := ev.loss_cost_for(type, node.content)
	if cost <= 0 or not ev._offer_ransom(node, type, node.content, cost):
		return {"reason": X_NO_OFFER}
	record.made += 1
	event = {"id": "c%d:e%d" % [record.chapter, record.made], "node": node.id, "type": String(type), "base": int(ev.pending_ransom.get("price", 0)), "parts": 1}
	tray.clear()
	haggle_on = false
	return {"reason": "", "event": event}


## Constructed: one more lost fight joins the balance on show (a hunter after a failed escape); the real offer adds
## it up. {reason}
func add_loss() -> Dictionary:
	if run == null or event.is_empty():
		return {"reason": X_NO_EVENT}
	var ev := run.events
	var node := ev.graph.get_node(int(event["node"])) if ev.graph.has_node(int(event["node"])) else null
	if node == null or not ev._offer_ransom(node, node.type, node.content, ev.loss_cost_for(node.type, node.content)):
		return {"reason": X_NO_OFFER}
	event["base"] = int(ev.pending_ransom.get("price", 0))
	event["parts"] = int(event["parts"]) + 1
	drop_idle_haggle()
	return {"reason": ""}


## The copy's board items and whether each can go on the tray: [{uid, id, value, why, on}]
func tray_rows() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null:
		return out
	var items := run.board.items()
	items.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for inst in items:
		out.append({"uid": inst.uid, "id": String(inst.def.id), "value": run.events.ransom_value_of(inst), "why": offer_why(run, inst),
			"on": tray.has(inst.uid)})
	return out


## Put item [param uid] of the copy on the tray. Returns the reason it cannot ("" = done)
func put(uid: int) -> String:
	if run == null or event.is_empty():
		return X_NO_EVENT
	if tray.has(uid):
		return T_ON
	var why := offer_why(run, run.board.get_item(uid))
	if why == "":
		tray.append(uid)
		drop_idle_haggle()
	return why


## Take item [param uid] back off the tray
func take_back(uid: int) -> bool:
	if not tray.has(uid):
		return false
	tray.erase(uid)
	drop_idle_haggle()
	return true


func tray_items() -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for uid in tray:
		var inst := run.board.get_item(uid) if run != null else null
		if inst != null:
			out.append(inst)
	return out


func tray_values() -> Array:
	return tray_items().map(func(inst: ItemInstance) -> int: return run.events.ransom_value_of(inst))


## The tray item 01P2 counts 1.5 times: the highest value, the first put on among equals (-1 = none)
func neg_item() -> int:
	var best := -1
	var top := 0
	for inst in tray_items():
		var v := run.events.ransom_value_of(inst)
		if v > top:
			top = v
			best = inst.uid
	return best


## Why 01S2 cannot be used on the balance on show ("" = it can)
func haggle_why() -> String:
	if event.is_empty():
		return X_NO_EVENT
	if not holds(HAGGLE):
		return H_PAUSED if record.chosen.has(HAGGLE) else H_NOT_HELD
	if String(event["type"]) == "core":
		return H_CORE
	if int(event["base"]) <= 0:
		return H_FREE
	if record.haggled.has(String(event["id"])):
		return H_USED
	if ambush_left() <= 0:
		return H_NO_AMBUSH
	if _owed(false) <= 0:
		return H_COVERED
	if haggle_saving() <= 0:
		return H_NO_SAVING
	return ""


## QA-Faithless-Choice: coins still owed on the balance on show with the tray as it is and Negotiation as held, with
## or without 01S2
func _owed(haggle: bool) -> int:
	if event.is_empty() or run == null:
		return 0
	return int(offer_quote(int(event["base"]), tray_values(), holds(NEG), haggle)["due"])


## QA-Faithless-Choice: coins 01S2 really saves on the balance on show (same tray, same Negotiation): owed without it
## minus owed with it. The haggle is usable only when this is above 0
func haggle_saving() -> int:
	return maxi(0, _owed(false) - _owed(true))


## QA-Faithless-Choice: the tray or the balance changed and 01S2 no longer saves anything: switch it off (it does
## not come back on by itself if coins are owed again). Returns true when it was switched off
func drop_idle_haggle() -> bool:
	if haggle_on and haggle_why() != "":
		haggle_on = false
		return true
	return false


## Switch 01S2 on / off for the balance on show (nothing is spent until the deal). Returns the reason it cannot
func set_haggle(on: bool) -> String:
	var why := haggle_why()
	if on and why != "":
		return why
	haggle_on = on
	return ""


## The balance as it stands (tray, the cards held, the haggle switch)
func current_quote() -> Dictionary:
	if event.is_empty():
		return {}
	return offer_quote(int(event["base"]), tray_values(), holds(NEG), haggle_on and haggle_why() == "")


## The four ways for the balance and tray on show: no card, 01P2 only, 01S2 only, both
func compare() -> Array[Dictionary]:
	var base := int(event.get("base", 0))
	var values := tray_values()
	return [offer_quote(base, values, false, false), offer_quote(base, values, true, false), offer_quote(base, values, false, true),
		offer_quote(base, values, true, true)] as Array[Dictionary]


## Pay through the real payment: the owed coins and the tray items. The real offer's price is lowered by the two
## cards' parts first (constructed: the formal hook would pass them in); the ambush use is taken only when the deal is
## done, as a bare count (no ambush is armed). The tray items go to the other side. {reason, quote}
func pay() -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP}
	if event.is_empty():
		return {"reason": X_NO_EVENT}
	var ev := run.events
	if ev.pending_ransom.is_empty():
		return {"reason": X_PAID}
	var q := current_quote()
	var saved := haggle_saving() if int(q["haggle_off"]) > 0 else 0     # QA-Faithless-Choice: what the ambush use really buys
	var coins := int(q["due"])
	if not run.wallet.can_afford(coins):
		return {"reason": X_SHORT, "quote": q}
	var keep := int(ev.pending_ransom["price"])
	ev.pending_ransom["price"] = keep - int(q["neg_extra"]) - int(q["haggle_off"])
	var given := tray_items()
	var why := ev.pay_ransom(coins, given)
	if why != "":
		ev.pending_ransom["price"] = keep
		return {"reason": X_SHORT, "quote": q}
	for inst in given:
		run.board.remove(inst.uid)
	var id := String(event["id"])
	if saved > 0:
		run.skills.uses_left[String(AMBUSH)] = ambush_left() - 1
		record.haggled[id] = true
	if not record.paid.has(id):
		record.paid.append(id)
	event = {}
	tray.clear()
	haggle_on = false
	return {"reason": "", "quote": q, "given": given.size(), "saved": saved}


## Refuse (the real refusal: Vitality as before). The tray items stay in the bag; the haggle is not spent
func refuse() -> Dictionary:
	if run == null or event.is_empty():
		return {"reason": X_NO_EVENT}
	run.events.refuse_ransom()
	event = {}
	tray.clear()
	haggle_on = false
	return {"reason": ""}


## The first battle node with an enemy on the copy's map
static func battle_node(r: RunState) -> MapNode:
	var ids := r.events.graph.node_ids()
	ids.sort()
	for id in ids:
		var n := r.events.graph.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			return n
	return null
#endregion


#region save, chapter, faith
func save() -> Dictionary:
	if run == null:
		return {}
	var ev := event.duplicate()
	if not ev.is_empty():
		ev["tray"] = tray.duplicate()
	return {"run": RunSave.to_text(run), "record": JSON.stringify(record.to_dict()), "event": JSON.stringify(ev), "haggle": haggle_on}


## Load a practice save: the run through the real save reader, the record and the open event as saved
func load_save(d: Dictionary) -> Dictionary:
	if _closed:
		return {"reason": X_CLOSED}
	var got := read_run(String(d.get("run", "")), _src)
	if got == null:
		return {"reason": X_BAD_SAVE}
	_drop_run()
	run = got
	_wire(run)
	record = Record.restore(_json(String(d.get("record", ""))))
	var e: Variant = _json(String(d.get("event", "{}")))
	event = {}
	tray.clear()
	if e is Dictionary and not (e as Dictionary).is_empty() and not run.events.pending_ransom.is_empty():
		event = {"id": String(e.get("id", "")), "node": int(e.get("node", -1)), "type": String(e.get("type", "")), "base": int(e.get("base", 0)),
			"parts": int(e.get("parts", 1))}
		for uid in e.get("tray", []):
			if run.board.get_item(int(uid)) != null and not tray.has(int(uid)):
				tray.append(int(uid))
	haggle_on = bool(d.get("haggle", false)) and not event.is_empty()
	drop_idle_haggle()     # QA-Faithless-Choice: an old save with the switch on where it saves nothing reads back off
	return {"reason": "", "notes": record.notes}


## Constructed chapter change: the practice run goes through the save and back, the record's chapter goes up one;
## chosen cards, spent slots, accepted ransoms and spent haggles stay
func change_chapter() -> Dictionary:
	if run == null:
		return {"reason": X_NO_TRIP}
	if not event.is_empty():
		return {"reason": X_EVENT_OPEN}
	var got := load_save(save())
	if String(got["reason"]) == "":
		record.chapter += 1
	return got


## The explicit faithless cannot change faith (the formal rule today): refused, nothing changes
func convert_to(_god: StringName) -> Dictionary:
	if run == null:
		return {"reason": X_NO_TRIP}
	return {"reason": X_LOCKED}


## Constructed pause / resume (a future faith switch): counting and the cards stop, nothing is given back or again
func set_suspended(on: bool) -> void:
	if record != null:
		record.suspended = on


func close() -> void:
	_drop_run()
	record = null
	event = {}
	tray.clear()
	_closed = true


func _drop_run() -> void:
	if run != null:
		run.dispose()
	run = null


## What the formal flow wires on a run (GameFlow turns the ransom offer on); nothing else
static func _wire(r: RunState) -> void:
	r.events.offer_ransom = true


## One level up for the practice run: xp set to the next level, nothing else
static func level_up(lv: LevelModule) -> void:
	var to := lv.level() + 1
	lv.xp = float(lv.rules().total_for(to))
	lv.level_seen = maxi(lv.level_seen, to)


## Spend the qual slot on show without taking a card from it (what a formal hook would do; the module's own
## counter for a plain qual slot)
static func spend_slot(lv: LevelModule) -> void:
	lv.qual_done += 1
	lv.offer_ids.clear()
	lv.offer_qual = false


## An independent copy through the save format (item uids from [constant UID_BASE]); the character is wired back
## the way loading a save does
static func copy_run(from: RunState) -> RunState:
	if from == null:
		return null
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var copy := RunState.from_dict(from.to_dict(), from.chapter, from.items, from.enemies, from.sets)
	ItemInstance._next_uid = saved
	if copy != null:
		_hold(copy, from)
	return copy


static func read_run(text: String, like: RunState) -> RunState:
	if text == "" or like == null or not (_json(text) is Dictionary):
		return null
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = UID_BASE
	var got := RunSave.from_text(text, like.items, like.enemies, like.sets)
	ItemInstance._next_uid = saved
	if got != null:
		_hold(got, like)
	return got


static func _hold(copy: RunState, from: RunState) -> void:
	copy.faith_defs = from.faith_defs
	copy.buff_defs = from.buff_defs
	if from.character != null:
		copy.set_character(from.character)


static func _json(text: String) -> Variant:
	var j := JSON.new()
	return j.data if j.parse(text) == OK else null
#endregion

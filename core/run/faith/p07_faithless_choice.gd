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
## - prices ([method quote]): the real ransom offer ([method NodeEvents.ransom_price] through the real offer), then
##   01P2 (8 % a layer from accepted ransoms of different events while faithless, at most 3) or 01S2 (15 % once per
##   event, at least 1 coin): the higher one is used, never both.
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
const NEG_PCT := 8
const NEG_MAX := 3
const HAGGLE_PCT := 15
const HAGGLE_MIN := 1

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


## The price of one ransom: [param base] = the real offer, [param n_layers] = 01P2 layers in effect (0 = not held),
## [param haggle] = 01S2 used on it. {base, neg_pct, haggle_pct, used (Q_*), off, pay}
static func quote(base: int, n_layers: int, haggle: bool) -> Dictionary:
	var neg := NEG_PCT * clampi(n_layers, 0, NEG_MAX)
	var hg := HAGGLE_PCT if haggle and base > 0 else 0
	var out := {"base": base, "neg_pct": neg, "haggle_pct": hg, "used": Q_NONE, "off": 0, "pay": maxi(0, base)}
	if base <= 0 or (neg <= 0 and hg <= 0):
		return out
	var pct := maxi(neg, hg)
	out["used"] = Q_HAGGLE if hg > neg else Q_NEG
	out["off"] = floori(float(base * pct) / 100.0)
	var due := base - int(out["off"])
	out["pay"] = maxi(HAGGLE_MIN, due) if out["used"] == Q_HAGGLE else maxi(0, due)
	out["off"] = base - int(out["pay"])
	return out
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
	## Accepted ransoms while faithless: event ids (one per event)
	var paid: Array[String] = []
	## Events the haggle was used on: {event id: true}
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
## The ransom on the balance now: {id, node, type, base} ({} = none)
var event: Dictionary = {}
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


## 01P2 layers in effect now (0 when not held or paused)
func layers() -> int:
	return mini(NEG_MAX, record.paid.size()) if holds(NEG) else 0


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
			if wired(cid) and has_system(run, cid) and not record.chosen.has(cid):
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
		elif not wired(cid):
			row["state"] = C_RULES
			row["why"] = _waiting(cid)
		elif not bool(st["open"]):
			row["state"] = C_CLOSED
			row["why"] = String(st["reason"]) if String(st["kind"]) == K_SLOT else String(st["kind"])
		out.append(row)
	return out


## A condition a rules-only card is missing right now ("" = none)
func _waiting(cid: String) -> String:
	if cid in ["01S1", "01S3"] and run.skills != null and run.skills.uses_of(&"ambush") <= 0:
		return "no_ambush"
	return ""


## What choosing [param cid] gives now and when it is next usable (read only): {now, next, layers, held}
func preview(cid: String) -> Dictionary:
	var out := {"id": cid, "layers": 0, "paid": record.paid.size() if record != null else 0}
	if cid == NEG:
		out["layers"] = mini(NEG_MAX, record.paid.size())
	return out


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
	event = {"id": "c%d:e%d" % [record.chapter, record.made], "node": node.id, "type": String(type), "base": int(ev.pending_ransom.get("price", 0))}
	haggle_on = false
	return {"reason": "", "event": event}


## Why the haggle is not offered on the event on the balance ("" = it is)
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
	return ""


## Switch the haggle on / off for the event on the balance (nothing is spent until paid). Returns the reason it cannot
func set_haggle(on: bool) -> String:
	var why := haggle_why()
	if on and why != "":
		return why
	haggle_on = on
	return ""


## The price of the event on the balance as it stands
func current_quote() -> Dictionary:
	if event.is_empty():
		return {}
	return quote(int(event["base"]), layers(), haggle_on and haggle_why() == "")


## The four ways to pay the same event: none, 01P2 only, 01S2 only, both ([param neg_layers] = layers to show)
func compare(neg_layers: int) -> Array[Dictionary]:
	var base := int(event.get("base", 0))
	return [quote(base, 0, false), quote(base, neg_layers, false), quote(base, 0, true), quote(base, neg_layers, true)] as Array[Dictionary]


## Pay the event on the balance at the current quote through the real payment. The real offer's price is set to the
## quote first (constructed: the formal hook would pass the discount in). {reason, quote}
func pay() -> Dictionary:
	if _closed or run == null:
		return {"reason": X_NO_TRIP}
	if event.is_empty():
		return {"reason": X_NO_EVENT}
	var ev := run.events
	if ev.pending_ransom.is_empty():
		return {"reason": X_PAID}
	var q := current_quote()
	if not run.wallet.can_afford(int(q["pay"])):
		return {"reason": X_SHORT, "quote": q}
	var keep := int(ev.pending_ransom["price"])
	ev.pending_ransom["price"] = int(q["pay"])
	var why := ev.pay_ransom(int(q["pay"]))
	if why != "":
		ev.pending_ransom["price"] = keep
		return {"reason": X_SHORT, "quote": q}
	var id := String(event["id"])
	if faithless() == "" and not record.paid.has(id):
		record.paid.append(id)     # only later quotes see it
	if String(q["used"]) == Q_HAGGLE:
		record.haggled[id] = true
	event = {}
	haggle_on = false
	return {"reason": "", "quote": q}


## Refuse (the real refusal: Vitality as before). Not an accepted ransom; the haggle is not spent
func refuse() -> Dictionary:
	if run == null or event.is_empty():
		return {"reason": X_NO_EVENT}
	run.events.refuse_ransom()
	event = {}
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
	return {"run": RunSave.to_text(run), "record": JSON.stringify(record.to_dict()), "event": JSON.stringify(event), "haggle": haggle_on}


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
	if e is Dictionary and not (e as Dictionary).is_empty() and not run.events.pending_ransom.is_empty():
		event = {"id": String(e.get("id", "")), "node": int(e.get("node", -1)), "type": String(e.get("type", "")), "base": int(e.get("base", 0))}
	haggle_on = bool(d.get("haggle", false)) and not event.is_empty()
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

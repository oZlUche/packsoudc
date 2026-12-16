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
## - The ransom: the real offer on the scale ([member NodeEvents.pending_ransom], merged when a second loss joins it)
##   keeps one event id ([constant EVENT_KEY], given the first time the scale is read; saved with the offer). 01P2
##   counts the dearest tray item 1.5 times (the first put on among equals), the extra capped at 25 % of the original
##   total; 01S2 may give one ambush use left for 40 % of the original total, once an event and only when it really
##   lowers the coins owed. Both come from [method P07FaithlessChoice.offer_quote] (rounded down each, no change). The
##   one write is [method GameFlow.pay_ransom]: a stale confirmation (event, total, tray, haggle, uses left or coins
##   owed changed) is refused before anything moves; a deal spends the ambush use only when the haggle saved coins.
##
## The record: {v, declared, slots: [{level, took, card}], chosen: [card id], events: n, paid: [event id],
## haggled: [event id]}.
class_name P07FaithlessRun
extends RefCounted

const VERSION := 1
## MetaState flag: the pantheon picker's 「无信者」 was the last explicit pick (a god pick clears it)
const FLAG := &"p07_faithless_pick"
## Cards of Andreus's table the real run settles (01P2 Negotiation, 01S2 Haggle); in table order
const WIRED: Array[String] = ["01P2", "01S2"]
## Why: no record on this run (an older save, or a run started before this card)
const R_OLD := "old_save"
const NEG := "01P2"
const HAGGLE := "01S2"
const AMBUSH := &"ambush"
## Key in [member NodeEvents.pending_ransom]: the event id of this scale
const EVENT_KEY := "fl_event"
## The confirmation no longer matches the scale
const X_STALE := "stale"

const TEXT := {
	"c_01P2": {"zh": "谈判", "en": "Negotiation"},
	"c_01S2": {"zh": "讨个价", "en": "Haggle"},
	# QA-Faithless-Choice（验收 sun-and-faithless 第 4 条首行；sun-preview 详情定稿）
	"r_01P2": {"zh": "托盘中最值钱的一件多抵一半，最多抵原报价的 25%\n向下取整。同价取先放的一件。实物不找零。",
		"en": "Top tray item adds half its value, capped at 25% of the asking price.\nRound down. First item wins ties. No change for items."},
	"r_01S2": {"zh": "成交时用 1 次偷袭，最多抵原报价的 40%\n向下取整。成交且省金才扣 1 次偷袭。实物不找零。",
		"en": "Spend 1 Ambush on a deal to cover up to 40% of the asking price.\nRound down. Spend 1 Ambush only if the deal saves gold. No change for items."},
	# QA-Faithless-Choice（同上第 3 条）：牌面写常驻 / 主动，不只凭颜色或圆章辨认
	"k_01P2": {"zh": "常驻", "en": "Passive"},
	"k_01S2": {"zh": "主动", "en": "Active"},
	"ribbon": {"zh": "专属", "en": "Exclusive"},     # sun-preview 定稿
	"d_head": {"zh": "安德烈乌斯的门道", "en": "Andreus's ways"},
	"d_price": {"zh": "原总报价 %d 金", "en": "Asked in all: %d coins"},
	"d_tray": {"zh": "托盘估值 %d", "en": "Tray worth %d"},
	"d_neg": {"zh": "谈判：【%s】多抵 %d", "en": "Negotiation: %s covers %d more"},
	"d_neg_cap": {"zh": "（到了上限）", "en": " (at the cap)"},
	"d_neg_none": {"zh": "谈判：托盘上还没有东西", "en": "Negotiation: the tray is empty"},
	"d_haggle_on": {"zh": "讨个价：抵 %d，成交时交出 1 次偷袭", "en": "Haggle: covers %d, one ambush use given on the deal"},
	"d_haggle_save": {"zh": "用 1 次偷袭，少付 %d 金", "en": "Use 1 ambush to save %d gold."},
	"d_ambush": {"zh": "偷袭 %d 次 → 成交后 %d 次", "en": "Ambush %d → %d after the deal"},
	"d_due": {"zh": "还需补 %d 金", "en": "%d coins still to add"},
	"d_pay": {"zh": "成交扣 %d 金", "en": "You will pay %d gold"},     # acceptance#sun-live：补足后写最终扣款，成交前不写成已扣
	"d_over": {"zh": "多出 %d，不找零", "en": "%d over, no change"},
	"k_haggle": {"zh": "讨个价", "en": "Haggle"},
	"k_haggle_off": {"zh": "取消讨价", "en": "Cancel haggle"},     # QA-Faithless-Choice（验收第 5 条）：「讨个价 / 取消讨价」
	"h_used": {"zh": "讨个价：这一回已经用过", "en": "Haggle: used on this one already"},
	"h_no_ambush": {"zh": "讨个价：偷袭次数用完了", "en": "Haggle: no ambush use left"},
	"h_covered": {"zh": "已抵足，无需讨价", "en": "Already covered."},
	"h_no_saving": {"zh": "这次讨价省不了钱", "en": "No savings on this offer."},
	"h_free": {"zh": "讨个价：这一回不用付钱", "en": "Haggle: nothing to pay"},
	"stale": {"zh": "天平有变，请重新确认。", "en": "Offer changed. Confirm again."},     # sun-preview 定稿
	# QA-Faithless-Choice（sun-and-faithless 第 1 条中文原文；英文为草稿）：旧档没有选择记录时，出发页无信者那一格下的轻提示
	"hint_old": {"zh": "再选一次无信者即可启用专属牌", "en": "Choose Faithless again to enable exclusive cards."},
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
	run.faithless_run = {"v": VERSION, "declared": is_declared, "slots": [], "chosen": [], "events": 0, "paid": [], "haggled": []}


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
	var paid: Array = []
	for e in d.get("paid", []):
		if not paid.has(String(e)):
			paid.append(String(e))
	var haggled: Array = []
	for e in d.get("haggled", []):
		if not haggled.has(String(e)):
			haggled.append(String(e))
	return {"v": VERSION, "declared": bool(d.get("declared", false)), "slots": rows, "chosen": picked,
		"events": maxi(0, int(d.get("events", 0))), "paid": paid, "haggled": haggled}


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


#region the ransom
## A ransom is on the scale and Andreus holds Negotiation or Haggle in effect now
static func in_play(run: RunState) -> bool:
	return run != null and run.events != null and not run.events.pending_ransom.is_empty() and (holds(run, NEG) or holds(run, HAGGLE))


## The scale's event id ("" = none); [param bind] gives one the first time (kept in the offer, saved with it)
static func event_id(run: RunState, bind: bool = true) -> String:
	if run == null or run.events == null or run.events.pending_ransom.is_empty():
		return ""
	var pr := run.events.pending_ransom
	if pr.has(EVENT_KEY):
		return String(pr[EVENT_KEY])
	if not bind or not has_record(run):
		return ""
	var n := int(run.faithless_run.get("events", 0)) + 1
	run.faithless_run["events"] = n
	pr[EVENT_KEY] = "r%d" % n
	return String(pr[EVENT_KEY])


static func _list(run: RunState, key: String) -> Array:
	if not has_record(run):
		return []
	if not (run.faithless_run.get(key, null) is Array):
		run.faithless_run[key] = []
	return run.faithless_run[key]


static func ambush_left(run: RunState) -> int:
	return run.skills.uses_of(AMBUSH) if run != null and run.skills != null else 0


static func _values(run: RunState, given: Array) -> Array:
	return given.map(func(inst) -> int: return run.events.ransom_value_of(inst as ItemInstance))


## The tray item Negotiation counts 1.5 times: the dearest, the first put on among equals (-1 = none)
static func neg_uid(run: RunState, given: Array) -> int:
	var best := -1
	var top := 0
	for inst in given:
		var v := run.events.ransom_value_of(inst as ItemInstance)
		if v > top:
			top = v
			best = (inst as ItemInstance).uid
	return best


static func _owed(run: RunState, given: Array, haggle: bool) -> int:
	return int(P07FaithlessChoice.offer_quote(int(run.events.pending_ransom.get("price", 0)), _values(run, given), holds(run, NEG), haggle)["due"])


## Coins Haggle really saves on the scale as it is (same tray, same Negotiation)
static func saving(run: RunState, given: Array) -> int:
	if run == null or run.events.pending_ransom.is_empty():
		return 0
	return maxi(0, _owed(run, given, false) - _owed(run, given, true))


## Why Haggle cannot be switched on now ("" = it can): P07FaithlessChoice H_* reasons
static func haggle_why(run: RunState, given: Array) -> String:
	if run == null or run.events.pending_ransom.is_empty():
		return P07FaithlessChoice.X_NO_EVENT
	if not holds(run, HAGGLE):
		return P07FaithlessChoice.H_PAUSED if chosen(run).has(HAGGLE) else P07FaithlessChoice.H_NOT_HELD
	if int(run.events.pending_ransom.get("price", 0)) <= 0:
		return P07FaithlessChoice.H_FREE
	if _list(run, "haggled").has(event_id(run, false)):
		return P07FaithlessChoice.H_USED
	if ambush_left(run) <= 0:
		return P07FaithlessChoice.H_NO_AMBUSH
	if _owed(run, given, false) <= 0:
		return P07FaithlessChoice.H_COVERED
	if saving(run, given) <= 0:
		return P07FaithlessChoice.H_NO_SAVING
	return ""


## The scale as it stands: the 1T quote plus {event, tray (uids in order), neg_uid, haggle (used), saving, ambush,
## ambush_after, credit (what the cards add to the pan)}. [param haggle] = the switch on the screen ({} = no ransom)
static func quote(run: RunState, given: Array, haggle: bool) -> Dictionary:
	if run == null or run.events == null or run.events.pending_ransom.is_empty():
		return {}
	var use := haggle and haggle_why(run, given) == ""
	var q := P07FaithlessChoice.offer_quote(int(run.events.pending_ransom.get("price", 0)), _values(run, given), holds(run, NEG), use)
	q["event"] = event_id(run)
	q["tray"] = given.map(func(inst) -> int: return (inst as ItemInstance).uid)
	q["neg_uid"] = neg_uid(run, given) if holds(run, NEG) else -1
	q["haggle"] = use
	q["saving"] = saving(run, given) if use else 0
	q["ambush"] = ambush_left(run)
	q["ambush_after"] = ambush_left(run) - (1 if use else 0)
	q["credit"] = int(q["neg_extra"]) + int(q["haggle_off"])
	return q


## What the screen confirms: the scale as it showed it
static func stamp(q: Dictionary) -> Dictionary:
	return {"event": q.get("event", ""), "price": q.get("price", 0), "tray": q.get("tray", []), "haggle": q.get("haggle", false),
		"ambush": q.get("ambush", 0), "due": q.get("due", 0)}


## Before the one write: {reason, credit, quote}. Not in play = no credit. [param deal] = the screen's [method stamp]
## ({} = no confirmation to check: Negotiation still counts by itself, Haggle stays off)
static func plan(run: RunState, given: Array, deal: Dictionary) -> Dictionary:
	if not in_play(run):
		return {"reason": "", "credit": 0, "quote": {}}
	var q := quote(run, given, bool(deal.get("haggle", false)))
	if not deal.is_empty() and JSON.stringify(stamp(q)) != JSON.stringify(stamp(deal)):
		return {"reason": X_STALE, "credit": 0, "quote": q}
	return {"reason": "", "credit": int(q["credit"]), "quote": q}


## After the deal went through ([method NodeEvents.pay_ransom] returned ""): the ambush use only when Haggle saved
## coins, the event recorded once
static func after_pay(run: RunState, made: Dictionary) -> void:
	var q: Dictionary = made.get("quote", {})
	var id := String(q.get("event", ""))
	if q.is_empty() or id == "":
		return
	if bool(q.get("haggle", false)) and int(q.get("saving", 0)) > 0 and not _list(run, "haggled").has(id):
		if run.skills.spend_use(AMBUSH):
			_list(run, "haggled").append(id)
	if not _list(run, "paid").has(id):
		_list(run, "paid").append(id)


## Player-facing lines at the top of the scale's column (QA-Faithless-Choice, ruling 5): the asking price, the tray, and
## Negotiation's item by name with what it adds. The Haggle row ([method haggle_line], [method ambush_line]) sits in the
## middle and what is still owed ([method due_lines]) at the bottom
static func lines(run: RunState, q: Dictionary, given: Array) -> Array[String]:
	var out: Array[String] = []
	if q.is_empty():
		return out
	out.append(tx("d_price") % int(q["price"]))
	out.append(tx("d_tray") % int(q["items"]))
	if holds(run, NEG):
		var uid := int(q.get("neg_uid", -1))
		var named := ""
		for inst in given:
			if (inst as ItemInstance).uid == uid:
				named = Names.of((inst as ItemInstance).def)
		if uid < 0:
			out.append(tx("d_neg_none"))
		else:
			var capped := int(q["neg_extra"]) < floori(float(int(q["top"]) * P07FaithlessChoice.NEG_EXTRA_PCT) / 100.0)
			out.append(tx("d_neg") % [named, int(q["neg_extra"])] + (tx("d_neg_cap") if capped else ""))
	return out


## Ambush uses now and after the deal, next to the Haggle key ("" = Haggle not held)
static func ambush_line(run: RunState, q: Dictionary) -> String:
	if q.is_empty() or not holds(run, HAGGLE):
		return ""
	return tx("d_ambush") % [int(q["ambush"]), int(q["ambush_after"])]


## The bottom of the column: with [param coins] on the pan, what is still owed, or once covered what the deal takes
## (sun-preview: the final charge shown before the deal); then what the items are over (no change)
static func due_lines(q: Dictionary, coins: int = 0) -> Array[String]:
	var out: Array[String] = []
	if q.is_empty():
		return out
	var short := maxi(0, int(q["due"]) - coins)
	out.append(tx("d_due") % short if short > 0 else tx("d_pay") % coins)
	if int(q["over"]) > 0:
		out.append(tx("d_over") % int(q["over"]))
	return out


#region coins on the scale (sun-preview: the gold saved is the gold really paid)
## The most coins this scale takes: what the quote still needs ({} = the plain scale, no cap = -1)
static func coin_cap(q: Dictionary) -> int:
	return -1 if q.is_empty() else maxi(0, int(q["due"]))


## The plus key: [param step] more, the last step only fills the gap, never past what the wallet holds
static func step_up(coins: int, q: Dictionary, balance: int, step: int) -> int:
	var cap := coin_cap(q)
	var to := coins + step if cap < 0 else mini(coins + step, maxi(cap, coins))
	return clampi(to, 0, maxi(balance, 0))


## The minus key: back to the step below (14 → 10 → 0) on this scale; the plain scale takes [param step] off as before
static func step_down(coins: int, q: Dictionary, step: int) -> int:
	if coin_cap(q) < 0 or step <= 0:
		return maxi(0, coins - step)
	var off := coins % step
	return maxi(0, coins - (off if off > 0 else step))


## After the tray or Haggle changed: coins over what is now owed come down to it; never raised
static func fit_coins(coins: int, q: Dictionary) -> int:
	var cap := coin_cap(q)
	return coins if cap < 0 else mini(coins, cap)
#endregion


## The departure page's faithless shrine: the soft hint for a save with no recorded choice (sun-and-faithless 1):
## trial on, faith open, faithless now (no god, no visit), and no explicit pick written. Picking 无信者 writes it
static func old_save_hint(meta: MetaState, trial_on: bool, faith_on: bool) -> bool:
	return meta != null and trial_on and faith_on and Pantheon.choice(meta) == &"" and meta.visiting == &"" and meta.flag(FLAG) == 0


## The line under the Haggle key: what it saves now, or why it cannot be used ("" = Haggle not held)
static func haggle_line(run: RunState, given: Array) -> String:
	if not holds(run, HAGGLE):
		return ""
	var because := haggle_why(run, given)
	match because:
		"":
			return tx("d_haggle_save") % saving(run, given)
		P07FaithlessChoice.H_USED:
			return tx("h_used")
		P07FaithlessChoice.H_NO_AMBUSH:
			return tx("h_no_ambush")
		P07FaithlessChoice.H_COVERED:
			return tx("h_covered")
		P07FaithlessChoice.H_NO_SAVING:
			return tx("h_no_saving")
		P07FaithlessChoice.H_FREE:
			return tx("h_free")
	return ""
#endregion


#region text
static func card_name(cid: String) -> String:
	return tx("c_" + cid)


static func card_rules(cid: String) -> String:
	return tx("r_" + cid)


## 常驻 / 主动（QA-Faithless-Choice）
static func card_kind(cid: String) -> String:
	return tx("k_" + cid)


## 圆章里的图（QA-Faithless-Choice）：谈判 = 天平，讨个价 = 偷袭标记配金币；拼自现有的求饶天平、偷袭与金币图
static func card_icon(cid: String) -> String:
	return "level/faithless_" + cid
#endregion

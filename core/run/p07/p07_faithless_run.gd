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
## Cards of Andreus's table the real run settles (01P1 First Strike, 01S4 Feint — L1-09; 01P2 Negotiation; 01P3 Hiding Place — L1-07; 01P4 Marks, 01S1 Rush — L1-08; 01S2 Haggle); in table order
const WIRED: Array[String] = ["01P1", "01P2", "01P3", "01P4", "01S1", "01S2", "01S4"]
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
	"c_01P3": {"zh": "藏身", "en": "Hiding Place"},     # P07-L1-07
	"r_01P3": {"zh": "开战时同一只包里有一块连续 2×2 空位：对方第一次直接命中在格挡与护甲之后仍要扣的生命，最多抵消 18。多块空位只算一次",
		"en": "If one bag has a free 2×2 when a fight starts, the first enemy direct hit that still costs Health after Block and Armor loses up to 18. Several free blocks count once"},
	"c_01P4": {"zh": "暗记", "en": "Marks"},     # P07-L1-08
	"c_01S1": {"zh": "抢先一步", "en": "Rush"},     # P07-L1-08 A2
	"r_01S1": {"zh": "少削 10 个百分点，换一件武器首动提前 1.5 秒。", "en": "Trade 10 percentage points of ambush damage to start one weapon 1.5 s earlier."},     # 开场裁定第 8 条
	"r_01P4": {"zh": "从不同方向留记，每记多削 5%，最多两记。", "en": "Mark from different sides. Each mark adds 5% of max Health to the ambush loss, up to two marks."},
	"c_01P1": {"zh": "先手准备", "en": "First Strike"},     # P07-L1-09
	"c_01S4": {"zh": "假退", "en": "Feint"},     # P07-L1-09 A2：开场裁定第 7 条，正式字缺字期间暂写
	"r_01S4": {"zh": "放弃偷袭，等敌人首击或 3 秒再出手。", "en": "Skip the ambush. Strike after the first enemy attack or at 3 s."},     # 开场裁定第 8 条
	"r_01P1": {"zh": "首次掉血前，前三次自主命中对手依次加 3、6、9。", "en": "Before you lose Health, your first three independent weapon hits on the foe gain 3, 6 and 9 damage."},     # 开场裁定第 8 条
	"r_01P2": {"zh": "每次求饶，托盘上原估价最高的一件合法普通实物按 1.5 倍抵价；多抵的部分最多为原总报价的 25%。不改售价，不找零",
		"en": "On every ransom, the tray item of the highest value counts 1.5 times; the extra is at most 25% of the original total. Sale prices stay; no change"},
	"r_01S2": {"zh": "求饶天平打开时：可交出 1 次剩余偷袭，抵原总报价的 40%。成交才扣；不足、撤回或拒绝不扣",
		"en": "When the ransom scale opens: give up one ambush use left to cover 40% of the original total. Spent only on a deal; not when short, withdrawn or refused"},
	"ribbon": {"zh": "专属", "en": "Own"},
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
	"d_over": {"zh": "多出 %d，不找零", "en": "%d over, no change"},
	"k_haggle": {"zh": "讨个价", "en": "Haggle"},
	"k_haggle_off": {"zh": "不讨价", "en": "No haggle"},
	"h_used": {"zh": "讨个价：这一回已经用过", "en": "Haggle: used on this one already"},
	"h_no_ambush": {"zh": "讨个价：偷袭次数用完了", "en": "Haggle: no ambush use left"},
	"h_covered": {"zh": "已抵足，无需讨价", "en": "Already covered."},
	"h_no_saving": {"zh": "这次讨价省不了钱", "en": "No savings on this offer."},
	"h_free": {"zh": "讨个价：这一回不用付钱", "en": "Haggle: nothing to pay"},
	"stale": {"zh": "天平上有变化，请再确认一次", "en": "The scale changed; confirm again"},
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
		if (WIRED.has(String(c)) or P07AndreusTen.LIVE.has(String(c))) and not picked.has(String(c)):     # P07-L1-18：十牌候选接上的也读回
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
	var ten := P07AndreusTen.on(run)
	for cid in wired(run):
		var sys_ok := P07AndreusTen.has_system(run, cid) if ten else P07FaithlessChoice.has_system(run, cid)
		if sys_ok and not have.has(cid):
			out.append(cid)
	return out


## 这一趟实局接上的专属牌：P07-L1-18 十牌候选开着时是 [constant P07AndreusTen.LIVE]，否则 [constant WIRED]
static func wired(run: RunState) -> Array[String]:
	return P07AndreusTen.LIVE if P07AndreusTen.on(run) else WIRED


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
	P07AndreusTen.on_taken(run, cid)     # P07-L1-18：暗记从拿牌这一刻起算首次到达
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


## The scale's sums: 1T's [method P07FaithlessChoice.offer_quote]; with the ten-card candidate on (P07-L1-18 A2) the
## ten-card version of L2-16 ([method P07AndreusTen.ransom_offer]: the dearest item counts half again, no extra cap)
static func _offer(run: RunState, price: int, values: Array, neg: bool, haggle: bool) -> Dictionary:
	if P07AndreusTen.on(run):
		return P07AndreusTen.ransom_offer(price, values, neg, haggle)
	return P07FaithlessChoice.offer_quote(price, values, neg, haggle)


static func _owed(run: RunState, given: Array, haggle: bool) -> int:
	return int(_offer(run, int(run.events.pending_ransom.get("price", 0)), _values(run, given), holds(run, NEG), haggle)["due"])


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
	var q := _offer(run, int(run.events.pending_ransom.get("price", 0)), _values(run, given), holds(run, NEG), use)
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


## Player-facing lines for the scale (the screen shows them in order)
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
	if holds(run, HAGGLE):
		if bool(q["haggle"]):
			out.append(tx("d_haggle_on") % int(q["haggle_off"]))
		out.append(tx("d_ambush") % [int(q["ambush"]), int(q["ambush_after"])])
	out.append(tx("d_due") % int(q["due"]))
	if int(q["over"]) > 0:
		out.append(tx("d_over") % int(q["over"]))
	return out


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
	return tx("c_" + cid) if TEXT.has("c_" + cid) else P07AndreusTen.card_name(cid)


static func card_rules(cid: String) -> String:
	return tx("r_" + cid) if TEXT.has("r_" + cid) else P07AndreusTen.card_rules(cid)
#endregion

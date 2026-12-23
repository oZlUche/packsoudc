## P07-1V: Andreus's 01P3 Hiding Place and 01S3 Peek, practised on top of the P07-1T card pick (practice only).
## Nothing here writes the account, a real save, the battle / map / skill / save code or the card table, and no real
## fight is changed: every trial runs on copies and settles nothing.
##
## - The pick: the 1T normal qual slots, with 01P3 and 01S3 settled here as well (one card a slot, any order or a
##   generic card instead); 01P2 and 01S2 stay as 1T settles them.
## - 01P3 ([method hide_spots], [method hide_ledger]): when a fight starts, one bag holding a free 2x2 block of its own
##   usable cells (real cells: the bag's shape, blocked cells, every item on the board) makes the first enemy direct
##   hit that would still cost Health after armour, block and shields lose up to [constant HIDE_CAP]. A block two bags
##   make together does not count; several blocks count once; damage over time never uses it.
## - 01S3 ([method scout_quote], [method scout]): before walking into a known normal fight next to where you stand,
##   spend [constant SCOUT_COST] map time (the real wait: countdown, erosion, hunters, running out) to try the first
##   [constant SCOUT_SEC] seconds with the bag as it is ([method trial]). Only who strikes first, your first stamina miss
##   and your first Health lost are shown. One try per fight node a chapter; looking again shows the first try and
##   whether the bag changed since. No ambush use is spent, no shield is given, the fight is still ahead.
## - [method trial] runs the real battle rules on copies of both sides ([method RunState.compile_player] in preview,
##   [method EnemyKit.spec_of]) with every random roll made not to happen (no crit, no chance effect; a random pick
##   takes the first). It reads no real fight, no future random number and settles nothing.
class_name P07FaithlessScout
extends P07FaithlessChoice

const HIDE := "01P3"
const SCOUT := "01S3"
## 01P3: Health the first enemy direct hit loses at most
const HIDE_CAP := 18
## 01S3: seconds tried, map time paid
const SCOUT_SEC := 4.0
const SCOUT_COST := 1
## The hide trial runs this long looking for the first hits
const FIGHT_SEC := 20.0
## Item uids a try's enemy board takes (the global counter is handed back)
const TRIAL_UID := UID_BASE + 900_000
const BLOCK: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]

#region reasons
## 01P3 on the bag as it is ("" = ready)
const HD_NONE := "no_block"          # no bag holds a free 2x2 of its own
const HD_CROSS := "cross_only"       # only two bags together make one
const HD_NOT_HELD := "not_held"
const HD_PAUSED := "paused"
## a fight node next to you, for 01S3
const T_OK := "ok"
const T_DONE := "scouted"            # tried this chapter (looking again costs nothing)
const T_UNKNOWN := "unknown_foe"     # nobody can tell who is there
const T_NOT_NORMAL := "not_normal"   # an elite, the core
const T_VISITED := "visited"
## refusals
const X_NOT_HELD := "not_held"
const X_PAUSED := "paused"
const X_NOT_NEAR := "not_near"
const X_UNKNOWN := "unknown_foe"
const X_NOT_NORMAL := "not_normal"
const X_VISITED := "visited"
const X_OVER := "run_over"           # the run is over or not on the map
const X_EXPIRED := "expired"         # the map time ran out paying it
const X_NO_FILL := "no_fill"         # constructed fill: nothing to move / nowhere to put it
## a row of a try
const R_SEEN := "seen"
const R_UNSEEN := "unseen"           # the try ran its seconds and it did not happen
const R_UNKNOWN := "unknown"         # the try left something of that side out, so it cannot say
#endregion


## A fight context where no random roll happens: a chance roll answers "not this time", a pick takes the first.
## Counts the rolls it answered. QA-Faithless-Scout (ruling 2026-12-16): a pick among two or more is not a known
## answer, so the first one is kept: [member pick_seq] = the next event number then (events from it on may hang on
## the pick), [member pick_t] = the fight time then; -1 = none
class Calm:
	extends BattleContext
	var rolls := 0
	var pick_seq := -1
	var pick_t := -1

	func roll(_purpose: String, lo: int, hi: int, need: int = -1) -> int:
		if need < 0:
			rolls += 1
			if hi > lo and pick_seq < 0:
				pick_seq = event_seq
				pick_t = now
			return lo
		if need >= lo and need < hi:
			rolls += 1
		return hi


#region static rules
## The block at [param at] (its top-left cell): the bag's uid when its four cells are usable, empty and in that one
## bag; -1 when usable and empty but in two or more bags; 0 otherwise
static func block_owner(board: GridInventory, at: Vector2i) -> int:
	var owner := GridInventory.EMPTY_UID
	var cross := false
	for d in BLOCK:
		var c := at + d
		if not board.is_covered(c) or board.cell_uid(c) != GridInventory.EMPTY_UID:
			return 0
		var b := board.bag_at(c)
		if b == GridInventory.EMPTY_UID:
			return 0
		if owner == GridInventory.EMPTY_UID:
			owner = b
		elif b != owner:
			cross = true
	return -1 if cross else owner


## Free 2x2 blocks inside one bag: [{bag, at}], by bag uid then row by row
static func hide_spots(board: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if board == null:
		return out
	for y in board.size.y - 1:
		for x in board.size.x - 1:
			var owner := block_owner(board, Vector2i(x, y))
			if owner > 0:
				out.append({"bag": owner, "at": Vector2i(x, y)})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa := a["at"] as Vector2i
		var pb := b["at"] as Vector2i
		return [int(a["bag"]), pa.y, pa.x] < [int(b["bag"]), pb.y, pb.x])
	return out


## Free 2x2 blocks that only two or more bags make together (they do not count): top-left cells
static func cross_spots(board: GridInventory) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	if board == null:
		return out
	for y in board.size.y - 1:
		for x in board.size.x - 1:
			if block_owner(board, Vector2i(x, y)) < 0:
				out.append(Vector2i(x, y))
	return out


## 01P3 on [param board]: "" (ready), HD_CROSS or HD_NONE
static func board_why(board: GridInventory) -> String:
	if not hide_spots(board).is_empty():
		return ""
	return HD_CROSS if not cross_spots(board).is_empty() else HD_NONE


## Item layout of [param board] (who sits where, turned how): a bag change shows as a different text
static func layout_sig(board: GridInventory) -> String:
	var rows: Array = []
	for inst in board.items():
		var it := inst as ItemInstance
		rows.append([it.uid, String(it.def.id), it.origin.x, it.origin.y, it.rotation])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return JSON.stringify(rows)


## The 01P3 ledger over enemy hits [param hits] in time order ({t, dot, hp, uid}: hp = fixed-point Health the hit
## costs after armour, block and shields). [param on] = 01P3 held and the bag ready. The first direct hit that costs
## Health loses up to [constant HIDE_CAP]; damage over time never uses it (and, coming first, already cost Health).
## {used, at, cut, left, whole, dot_first, first_loss, first_loss_without, kept, rows: [{t, dot, hp, cut, left, uid}]}
## kept = the hit was wholly taken and no damage over time cost Health before it (a head start goes on past it;
## another hit at the same moment can still end it: see first_loss)
static func hide_ledger(hits: Array, on: bool) -> Dictionary:
	var cap := StatMath.from_float(HIDE_CAP)
	var out := {"used": false, "at": -1, "cut": 0, "left": 0, "whole": false, "dot_first": false, "first_loss": -1, "first_loss_without": -1,
		"kept": false, "rows": []}
	var rows: Array = []
	for raw in hits:
		var h := raw as Dictionary
		var hp := maxi(0, int(h.get("hp", 0)))
		var dot := bool(h.get("dot", false))
		var t := int(h.get("t", 0))
		var cut := 0
		if on and not bool(out["used"]) and not dot and hp > 0:
			cut = mini(hp, cap)
			out["used"] = true
			out["at"] = t
			out["cut"] = cut
			out["left"] = hp - cut
			out["whole"] = hp - cut == 0
		elif dot and hp > 0 and not bool(out["used"]):
			out["dot_first"] = true
		if hp > 0 and int(out["first_loss_without"]) < 0:
			out["first_loss_without"] = t
		if hp - cut > 0 and int(out["first_loss"]) < 0:
			out["first_loss"] = t
		rows.append({"t": t, "dot": dot, "hp": hp, "cut": cut, "left": hp - cut, "uid": int(h.get("uid", 0)), "seq": int(h.get("seq", -1))})
	out["rows"] = rows
	out["kept"] = bool(out["whole"]) and not bool(out["dot_first"])
	return out


## Try the first [param seconds] of the fight at [param node] with [param rs]'s bag as it is: the real battle rules on
## copies of both sides, no random roll happening, nothing settled. {ok, seconds, me_first {uid, t}, foe_first, short
## {uid, t} (first own stamina miss), loss {uid, t, dot} (first Health lost), hits (enemy hits on you, time order),
## ended (when a side fell, -1), rolls (random rolls not made), pick {seq, t} (the first random pick, see [Calm]),
## left_out (enemy items the try leaves out), names {"uid": item id} for both sides}; an empty {uid, t} has t = -1.
## Every event row also has its event number "seq" (ended: "ended_seq")
static func trial(rs: RunState, node: MapNode, seconds: float) -> Dictionary:
	var out := {"ok": false, "seconds": seconds, "me_first": {"uid": 0, "t": -1}, "foe_first": {"uid": 0, "t": -1}, "short": {"uid": 0, "t": -1},
		"loss": {"uid": 0, "t": -1, "dot": false}, "other_loss": {"uid": 0, "t": -1}, "hits": [], "ended": -1, "ended_seq": -1, "rolls": 0, "pick": {"seq": -1, "t": -1}, "left_out": 0, "names": {}}
	if rs == null or node == null or rs.events == null or not EnemyKit.has_enemy(node.content):
		return out
	var ev := rs.events
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = TRIAL_UID     # the enemy's board is built anew: its items take practice uids
	var me := rs.compile_player(true)
	var foe := EnemyKit.spec_of(node.content, ev.enemies, ev.pool, ev.items)
	if me == null or foe == null:
		ItemInstance._next_uid = saved
		return out
	var names := {}
	for inst in rs.board.items():
		names[str((inst as ItemInstance).uid)] = String((inst as ItemInstance).def.id)
	if foe.board != null:
		for inst in foe.board.items():
			names[str((inst as ItemInstance).uid)] = String((inst as ItemInstance).def.id)
	out["names"] = names
	var ctx := Calm.new()
	ctx.sides = [CombatantRuntime.from_spec(me, 0), CombatantRuntime.from_spec(foe, 1)] as Array[CombatantRuntime]
	ctx.rng = RandomNumberGenerator.new()
	for side in ctx.sides:
		side.bind_context(ctx)
	ctx.refresh_event_index()
	for side in ctx.sides:
		for rule_rt in side.rules:
			ctx.schedule_rule(side, rule_rt as RuleRuntime)
	ctx.overtime = OvertimeRules.or_default(null)
	var result := BattleSim.run_context(ctx, seconds)
	out["left_out"] = EnemyKit.unplaced_items(node.content, ev.items).size()     # builds a board: inside the guard
	ItemInstance._next_uid = saved
	var hits: Array = []
	for raw in result.log:
		var e := raw as BattleEvent
		match e.name:
			BattleEvent.DAMAGE:
				var src := int(e.payload.get("source_side", -1))
				var route := int(e.payload.get("route", DamagePacket.Route.EFFECT))
				var amount := maxi(0, int(e.payload.get("amount", 0)))
				var uid := int(e.payload.get("uid", 0))
				if route == DamagePacket.Route.ATTACK and src >= 0 and src != e.side:
					var first: Dictionary = out["me_first" if src == 0 else "foe_first"]
					if int(first["t"]) < 0:
						out["me_first" if src == 0 else "foe_first"] = {"uid": uid, "t": e.time, "seq": e.seq}
				if e.side != 0:
					continue
				var dot := route == DamagePacket.Route.DOT
				if amount > 0 and int((out["loss"] as Dictionary)["t"]) < 0:
					out["loss"] = {"uid": uid, "t": e.time, "dot": dot, "seq": e.seq}
				if dot or src == 1:
					hits.append({"t": e.time, "dot": dot, "hp": amount, "uid": uid, "seq": e.seq})
				elif amount > 0 and int((out["other_loss"] as Dictionary)["t"]) < 0:
					out["other_loss"] = {"uid": uid, "t": e.time, "seq": e.seq}     # QA-Faithless-Scout: Health lost to neither (Hiding Place never covers it)
			BattleEvent.ITEM_SKIPPED:
				if e.side == 0 and int((out["short"] as Dictionary)["t"]) < 0 \
						and String(e.payload.get(RuleEngine.SHORT, "")) == String(BattleStats.RES_STAMINA):
					out["short"] = {"uid": int(e.payload.get("uid", 0)), "t": e.time, "seq": e.seq}
			BattleEvent.DIED:
				if int(out["ended"]) < 0:
					out["ended"] = e.time
					out["ended_seq"] = e.seq
	out["hits"] = hits
	out["rolls"] = ctx.rolls
	out["pick"] = {"seq": ctx.pick_seq, "t": ctx.pick_t}
	out["ok"] = true
	return out


## QA-Faithless-Scout (acceptance scout-block 1, 3): Peek's first Health lost is the one after Hiding Place, as the bag
## and the cards stand when it is paid for. [param on] = 01P3 held and the bag ready then. The try's "loss" becomes the
## first moment Health really goes ([method hide_ledger] over the enemy hits, or Health lost to anything else, whichever
## comes first); the base answer stays as "loss_base" (what it would be without Hiding Place), "hide" says what it did
static func with_hide(t: Dictionary, on: bool) -> Dictionary:
	if not bool(t.get("ok", false)):
		return t
	var led := hide_ledger(t.get("hits", []), on)
	var base: Dictionary = (t.get("loss", {}) as Dictionary).duplicate()
	var loss := {"uid": 0, "t": -1, "dot": false}
	for raw in led["rows"]:
		var row := raw as Dictionary
		if int(row["left"]) > 0:
			loss = {"uid": int(row["uid"]), "t": int(row["t"]), "dot": bool(row["dot"]), "seq": int(row.get("seq", -1))}
			break
	var other: Dictionary = t.get("other_loss", {"uid": 0, "t": -1})
	if int(other.get("t", -1)) >= 0 and (int(loss["t"]) < 0 or int(other["t"]) < int(loss["t"])):
		loss = {"uid": int(other["uid"]), "t": int(other["t"]), "dot": false, "seq": int(other.get("seq", -1))}
	var out := t.duplicate(true)
	out["loss_base"] = base
	out["loss"] = loss
	out["hide"] = {"on": on, "used": bool(led["used"]), "at": int(led["at"]), "cut": int(led["cut"]), "whole": bool(led["whole"])}
	return out


## The rows 01S3 shows for try [param t]: {first: {who ("me" / "foe" / "both" / ""), state, t, me, foe}, short, loss
## (+ dot), ended}; me / foe / short / loss / ended are {state, t, uid}. QA-Faithless-Scout (ruling 2026-12-16): a row
## is unknown when what the try cannot know could change it: enemy items left out (any row: they could strike, slow or
## tire you), or a random pick (a row that comes after the first one, see [Calm]). "Unseen" only when the whole window
## ran with neither
static func scout_rows(t: Dictionary) -> Dictionary:
	var lacks := int(t.get("left_out", 0)) > 0
	var pick := pick_of(t)
	var cut := int(pick["seq"])
	var me := _row(t.get("me_first", {}), lacks, cut)
	var foe := _row(t.get("foe_first", {}), lacks, cut)
	var first := {"who": "", "state": R_UNKNOWN, "t": -1, "me": me, "foe": foe}
	var ms := String(me["state"])
	var fs := String(foe["state"])
	var a := int(me["t"])
	var b := int(foe["t"])
	if ms == R_SEEN and fs == R_SEEN:
		first.merge({"who": "me" if a < b else ("foe" if b < a else "both"), "state": R_SEEN, "t": mini(a, b)}, true)
	elif ms == R_SEEN and (fs == R_UNSEEN or int(pick["t"]) > a):
		first.merge({"who": "me", "state": R_SEEN, "t": a}, true)     # nothing at or before it hangs on the pick
	elif fs == R_SEEN and (ms == R_UNSEEN or int(pick["t"]) > b):
		first.merge({"who": "foe", "state": R_SEEN, "t": b}, true)
	elif ms == R_UNSEEN and fs == R_UNSEEN:
		first["state"] = R_UNSEEN
	var loss := _row(t.get("loss", {}), lacks, cut)
	loss["dot"] = bool((t.get("loss", {}) as Dictionary).get("dot", false))
	var ended := _row({"t": int(t.get("ended", -1)), "seq": int(t.get("ended_seq", -1))}, lacks, cut)
	return {"first": first, "short": _row(t.get("short", {}), lacks, cut), "loss": loss, "ended": ended}


## The first random pick of try [param t]: {seq, t}, -1 = none. A try kept from before the pick was written down
## (no "pick") that rolled at all counts as picking from the start: it is not run again
static func pick_of(t: Dictionary) -> Dictionary:
	if t.get("pick") is Dictionary:
		var p := t["pick"] as Dictionary
		return {"seq": int(p.get("seq", -1)), "t": int(p.get("t", -1))}
	return {"seq": 0, "t": 0} if int(t.get("rolls", 0)) > 0 else {"seq": -1, "t": -1}


## One row: [param ev] {t, uid, seq} seen before event number [param cut] (-1 = no pick) and nothing left out = seen;
## not there with no pick and nothing left out = unseen; else unknown
static func _row(ev: Dictionary, lacks: bool, cut: int) -> Dictionary:
	var at := int(ev.get("t", -1))
	var row := {"state": R_SEEN, "t": at, "uid": int(ev.get("uid", 0))}
	if lacks or (cut >= 0 and (at < 0 or int(ev.get("seq", cut)) >= cut)):
		row["state"] = R_UNKNOWN
	elif at < 0:
		row["state"] = R_UNSEEN
	return row
#endregion


#region session
## Tries made: "c<chapter>:n<node>" -> {try (see [method trial]), sig (the bag when tried), clock (map time then)}
var scouts: Dictionary = {}
## The last hide trial ({} = none): {node, why, spots, cross, try, with, without}
var fight: Dictionary = {}
## Constructed fills: item uid -> [x, y, rotation] where it came from
var fills: Dictionary = {}


func playable(cid: String) -> bool:
	return wired(cid) or cid == HIDE or cid == SCOUT


func start() -> Dictionary:
	var got := super.start()
	scouts.clear()
	fight = {}
	fills.clear()
	return got


## 01P3 on the copy's bag as it is now ("" = it would work if a fight started now)
func hide_why() -> String:
	if run == null:
		return HD_NONE
	if not holds(HIDE):
		return HD_PAUSED if record != null and record.chosen.has(HIDE) else HD_NOT_HELD
	return board_why(run.board)


func _key(node_id: int) -> String:
	return "c%d:n%d" % [record.chapter, node_id]


## Fight nodes next to where the copy stands: [{node, type, state (T_*)}], by node id
func targets() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if run == null or run.travel == null or run.map == null or not run.map.has_node(run.travel.current_id):
		return out
	var ids := run.map.neighbors(run.travel.current_id)
	ids.sort()
	for id in ids:
		var n := run.map.get_node(id)
		if n == null or not (n.type in [&"battle", &"elite", &"core", &"random"] or EnemyKit.has_enemy(n.content)):
			continue
		out.append({"node": id, "type": String(n.type), "state": _target_state(n)})
	return out


func _target_state(n: MapNode) -> String:
	if n.is_visited():
		return T_VISITED
	if n.type == &"random" or not EnemyKit.has_enemy(n.content) or NodeTooltip.hides_enemy(run, n):
		return T_UNKNOWN
	if n.type != &"battle":
		return T_NOT_NORMAL
	if scouts.has(_key(n.id)):
		return T_DONE
	return T_OK


## Why 01S3 cannot look at [param node_id] ("" = it can; a node tried this chapter can always be looked at again)
func scout_why(node_id: int) -> String:
	if _closed_or_none():
		return X_NO_TRIP
	if not event.is_empty():
		return X_EVENT_OPEN
	if run.is_over() or run.phase != RunState.Phase.ON_MAP:
		return X_OVER
	if not holds(SCOUT):
		return X_PAUSED if record.chosen.has(SCOUT) else X_NOT_HELD
	var row := {}
	for r in targets():
		if int(r["node"]) == node_id:
			row = r
	if row.is_empty():
		return X_NOT_NEAR
	match String(row["state"]):
		T_VISITED:
			return X_VISITED
		T_UNKNOWN:
			return X_UNKNOWN
		T_NOT_NORMAL:
			return X_NOT_NORMAL
	return ""


func _closed_or_none() -> bool:
	return is_closed() or run == null or record == null


## What looking at [param node_id] costs, read only: {reason, node, again (tried this chapter: free), cost (countdown it
## takes, -1 = no countdown), left (countdown left, -1 = none), ends (paying it runs the time out), hunters (seen
## hunters that would reach you)}
func scout_quote(node_id: int) -> Dictionary:
	var why := scout_why(node_id)
	var out := {"reason": why, "node": node_id, "again": false, "cost": -1, "left": -1, "ends": false, "hunters": []}
	if why != "":
		return out
	if scouts.has(_key(node_id)):
		out["again"] = true
		return out
	var pv := ActionPreview.waiting(run, SCOUT_COST)
	var cd := CountdownModule.of(run)
	if cd != null and cd.has_countdown():
		out["left"] = cd.left()
		out["cost"] = int(pv.get(ActionPreview.COUNTDOWN, 0))
		out["ends"] = int(out["left"]) - int(out["cost"]) <= 0
	out["hunters"] = (pv.get(ActionPreview.HUNTERS, []) as Array).duplicate()
	return out


## Look at [param node_id]: pay the map time through the real wait (a node tried this chapter shows its first try
## again for nothing), then try the first seconds. {reason, try, changed (the bag differs from when it was tried),
## again, clock}
func scout(node_id: int) -> Dictionary:
	var q := scout_quote(node_id)
	if String(q["reason"]) != "":
		return {"reason": q["reason"]}
	var key := _key(node_id)
	if bool(q["again"]):
		var was := scouts[key] as Dictionary
		return {"reason": "", "try": was["try"], "changed": String(was["sig"]) != layout_sig(run.board), "again": true, "clock": int(was["clock"])}
	_wait_real(SCOUT_COST)
	if run.is_over():
		return {"reason": X_EXPIRED}
	var t := with_hide(trial(run, run.map.get_node(node_id), SCOUT_SEC), hide_why() == "")
	var clock := run.travel.clock.total
	scouts[key] = {"try": t, "sig": layout_sig(run.board), "clock": clock}
	return {"reason": "", "try": t, "changed": false, "again": false, "clock": clock}


## The map time passes where you stand, the way an event's wait does: the count, erosion, the place settles, then
## hunters move and the countdown looks (both listen to the events' wait). Running out of Vitality ends the run there
func _wait_real(n: int) -> void:
	var node := run.current_node()
	run.travel.wait(n, &"scout")
	run.events.waited.emit(node, n)
	if run.vitality != null and run.vitality.is_depleted() and not run.is_over():
		run.events._defeat(&"vitality_depleted")


## The hide trial at [param node_id] (next to you, a known foe, not walked): the bag as it is now when the fight would
## start, the first enemy hits of a try, 01P3 against them. No map time, no ambush, nothing settled.
## {reason, node, why (01P3 now), spots, cross, try, with (ledger with 01P3 as it stands), without}
func fight_trial(node_id: int) -> Dictionary:
	if _closed_or_none():
		return {"reason": X_NO_TRIP}
	if not event.is_empty():
		return {"reason": X_EVENT_OPEN}
	if run.is_over():
		return {"reason": X_OVER}
	var row := {}
	for r in targets():
		if int(r["node"]) == node_id:
			row = r
	if row.is_empty():
		return {"reason": X_NOT_NEAR}
	if String(row["state"]) == T_VISITED:
		return {"reason": X_VISITED}
	if String(row["state"]) == T_UNKNOWN:
		return {"reason": X_UNKNOWN}
	var why := hide_why()
	var t := trial(run, run.map.get_node(node_id), FIGHT_SEC)
	fight = {"reason": "", "node": node_id, "why": why, "spots": hide_spots(run.board), "cross": cross_spots(run.board), "try": t,
		"with": hide_ledger(t["hits"], why == ""), "without": hide_ledger(t["hits"], false)}
	return fight


## Constructed bag change: put one-cell item [param uid] into the cell most free blocks share (every block in its bag
## goes), or back where it came from when it was put there. Returns the reason it cannot ("" = done)
func toggle_fill(uid: int) -> String:
	if _closed_or_none():
		return X_NO_TRIP
	var inst := run.board.get_item(uid)
	if inst == null or inst.def.cells_rotated(inst.rotation).size() != 1 or run.board.keeps(uid):
		return X_NO_FILL
	if fills.has(uid):
		var home: Array = fills[uid]
		var at := Vector2i(int(home[0]), int(home[1]))
		run.board.remove(uid)
		if not run.board.place(inst, at, int(home[2])):
			run.board.try_add(inst)
		fills.erase(uid)
		fight = {}
		return ""
	var cell := _busiest_cell()
	if cell.x < 0:
		return X_NO_FILL
	var from := [inst.origin.x, inst.origin.y, inst.rotation]
	run.board.remove(uid)
	if not run.board.place(inst, cell, 0):
		run.board.place(inst, Vector2i(int(from[0]), int(from[1])), int(from[2]))
		return X_NO_FILL
	fills[uid] = from
	fight = {}
	return ""


## The one-cell item the constructed fill moves: the one put in already, else the first by uid that can move
func filler() -> int:
	if _closed_or_none():
		return -1
	for k in fills:
		return int(k)
	var best := -1
	for inst in run.board.items():
		var it := inst as ItemInstance
		if it.def.cells_rotated(it.rotation).size() == 1 and not run.board.keeps(it.uid) and (best < 0 or it.uid < best):
			best = it.uid
	return best


func _busiest_cell() -> Vector2i:
	var count := {}
	var order: Array[Vector2i] = []
	for s in hide_spots(run.board):
		for d in BLOCK:
			var c := (s["at"] as Vector2i) + d
			if not count.has(c):
				order.append(c)
			count[c] = int(count.get(c, 0)) + 1
	var best := Vector2i(-1, -1)
	for c in order:
		if best.x < 0 or int(count[c]) > int(count[best]):
			best = c
	return best


## Ambush uses left, the copy's items with their state: what a try must not touch
func untouched_sig() -> String:
	if run == null:
		return ""
	var rows: Array = []
	for inst in run.board.items():
		var it := inst as ItemInstance
		rows.append([it.uid, String(it.def.id), it.state.duplicate(true)])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return int(a[0]) < int(b[0]))
	return JSON.stringify([ambush_left(), rows])


func save() -> Dictionary:
	var d := super.save()
	if d.is_empty():
		return d
	d["scouts"] = JSON.stringify(scouts)
	d["fills"] = JSON.stringify(fills)
	return d


## Tries come back as saved (a node tried stays tried: loading gives nothing again)
func load_save(d: Dictionary) -> Dictionary:
	var got := super.load_save(d)
	if String(got["reason"]) != "":
		return got
	scouts.clear()
	fills.clear()
	fight = {}
	var s: Variant = _json(String(d.get("scouts", "{}")))
	if s is Dictionary:
		for k in s:
			var v: Variant = (s as Dictionary)[k]
			if v is Dictionary:
				var got_try: Dictionary = _ints((v as Dictionary).get("try", {}))
				got_try["seconds"] = float(got_try.get("seconds", SCOUT_SEC))     # the one number of a try that is not whole
				scouts[String(k)] = {"try": got_try, "sig": String(v.get("sig", "")), "clock": int(v.get("clock", 0))}
	var f: Variant = _json(String(d.get("fills", "{}")))
	if f is Dictionary:
		for k in f:
			var home: Variant = (f as Dictionary)[k]
			if home is Array and (home as Array).size() == 3 and run.board.get_item(int(k)) != null:
				fills[int(k)] = [int(home[0]), int(home[1]), int(home[2])]
	return got


## JSON brings whole numbers back as floats: the try's numbers as ints again
static func _ints(v: Variant) -> Variant:
	if v is Dictionary:
		var out := {}
		for k in v:
			out[k] = _ints((v as Dictionary)[k])
		return out
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _ints(x))
	if v is float:
		return int(v)
	return v
#endregion

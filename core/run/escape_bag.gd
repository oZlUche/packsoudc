## ESCAPE-BAG-01 逃生者的背袋：把整只包连里面的东西一起扔掉，换一次脱身（docs/plans/2026-12-15-p09-expedition.md 第 5 节）。
##
## - 一只包在棋盘上陪玩家走完两次探索步（头一回踩到的点、步行）才能扔；每只各记各的，一局里所有逃生袋合计只能扔成一次。
## - 按里面东西的基础价合计分四档，档越高能选的越多，一次只选一样：
##   0 起：让一名追着的猎手少走一步；30 起：退出一场普通遭遇；80 起：脱离一次猎手接触，或下一次付费撤离少付 15（最低付 1）；
##   150 起：在普通的点上直接离章（得有走得到、开着的撤离点，付它的原价）。
## - 首领、开打之后、这一局已经结束时都不能用。包里有动不了、被保护、借来的或跨包的东西时整只不能扔。
## - 扔掉的东西就是没了：不落地、不进牺牲匣、不算遗失。
##
## 账本是 [member RunState.escape]：`carried`（uid → 走了几步）、`leaving`（这一步出发时带着的）、`used`（扔成的那一次）、`cut`（下次撤离少付）。
## 没碰过这种包就是空字典，不写进存档
class_name EscapeBag
extends RefCounted

const STEPS := 2
const EXIT_CUT := 15

## 效果
const DELAY := "delay"
const BACK := "back"
const SLIP := "slip"
const CUT := "cut"
const LEAVE := "leave"
## 效果 → 里面的东西至少值多少
const NEED := {DELAY: 0, BACK: 30, SLIP: 80, CUT: 80, LEAVE: 150}

## 现在在哪种场合（[method context]）
const MAP := "map"
const EVENT := "event"
const HUNTER := "hunter"
const BATTLE := "battle"

const TEXT := {
	"title": {"zh": "抛包", "en": "Throw the Pack"},
	"key": {"zh": "抛包脱身", "en": "Throw a pack to escape"},
	"key_map": {"zh": "抛包", "en": "Throw Pack"},
	"key_tip": {"zh": "扔掉整只逃生袋和里面的东西，换一次脱身。", "en": "Throw away an escape pack and everything in it to get out of trouble."},
	"cancel": {"zh": "不扔", "en": "Keep it"},
	"lose": {"zh": "会失去", "en": "You will lose"},
	"empty": {"zh": "里面没有东西", "en": "Nothing inside"},
	"total": {"zh": "里面的东西合计", "en": "Contents in total"},
	"x_need": {"zh": "里面的东西不够值钱", "en": "The contents aren't worth enough"},
	"need": {"zh": "%s（里面的东西要值 %d）", "en": "%s (contents must be worth %d)"},
	DELAY: {"zh": "让%s少走一步", "en": "Hold %s back for one move"},
	"back_to": {"zh": "不打了，退回上一个点", "en": "Skip the fight and step back"},
	"back_out": {"zh": "不打了，脱身离开", "en": "Skip the fight and get away"},
	SLIP: {"zh": "甩掉%s", "en": "Shake off %s"},
	CUT: {"zh": "下一次付费撤离少付 %d", "en": "Pay %d less at the next paid exit"},
	LEAVE: {"zh": "直接离开这里，付撤离费 %d", "en": "Leave right now and pay the %d exit fee"},
	"leave_free": {"zh": "直接离开这里，不收撤离费", "en": "Leave right now, no exit fee"},
	"x_steps": {"zh": "再带着它走 %d 个新地方才能扔", "en": "Carry it to %d more new places first"},
	"x_used": {"zh": "这一趟已经扔过一只了", "en": "You have already thrown one this run"},
	"x_none": {"zh": "现在扔了也没用", "en": "Throwing it now would do nothing"},
	"x_changed": {"zh": "情况变了，再看一遍", "en": "Things have changed; look again"},
	"x_poor": {"zh": "撤离费不够", "en": "You can't afford the exit fee"},
	"x_span": {"zh": "一半在别的包里", "en": "Partly in another pack"},
	"x_kept": {"zh": "动不了", "en": "Can't be moved"},
	"x_locked": {"zh": "锁着或受保护", "en": "Locked or protected"},
	"x_loan": {"zh": "借来的", "en": "Borrowed"},
	"x_entrusted": {"zh": "别人托你带的", "en": "Entrusted to you"},
	"x_unpaid": {"zh": "还没付钱", "en": "Not paid for"},
	"x_bag": {"zh": "先把标红的东西拿出来", "en": "Take out the items marked in red first"},
	"done_delay": {"zh": "%s被引开了，会少走一步", "en": "%s is distracted and loses a move"},
	"done_cut": {"zh": "下一次付费撤离少付 %d", "en": "The next paid exit costs %d less"},
	"tip_rule": {"zh": "带着它走 %d 个新地方后，可以连里面的东西一起扔掉脱身，一趟一次", "en": "After carrying it to %d new places, throw it away with its contents to escape, once per run"},
	"tip_tier": {"zh": "里面的东西值 %d：%s", "en": "Contents worth %d: %s"},
	"tip_0": {"zh": "能拖住一名猎手一步", "en": "can hold a hunter back for one move"},
	"tip_30": {"zh": "能拖住一名猎手，或躲掉一场普通战斗", "en": "can hold a hunter back or skip an ordinary fight"},
	"tip_80": {"zh": "能拖住或甩掉猎手、躲掉普通战斗，或让撤离费少 15", "en": "can hold back or shake off a hunter, skip an ordinary fight, or cut an exit fee by 15"},
	"tip_150": {"zh": "能拖住或甩掉猎手、躲掉普通战斗、让撤离费少 15，或付撤离费直接离开", "en": "can hold back or shake off a hunter, skip an ordinary fight, cut an exit fee by 15, or leave at once for the exit fee"},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


#region 带着走
static func is_escape(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.is_bag and inst.def.bag_escape


## 棋盘上的逃生袋，编号从小到大
static func bags(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run == null or run.board == null:
		return out
	for it: ItemInstance in run.board.items():
		if is_escape(it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	return out


## 要走一步了：记下这时带着哪几只（路上被猎手拦住也跟着存档）
static func depart(run: RunState) -> void:
	run.escape.erase("leaving")
	var uids: Array = bags(run).map(func(b: ItemInstance) -> int: return b.uid)
	if not uids.is_empty():
		run.escape["leaving"] = uids


## 真正进了点：这一步是探索步、出发时带着的到现在还在棋盘上，各记一次
static func entered(run: RunState, intent: MoveIntent, fresh: bool) -> void:
	if not run.escape.has("leaving"):
		return
	var uids: Array = run.escape["leaving"]
	run.escape.erase("leaving")
	if not fresh or intent.kind != MoveIntent.STEP:
		return
	var carried: Dictionary = run.escape.get("carried", {})
	for b in bags(run):
		if uids.has(b.uid):
			carried[str(b.uid)] = steps_of(run, b.uid) + 1
	if not carried.is_empty():
		run.escape["carried"] = carried


static func steps_of(run: RunState, uid: int) -> int:
	return int((run.escape.get("carried", {}) as Dictionary).get(str(uid), 0))


static func used(run: RunState) -> bool:
	return run != null and not (run.escape.get("used", {}) as Dictionary).is_empty()


## 下一次付费撤离少付多少
static func cut_of(run: RunState) -> int:
	return int(run.escape.get("cut", 0))


static func from_save(raw: Variant) -> Dictionary:
	var out := {}
	if not raw is Dictionary:
		return out
	var carried := {}
	var rc: Variant = raw.get("carried", {})
	if rc is Dictionary:
		for k in rc:
			carried[String(k)] = int(rc[k])
	if not carried.is_empty():
		out["carried"] = carried
	var rl: Variant = raw.get("leaving", [])
	if rl is Array and not rl.is_empty():
		out["leaving"] = rl.map(func(v: Variant) -> int: return int(v))
	var ru: Variant = raw.get("used", {})
	if ru is Dictionary and not ru.is_empty():
		out["used"] = {"uid": int(ru.get("uid", -1)), "effect": String(ru.get("effect", "")), "value": int(ru.get("value", 0))}
	if int(raw.get("cut", 0)) > 0:
		out["cut"] = int(raw["cut"])
	return out
#endregion


#region 能不能扔、能换什么
## 这一件算多少：定义上的基础价 × 件数。包本身、品质、包的倍率都不算
static func value_of(inst: ItemInstance) -> int:
	return ItemValue.of(inst.def) * inst.stack_count()


static func contents_value(run: RunState, bag_uid: int) -> int:
	var sum := 0
	for uid in run.board.contents_of(bag_uid):
		sum += value_of(run.board.get_item(uid))
	return sum


## 这一件为什么不能跟着扔；空串 = 能
static func item_refusal(run: RunState, inst: ItemInstance) -> String:
	if inst.state.has("role_loan") or inst.is_issued() or run.star_core.borrowed_uid == inst.uid:
		return "x_loan"
	if inst.def.is_commission():
		return "x_entrusted"
	if run._merchant_owns(inst.uid):
		return "x_unpaid"
	if inst.is_locked_by_player():
		return "x_locked"
	if run.board.keeps(inst.uid):
		return "x_kept"
	return ""


## 现在是哪种场合；空串 = 什么也做不了（没在地图上空着、首领、逃不掉的、已经开打或结束）
static func context(run: RunState) -> String:
	if run == null or run.is_over() or run.phase != RunState.Phase.ON_MAP or run.events == null or run.travel == null \
			or (run.chapter != null and run.chapter.skip_setup):
		return ""
	var ev := run.events
	if not ev.pending_ransom.is_empty() or run.pending_loot != null:
		return ""
	if not ev.pending.is_empty():
		if int(ev.pending.get("hunter", -1)) >= 0:
			return HUNTER if contact(run) != null else ""
		return EVENT if ev.can_slip_event() else ""
	if not ev.pending_battle.is_empty():
		var kind := String(ev.pending_battle.get("kind", "node"))
		if kind == "search":
			return BATTLE
		# P07-L1-17：偷取失手被抓、正在选或整理偷到的那件：只能迎战，和「逃跑」同一条
		if P07EncounterActions.pending_fixed(run) != null and not bool(P07EncounterActions.escape_view(run)["shown"]):
			return ""
		return BATTLE if ev.retreat_reason() == "" and step_back(run) >= 0 else ""
	if ev.current_search != null or ev.current_shop != null or run.travel.is_holding():
		return ""
	if run.has_method(&"in_hideout") and bool(run.call(&"in_hideout")):
		return ""
	return MAP


## 撞上来的那名猎手：能逃的普通猎手才算（抢货的那一名不算）
static func contact(run: RunState) -> Hunter:
	var hs := run.hunters
	var h := hs.by_uid(int(run.events.pending.get("hunter", -1))) if hs != null and not hs.paused() else null
	var def := hs.def_of(h) if h != null else null
	return h if def != null and def.can_flee() and h.uid != int(run.race.get("uid", -1)) else null


## 拖得住的猎手：看得见、正追着、这会儿走得动。抢货的那一名不算
static func chasers(run: RunState) -> Array[Hunter]:
	var out: Array[Hunter] = []
	var hs := run.hunters
	if hs == null or hs.paused():
		return out
	for h in hs.visible_hunters():
		var def := hs.def_of(h)
		if h.sensed and not h.guarding and h.stalled == 0 and def.speed > 0 and def.behavior != null and h.uid != int(run.race.get("uid", -1)) \
				and not hs.allowed_moves(h).is_empty():
			out.append(h)
	return out


## 不打了退到哪：先看来的那个点，再看相邻走过的点；有看得见的猎手站着的不退。没有 = -1
static func step_back(run: RunState) -> int:
	var here := run.travel.current_id
	var taken := {}
	if run.hunters != null and not run.hunters.paused():
		for h in run.hunters.visible_hunters():
			taken[h.node_id] = true
	var hist := run.travel.history
	var ways: Array[int] = []
	if hist.size() >= 2:
		ways.append(hist[hist.size() - 2])
	ways.append_array(run.map.neighbors(here))
	for id in ways:
		if id != here and not taken.has(id) and run.map.has_node(id) and run.map.get_node(id).is_visited():
			return id
	return -1


## 直接离章走哪个撤离点的账：从脚下走得到、还开着的里面最便宜的（一样便宜取编号小的）。没有 = -1
static func exit_for(run: RunState) -> int:
	var node := run.current_node()
	if node == null or NodeEvents.effective_type(node) in [&"extract", &"core"]:
		return -1
	var best := -1
	var ids := MapGenerator.reachable_from(run.map, [node.id] as Array[int]).keys()
	ids.sort()
	for id in ids:
		var n := run.map.get_node(int(id))
		if OneWayExits._usable_extract(run, n) and (best < 0 or PaidExtracts.fee_of(n) < PaidExtracts.fee_of(run.map.get_node(best))):
			best = int(id)
	return best


static func _paid_exit_ahead(run: RunState) -> bool:
	for id in MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]):
		var n := run.map.get_node(int(id))
		if OneWayExits._usable_extract(run, n) and PaidExtracts.fee_of(n) > 1:
			return true
	return false


## 这个场合能换什么（不看包里值多少）：[{"id", "target", "need", "text", "why"}]，why 非空 = 眼下做不到
static func effects(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match context(run):
		MAP:
			for h in chasers(run):
				out.append(_effect(DELAY, h.uid, tx(DELAY) % hunter_name(run, h)))
			if cut_of(run) == 0 and _paid_exit_ahead(run):
				out.append(_effect(CUT, -1, tx(CUT) % EXIT_CUT))
			var to := exit_for(run)
			if to >= 0:
				var fee := PaidExtracts.fee_of(run.map.get_node(to))
				var poor := fee > 0 and (run.wallet == null or not run.wallet.can_afford(fee))
				var text := tx(LEAVE) % fee if fee > 0 else tx("leave_free")
				if PawnBoard.left(run) > 0:
					text += UiText.t("pawn.leave") % PawnBoard.left(run)     # PAWN-01
				out.append(_effect(LEAVE, to, text, "x_poor" if poor else ""))
		HUNTER:
			var h := contact(run)
			out.append(_effect(SLIP, h.uid, tx(SLIP) % hunter_name(run, h)))
		EVENT:
			out.append(_effect(BACK, -1, tx("back_out")))
		BATTLE:
			var stays := String(run.events.pending_battle.get("kind", "node")) == "search"
			out.append(_effect(BACK, -1 if stays else step_back(run), tx("back_out" if stays else "back_to")))
	return out


static func _effect(id: String, target: int, text: String, why: String = "") -> Dictionary:
	return {"id": id, "target": target, "need": int(NEED[id]), "text": text, "why": why}


static func hunter_name(run: RunState, h: Hunter) -> String:
	var def := run.hunters.def_of(h)
	return Names.of(def) if def != null else "?"


## 界面上要不要给「抛包」：有一只走够了步数的、这一趟还没扔过、这个场合至少有一样能换到
static func offered(run: RunState) -> bool:
	if run == null or used(run):
		return false
	var ready := bags(run).filter(func(b: ItemInstance) -> bool: return steps_of(run, b.uid) >= STEPS)
	return not ready.is_empty() and not effects(run).is_empty()


## 只读预览：扔 [param bag_uid] 会失去什么、能换什么。
## {"why": 整只不能扔的原因, "bag", "items": [{"uid", "inst", "value", "why"}], "value", "effects": 见 [method effects]（钱不够档的 why 是 "need"）, "key"}
static func plan(run: RunState, bag_uid: int) -> Dictionary:
	var out := {"why": "", "bag": null, "items": [], "value": 0, "effects": [] as Array[Dictionary], "key": ""}
	var bag := run.board.get_item(bag_uid) if run != null and run.board != null else null
	if not is_escape(bag):
		out["why"] = "x_changed"
		return out
	out["bag"] = bag
	var stuck := item_refusal(run, bag)
	for uid in run.board.contents_of(bag_uid):
		var it := run.board.get_item(uid)
		out["items"].append({"uid": uid, "inst": it, "value": value_of(it), "why": item_refusal(run, it)})
		out["value"] = int(out["value"]) + value_of(it)
	for uid in run.board.straddlers_of(bag_uid):
		out["items"].append({"uid": uid, "inst": run.board.get_item(uid), "value": 0, "why": "x_span"})
	var list := effects(run)
	for e in list:
		if e["why"] == "" and int(out["value"]) < int(e["need"]):
			e["why"] = "need"
	out["effects"] = list
	if used(run):
		out["why"] = "x_used"
	elif steps_of(run, bag_uid) < STEPS:
		out["why"] = "x_steps"
	elif (out["items"] as Array).any(func(r: Dictionary) -> bool: return r["why"] != ""):
		out["why"] = "x_bag"
	elif stuck != "":
		out["why"] = stuck
	elif list.is_empty():
		out["why"] = "x_none"
	out["key"] = _key(run, out)
	return out


static func reason_text(run: RunState, why: String, bag_uid: int = -1) -> String:
	if why == "need":
		return tx("x_need")
	return tx(why) % maxi(1, STEPS - steps_of(run, bag_uid)) if why == "x_steps" else tx(why)


## 确认用的钥匙：人在哪、第几步、等着的事、包和每一件的实际状态、能换的几样。看过之后任何一样变了就不认
static func _key(run: RunState, p: Dictionary) -> String:
	var bag: ItemInstance = p["bag"]
	var parts: Array = [run.session_tag, run.travel.current_id, run.travel.clock.total, context(run), bag.uid, bag.origin, bag.rotation, bag.state]
	for r: Dictionary in p["items"]:
		var it: ItemInstance = r["inst"]
		parts.append([it.uid, it.origin, it.rotation, it.state, r["why"]])
	for e: Dictionary in p["effects"]:
		parts.append([e["id"], e["target"], e["text"], e["why"]])
	return var_to_str(parts).sha256_text()
#endregion


#region 扔
## 扔掉整只包、换 [param id] 这一样（[param target] 见 [method effects]）。[param key] 是预览给的。返回原因，空串 = 扔成了
static func throw(run: RunState, bag_uid: int, id: String, target: int, key: String) -> String:
	var p := plan(run, bag_uid)
	if p["why"] != "":
		return p["why"]
	if key != p["key"]:
		return "x_changed"
	var picked := {}
	for e: Dictionary in p["effects"]:
		if e["id"] == id and int(e["target"]) == target:
			picked = e
	if picked.is_empty():
		return "x_changed"
	if picked["why"] != "":
		return picked["why"]
	run.reconcile_owned()     # 扔之前拿到的都算获得过
	run.escape["used"] = {"uid": bag_uid, "effect": id, "value": int(p["value"])}
	run.board.detach_bag(bag_uid)
	match id:
		DELAY:
			var h := run.hunters.by_uid(target)
			h.stalled = 1
			run.hunters.changed.emit()
		CUT:
			run.escape["cut"] = EXIT_CUT
		SLIP:
			run.hunters.shake_off(run.hunters.by_uid(target))
		BACK:
			if not run.events.pending.is_empty():
				run.events.slip_event()
			elif String(run.events.pending_battle.get("kind", "node")) == "search":
				run.events.skip_pending_battle()
			else:
				run.events.slip_back(target)
		LEAVE:
			run.leave_by_bag(target)
	return ""
#endregion

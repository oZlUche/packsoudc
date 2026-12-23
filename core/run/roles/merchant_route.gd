## ROLE-MERCHANT-01 行商：零本金跑单，付钱过首领（docs/collaboration/推进/发布/2026-12-23-内容第二批.md#role-merchant-01，
## 数值见 docs/plans/2026-12-15-character-values.md 第 5 节低档）。首版只在废墟（free_mode）。
##
## - 运输单：出生点上放第一件承运货（2 格、重 4、委托物：不能卖、不带回）。带着它走到单上写的地点 = 交货，+35 金、+10 经验，
##   当场开下一单（货放在交货点的地上），最多 4 单。货没了 / 放弃这单 = 这单作废，下一单在当时站的点开。
## - 绕行：普通战斗多花 1 行动钟、精英多花 2；人留在点上，敌人还在（这一场清掉，点不算打过）。
## - 打发猎手：付 10 金，或交一件普通货物（背包里最便宜的白、绿普通道具）；猎手歇几步，像逃掉一样。
## - 谈判过关：站在首领面前，本图净收益（钱包 − 出发时带的钱）满 40 且现钱够 50，付 50 = 谈判过关：
##   开下一张主图，不发首领掉落、击杀数、击败券，也不推进难度；付完直接撤离结算。
## 账本放在 `map.layout_meta[KEY]`（随地图存读），不另开存档键
class_name MerchantRoute
extends RefCounted

const CHARACTER := &"merchant"
const CHAPTER := &"free_mode"
const KEY := "merchant_route"
const V := 1
const CARGO := &"merchant_cargo"
const PAY := 35
const XP := 10.0
const MAX_ORDERS := 4
const DETOUR := {&"battle": 1, &"elite": 2}
const HUNTER_FEE := 10
const PASS_PROFIT := 40
const PASS_PRICE := 50
## 收货点：不去首领、撤离、战斗点
const DEST_TYPES: Array[StringName] = [&"search", &"rest", &"shop", &"event", &"chest", &"random"]
const DEST_MIN := 3
const DEST_MAX := 5

## 单的状态
const OPEN := "open"
const DONE := "done"
const LOST := "lost"
const DROPPED := "abandoned"

## 拒绝原因（玩家看得到的字走 [method tx]）
const X_NOT_MERCHANT := "x_not_merchant"
const X_NO_BATTLE := "x_no_battle"
const X_NOT_DETOUR := "x_not_detour"
const X_NOT_CORE := "x_not_core"
const X_PROFIT := "x_profit"
const X_FUNDS := "x_funds"
const X_NO_GOODS := "x_no_goods"
const X_NO_ORDER := "x_no_order"

const TEXT := {
	"order_title": {"zh": "运输单", "en": "Consignment"},
	"dest_tag": {"zh": "交货", "en": "Deliver"},
	"order_line": {"zh": "第 %d 单：把承运货送到标着「交货」的%s，报酬 %d 金", "en": "Order %d: take the consignment to the %s marked Deliver for %d coins"},
	"order_none": {"zh": "运输单都跑完了", "en": "No more orders"},
	"cargo_away": {"zh": "承运货不在背包里", "en": "The consignment is not in your pack"},
	"delivered": {"zh": "交货：+%d 金", "en": "Delivered: +%d coins"},
	"lost": {"zh": "承运货没了，这一单作废", "en": "The consignment is gone; the order is void"},
	"abandon": {"zh": "放弃这单", "en": "Drop this order"},
	"abandoned": {"zh": "放弃了这一单", "en": "Order dropped"},
	"profit": {"zh": "本图净收益 %d", "en": "Net earnings here: %d"},
	"detour": {"zh": "绕行（多花 %d 时间）", "en": "Go around (+%d time)"},
	"detour_tip": {"zh": "这一场不打，敌人留在原地。", "en": "Skip this fight; the foe stays."},
	"pass": {"zh": "谈判过关（付 %d 金）", "en": "Pay to pass (%d coins)"},
	"pass_tip": {"zh": "本图净收益满 %d 才能谈判；不拿首领的战利品。", "en": "Needs %d net earnings on this map; no boss spoils."},
	"bribe_coin": {"zh": "付 %d 金打发", "en": "Pay %d coins to send it off"},
	"bribe_goods": {"zh": "交一件普通货物打发", "en": "Hand over ordinary goods to send it off"},
	X_NOT_MERCHANT: {"zh": "只有行商能这样做。", "en": "Only the merchant can do this."},
	X_NO_BATTLE: {"zh": "现在没有要打的仗。", "en": "There is no fight now."},
	X_NOT_DETOUR: {"zh": "这一场绕不开。", "en": "This fight can't be avoided."},
	X_NOT_CORE: {"zh": "只有首领面前能谈判。", "en": "Only the boss can be paid off."},
	X_PROFIT: {"zh": "本图净收益不到 %d。", "en": "Net earnings here are below %d."},
	X_FUNDS: {"zh": "钱不够。", "en": "Not enough coins."},
	X_NO_GOODS: {"zh": "没有能交出的普通货物。", "en": "No ordinary goods to hand over."},
	X_NO_ORDER: {"zh": "现在没有运输单。", "en": "No order right now."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 这一趟是行商在废墟
static func applies(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER and run.chapter != null and run.chapter.id == CHAPTER and run.map != null


static func is_merchant(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER


static func state(run: RunState) -> Dictionary:
	if run == null or run.map == null:
		return {}
	var d: Variant = run.map.layout_meta.get(KEY, {})
	return d if d is Dictionary else {}


#region 开局与运输单
## 出生点定下来时（[method RunState.pick_spawn] 的新出发那一段）：记出发时带的钱，开第一单
static func offer(run: RunState) -> void:
	if not applies(run) or not state(run).is_empty():
		return
	var st := {"v": V, "start_funds": run.wallet.balance if run.wallet != null else 0, "orders": [], "paid": 0, "earned": 0,
		"passed": false}
	run.map.layout_meta[KEY] = st
	_open_order(run, run.travel.current_id)


## 开下一单：在 [param at] 的地上放一件承运货、挑收货点。单数到顶或挑不出收货点就不开。返回开没开
static func _open_order(run: RunState, at: int) -> bool:
	var st := state(run)
	var orders: Array = st.get("orders", [])
	if orders.size() >= MAX_ORDERS or run.items == null or run.items.get_def(CARGO) == null:
		return false
	var n := orders.size() + 1
	var to := destination(run, at, n)
	if to < 0:
		return false
	var inst := ItemInstance.create(run.items.get_def(CARGO))
	if run.storage == null or not run.storage.insert(inst, -1):
		return false
	orders.append({"n": n, "from": at, "to": to, "state": OPEN, "uid": inst.uid})
	st["orders"] = orders
	run.map.layout_meta[KEY] = st
	return true


## 第 [param n] 单从 [param from] 出发送到哪：能走到的收货点里挑距离 3～5 步的（没有就挑最远的），按种子定
static func destination(run: RunState, from: int, n: int) -> int:
	var dist := run.map.spread({from: 0}, [from] as Array[int])
	var near: Array[int] = []
	var far := -1
	var far_d := -1
	var ids := dist.keys()
	ids.sort()
	for id in ids:
		var node := run.map.get_node(int(id))
		if node == null or int(id) == from or not DEST_TYPES.has(node.type):
			continue
		var d := int(dist[id])
		if d >= DEST_MIN and d <= DEST_MAX:
			near.append(int(id))
		if d > far_d:
			far_d = d
			far = int(id)
	if near.is_empty():
		return far
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:merchant:%d:%d" % [run.run_seed, n, from])
	return near[rng.randi_range(0, near.size() - 1)]


## 进行中的那一单（没有 = {}）
static func current_order(run: RunState) -> Dictionary:
	for o in state(run).get("orders", []):
		if String((o as Dictionary).get("state", "")) == OPEN:
			return o
	return {}


## 跑完了几单
static func done_count(run: RunState) -> int:
	return state(run).get("orders", []).filter(func(o: Dictionary) -> bool: return String(o.get("state", "")) == DONE).size()


## 承运货现在在哪："board" / "ground" / ""（没了）
static func cargo_where(run: RunState, order: Dictionary) -> String:
	var uid := int(order.get("uid", -1))
	if run.board != null and run.board.has_item(uid):
		return "board"
	if run.storage != null and run.storage.has_item(uid):
		return "ground"
	for store in _stores(run):
		for list in (store as NodeStorageModule).nodes.values():
			for inst in list:
				if (inst as ItemInstance).uid == uid:
					return "ground"
	return ""


## 按点留在地上的两处账（按点暂存模块、没开模块时的遗留地面）
static func _stores(run: RunState) -> Array:
	var out := []
	var mod := NodeStorageModule.of(run)
	if mod != null:
		out.append(mod)
	if run.ground_kept != null:
		out.append(run.ground_kept)
	return out


## 每走到一个点（[signal MapTravel.moved]）：到了收货点、货在背包里 = 交货；货已经没了 = 作废并在这里开下一单
static func on_moved(run: RunState, at: int) -> String:
	var order := current_order(run)
	if order.is_empty():
		return ""
	var where := cargo_where(run, order)
	if where == "":
		_close(run, order, LOST)
		_open_order(run, at)
		return LOST
	if int(order["to"]) != at or where != "board":
		return ""
	var inst := run.board.remove(int(order["uid"]))
	if inst == null:
		return ""
	_close(run, order, DONE)
	run.wallet.earn(PAY, &"merchant_order")
	var st := state(run)
	st["earned"] = int(st.get("earned", 0)) + PAY
	run.map.layout_meta[KEY] = st
	var lv := LevelModule.of(run)
	if lv != null and done_count(run) <= MAX_ORDERS:
		lv.gain(XP, &"merchant_order", str(int(order["n"])))
	_open_order(run, at)
	return DONE


## 放弃进行中的那一单：货拿走（在哪都拿走），这单作废，下一单在当前点开。返回原因（空 = 放弃了）
static func abandon(run: RunState) -> String:
	if not is_merchant(run):
		return X_NOT_MERCHANT
	var order := current_order(run)
	if order.is_empty():
		return X_NO_ORDER
	_take_cargo(run, int(order["uid"]))
	_close(run, order, DROPPED)
	_open_order(run, run.travel.current_id)
	return ""


static func _take_cargo(run: RunState, uid: int) -> void:
	if run.board != null and run.board.has_item(uid):
		run.board.remove(uid)
	elif run.storage != null and run.storage.has_item(uid):
		run.storage.remove(uid)
	else:
		for store in _stores(run):
			for id in (store as NodeStorageModule).nodes:
				var list: Array = (store as NodeStorageModule).nodes[id]
				for inst in list.duplicate():
					if (inst as ItemInstance).uid == uid:
						list.erase(inst)


static func _close(run: RunState, order: Dictionary, how: String) -> void:
	var st := state(run)
	for o in st.get("orders", []):
		if int((o as Dictionary)["n"]) == int(order["n"]):
			(o as Dictionary)["state"] = how
	run.map.layout_meta[KEY] = st
#endregion


#region 钱
## 本图净收益：钱包 − 出发时带的钱（自带的钱不算收益；花掉的照减）
static func profit(run: RunState) -> int:
	var st := state(run)
	if st.is_empty() or run.wallet == null:
		return 0
	return run.wallet.balance - int(st.get("start_funds", 0))
#endregion


#region 绕行与谈判
## 战前屏「绕行」能不能按：空串 = 能
static func detour_reason(run: RunState) -> String:
	if not is_merchant(run):
		return X_NOT_MERCHANT
	var node := run.events.pending_battle_node() if run.events != null else null
	if node == null:
		return X_NO_BATTLE
	if String(run.events.pending_battle.get("kind", "node")) != "node" or not DETOUR.has(StringName(String(run.events.pending_battle.get("type", "")))):
		return X_NOT_DETOUR
	return ""


## 这一场绕行要多花几个行动钟
static func detour_cost(run: RunState) -> int:
	if run.events == null:
		return 0
	return int(DETOUR.get(StringName(String(run.events.pending_battle.get("type", ""))), 0))


## 绕行：这一场清掉（点不算打过，敌人留着），人留在点上，时间照走。返回原因（空 = 绕开了）
static func detour(run: RunState) -> String:
	var why := detour_reason(run)
	if why != "":
		return why
	var cost := detour_cost(run)
	var node := run.events.pending_battle_node()
	run.events.pending_battle = {}
	run.events.battle_retreated.emit(node)
	run.travel.wait(cost, &"merchant_detour")
	return ""


## 首领面前「谈判过关」能不能按：空串 = 能
static func pass_reason(run: RunState) -> String:
	if not is_merchant(run) or state(run).is_empty():
		return X_NOT_MERCHANT
	var node := run.events.pending_battle_node() if run.events != null else null
	if node == null:
		return X_NO_BATTLE
	if String(run.events.pending_battle.get("type", "")) != "core":
		return X_NOT_CORE
	if profit(run) < PASS_PROFIT:
		return X_PROFIT
	if run.wallet == null or not run.wallet.can_afford(PASS_PRICE):
		return X_FUNDS
	return ""


static func reason_text(why: String) -> String:
	return tx(why) % PASS_PROFIT if why == X_PROFIT else tx(why)


## 谈判过关：付钱、这一场清掉、记「谈判过关」（[member RunState.core_negotiated]）。返回原因（空 = 过了）
static func pass_core(run: RunState) -> String:
	var why := pass_reason(run)
	if why != "":
		return why
	if not run.wallet.spend(PASS_PRICE, &"merchant_pass"):
		return X_FUNDS
	var st := state(run)
	st["passed"] = true
	st["paid"] = int(st.get("paid", 0)) + PASS_PRICE
	run.map.layout_meta[KEY] = st
	run.events.pending_battle = {}
	run.core_negotiated = true
	return ""
#endregion


#region 猎手
## 能交出去打发猎手的一件普通货物：背包里白、绿的普通道具（不是包、委托物、借来的、固定的），挑最便宜的；没有 = null
static func bribe_goods(run: RunState) -> ItemInstance:
	return goods_of(run.board) if run != null else null


static func goods_of(board: GridInventory) -> ItemInstance:
	if board == null:
		return null
	var best: ItemInstance = null
	var best_v := 1 << 30
	for inst in board.items():
		var i := inst as ItemInstance
		var d := i.def
		if d == null or d.is_bag or d.rarity > 1 or d.is_commission() or d.is_unique() or d.is_ticket() or d.is_keepsake() \
				or d.is_signature() or d.is_token() or i.is_pinned() or i.state.has("role_loan"):
			continue
		var v := ItemValue.of(d)
		if v < best_v or (v == best_v and best != null and i.uid < best.uid):
			best = i
			best_v = v
	return best


## 打发猎手：[param coin] = 付钱，否则交货。成了返回空串
static func bribe(run: RunState, uid: int, coin: bool) -> String:
	if not is_merchant(run):
		return X_NOT_MERCHANT
	if coin:
		if run.wallet == null or not run.wallet.spend(HUNTER_FEE, &"merchant_bribe"):
			return X_FUNDS
	else:
		var goods := bribe_goods(run)
		if goods == null:
			return X_NO_GOODS
		run.board.remove(goods.uid)
	var hs := run.hunters
	var h := hs.by_uid(uid) if hs != null else null
	var def := hs.def_of(h) if h != null else null
	if h != null:
		h.cooldown = maxi(h.cooldown, def.flee_cooldown if def != null else 3)
		hs.changed.emit()
	return ""
#endregion


#region 解锁
## 行商在废墟首次成功撤离后解锁
static func unlocked(meta: MetaState) -> bool:
	return meta != null and meta.chapter_extractions_of(CHAPTER) > 0
#endregion

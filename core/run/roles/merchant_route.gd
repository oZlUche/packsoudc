## ROLE-MERCHANT-01 行商：零本金跑单，付钱过首领（docs/collaboration/推进/发布/2026-12-23-内容第二批.md#role-merchant-01，
## 数值见 docs/plans/2026-12-15-character-values.md 第 5 节低档）。TRADE-01 起
## 机关沙漏（中档）、沉根矿井和冰封渡口（高档）也跑，三档见 [constant TIERS]；雷鸣山径上去下不来，不开。
##
## - 运输单：出生点上放第一件承运货（2 格、重 4、委托物：不能卖、不带回）。带着它走到单上写的地点 = 交货，低、中档 +35 金，高档 +40、+10 经验，
##   当场开下一单（货放在交货点的地上），最多 4 单。货没了 / 放弃这单 = 这单作废，下一单在当时站的点开。
## - 绕行：普通战斗多花 1 行动钟、精英多花 2；人留在点上，敌人还在（这一场清掉，点不算打过）。
## - 打发猎手：付 10 金，或交一件普通货物（背包里最便宜的白、绿普通道具）；猎手歇几步，像逃掉一样。
## - 谈判过关：站在首领面前，本图净收益（钱包 − 出发时带的钱）满这一档的门槛、现钱也够，付钱 = 谈判过关：
##   开下一张主图，不发首领掉落、击杀数、击败券，也不推进难度；付完直接撤离结算。
## - MERCHANT-02 八张牌见 [MerchantCards]：同时两单、拆成两包、挑终点、报酬递增都记在单子自己身上（接下时定死，改信不影响）。
## 账本放在 `map.layout_meta[KEY]`（随地图存读），不另开存档键
class_name MerchantRoute
extends RefCounted

const CHARACTER := &"merchant"
const CHAPTER := &"free_mode"     # 解锁看这一章
const LOW := {"profit": 40, "price": 50, "pay": 35}
const MID := {"profit": 70, "price": 80, "pay": 35}
## 高档四单要在八成时间里跑完：收货点连绕行算在内最多花 5 时间（渡口的时间最紧）
const HIGH := {"profit": 100, "price": 120, "pay": 40, "time": 5}
const TIERS := {&"free_mode": LOW, &"clockwork_hourglass": MID, &"sunken_mine": HIGH, &"frozen_ford": HIGH}
const KEY := "merchant_route"
const V := 1
const CARGO := &"merchant_cargo"
const PACK := &"merchant_pack"     # MERCHANT-02【拆包】：单格包，一单两个
const CARGO_TAG := &"consignment"
const XP := 10.0
const MAX_ORDERS := 4
const DETOUR := {&"battle": 1, &"elite": 2}
const HUNTER_FEE := 10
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
const X_PICKED := "x_picked"

const TEXT := {
	"order_title": {"zh": "运输单", "en": "Consignment"},
	"dest_tag": {"zh": "交货", "en": "Deliver"},
	"order_line": {"zh": "第 %d 单：把承运货送到标着「交货」的%s，报酬 %d 金", "en": "Order %d: take the consignment to the %s marked Deliver for %d coins"},
	"order_none": {"zh": "运输单都跑完了", "en": "No more orders"},
	"order_pick": {"zh": "第 %d 单：先挑送到哪。没挑就走，送近的那个", "en": "Order %d: choose where to take it. Leave without choosing and it goes to the nearer one"},
	"pick_dest": {"zh": "%s，%d 步，%d 金", "en": "%s, %d steps, %d coins"},
	"dest_near": {"zh": "交货 · 近", "en": "Deliver · near"},
	"dest_far": {"zh": "交货 · 远", "en": "Deliver · far"},
	"pack_in": {"zh": "已交一包，还差一包", "en": "One pack delivered, one to go"},
	"cargo_away": {"zh": "承运货不在背包里", "en": "The consignment is not in your pack"},
	"delivered": {"zh": "交货：+%d 金", "en": "Delivered: +%d coins"},
	"lost": {"zh": "承运货没了，这一单作废", "en": "The consignment is gone; the order is void"},
	"abandon": {"zh": "放弃这单", "en": "Drop this order"},
	"abandon_n": {"zh": "放弃第 %d 单", "en": "Drop order %d"},
	"abandoned": {"zh": "放弃了这一单", "en": "Order dropped"},
	"profit": {"zh": "本图净收益 %d", "en": "Net earnings here: %d"},
	"detour": {"zh": "绕行（多花 %d 时间）", "en": "Go around (+%d time)"},
	"detour_free": {"zh": "绕行（免单）", "en": "Go around (free)"},
	"bribe_free": {"zh": "打发（免单）", "en": "Send it off (free)"},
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
	X_PICKED: {"zh": "这一单的终点已经定了。", "en": "This order's destination is already set."},
}


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key], key) if TEXT.has(key) else key


## 这张图的一档：过关要的净收益、谈判价、每单报酬；这张图不跑商 = {}
static func tier(run: RunState) -> Dictionary:
	return TIERS.get(run.chapter.id, {}) if run != null and run.chapter != null else {}


## 这一趟是行商在能跑商的图上
static func applies(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER and run.map != null and not tier(run).is_empty()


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
	fill(run, run.travel.current_id)
	MerchantMarket.look(run, run.travel.current_id)


## 手上能同时有几单（【两头跑】两单）
static func slots(run: RunState) -> int:
	return 2 if MerchantCards.rank(run, "double") > 0 else 1


## 把单子开到同时能接的数为止（整张图的单数上限不变）
static func fill(run: RunState, at: int) -> void:
	while open_orders(run).size() < slots(run):
		if not _open_order(run, at):
			return


## 开下一单：在 [param at] 的地上放一件承运货、挑收货点。单数到顶或挑不出收货点就不开。返回开没开
static func _open_order(run: RunState, at: int) -> bool:
	var st := state(run)
	var orders: Array = st.get("orders", [])
	if orders.size() >= MAX_ORDERS or run.items == null or run.items.get_def(CARGO) == null:
		return false
	var n := orders.size() + 1
	var taken := _taken_dests(run)
	var to := destination(run, at, n, taken)
	if to < 0:
		return false
	var uids := _put_cargo(run, MerchantCards.rank(run, "split") > 0)
	if uids.is_empty():
		return false
	var pay := int(tier(run).get("pay", LOW.pay))
	if not orders.is_empty() and MerchantCards.rank(run, "ramp") > 0:
		pay = int((orders[-1] as Dictionary).get("pay", pay)) + MerchantCards.RAMP
	var order := {"n": n, "from": at, "to": to, "state": OPEN, "uid": uids[0], "pay": pay}
	if uids.size() > 1:
		order["uids"] = uids
	_offer_choice(run, order, taken)
	orders.append(order)
	st["orders"] = orders
	run.map.layout_meta[KEY] = st
	return true


## 在当前的地上放承运货：一件整货，或两个单格包。放不下 = 一件也不放，返回空
static func _put_cargo(run: RunState, split: bool) -> Array[int]:
	var out: Array[int] = []
	var def := run.items.get_def(PACK if split else CARGO)
	if def == null or run.storage == null:
		return out
	for _i in 2 if split else 1:
		var inst := ItemInstance.create(def)
		if not run.storage.insert(inst, -1):
			for uid in out:
				run.storage.remove(uid)
			return [] as Array[int]
		out.append(inst.uid)
	return out


## 进行中的单子占着的收货点（两单不送同一处）
static func _taken_dests(run: RunState, skip: int = -1) -> Array[int]:
	var out: Array[int] = []
	for o in open_orders(run):
		if int(o["n"]) == skip:
			continue
		for id in [int(o["to"])] + dest_choices(o):
			if not out.has(id):
				out.append(id)
	return out


## 【挑终点】：给这一单配一个更远的收货点（没有更远的就配一个更近的，原来那个当远的）。配不出就只有一处
static func _offer_choice(run: RunState, order: Dictionary, taken: Array[int]) -> void:
	if MerchantCards.rank(run, "choice") <= 0:
		return
	var from := int(order["from"])
	var to := int(order["to"])
	var dist := run.map.spread({from: 0}, [from] as Array[int])
	var farther: Array[int] = []
	var nearer: Array[int] = []
	var ids := dist.keys()
	ids.sort()
	for id in ids:
		var node := run.map.get_node(int(id))
		if node == null or int(id) in [from, to] or taken.has(int(id)) or not DEST_TYPES.has(node.type):
			continue
		var gap := int(dist[id]) - int(dist[to])
		if gap > 0 and gap <= MerchantCards.FAR_GAP:
			farther.append(int(id))
		elif gap < 0:
			nearer.append(int(id))
	var pool := farther if not farther.is_empty() else nearer
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:merchant_choice:%d:%d" % [run.run_seed, int(order["n"]), from])
	var other := pool[rng.randi_range(0, pool.size() - 1)]
	order["dests"] = [to, other] if not farther.is_empty() else [other, to]
	order["to"] = int(order["dests"][0])


## 还没定终点的两处 [近, 远]；定了 / 没有这张牌 = 空
static func dest_choices(order: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for id in order.get("dests", []):
		out.append(int(id))
	return out


## 给第 [param n] 单定终点：[param far] = 远的那个（多付）。返回原因（空 = 定了）
static func pick_dest(run: RunState, n: int, far: bool) -> String:
	for o in open_orders(run):
		if int(o["n"]) != n:
			continue
		var two := dest_choices(o)
		if two.is_empty():
			return X_PICKED
		o["to"] = two[1 if far else 0]
		if far:
			o["bonus"] = MerchantCards.FAR_PAY
		o.erase("dests")
		return ""
	return X_NO_ORDER


## 这一单交货得多少
static func pay_of(order: Dictionary) -> int:
	return int(order.get("pay", LOW.pay)) + int(order.get("bonus", 0)) + int(order.get("rush", 0))


## 刚选了牌：货还在脚下没动过的单子照新牌重开（开局那次选牌在第一单之后），再把单子补满
static func on_picked(run: RunState) -> void:
	if state(run).is_empty() or run.travel == null or run.storage == null:
		return
	for o in open_orders(run):
		var uids := left_uids(o)
		if int(o["from"]) != run.travel.current_id or o.has("in") or uids.any(func(u: int) -> bool: return not run.storage.has_item(u)):
			continue
		if not o.has("uids") and MerchantCards.rank(run, "split") > 0:
			var packs := _put_cargo(run, true)
			if not packs.is_empty():
				run.storage.remove(int(o["uid"]))
				o["uid"] = packs[0]
				o["uids"] = packs
		if not o.has("dests") and not o.has("bonus"):
			_offer_choice(run, o, _taken_dests(run, int(o["n"])))
	fill(run, run.travel.current_id)


## 第 [param n] 单从 [param from] 出发送到哪：能走到的收货点里挑距离 3～5 步的（没有就挑最远的），按种子定；避开 [param taken]
static func destination(run: RunState, from: int, n: int, taken: Array[int] = []) -> int:
	var dist := run.map.spread({from: 0}, [from] as Array[int])
	var near: Array[int] = []
	var far := -1
	var far_d := -1
	var ids := dist.keys()
	ids.sort()
	for id in ids:
		var node := run.map.get_node(int(id))
		if node == null or int(id) == from or taken.has(int(id)) or not DEST_TYPES.has(node.type):
			continue
		var d := int(dist[id])
		if d >= DEST_MIN and d <= DEST_MAX:
			near.append(int(id))
		if d > far_d:
			far_d = d
			far = int(id)
	if near.is_empty():
		return far
	if tier(run).has("time"):
		var took := times(run, from)
		var quick := near.filter(func(id: int) -> bool: return int(took[id]) <= int(tier(run)["time"]))
		if not quick.is_empty():
			near = quick
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:merchant:%d:%d" % [run.run_seed, n, from])
	return near[rng.randi_range(0, near.size() - 1)]


## 从 [param from] 到各点最少花多少时间：一步 1，遇上战斗点另加绕行的
static func times(run: RunState, from: int) -> Dictionary:
	var best := {from: 0}
	var todo: Array[int] = [from]
	while not todo.is_empty():
		var at: int = todo.pop_front()
		for n in run.map.neighbors(at):
			var cost := int(best[at]) + 1 + int(DETOUR.get(NodeEvents.effective_type(run.map.get_node(n)), 0))
			if cost < int(best.get(n, 1 << 30)):
				best[n] = cost
				todo.append(n)
	return best


## 进行中的单子（从早到晚）
static func open_orders(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for o in state(run).get("orders", []):
		if String((o as Dictionary).get("state", "")) == OPEN:
			out.append(o)
	return out


## 进行中最早的那一单（没有 = {}）
static func current_order(run: RunState) -> Dictionary:
	var open := open_orders(run)
	return open[0] if not open.is_empty() else {}


## 这一单还没交的货（整货一件，拆包最多两个）
static func left_uids(order: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var handed: Array = order.get("in", []).map(func(u: Variant) -> int: return int(u))
	for u in order.get("uids", [order.get("uid", -1)]):
		if not handed.has(int(u)):
			out.append(int(u))
	return out


## 跑完了几单
static func done_count(run: RunState) -> int:
	return state(run).get("orders", []).filter(func(o: Dictionary) -> bool: return String(o.get("state", "")) == DONE).size()


## 还没交的承运货在哪："board"（全在背包里）/ "ground" / ""（有一件没了）
static func cargo_where(run: RunState, order: Dictionary) -> String:
	var out := "board"
	for uid in left_uids(order):
		var at := _where(run, uid)
		if at == "":
			return ""
		if at != "board":
			out = at
	return out


static func _where(run: RunState, uid: int) -> String:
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


## 每走到一个点（[signal MapTravel.moved]）：到了收货点、货在背包里 = 交货（拆包可以分两趟，两个都到才算）；
## 货没了（拆包少一个也算）= 作废。有单子结了就在这里开下一单
static func on_moved(run: RunState, at: int) -> String:
	MerchantMarket.look(run, at)
	var out := ""
	for order in open_orders(run):
		if at != int(order["from"]):
			order.erase("dests")     # 没挑就走：送近的
		if cargo_where(run, order) == "":
			_take_left(run, order)
			_close(run, order, LOST)
			if out == "":
				out = LOST
			continue
		if int(order["to"]) != at or order.has("dests"):
			continue
		for uid in left_uids(order):
			if run.board != null and run.board.has_item(uid) and run.board.remove(uid) != null:
				order["in"] = order.get("in", []) + [uid]
		if left_uids(order).is_empty():
			_deliver(run, order)
			out = DONE
	if out != "" or MerchantCards.rank(run, "double") > 0:
		fill(run, at)
	return out


static func _deliver(run: RunState, order: Dictionary) -> void:
	_close(run, order, DONE)
	var rush := MerchantCommon.rush_pay(run)
	if rush > 0:
		order["rush"] = rush
	var pay := pay_of(order)
	run.wallet.earn(pay, &"merchant_order")
	var st := state(run)
	st["earned"] = int(st.get("earned", 0)) + pay
	run.map.layout_meta[KEY] = st
	var lv := LevelModule.of(run)
	if lv != null and done_count(run) <= MAX_ORDERS:
		lv.gain(XP, &"merchant_order", str(int(order["n"])))


## 放弃一单（[param n] = 第几单，-1 = 最早的那一单）：货拿走（在哪都拿走），这单作废，下一单在当前点开。返回原因（空 = 放弃了）
static func abandon(run: RunState, n: int = -1) -> String:
	if not is_merchant(run):
		return X_NOT_MERCHANT
	for order in open_orders(run):
		if n >= 0 and int(order["n"]) != n:
			continue
		_take_left(run, order)
		_close(run, order, DROPPED)
		fill(run, run.travel.current_id)
		return ""
	return X_NO_ORDER


static func _take_left(run: RunState, order: Dictionary) -> void:
	for uid in left_uids(order):
		_take_cargo(run, uid)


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
	if run.events == null or MerchantCards.free_ready(run):
		return 0
	return int(DETOUR.get(StringName(String(run.events.pending_battle.get("type", ""))), 0))


static func detour_label(run: RunState) -> String:
	return tx("detour_free") if MerchantCards.free_ready(run) else tx("detour") % detour_cost(run)


## 绕行：这一场清掉（点不算打过，敌人留着），人留在点上，时间照走。返回原因（空 = 绕开了）
static func detour(run: RunState) -> String:
	var why := detour_reason(run)
	if why != "":
		return why
	var cost := detour_cost(run)
	if MerchantCards.free_ready(run):
		MerchantCards.use_free(run)
	var node := run.events.pending_battle_node()
	run.events.pending_battle = {}
	run.events.battle_retreated.emit(node)
	if cost > 0:
		run.travel.wait(cost, &"merchant_detour")
		var cd := CountdownModule.of(run)
		if cd != null:
			cd.evaluate_status()     # 时间用完就是行动失败，和撬箱子一样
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
	if profit(run) < pass_profit(run):
		return X_PROFIT
	if run.wallet == null or not run.wallet.can_afford(pass_price(run)):
		return X_FUNDS
	return ""


## 谈判要的净收益 / 要付的钱
static func pass_profit(run: RunState) -> int:
	return int(tier(run).get("profit", LOW.profit))


static func pass_price(run: RunState) -> int:
	return int(tier(run).get("price", LOW.price))


static func reason_text(why: String, run: RunState = null) -> String:
	return tx(why) % pass_profit(run) if why == X_PROFIT else tx(why)


## 谈判过关：付钱、这一场清掉、记「谈判过关」（[member RunState.core_negotiated]）。返回原因（空 = 过了）
static func pass_core(run: RunState) -> String:
	var why := pass_reason(run)
	if why != "":
		return why
	if not run.wallet.spend(pass_price(run), &"merchant_pass"):
		return X_FUNDS
	var st := state(run)
	st["passed"] = true
	st["paid"] = int(st.get("paid", 0)) + pass_price(run)
	run.map.layout_meta[KEY] = st
	run.events.pending_battle = {}
	run.core_negotiated = true
	return ""
#endregion


#region 猎手
## 能交出去打发猎手的一件普通货物：背包里白、绿的普通道具（不是包、委托物、借来的、固定的、锁着的），挑最便宜的；没有 = null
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
				or d.is_signature() or d.is_token() or i.is_pinned() or i.is_locked_by_player() or i.is_issued() or i.state.has("role_loan"):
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
	if MerchantCards.free_ready(run):
		MerchantCards.use_free(run)     # 【免单条款】
	elif coin:
		if run.wallet == null or not run.wallet.spend(HUNTER_FEE, &"merchant_bribe"):
			return X_FUNDS
	else:
		var goods := bribe_goods(run)
		if goods == null:
			return X_NO_GOODS
		preload("res://core/run/scavenger_patch.gd")._consume_one(run.board, goods)     # 一摞只交一件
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

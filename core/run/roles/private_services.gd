## COLLECTOR-04 私人商店服务页的后五项（docs/plans/2026-12-19-collector.md「特殊商店的服务页」）：
## 专人运输、临时仓储、收买情报、清场、私人拍卖会。开店、扣钱、前两项服务在 [code]private_shop.gd[/code]。
##
## 每项都是「先问能不能（why_not）→ 做（perform）」：问到原因就什么都不扣；做成了才返回空串。
extends RefCounted

const COURIER := &"courier"
const RENTAL := &"rental"
const INTEL := &"intel"
const CLEAR := &"clear"
const AUCTION := &"auction"
const IDS: Array[StringName] = [COURIER, RENTAL, INTEL, CLEAR, AUCTION]
## 要先选一样的（界面另开一页）
const PICKS: Array[StringName] = [COURIER, INTEL, AUCTION]

## 定价（金）；专人运输按物品算，见 [method courier_price]
const PRICES := {RENTAL: 200, INTEL: 100, CLEAR: 200, AUCTION: 500}
const NAMES := {
	COURIER: {"zh": "专人运输", "en": "Courier"},
	RENTAL: {"zh": "临时仓储", "en": "Loaned Sack"},
	INTEL: {"zh": "收买情报", "en": "Buy a Tip"},
	CLEAR: {"zh": "清场", "en": "Clear the Way"},
	AUCTION: {"zh": "私人拍卖会", "en": "Private Auction"},
}
const TIPS := {
	COURIER: {"zh": "选一件送回营地，收它当前价值的一半。送走就拿不回来，展品也不再生钱", "en": "Send one item back to camp for half its current value. It can't be taken back, and an exhibit stops earning"},
	RENTAL: {"zh": "借一只粗麻袋，撤离时归还，里面的东西归你", "en": "Borrow a Burlap Sack until you leave. What's inside stays yours"},
	INTEL: {"zh": "选一个搜索点，先知道里面的一件东西", "en": "Pick a search spot and learn one item waiting there"},
	CLEAR: {"zh": "请人赶走眼前的普通敌人，直接放行。没有经验和战利品", "en": "Have the regular enemy ahead driven off. No XP and no loot"},
	AUCTION: {"zh": "请来三件蓝色及以上的货，看中了再付钱", "en": "Bring in three rare or better goods. Pay for the ones you want"},
}
## 临时仓储借出的包：2×3 的普通包
const RENTAL_BAG := &"sack"
## 借出的本体记号（[constant ItemInstance.ISSUED_KEY]）：不能卖，结算时收回，里面的东西各自照常结算
const RENTAL_MARK := "rental"
## 拍卖会：几件、稀有度范围（蓝～金）
const LOTS := 3
const LOT_RARITY := Vector2i(2, 4)
## 随行商人存档里的键：{"n": 办过几场, "goods": [{"id", "sold"}]}
const AUCTION_KEY := "auction"


static func why_not(run: RunState, id: StringName, session: ShopSession) -> String:
	match id:
		COURIER:
			return _courier_why(run)
		RENTAL:
			return _rental_why(run)
		INTEL:
			return "" if not intel_nodes(run).is_empty() else UiText.pick({"zh": "没有能打听的搜索点", "en": "No search spot to ask about"})
		CLEAR:
			return _clear_why(run)
		AUCTION:
			return "" if session != null and not _lots(run, session, _held(run) + 1).is_empty() else UiText.pick({"zh": "这一带没有够格的货", "en": "Nothing worthy around here"})
	return UiText.pick({"zh": "没有这项服务", "en": "Not offered"})


## 要先选的那几项能选哪些：[{id, arg, name, tip, price, why, def}]（情报另带 "node"）
static func options(id: StringName, run: RunState, session: ShopSession) -> Array:
	match id:
		COURIER:
			return _courier_rows(run)
		INTEL:
			return intel_nodes(run).map(func(node: int) -> Dictionary:
				return {"id": INTEL, "arg": node, "node": node, "name": "", "tip": "", "price": int(PRICES[INTEL]), "why": ""})
		AUCTION:
			return _lot_rows(run, session)
	return []


## 做这一项（[method why_not] 已经问过）。空串 = 做成了、钱也扣了；否则是原因，什么都没动
static func perform(id: StringName, arg: Variant, run: RunState, session: ShopSession) -> String:
	match id:
		COURIER:
			return _send(run, int(arg) if arg != null else -1)
		RENTAL:
			return _rent(run)
		INTEL:
			return _ask(run, int(arg) if arg != null else -1)
		CLEAR:
			return _clear(run, session)
		AUCTION:
			return _hold(run, session) if arg == null else _bid(run, session, int(arg))
	return UiText.pick({"zh": "没有这项服务", "en": "Not offered"})


static func _poor() -> String:
	return UiText.t("shop.refresh_poor")


static func _pay(run: RunState, id: StringName, price: int) -> bool:
	return run.wallet.spend(price, StringName("service_" + String(id)))


#region 专人运输
## 收多少：当前价值的一半，向上取整（至少 1）
static func courier_price(inst: ItemInstance) -> int:
	return maxi(1, ceili(ItemValue.of_instance(inst) / 2.0))


static func _entrust_text(why: String) -> String:
	if why == "":
		return ""
	return UiText.t("entrust_remote.why_" + why) if UiText.TEXT.has("entrust_remote.why_" + why) else UiText.pick({"zh": "现在送不了", "en": "Can't send anything now"})


static func _courier_why(run: RunState) -> String:
	var safe := SafeModule.of(run)
	if safe == null:
		return UiText.pick({"zh": "现在送不了", "en": "Can't send anything now"})
	var why := safe.courier_why()
	if why != "":
		return _entrust_text(why)
	return "" if not _courier_rows(run).is_empty() else UiText.pick({"zh": "没有能送的东西", "en": "Nothing to send"})


## 能托付的都列出来：放不下、钱不够的灰着写原因；包、委托物、锁住的不列
static func _courier_rows(run: RunState) -> Array:
	var out := []
	var safe := SafeModule.of(run)
	if safe == null:
		return out
	for box: ItemContainer in [run.board, run.storage]:
		for v in box.items():
			var inst := v as ItemInstance
			var why := String(safe.courier_plan(inst.uid)["why"])
			if why != "" and why != SafeModule.WHY_NO_ROOM:
				continue
			var price := courier_price(inst)
			var text := _entrust_text(why)
			if text == "" and not run.wallet.can_afford(price):
				text = _poor()
			out.append({"id": COURIER, "arg": inst.uid, "name": Names.of(inst.def), "tip": "", "price": price, "why": text, "def": inst.def, "inst": inst})
	return out


static func _send(run: RunState, uid: int) -> String:
	var safe := SafeModule.of(run)
	var holder := run.holder_of(uid)
	var inst := holder.get_item(uid) if holder != null else null
	if safe == null or inst == null:
		return _entrust_text(SafeModule.WHY_GONE)
	var price := courier_price(inst)
	if not run.wallet.can_afford(price):
		return _poor()
	var plan := safe.courier_plan(uid)
	var why := String(plan["why"])
	if why != "":
		return _entrust_text(why)
	var done := safe.courier_entrust(uid, String(plan["key"]))
	if String(done["why"]) != "":
		return _entrust_text(String(done["why"]))
	if not _pay(run, COURIER, price):
		safe.undo_remote(done["undo"])
		return _poor()
	return ""
#endregion


#region 临时仓储
static func is_rental(inst: ItemInstance) -> bool:
	return inst != null and String(inst.state.get(ItemInstance.ISSUED_KEY, "")) == RENTAL_MARK


## 借在手上的那一只；没借 = null
static func rental(run: RunState) -> ItemInstance:
	for v in run._owned_now():
		if is_rental(v as ItemInstance):
			return v as ItemInstance
	return null


static func _rental_why(run: RunState) -> String:
	if rental(run) != null:
		return UiText.pick({"zh": "已经借了一只", "en": "One is already on loan"})
	var def := run.items.get_def(RENTAL_BAG)
	if def == null or run.storage == null or not run.storage.can_admit(def):
		return UiText.pick({"zh": "地上放不下了", "en": "No room on the ground"})
	return ""


static func _rent(run: RunState) -> String:
	if not _pay(run, RENTAL, int(PRICES[RENTAL])):
		return _poor()
	var inst := ItemInstance.create(run.items.get_def(RENTAL_BAG), 0)
	inst.state[ItemInstance.ISSUED_KEY] = RENTAL_MARK
	run.storage.insert(inst)
	run.record_source(inst, RENTAL_MARK)
	return ""
#endregion


#region 收买情报
## 能打听的搜索点：走得到、还能搜、没打听过、不用先选搜哪一种（选了别的那一件就不在了）、真有东西可翻
static func intel_nodes(run: RunState) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.map == null or run.travel == null or run.events == null:
		return out
	var near := MapGenerator.reachable_from(run.map, [run.travel.current_id])
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not near.has(id) or node.is_visited() or NodeEvents.effective_type(node) != &"search" or ResourceNodes.kinds_of(node).size() > 1 or PuzzleSpot.on(node) \
				or node.content.has(SearchSession.TIP_KEY):
			continue
		if not _tip_for(run, node).is_empty():
			out.append(id)
	return out


## 这个点能透露哪一件：头一次翻到的那几件里按种子挑一件（独一的不说，那一件可能先在别处拿到）。{"id", "at"}，没有 = 空
static func _tip_for(run: RunState, node: MapNode) -> Dictionary:
	var got := run.peek_search(node)
	var picks: Array[int] = []
	for i in got.size():
		var def := run.items.get_def(got[i])
		if def != null and not def.is_unique():
			picks.append(i)
	if picks.is_empty():
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:tip" % node.content_seed)
	var at := picks[rng.randi_range(0, picks.size() - 1)]
	return {"id": String(got[at]), "at": at}


static func _ask(run: RunState, id: int) -> String:
	if not intel_nodes(run).has(id):
		return UiText.pick({"zh": "这里打听不到", "en": "No tip on this spot"})
	var node := run.map.get_node(id)
	var tip := _tip_for(run, node)
	if not _pay(run, INTEL, int(PRICES[INTEL])):
		return _poor()
	tip["found"] = false
	node.content[SearchSession.TIP_KEY] = tip
	return ""


## 打听到、还没搜出来的那一件；没有 = null
static func tip_item(run: RunState, node: MapNode) -> ItemDef:
	if run == null or run.items == null or node == null or node.is_visited():
		return null
	var tip: Variant = node.content.get(SearchSession.TIP_KEY, null)
	if not tip is Dictionary or bool((tip as Dictionary).get("found", false)):
		return null
	return run.items.get_def(StringName(String((tip as Dictionary).get("id", ""))))


## 地图上点旁边的签：点 → 那一件的名字
static func tip_labels(run: RunState) -> Dictionary:
	var out := {}
	if run == null or run.map == null:
		return out
	for id in run.map.node_ids():
		var def := tip_item(run, run.map.get_node(id))
		if def != null:
			out[id] = Names.of(def)
	return out
#endregion


#region 清场
## 只清地图上看得见的普通战斗点：精英、首领、猎手、搜索时被缠上的都不行
static func _clear_why(run: RunState) -> String:
	var node := run.events.pending_battle_node() if run.events != null else null
	if node == null:
		return UiText.pick({"zh": "战斗前才能请人清场", "en": "Only right before a fight"})
	var pending := run.events.pending_battle
	if String(pending.get("kind", "node")) != "node" or StringName(String(pending.get("type", "battle"))) != &"battle" or NodeEvents.effective_type(node) != &"battle":
		return UiText.pick({"zh": "这个对手没人敢接", "en": "Nobody dares take this one on"})
	return ""


## 走「脱身」那条路（[method NodeEvents.skip_pending_battle]）：点算走过，不打、不结算；然后收店，回地图
static func _clear(run: RunState, session: ShopSession) -> String:
	if not _pay(run, CLEAR, int(PRICES[CLEAR])):
		return _poor()
	run.events.skip_pending_battle()
	if session != null:
		session.leave()
	return ""
#endregion


#region 私人拍卖会
static func _record(run: RunState) -> Dictionary:
	var rec: Variant = run.exhibit.get("merchant", null)
	return rec if rec is Dictionary else {}


## 办过几场
static func _held(run: RunState) -> int:
	return int((_record(run).get(AUCTION_KEY, {}) as Dictionary).get("n", 0))


static func _goods(run: RunState) -> Array:
	return (_record(run).get(AUCTION_KEY, {}) as Dictionary).get("goods", [])


## 第 [param n] 场请来的货：当地普通货架的候选里蓝～金的，按同一张稀有度权重不重复抽三件；不够就有几件给几件
static func _lots(run: RunState, session: ShopSession, n: int) -> Array[StringName]:
	var ids: Array[StringName] = []
	var weights: Array[float] = []
	for id in ShopSession.candidates(session.rules, run.items):
		var def := run.items.get_def(id)
		if def.rarity >= LOT_RARITY.x and def.rarity <= LOT_RARITY.y and not def.is_unique():
			ids.append(id)
			weights.append(session.rules.shop_rarity_weight(def.rarity, session.depth))
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:auction:%d" % [session.node.content_seed, n])
	var out: Array[StringName] = []
	while out.size() < LOTS and not ids.is_empty():
		var k := MapRng.pick_index(weights, rng)
		if k < 0:
			k = rng.randi_range(0, ids.size() - 1)
		out.append(ids[k])
		ids.remove_at(k)
		weights.remove_at(k)
	return out


## 这一场会来几件（付钱前先说）
static func lot_count(run: RunState, session: ShopSession) -> int:
	return _lots(run, session, _held(run) + 1).size()


static func _hold(run: RunState, session: ShopSession) -> String:
	var n := _held(run) + 1
	var lots := _lots(run, session, n)
	if lots.is_empty():
		return why_not(run, AUCTION, session)
	if not _pay(run, AUCTION, int(PRICES[AUCTION])):
		return _poor()
	_record(run)[AUCTION_KEY] = {"n": n, "goods": lots.map(func(id: StringName) -> Dictionary: return {"id": String(id), "sold": false})}
	return ""


static func _lot_rows(run: RunState, session: ShopSession) -> Array:
	var out := []
	var goods := _goods(run)
	for i in goods.size():
		var lot := goods[i] as Dictionary
		var def := run.items.get_def(StringName(String(lot.get("id", ""))))
		if def == null or session == null:
			continue
		var price := session.price_of(def)
		var why := ""
		if bool(lot.get("sold", false)):
			why = UiText.pick({"zh": "已经买下", "en": "Already bought"})
		elif not run.storage.can_admit(def):
			why = UiText.pick({"zh": "地上放不下了", "en": "No room on the ground"})
		elif not run.wallet.can_afford(price):
			why = _poor()
		out.append({"id": AUCTION, "arg": i, "name": Names.of(def), "tip": "", "price": price, "why": why, "def": def, "sold": bool(lot.get("sold", false))})
	return out


## 买下第 [param i] 件：付标价，东西落在地上，和店里成交走同一份账
static func _bid(run: RunState, session: ShopSession, i: int) -> String:
	for row: Dictionary in _lot_rows(run, session):
		if int(row["arg"]) != i:
			continue
		if String(row["why"]) != "":
			return String(row["why"])
		if not run.wallet.spend(int(row["price"]), &"shop"):
			return _poor()
		var inst := ItemInstance.create(row["def"], 0)
		inst.set_basis(ItemValue.of_instance(inst))     # 319：花钱买的，带出去不算战利分
		run.storage.insert(inst)
		(_goods(run)[i] as Dictionary)["sold"] = true
		session.dealt.emit([inst], [], int(row["price"]), 0)
		return ""
	return UiText.pick({"zh": "没有这一件", "en": "No such lot"})
#endregion

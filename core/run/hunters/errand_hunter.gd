## HUNTER-04：有自己的事、不追你的猎手 —— 赶羊的、收拾的人。猎手出现时掷一次（[method pick]），一局最多一名，抽到就记在 [member Hunter.local]，
## 他自己的状态记在 [member Hunter.errand]（车上的东西在 [member Hunter.cart]），跟着猎手存档。掷骰子按局种子现算，没抽到他们的局一步都不变。
##
## 走路、感知、追击都不走猎手那一套（[method step]），撞上了先说话（[method encounter]）；真打起来才和别的猎手同一条路。
class_name ErrandHunter
extends RefCounted

const SHEPHERD := &"toll_shepherd"
const TENDER := &"grave_tender"
const WHO: Array[StringName] = [SHEPHERD, TENDER]

## 赶羊的：几步挪一个点；从羊群里挤过去多花几点
const HERD_REST := 2
const SQUEEZE := 1
const PRICE := 15
const THANKS := 60
const WOOL := &"wool_cloth"
const CHEESE := &"sheep_cheese"
const SHEEP := &"lost_sheep"
const FLEECE := 3
const GRUDGE := &"herd_grudge"
## 走丢的羊只在最近的这几个搜索点里挑
const NEAR_SPOTS := 3

## 收拾的人：打赢以后隔几步到；板车多大；换东西时你的那件至少值他的百分之几；摊子卖几成
const DELAY := 3
const CART := Vector2i(4, 4)
const CART_ID := 6
const FAIR := 80
const PILE_RATE := 0.3
## 打赢过他，这一局倒下不留包裹
const NO_PARCEL := "tender_down"
const SAYS := 3


#region 出现
## 这一局会不会有他们：教学、固定地图、小型区域没有，抢补给的那一局也没有
static func allowed(run: RunState) -> bool:
	return run != null and run.chapter != null and run.enemies != null and run.race.is_empty() and Pace.on(run, "errand_hunters") \
		and not Feats.is_tutorial(run.chapter) and not SideAreas.is_side(run.chapter) \
		and (run.chapter.map_source == null or run.chapter.map_source.mode != MapSource.Mode.PRESET)


## 这只猎手是不是他们中的一位：各占猎手池里的一份。不是 = 空
static func pick(run: RunState, def: HunterDef, uid: int) -> StringName:
	if not allowed(run) or run.hunters.hunters.any(func(h: Hunter) -> bool: return h.is_errand()):
		return &""
	var pool := run.pool_by_id(def.enemy_pool) if def.enemy_pool != &"" else run.pool
	if pool == null:
		return &""
	var here := WHO.filter(func(id: StringName) -> bool: return run.enemies.enemy(id) != null)
	var total := float(here.size())
	for e: EnemyPoolEntry in pool.entries:
		total += maxf(0.0, e.weight)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:errand:%d" % [run.run_seed, uid])
	var at := floori(rng.randf() * total)
	return here[at] if at < here.size() else &""


## 让 [param h] 变成 [param who]
static func begin(sys: HunterSystem, h: Hunter, who: StringName) -> void:
	h.local = who
	h.errand = {"rest": HERD_REST} if who == SHEPHERD else {"jobs": []}
	h.territory.clear()
	if who == TENDER:
		h.cart = GridInventory.new(CART, CART_ID, false)
	if sys.one_way or not _may_stand(sys, h.node_id) or _ways(sys, h.node_id).is_empty():
		h.node_id = _ahead(sys, h.node_id)
		h.home_id = h.node_id


## 单向图上站到玩家前头，或者出生点四面走不开时换一个：走得到、走得开的点里离玩家三步开外、最近的那个
static func _ahead(sys: HunterSystem, fallback: int) -> int:
	var best := fallback
	var best_d := float(1 << 20)
	for id in sys.run.map.node_ids():
		var d := sys.metric.distance(sys.player_node(), id)
		if d >= 3.0 and d < best_d and _may_stand(sys, id) and not _ways(sys, id).is_empty():
			best = id
			best_d = d
	return best
#endregion


#region 查询
## 图上活着的那一位（没有 = null）；[param who] 不给 = 哪位都行
static func of(run: RunState, who: StringName = &"") -> Hunter:
	if run == null or run.hunters == null or run.hunters.paused():
		return null
	for h in run.hunters.alive():
		if h.is_errand() and (who == &"" or h.local == who):
			return h
	return null


static func title(run: RunState, h: Hunter) -> String:
	return Names.of(run.enemies.enemy(h.local))


## 玩家脚下能翻的那辆板车：他人在这儿，或者他走了以后堆在这儿的那一堆
static func cart_here(run: RunState) -> Hunter:
	if run == null or run.hunters == null or run.hunters.paused() or run.has_pending_arrival():
		return null
	for h in run.hunters.hunters:
		if h.cart != null and h.cart.item_count() > 0 and run.hunters.player_node() == (h.node_id if h.alive else pile_node(h)):
			return h
	return null


## 他走了以后东西堆在哪个点（还没走 / 被打倒了 = -1）
static func pile_node(h: Hunter) -> int:
	return int(h.errand.get("pile", -1))


## 羊群多收的那一点（[member MapTravel.crowd]）
static func squeeze(run: RunState, to_id: int) -> int:
	var h := of(run, SHEPHERD)
	return SQUEEZE if h != null and h.node_id == to_id else 0


## 找回来以后，别的猎手不走近羊群
static func scared_off(sys: HunterSystem, h: Hunter, to_id: int) -> bool:
	if h.is_errand():
		return false
	var flock := of(sys.run, SHEPHERD)
	return flock != null and String(flock.errand.get("quest", "")) == "done" and sys.metric.distance(flock.node_id, to_id) <= 1.0


## 地图上的牌子：走丢的羊、留下来的那一堆
static func labels(run: RunState) -> Dictionary:
	var out := {}
	if run == null or run.hunters == null or run.hunters.paused():
		return out
	for h in run.hunters.hunters:
		if String(h.errand.get("quest", "")) == "open" and _sheep_waits(run, int(h.errand["sheep"])):
			out[int(h.errand["sheep"])] = UiText.t("errand.sheep_here")
		if pile_node(h) >= 0 and h.cart != null and h.cart.item_count() > 0:
			out[pile_node(h)] = UiText.t("errand.pile")
	return out


static func _sheep_waits(run: RunState, node_id: int) -> bool:
	var ns := _ground(run)
	return ns != null and ns.stored_at(node_id).any(func(i: ItemInstance) -> bool: return i.def.id == SHEEP)


## 停在 [param node_id] 的那一位，悬浮窗里多说一句
static func tip(h: Hunter) -> String:
	if h.local == SHEPHERD:
		return UiText.t("errand.squeeze") % SQUEEZE
	var names: Array[String] = []
	for inst: ItemInstance in h.cart.items():
		names.append(Names.of_item(inst))
	return UiText.t("errand.cart_tip") % (UiText.t("log.comma_sep").join(names) if not names.is_empty() else UiText.t("errand.cart_empty"))
#endregion


#region 走路
static func step(sys: HunterSystem, h: Hunter) -> void:
	h.cooldown = maxi(0, h.cooldown - 1)
	if h.local == SHEPHERD:
		_graze(sys, h)
	else:
		_haul(sys, h)
	if sys.distance_to_player(h) > 0.0:
		h.errand.erase("met")


static func _may_stand(sys: HunterSystem, id: int) -> bool:
	var n := sys.run.map.get_node(id)
	return n != null and n.zone == 0 and not sys._off_limits(id)


static func _ways(sys: HunterSystem, from: int) -> Array[int]:
	return sys.run.map.neighbors(from).filter(func(id: int) -> bool: return _may_stand(sys, id))


## 接了找羊的活他就在原地等
static func _graze(sys: HunterSystem, h: Hunter) -> void:
	if String(h.errand.get("quest", "")) == "open":
		return
	h.errand["rest"] = int(h.errand.get("rest", HERD_REST)) - 1
	if int(h.errand["rest"]) > 0:
		return
	h.errand["rest"] = HERD_REST
	var ways := _ways(sys, h.node_id).filter(func(id: int) -> bool:
		return not sys.alive().any(func(o: Hunter) -> bool: return o.node_id == id) \
			and (not sys.one_way or sys.metric.distance(sys.player_node(), id) < float(1 << 20)))
	if ways.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:graze:%d" % [sys.run.run_seed, h.moved])
	h.node_id = ways[rng.randi_range(0, ways.size() - 1)]
	h.moved += 1


## 朝最早打完的那一场走，正好隔 [constant DELAY] 步到；玩家还站在那儿就在旁边等着
static func _haul(sys: HunterSystem, h: Hunter) -> void:
	var jobs: Array = h.errand["jobs"]
	for j: Dictionary in jobs:
		j["left"] = maxi(0, int(j["left"]) - 1)
	if jobs.is_empty():
		if sys.one_way:
			h.node_id = sys.closest_to_player(sys.allowed_moves(h), h.node_id)     # 单向图上回不了头：跟着往上走
		return
	var to := int(jobs[0]["node"])
	var left := int(jobs[0]["left"])
	if left == 0 and sys.player_node() != to:
		h.node_id = to
		jobs.pop_front()
		_gather(sys, h, to)
		return
	var far := sys.metric.steps(h.node_id, to)
	if far >= 1 << 20:
		return     # 单向图上走不回去：到点直接在那儿
	var hops := ceili(float(far) / float(left + 1))
	while hops > 0 and sys.metric.steps(h.node_id, to) > 1:
		h.node_id = _toward(sys, h.node_id, to)
		hops -= 1


static func _toward(sys: HunterSystem, from: int, to: int) -> int:
	for id in sys.run.map.neighbors(from):
		if sys.metric.steps(id, to) < sys.metric.steps(from, to):
			return id
	return from


## 玩家在 [param node_id] 打赢了一场
static func fought(run: RunState, node_id: int) -> void:
	var h := of(run, TENDER)
	if h == null or run.in_hideout() or run.map.get_node(node_id).zone != 0:
		return
	var jobs: Array = h.errand["jobs"]
	if not jobs.any(func(j: Dictionary) -> bool: return int(j["node"]) == node_id):
		jobs.append({"node": node_id, "left": DELAY})
#endregion


#region 收拾的人
static func _ground(run: RunState) -> NodeStorageModule:
	var ns := NodeStorageModule.of(run)
	return ns if ns != null else run.ground_kept


## 把那个点地上没捡的收上车，贵的先收；借来的、委托的、锁着的不动。装不下了就走人
static func _gather(sys: HunterSystem, h: Hunter, node_id: int) -> void:
	var ns := _ground(sys.run)
	var here: Array = ns.stored_at(node_id).filter(func(i: ItemInstance) -> bool: return MineCart.held_back(sys.run, i) == "") if ns != null else []
	here.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		return va > vb if va != vb else a.uid < b.uid)
	var full := false
	for inst: ItemInstance in here:
		if h.cart.can_admit(inst.def):
			ns.pull(node_id, inst.uid)
			h.cart.try_add(inst)
		else:
			full = true
	if full:
		_pack_up(sys, h)


## 走人：东西堆在最近的免费撤离点旁边。旁边没有能站的点就不走
static func _pack_up(sys: HunterSystem, h: Hunter) -> void:
	var run := sys.run
	var best := -1
	var best_d := float(1 << 20)
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"extract" or n.zone != 0 or NodeEvents.effective_type(n) != &"extract" or PaidExtracts.fee_of(n) > 0:
			continue
		for near in run.map.node_ids():
			if not _may_stand(sys, near) or not run.map.neighbors(near).has(id) or near == sys.player_node():
				continue
			var d := sys.metric.distance(sys.player_node(), near)
			if d < best_d:
				best = near
				best_d = d
	if best < 0:
		return
	h.alive = false
	h.errand["pile"] = best
	sys.told.emit("errand.left")


static func worth(run: RunState, inst: ItemInstance) -> int:
	return ShopSession.sell_price_for(inst.def, inst, run.economy)


static func pile_price(run: RunState, inst: ItemInstance) -> int:
	var one := ShopSession.price_of_value(inst.def, ItemValue.unit_of(inst), run.economy)
	if ItemValue.damaged(inst):
		one = maxi(1, roundi(float(one) * inst.def.wear.broken_value_ratio))
	return maxi(1, roundi(float(one * inst.stack_count()) * PILE_RATE))


## 拿 [param mine] 换 [param his] 为什么不行（键见 [code]errand.why_*[/code]）；能换返回空串
static func swap_why(run: RunState, h: Hunter, his: ItemInstance, mine: ItemInstance) -> String:
	if not h.alive or his == null or mine == null:
		return "pick"
	if MineCart.held_back(run, mine) != "":
		return "kept"
	if worth(run, mine) * 100 < worth(run, his) * FAIR:
		return "cheap"
	var after := GridInventory.new(CART, CART_ID, false)
	for inst: ItemInstance in h.cart.items():
		if inst != his:
			after.place(ItemInstance.create_preview(inst.def, 0, after.item_count() + 1), inst.origin, inst.rotation)
	return "" if after.can_admit(mine.def) else "size"


## 一件换一件：他的进背包（放不下落在脚下），你的上车
static func swap(run: RunState, h: Hunter, his_uid: int, my_uid: int) -> bool:
	var his := h.cart.get_item(his_uid)
	var mine := run.board.get_item(my_uid)
	if swap_why(run, h, his, mine) != "":
		return false
	run.board.remove(my_uid)
	h.cart.remove(his_uid)
	h.cart.try_add(mine)
	_hand_over(run, his)
	return true


static func buy(run: RunState, h: Hunter, uid: int) -> bool:
	var inst := h.cart.get_item(uid)
	if h.alive or inst == null or not run.wallet.spend(pile_price(run, inst), &"tender"):
		return false
	h.cart.remove(uid)
	_hand_over(run, inst)
	return true


static func _hand_over(run: RunState, inst: ItemInstance) -> void:
	run.record_source(inst, "tender")
	if not run.board.try_add(inst):
		run.storage.admit(inst)


## 车上的护甲和盾，开打时他都穿上
static func armed_with(h: Hunter) -> Array[StringName]:
	var out: Array[StringName] = []
	if h.cart != null:
		for inst: ItemInstance in h.cart.items():
			if inst.def.has_any_tag([&"armor", &"shield"] as Array[StringName]):
				out.append(inst.def.id)
	return out
#endregion


#region 说话
## 撞上了：先说话，挑一件事。每次撞上现合成，读档时再合成一次（[method wake]）
static func encounter(sys: HunterSystem, h: Hunter) -> EventDef:
	var run := sys.run
	var ev := EventDef.new()
	ev.id = StringName("hunter_encounter:%s" % h.local)
	ev.title = title(run, h)
	if h.local == SHEPHERD:
		_shepherd_options(sys, h, ev)
	else:
		ev.text = UiText.t("errand.tender_%d" % posmod(hash("%d:%d" % [run.run_seed, h.node_id]), SAYS))
		if h.cart.item_count() > 0:
			ev.options.append(_option("errand.cart", [_deal(&"cart")]))
	var option := sys.loss_option_of(h)
	if option != null and option.summary() != "":
		ev.text += UiText.t("hunter.loss_line") % option.summary()
	ev.options.append(_option("errand.fight", [HunterFight.new()]))
	ev.options.append(_option("errand.leave", []))
	run.events.extra_defs[ev.id] = ev
	return ev


static func _shepherd_options(sys: HunterSystem, h: Hunter, ev: EventDef) -> void:
	var quest := String(h.errand.get("quest", ""))
	ev.text = UiText.t({"open": "errand.herd_wait", "done": "errand.herd_done"}.get(quest, "errand.herd"))
	if quest == "open":
		var has := HasItem.new()
		has.item = SHEEP
		has.takeable = true
		var lose := LoseItem.new()
		lose.item = SHEEP
		var pay := ChangeMoney.new()
		pay.amount = THANKS
		var line := Say.new()
		line.text = UiText.t("errand.counted")
		var give := _option("errand.give", [lose, pay, _deal(&"done"), line])
		give.requires.append(has)
		ev.options.append(give)
	elif quest == "" and _hiding_spot(sys, h) >= 0:
		ev.options.append(_option("errand.find", [_deal(&"find")]))
	for ware: StringName in [WOOL, CHEESE]:
		if h.errand.has(String(ware)):
			continue
		var can := CanAfford.new()
		can.amount = PRICE
		var spend := ChangeMoney.new()
		spend.amount = -PRICE
		var give_one := GiveItem.new()
		give_one.item = ware
		var buy_one := _option("", [spend, give_one, _deal(ware)])
		buy_one.label = UiText.t("errand.buy") % [Names.of(sys.run.items.get_def(ware)), PRICE]
		buy_one.requires.append(can)
		ev.options.append(buy_one)


static func _option(key: String, outcomes: Array) -> EventOption:
	var o := EventOption.new()
	o.label = UiText.t(key) if key != "" else ""
	o.outcomes.assign(outcomes)
	return o


static func _deal(act: StringName) -> ErrandDeal:
	var d := ErrandDeal.new()
	d.act = act
	return d


## 说好的事（[ErrandDeal] 经钩子 `errand_deal`）。返回要在结果页上说的一句
static func deal(sys: HunterSystem, act: StringName) -> String:
	var h := of(sys.run)
	if h == null:
		return ""
	match act:
		&"cart":
			sys.cart_opened.emit()
		&"find":
			var at := _hiding_spot(sys, h)
			h.errand["quest"] = "open"
			h.errand["sheep"] = at
			sys.run.leave_on_node(at, [ItemInstance.create(sys.run.items.get_def(SHEEP), 0)])
			if sys.one_way:
				h.node_id = _wait_beyond(sys, at)
			return UiText.t("errand.found_out")
		&"done":
			h.errand["quest"] = "done"
			h.errand.erase("met")
		_:
			h.errand[String(act)] = true
			h.errand.erase("met")     # 买完接着说
	return ""


## 走丢的羊在哪个点：没去过的普通搜索点里走得到、来得及带回来的，最近的几个里挑一个。
## 普通的一个不剩（都是药圃、旧营这类有来头的），就放在那些点上，羊在地上，不占它们的位置。没有 = -1（不提这件事）
static func _hiding_spot(sys: HunterSystem, h: Hunter) -> int:
	var run := sys.run
	var here := sys.player_node()
	var cd := CountdownModule.of(run)
	var time := cd.left() if cd != null and cd.has_countdown() else 1 << 20
	var spots: Array = []
	var special: Array = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if id == here or n.type != &"search" or n.is_visited() or not _may_stand(sys, id) or PuzzleSpot.waiting(n) \
				or id in run.locked_store.get("sites", []):
			continue
		var there := sys.metric.steps(here, id)
		var back := 1 if sys.one_way else sys.metric.steps(id, here)
		if there >= 1 << 20 or (there + back) * 2 > time or (sys.one_way and _wait_beyond(sys, id) < 0):
			continue
		(spots if PuzzleSpot._free(run, n) else special).append([there, id])
	if spots.is_empty():
		spots = special
	if spots.is_empty():
		return -1
	spots.sort()
	return int(spots[posmod(hash("%d:lost_sheep:%d" % [run.run_seed, h.uid]), mini(NEAR_SPOTS, spots.size()))][1])


## 单向图回不了头：他赶到羊前头的那个点去等
static func _wait_beyond(sys: HunterSystem, at: int) -> int:
	for id in sys.run.map.neighbors(at):
		if _may_stand(sys, id):
			return id
	return -1
#endregion


#region 打完、读档
## 打赢他，尸体里多的那几样
static func spoils(run: RunState, h: Hunter, corpse: GridInventory) -> void:
	var got: Array = []
	if h.local == SHEPHERD:
		for i in FLEECE:
			got.append(ItemInstance.create(run.items.get_def(WOOL), 0))
	else:
		for id in armed_with(h):     # 他穿着的就是车上那几件：战利品里掷出来的同名那件不另算
			var worn := corpse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id)
			if not worn.is_empty():
				corpse.remove(worn[0].uid)
		got = MineCart.unpack(h.cart)
	for inst: ItemInstance in got:
		while not corpse.try_add(inst):
			corpse.grow_rows(1)


static func beaten(run: RunState, h: Hunter) -> void:
	if h.local == SHEPHERD:
		run.hooks.grant_map_buff(GRUDGE)
	else:
		run.tally[NO_PARCEL] = 1


## 读档：车上的东西装回来，正说着的那段话重新合成
static func wake(sys: HunterSystem, h: Hunter, d: Dictionary) -> void:
	if h.local == TENDER:
		h.cart = GridInventory.from_dict(d["cart"], sys.run.items) if d.get("cart") is Dictionary else GridInventory.new(CART, CART_ID, false)
	if h.alive and h.errand.has("met") and sys.run.events != null:
		encounter(sys, h)


## 背着的羊每走一步往外拱一格：挨着它的东西里，头一件挪得动的让开。返回被拱开的那件（没有 = null）
static func nudge(run: RunState) -> ItemInstance:
	const WAYS: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
	for sheep: ItemInstance in run.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == SHEEP):
		for k in WAYS.size():
			var way := WAYS[posmod(run.travel.distance + k, WAYS.size())]
			for cell in sheep.def.cells_rotated(sheep.rotation):
				var inst := run.board.get_item(run.board.cell_uid(sheep.origin + cell + way)) if run.board.in_bounds(sheep.origin + cell + way) else null
				if inst == null or inst == sheep or inst.is_locked_by_player() or run.board.keeps(inst.uid):
					continue
				if run.board.can_place_item(inst, inst.origin + way, inst.rotation) and InventoryService.move(run.board, inst.uid, run.board, inst.origin + way, inst.rotation):
					return inst
	return null
#endregion

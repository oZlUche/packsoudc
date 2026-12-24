## COLLECTOR-03 收藏家【私人商店】（docs/plans/2026-12-19-collector.md「钱花在哪里」）。
##
## - 非战斗时（地图上、战前准备）随时叫来，免费，不算进商店点（不记访问、不触发事件、任务、经验）。
## - 每趟同一位随行商人：货架、钱袋、你卖给他的东西、刷新次数都存在 [member RunState.exhibit] 的 [constant KEY] 下，
##   收起再叫、读档都不变；换了一张图免费换一批普通货（钱袋、回售物不动）。刷新不限次数，按普通刷新费付钱。
## - 买卖沿用普通商店（[ShopSession]），不另写一套规则。
## - 【悬赏令】（COLLECTOR-08）：拿了这张牌，服务页多一行雇佣射手，一次雇一名、一战最多三名，只管下一战。
## - 服务页：雇佣护卫（下一战第一次被敌方直接打中时整下挡掉，只管一战）、私人医生（体力 +1，满了不卖），
##   其余五项（COLLECTOR-04）在 [code]private_services.gd[/code]。
extends RefCounted

const Exhibit := preload("res://core/run/roles/collector_exhibit.gd")
const Invest := preload("res://core/run/roles/collector_invest.gd")
const Services := preload("res://core/run/roles/private_services.gd")
const CHARACTER := &"collector"
## [member RunState.exhibit] 里的存档键
const KEY := "merchant"
const ESCORT_KEY := "escort"
const ESCORT := &"escort"
const DOCTOR := &"doctor"
## COLLECTOR-08【悬赏令】的射手：[member RunState.exhibit] 里记雇了几名
const BOUNTY := &"bounty"
const BOUNTY_KEY := "bounty"
const BOUNTY_MAX := 3
## 卡片定价（金）
const PRICES := {ESCORT: 80, DOCTOR: 300, BOUNTY: 80}
const NAMES := {
	ESCORT: {"zh": "雇佣护卫", "en": "Hire a Guard"},
	DOCTOR: {"zh": "私人医生", "en": "Private Doctor"},
	BOUNTY: {"zh": "雇佣射手", "en": "Hire a Shooter"},
}
const TIPS := {
	ESCORT: {"zh": "下一战敌人第一次直接打中你时，护卫替你挡下这一下。只管一战", "en": "Next fight, the guard takes the first direct hit an enemy lands on you. One fight only"},
	DOCTOR: {"zh": "恢复 1 点体力", "en": "Restore 1 Vitality"},
	BOUNTY: {"zh": "下一战第 1、3、5 秒各射一箭，雇几名射几箭。每箭造成敌人最大生命 12% 的物理伤害。已雇 %d 名，最多 %d 名",
		"en": "Next fight, one shot each at 1, 3 and 5 seconds, one per shooter hired. Each deals physical damage equal to 12% of the enemy's max HP. Hired: %d of %d"},
}


static func is_collector(run: RunState) -> bool:
	return run != null and run.character_id == CHARACTER


## 这一趟的随行商人记在哪张图上（每局一张图；换章的新一局本来就是新的记录）
static func map_key(run: RunState) -> String:
	return Exhibit.map_key(run)


## 叫不出来的原因；空串 = 能叫。只看局面，界面在哪一屏由调用方管（战斗中没有入口）
static func reason(run: RunState) -> String:
	if not is_collector(run) or run.map == null or run.is_over() or run.events == null:
		return "none"
	if run.events.current_shop != null or run.events.current_search != null or run.pending_loot != null:
		return "busy"
	if run.events.economy == null or run.wallet == null or run.items == null:
		return "none"
	return ""


## 随行商人那个不在图上的点：内容和 [member RunState.exhibit] 里存的是同一份字典，商店写进去的就跟着存档
static func merchant_node(run: RunState) -> MapNode:
	var rec: Dictionary = run.exhibit.get(KEY, {}) if run.exhibit.get(KEY, {}) is Dictionary else {}
	if not rec.has("content") or not rec["content"] is Dictionary:
		rec = {"content": {}, "seed": hash("%d:private_shop" % run.run_seed), "map": map_key(run), "maps": 0}
		run.exhibit[KEY] = rec
	var node := MapNode.new()
	node.id = -1
	node.type = &"shop"
	node.content_seed = int(rec.get("seed", 0))
	node.content = rec["content"]
	return node


## 叫商人来：开不了返回 null。换了图先免费换一批普通货
static func open(run: RunState) -> ShopSession:
	if reason(run) != "":
		return null
	var node := merchant_node(run)
	var rec: Dictionary = run.exhibit[KEY]
	var moved := String(rec.get("map", "")) != map_key(run)
	var session := run.events.open_private_shop(node, run.events.depth_at(run.current_node()),
		func(pool: Array[StringName], rng: RandomNumberGenerator, n: int) -> Array[ItemDef]: return Invest.pick(run, pool, rng, n))     # COLLECTOR-06：货色看铺子等级
	if session == null:
		return null
	if moved:
		var n := int(rec.get("maps", 0)) + 1
		if session.restock_free("%d:shop:map%d" % [node.content_seed, n]):
			rec["maps"] = n
			rec["map"] = map_key(run)
	var wr: WeakRef = weakref(session)     # 会话不绑住自己
	session.service_rows = func() -> Array: return rows(run, wr.get_ref() as ShopSession)
	session.buy_service = func(id: StringName, arg: Variant = null) -> String: return buy(id, run, wr.get_ref() as ShopSession, arg)
	session.service_options = func(id: StringName) -> Array: return Services.options(id, run, wr.get_ref() as ShopSession)
	return session


#region 服务页
## 服务页的行：[{id, name, tip, price, why, pick}]，why 空 = 能买；price < 0 = 看选哪一件；pick = 要先选一样
static func rows(run: RunState, session: ShopSession = null) -> Array:
	var out := []
	for id: StringName in [ESCORT, DOCTOR, BOUNTY] if bounty_open(run) else [ESCORT, DOCTOR]:
		var tip_text := UiText.pick(TIPS[id])
		if id == BOUNTY:
			tip_text = tip_text.replace("12%", "12%%") % [shooters(run), BOUNTY_MAX]
		out.append({"id": id, "name": UiText.pick(NAMES[id]), "tip": tip_text, "price": int(PRICES[id]), "why": why_not(run, id, session), "pick": false})
	for id: StringName in Services.IDS:
		var tip := UiText.pick(Services.TIPS[id])
		if id == Services.AUCTION and session != null:
			var n := Services.lot_count(run, session)
			if n > 0 and n < Services.LOTS:
				tip += "\n" + UiText.pick({"zh": "这次只有 %d 件", "en": "Only %d this time"}) % n
		out.append({"id": id, "name": UiText.pick(Services.NAMES[id]), "tip": tip, "price": int(Services.PRICES.get(id, -1)), "why": why_not(run, id, session), "pick": id in Services.PICKS})
	return out


## 买不了的原因（给玩家看的一句）；空串 = 能买
static func why_not(run: RunState, id: StringName, session: ShopSession = null) -> String:
	if not is_collector(run) or not (PRICES.has(id) or id in Services.IDS) or (id == BOUNTY and not bounty_open(run)):
		return UiText.pick({"zh": "没有这项服务", "en": "Not offered"})
	if session != null and (not session.table_empty() or session.my_coins > 0 or session.his_coins > 0):
		return UiText.t("shop.refresh_table")
	if id in Services.IDS:
		var why := Services.why_not(run, id, session)
		if why != "":
			return why
		# 办过的拍卖会随时能回来看货；运输按选中的那一件算钱
		var price := int(Services.PRICES.get(id, 0)) if id != Services.AUCTION or Services.options(id, run, session).is_empty() else 0
		return "" if run.wallet != null and run.wallet.can_afford(price) else UiText.t("shop.refresh_poor")
	match id:
		ESCORT:
			if escort_booked(run):
				return UiText.pick({"zh": "护卫已经雇好了", "en": "A guard is already hired"})
		BOUNTY:
			if shooters(run) >= BOUNTY_MAX:
				return UiText.pick({"zh": "射手已经雇满了", "en": "No more shooters to hire"})
		DOCTOR:
			if run.vitality == null or run.vitality.is_full():
				return UiText.pick({"zh": "体力是满的", "en": "Vitality is full"})
	if run.wallet == null or not run.wallet.can_afford(int(PRICES[id])):
		return UiText.t("shop.refresh_poor")
	return ""


## 买一项服务：空串 = 买成了，否则是原因（什么都没扣）
## [param arg]：要先选的那几项选了哪一个（运输 = uid，情报 = 点，拍卖会 = 第几件；拍卖会不给 = 办一场新的）
static func buy(id: StringName, run: RunState, session: ShopSession = null, arg: Variant = null) -> String:
	var why := why_not(run, id, session)
	if why != "":
		return why
	if id in Services.IDS:
		why = Services.perform(id, arg, run, session)
		if why == "" and session != null and session.active:
			session.table_changed.emit()
		return why
	if not run.wallet.spend(int(PRICES[id]), StringName("service_" + String(id))):
		return UiText.t("shop.refresh_poor")
	match id:
		ESCORT:
			run.exhibit[ESCORT_KEY] = true
		BOUNTY:
			run.exhibit[BOUNTY_KEY] = shooters(run) + 1
		DOCTOR:
			run.vitality.restore(1, &"private_doctor")
	if session != null:
		session.table_changed.emit()
	return ""


static func escort_booked(run: RunState) -> bool:
	return run != null and bool(run.exhibit.get(ESCORT_KEY, false))


## 【悬赏令】现在能不能雇射手（没拿牌、改信暂停都不行；已经雇好的照样来）
static func bounty_open(run: RunState) -> bool:
	return is_collector(run) and preload("res://core/run/role_rules.gd").rank(run, "bounty") > 0


## 下一战雇了几名射手
static func shooters(run: RunState) -> int:
	return clampi(int(run.exhibit.get(BOUNTY_KEY, 0)), 0, BOUNTY_MAX) if run != null else 0


## 编译这一战的玩家：雇了护卫就带上（[method CollectorBattle.shield] 里挡第一下）
static func compile(run: RunState, spec: CombatantSpec) -> void:
	if spec == null or not is_collector(run):
		return
	if escort_booked(run):
		CollectorBattle.of(spec).exhibit[String(ESCORT)] = {"n": 1}
	if shooters(run) > 0:
		CollectorBattle.of(spec).exhibit[String(BOUNTY)] = {"n": shooters(run)}


## 打完一战（输赢都算）：护卫和射手只管这一战，没来得及射的箭不退钱
static func after_battle(run: RunState) -> void:
	if run != null:
		run.exhibit.erase(ESCORT_KEY)
		run.exhibit.erase(BOUNTY_KEY)
#endregion


## 读档：随行商人棋盘里的 uid 都占上，之后新建的不撞号
static func reserve_uids(exhibit: Dictionary) -> void:
	var rec: Variant = exhibit.get(KEY, null)
	if not rec is Dictionary or not (rec as Dictionary).get("content", null) is Dictionary:
		return
	var saved: Variant = (rec["content"] as Dictionary).get("shop", null)
	if saved is Dictionary and (saved as Dictionary).get("board", null) is Dictionary:
		for raw in (saved["board"] as Dictionary).get("items", []):
			ItemInstance.reserve_uid_above(int((raw as Dictionary).get("uid", 0)))

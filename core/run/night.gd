## NIGHT-01 夜里出发（设计稿 docs/plans/2026-12-24-night.md）：打赢过首领的主图可以夜里走。看得近，有些事只有夜里才有。
##
## - 这一趟的账是 [member RunState.night]，白天为空：{"lifts" 提过几次稀有度, "dim" 灯还要暗几步, "dark" 这一步灯暗着,
##   "rest" 猎手 uid → 追了几步, "dawn" 天亮了，
##   "snuffs" 吹灭过几次灯, "out" 灯还要灭几步, "black" 这一步灯灭着, "rush" 下一场对手开头出手快, "more" 精英多给过几次}。跟着存档走，白天不写键。
## - 「能看见几步」归 [method Weather.sight]，和起雾、侦察一处算；这里只说提灯照得多远（[method light]）。
## - 提灯是借来的（[constant ItemInstance.LOAN_KEY] 加 [constant ItemInstance.ISSUED_KEY]），不能卖，结算时收回。
## - 打赢首领天就亮，除了少掉的那点倒计时，全都变回白天。
class_name Night
extends RefCounted

const INPUT := &"night"
const LAMP := &"night_lantern"
const TAG := "night"
const MOTH := &"moth_lamp"
const DUST := &"moth_dust"

## 倒计时少几步
const CLOCK_CUT := 2
## 紧挨提灯的武器多打百分之几
const EDGE := 10.0
## 普通战斗：敌人生命乘几、经验多百分之几
const FOE_HP := 1.15
const XP := 20
## 搜索点头一件高一档，每图最多几次；提完不超过这一档
const LIFTS := 9
const LIFT_CAP := 4
## 打赢精英多一件，每图最多几次；这一件最低什么稀有度
const MORE := 3
const MORE_RARITY := 2
## 熄灯搜一搜（NIGHT-02）：每图最多几次；离开以后灯再灭几步；这段路上第一场战斗，对手带着 [constant RUSH] 这份一局 buff
const SNUFFS := 4
const OUT_STEPS := 2
const RUSH := &"night_rush"
## 开着的商店多摆几件史诗；休息多回几点体力
const EPICS := 1
const REST := 1
## 猎手追几步里停一步
const CHASE_BEAT := 3
## 灯被扑暗以后暗几步
const DIM_STEPS := LampDim.STEPS
## 普通战斗里换成扑灯蛾群的占几成
const MOTH_SHARE := 0.25
## 夜市：出现的机会、每个摊子几件、最低稀有度、价钱乘几
const MARKET_CHANCE := 0.3
const MARKET_GOODS := 4
const MARKET_RARITY := 2
const MARKET_PRICE := 0.9
const MARKET_EVENT := &"event_night_market"
## 节点内容里的键：关着门的商店、夜市的三个摊子、这个点提过稀有度了
const SHUT := "night_shut"
const STALLS := "night_stalls"
const LIFTED := "night_lift"
const MORE_KEY := "night_more"
## 这个点等着灭灯多翻出来的那一件
const SNUFFED := "night_snuff"
const SMALL := &"small"


#region 出发页
## 这张图能不能选夜里走：看天候的主图里，打赢过首领的
static func open(meta: MetaState, chapter: ChapterDef) -> bool:
	return meta != null and Weather.applies(chapter) and meta.core_clears.has(chapter.id) and Pace.open(meta, "night")


## 选了这个规模还能不能夜里走（小型没有夜里）
static func fits(scale: StringName) -> bool:
	return scale != SMALL


static func clock(limit: int, night: bool) -> int:
	return maxi(1, limit - CLOCK_CUT) if night and limit > 0 else limit


## 出发页、图例上那几行：先好后坏
static func tip() -> String:
	return "\n".join([UiText.t("night.title"), UiText.t("night.good") % [LIFTS, MORE, EPICS, XP, REST], UiText.t("night.bad") % [roundi((FOE_HP - 1.0) * 100.0), CLOCK_CUT], UiText.t("night.lamp")])
#endregion


#region 这一趟
static func chosen(run: RunState) -> bool:
	return run != null and not run.night.is_empty()


## 天还黑着
static func dark(run: RunState) -> bool:
	return chosen(run) and not bool(run.night["dawn"])


## 天还黑着，人也在大图上
static func now(run: RunState) -> bool:
	return dark(run) and not run.in_hideout()


static func fresh() -> Dictionary:
	return {"lifts": 0, "dim": 0, "dark": false, "rest": {}, "dawn": false, "snuffs": 0, "out": 0, "black": false, "rush": false, "more": 0}


static func save(run: RunState) -> Dictionary:
	var d := run.night.duplicate(true)
	d["seen"] = run.fog_seen.keys()
	return d


static func read(run: RunState, raw: Variant) -> void:
	if not raw is Dictionary:
		return
	var d := raw as Dictionary
	run.night = fresh()
	for key: String in ["lifts", "dim", "snuffs", "out", "more"]:
		run.night[key] = int(d.get(key, 0))
	for key: String in ["dark", "dawn", "black", "rush"]:
		run.night[key] = bool(d.get(key, false))
	var rest: Variant = d.get("rest", {})
	for uid in (rest if rest is Dictionary else {}):
		run.night["rest"][String(uid)] = int(rest[uid])
	for id in d.get("seen", []):
		run.fog_seen[int(id)] = true


static func modify(run: RunState, ctx: RunContext) -> void:
	if chosen(run) and not bool(run.night["black"]):
		var edge := edges(run.board)
		if not edge.is_empty():
			ctx.amps.append(DamageAmp.for_items(LAMP, edge))
	if not now(run):
		return
	ctx.rest_bonus += REST
	ctx.battle_xp += XP
	ctx.epic_stock += EPICS


## 普通战斗的敌人生命再乘几
static func foe_hp(run: RunState) -> float:
	return FOE_HP if dark(run) else 1.0


## 打赢首领：天亮。没打的普通战斗、关着的店都变回白天
static func break_dawn(run: RunState) -> void:
	if not dark(run):
		return
	run.night["dawn"] = true
	_relight(run)
	run.events.battle_hp_mult = 1.0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		node.content.erase(SHUT)
		if node.type == &"battle":
			node.content.erase(EnemyKit.HP_MULT)
	run.stamp_enemy_hp()
	run.night_told.emit("night.dawn")
#endregion


#region 提灯
static func make_lamp(items: ItemDatabase) -> ItemInstance:
	var def := items.get_def(LAMP) if items != null else null
	if def == null:
		return null
	var inst := ItemInstance.create(def, 0)
	inst.state[ItemInstance.LOAN_KEY] = TAG
	inst.state[ItemInstance.ISSUED_KEY] = TAG
	return inst


## 出发时发一盏：背包放得下就放进去，放不下在脚边
static func hand_lamp(run: RunState) -> void:
	var lamp := make_lamp(run.items)
	if lamp != null and not run.board.try_add(lamp, true):
		run.storage.admit(lamp)


static func lamp_on(board: GridInventory) -> ItemInstance:
	for inst: ItemInstance in (board.items() if board != null else []):
		if inst.def.id == LAMP:
			return inst
	return null


## 提灯四边有几格空着、放得了东西的
static func open_sides(board: GridInventory) -> int:
	var lamp := lamp_on(board)
	var n := 0
	for side: Vector2i in ([Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN] if lamp != null else []):
		if board.is_covered(lamp.origin + side) and board.cell_uid(lamp.origin + side) == GridInventory.EMPTY_UID:
			n += 1
	return n


## 灯照得见几步（起雾、侦察另算，见 [method Weather.sight]）；灯不在背包里、灭着是 0
static func light(run: RunState) -> int:
	return 0 if black(run) else open_sides(run.board) - (1 if bool(run.night["dark"]) else 0) + SkyEvents.lamp_reach(run)


## 紧挨提灯的武器：uid → 多打百分之几
static func edges(board: GridInventory) -> Dictionary:
	var out := {}
	for uid in KitModule.neighbors_of(board, lamp_on(board)):
		if board.get_item(uid).def.has_tag(&"weapon"):
			out[uid] = EDGE
	return out


static func lamp_line(run: RunState, inst: ItemInstance) -> String:
	if not chosen(run) or inst == null or inst.def.id != LAMP:
		return ""
	var line := UiText.t("night.lamp")
	if black(run):
		return TipTone.tell(line + "\n" + UiText.t("night.lamp_out"), false)
	return line + "\n" + UiText.t("night.lamp_now") % Weather.sight(run) if now(run) and run.board.has_item(inst.uid) else line


## 灯灭着：只看得见相邻的点
static func black(run: RunState) -> bool:
	return dark(run) and bool(run.night["black"])


## 又走了一步（在看清周围之前）：灯暗着、灭着的步数各少一步，所以两样一起时取长的
static func stepped(run: RunState) -> void:
	if not chosen(run):
		return
	var dim := int(run.night["dim"])
	run.night["dark"] = dim > 0
	run.night["dim"] = maxi(0, dim - 1)
	var out := int(run.night["out"])
	if bool(run.night["black"]) and out == 0:
		_relight(run)
	run.night["out"] = maxi(0, out - 1)


static func _relight(run: RunState) -> void:
	run.night.merge({"black": false, "rush": false, "out": 0}, true)


## 打完一场：黑着的那一场算用掉了；蛾子扑过灯，接下来几步照得近
static func fought(run: RunState, result: BattleResult) -> void:
	run.night["rush"] = false
	if not dark(run) or not LampDim.hit(result):
		return
	run.night["dim"] = DIM_STEPS
	run.night_told.emit("night.dimmed")
#endregion


#region 熄灯搜一搜
## 现在能不能吹灭灯：天黑着、灯在背包里、站在还能搜的搜索点上、这个点没有等着的那一件、次数没用完
static func can_snuff(run: RunState) -> bool:
	if not now(run) or int(run.night["snuffs"]) >= SNUFFS or lamp_on(run.board) == null or not run.map.has_node(run.travel.current_id):
		return false
	var node := run.map.get_node(run.travel.current_id)
	if NodeEvents.effective_type(node) != &"search" or node.content.has(SNUFFED) or not run.events.pending_battle.is_empty():
		return false
	var s := run.events.current_search
	if s != null:
		return s.node == node and s.kind == SearchSession.KIND_SEARCH and not s.detached and s.can_search()
	return int(run.events.pending.get("node", -1)) == node.id and String(run.events.pending.get("type", "")) == "search" and not run.events.pending.has("encounter")


static func snuff(run: RunState) -> bool:
	if not can_snuff(run):
		return false
	run.map.get_node(run.travel.current_id).content[SNUFFED] = true
	run.night.merge({"snuffs": int(run.night["snuffs"]) + 1, "out": OUT_STEPS, "black": true, "rush": true}, true)
	run.night_told.emit("night.snuffed")
	return true


## 吹灭以前就写明白会怎样
static func snuff_tip(run: RunState) -> String:
	return UiText.t("night.snuff_tip") % [OUT_STEPS, SNUFFS - int(run.night["snuffs"])]


## 灭着灯搜到了东西：多一件，和头一件同一档，随机数另起一条
static func grope(run: RunState, s: SearchSession, got: Array[StringName]) -> void:
	if not now(run) or got.is_empty() or not s.node.content.has(SNUFFED):
		return
	s.node.content.erase(SNUFFED)
	var first := s.items.get_def(got[0])
	var more := _pick(s, first.rarity, [], "%d:night_snuff:%d" % [s.node.content_seed, int(run.night["snuffs"])]) if first != null else &""
	if more != &"":
		got.append(more)


## 这一场照哪份敌人内容打：黑着走的第一场，对手开头出手快。返回副本，节点上的不动
static func rush(run: RunState, content: Dictionary) -> Dictionary:
	if not dark(run) or not bool(run.night["rush"]) or not EnemyKit.has_enemy(content):
		return content
	var out := content.duplicate(true)
	out[EnemyKit.TRAITS_KEY] = [String(RUSH)]
	return out
#endregion


#region 路上
## 打赢精英多的那一件：先从它身上还没掉的里抽，没有够格的再从精英多给的那张表里抽。一个点只给一次，重算还是同一件
static func elite_more(run: RunState, node: MapNode, content: Dictionary, dropped: Array, rule: DropRule, rng: RandomNumberGenerator) -> StringName:
	if not dark(run) or (int(run.night["more"]) >= MORE and not node.content.has(MORE_KEY)):
		return &""
	var good := func(id: StringName) -> bool:
		var d := run.items.get_def(id)
		return DropResolver.is_droppable(d) and d.rarity >= MORE_RARITY and not d.is_unique() and not d.is_bag
	var left := DropResolver.carried_ids(content).filter(good)
	for id: StringName in dropped:
		left.erase(id)
	if left.is_empty() and rule != null:
		for r in rule.bounty_rarities(&"elite"):
			if r >= MORE_RARITY:
				left.append_array(DropResolver.bounty_candidates(rule, run.items, r).filter(good))
	if left.is_empty():
		return &""
	if not node.content.has(MORE_KEY):
		node.content[MORE_KEY] = true
		run.night["more"] = int(run.night["more"]) + 1
	return left[rng.randi_range(0, left.size() - 1)]


## 猎手追人时每 [constant CHASE_BEAT] 步停一步；没在追就从头数。真 = 这一步停下
static func hunter_rests(run: RunState, h: Hunter, chasing: bool) -> bool:
	if not now(run):
		return false
	var rest: Dictionary = run.night["rest"]
	if not chasing:
		rest.erase(str(h.uid))
		return false
	var n := int(rest.get(str(h.uid), 0)) + 1
	rest[str(h.uid)] = n % CHASE_BEAT
	return n == CHASE_BEAT


## 搜索点翻到的头一件换成高一档的：同一类里按这个点的权重抽，随机数另起一条
static func lift(run: RunState, s: SearchSession, got: Array[StringName]) -> void:
	if not now(run) or got.is_empty() or int(run.night["lifts"]) >= LIFTS or s.node.content.has(LIFTED):
		return
	s.node.content[LIFTED] = true
	var old := s.items.get_def(got[0])
	if old == null or old.is_unique() or old.is_bag or old.rarity >= LIFT_CAP:
		return
	var better := _pick(s, old.rarity + 1, s.only_tags if SearchSession.in_kind(old, s.only_tags) else [], "%d:night_lift" % s.node.content_seed)
	if better != &"":
		got[0] = better
		run.night["lifts"] = int(run.night["lifts"]) + 1


## 照这个点的权重抽一件指定稀有度的；[param kind] 非空 = 只要这一类。没有够格的 = 空
static func _pick(s: SearchSession, rarity: int, kind: Array, seed_text: String) -> StringName:
	var pool: Array[StringName] = []
	for id in SearchSession.candidates(s.rules, s.items):
		var d := s.items.get_def(id)
		if d.rarity == rarity and not d.is_unique() and not d.is_bag and (kind.is_empty() or SearchSession.in_kind(d, kind)):
			pool.append(id)
	if pool.is_empty():
		return &""
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	return SearchSession._pick(pool, SearchSession.item_weights(pool, s.rules, s.items, s.depth, s.node.danger, s.produce), rng)


## 地图上看得清的店和夜市挂的牌子：点 → 字
static func marks(run: RunState) -> Dictionary:
	var out := {}
	if not chosen(run):
		return out
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if Weather.hidden(run, id):
			continue
		if node.content.has(SHUT):
			out[id] = UiText.t("night.shut_mark")
		elif node.content.has(STALLS):
			out[id] = UiText.t("night.market_mark")
	return out
#endregion


#region 开局时放好的
## 普通战斗里换进扑灯蛾群。在首领、守卫之前
static func bring_moths(run: RunState, gear: DifficultyDef) -> void:
	var def := run.enemies.enemy(MOTH) if chosen(run) and run.enemies != null else null
	if def == null or run.pool == null:
		return
	var spots: Array[int] = []
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"battle" and EnemyKit.has_enemy(run.map.get_node(id).content):
			spots.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:moths" % run.run_seed)
	for i in ceili(spots.size() * MOTH_SHARE):
		var at: int = spots.pop_at(rng.randi_range(0, spots.size() - 1))
		Weather.put_foe(run, run.map.get_node(at), def, rng, gear)


## 一半的店关门（单数时开着的多一家）
static func shut_shops(run: RunState) -> void:
	if not chosen(run):
		return
	var shops: Array[int] = []
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"shop":
			shops.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:night_shops" % run.run_seed)
	@warning_ignore("integer_division")
	for i in shops.size() / 2:
		run.map.get_node(shops.pop_at(rng.randi_range(0, shops.size() - 1))).content[SHUT] = true


## 夜市占一个普通事件点，货这时就定好。在配事件之前
static func open_market(run: RunState) -> void:
	if not chosen(run) or run.economy == null:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:night_market" % run.run_seed)
	if rng.randf() >= MARKET_CHANCE:
		return
	var spots: Array[int] = []
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"event" and String(run.map.get_node(id).content.get("event", "")) == "":
			spots.append(id)
	if spots.is_empty():
		return
	var node := run.map.get_node(spots[rng.randi_range(0, spots.size() - 1)])
	node.content["event"] = String(MARKET_EVENT)
	var stalls: Array[Dictionary] = []
	for goods in market_goods(run, float(EnemyPlacer.depths_of(run.map)[node.id]), rng):
		stalls.append({ShopSession.FIXED_KEY: goods, ShopSession.PRICE_KEY: MARKET_PRICE})
	node.content[STALLS] = stalls


## 三个摊子各卖什么：武器；材料；别的
static func market_goods(run: RunState, depth: float, rng: RandomNumberGenerator) -> Array:
	var pools: Array = [[], [], []]
	for id in ShopSession.candidates(run.economy, run.items):
		var d := run.items.get_def(id)
		if d.rarity >= MARKET_RARITY and not d.is_unique():
			(pools[0 if d.has_tag(&"weapon") else 1 if SearchSession.is_material(d) else 2] as Array).append(id)
	return pools.map(func(pool: Array) -> Array:
		var out: Array[String] = []
		while out.size() < MARKET_GOODS and not pool.is_empty():
			var weights: Array[float] = []
			for id in pool:
				weights.append(run.economy.shop_rarity_weight(run.items.get_def(id).rarity, depth))
			out.append(String(pool.pop_at(ShopSession._weighted(rng, weights))))
		return out)


## 第 [param i] 个摊子当成一家店：和夜市同一个点号，内容就是存在夜市点上的那一份，买走的、桌上的都记在里面
static func stall(node: MapNode, i: int) -> MapNode:
	var all: Array = node.content.get(STALLS, [])
	if i < 0 or i >= all.size():
		return null
	var out := MapNode.new()
	out.id = node.id
	out.type = &"shop"
	out.tier = node.tier
	out.content_seed = hash("%d:stall%d" % [node.content_seed, i])
	out.content = all[i]
	return out
#endregion

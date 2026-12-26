## WEATHER-01 四种天候（docs/plans/2026-12-23-weather.md）：同一张主图这一趟和上一趟不一样，出发前就写明一好一坏。
##
## - 每趟出征结束，给刚去过的那张图定下一趟的天候（[method after_run]）；没去的图不变，没走出起点的不算出征。
## - 记在 [member MetaState.weather]，进图时写进 [member RunState.weather]，整局不变、跟着存档走。
## - 只有生成的主图看天候：教学、固定地图不看；一局里进了隐藏区也不看（[method RunState.in_hideout]）。
class_name Weather
extends RefCounted

const FOG := &"fog"
const RAIN := &"rain"
const FAIR := &"fair"
const HERDS := &"herds"
## WEATHER-02（docs/plans/2026-12-23-weather-by-map.md）：每张主图多一种只属于它的，和通用的四种一起抽
const GLOW := &"ruin_glow"
const SLOW := &"slow_bells"
const UPDRAFT := &"updraft"
const LOW_WATER := &"low_water"
const MILD := &"mild_winter"
const SAP := &"sap_season"
const COMMON: Array[StringName] = [FOG, RAIN, FAIR, HERDS]
const OWN := {&"free_mode": GLOW, &"clockwork_hourglass": SLOW, &"thunder_ridge": UPDRAFT, &"sunken_mine": LOW_WATER, &"frozen_ford": MILD,
	&"tangled_wood": SAP}
const ALL: Array[StringName] = [FOG, RAIN, FAIR, HERDS, GLOW, SLOW, UPDRAFT, LOW_WATER, MILD, SAP]
## 开局的输入（[member RunState.module_inputs]）：这一趟是哪种；没有 = 晴天
const INPUT := &"weather"

## 作者 2026-12-24：先关掉。关着时换成下雨、下雪和各图专属的（[RainSnow]，作者 12-25、12-26），旧天候的事件、成就收起来；
## 已经带着天候在走的那一局照旧走完。测试运行器打开它，各套件照旧测规则
static var enabled := false

const CLEAR_CHANCE := 0.5
## 地图 `layout_meta` 里的键：暖冬断掉的冰面 [[一头, 另一头], …]
const MELTED := "melted_ice"

## 起雾：每个搜索点多搜几次；侦察少看几步（最少一步）
const FOG_SEARCHES := 1
const FOG_SCOUT_CUT := 1.0
## 下雨：搜到带这些标签的（草药和木头、食材、吃的），这一次多得一件；负重少百分之几
const RAIN_TAGS: Array[StringName] = [&"plant", &"ingredient", &"food"]
const RAIN_CAPACITY := -15
## 赶集：局内商店多几件货、买价和卖价的倍数。买价一直高过卖价，两家店来回倒不赚
const FAIR_STOCK := 3
const FAIR_BUY := 1.2
const FAIR_SELL := 1.15
## 兽群过境：普通战斗里换成野兽的占几成
const HERD_SHARE := 0.5
## 钟走慢了：行动钟总数多几成、每家店少几件货
const SLOW_TIME := 0.10
const SLOW_STOCK := -2
## 水退了：有搜索点的最深一层多搜几次、最浅一层少搜几次（最少一次）
const WATER_SEARCHES := 1
## 暖冬：寒意隔几倍的步数才涨一级
const MILD_STEPS := 2
## 汁水旺：几格老根换一块、几步长一格
const SAP_CELLS := 2
const SAP_STEPS := 2

const BEAST := &"beast"
const BEAST_PART := &"beast_part"
const HERD_DROP_FALLBACK := &"beast_hide"


#region 局外：哪张图、下一趟是什么
## 这张图看不看天候：生成的主图才看
static func applies(chapter: ChapterDef) -> bool:
	return chapter != null and chapter.main_role != &"" and chapter.profile == &"" and chapter.map_source != null \
			and chapter.map_source.mode == MapSource.Mode.RANDOM


## 这张图下一趟的天候；空 = 晴天
static func of(meta: MetaState, chapter: ChapterDef) -> StringName:
	if not enabled:
		return RainSnow.of(meta, chapter)     # RAIN-SNOW-01
	if meta == null or not applies(chapter) or not Pace.open(meta, "weather"):
		return &""
	var kind := StringName(String(meta.weather.get(String(chapter.id), "")))
	return kind if ALL.has(kind) else &""


## 一趟出征结束（和结算同一次落盘）。[param visited] = 到过几个点，只到过出生点的不算。种子只看这一局，重新结算出来的也一样
static func after_run(meta: MetaState, run: RunState, visited: int, open: Array[ChapterDef], enemies: EnemyDatabase) -> void:
	if not enabled or meta == null or run == null or visited <= 1 or not applies(run.chapter):
		return
	for c in open:
		# 别的图天候不变；还没定过的（刚开放的、旧存档的）趁这时定第一次
		if applies(c) and (c.id == run.chapter.id or not meta.weather.has(String(c.id))):
			_turn(meta, c, run.run_seed, run.run_id, run.weather if c.id == run.chapter.id else &"", enemies)
		elif LinkedTrip.second(run) and String(c.id) == String(run.link["first"]["chapter"]):     # LINK-01：走过的两张图都换天候，在最后回营时
			_turn(meta, c, int(run.link["first"]["seed"]), run.run_id, StringName(String(run.link["first"]["weather"])), enemies)


static func _turn(meta: MetaState, c: ChapterDef, run_seed: int, run_id: String, last: StringName, enemies: EnemyDatabase) -> void:
	meta.weather[String(c.id)] = String(roll(c.id, run_seed, run_id, last, has_herds(enemies.pool(c.enemy_pool) if enemies != null else null, enemies)))


## 掷一次：一半晴天，另一半等概率。刚过去的那种 [param last] 不接着来，没有野兽的图没有兽群
static func roll(chapter: StringName, run_seed: int, run_id: String, last: StringName, herds: bool) -> StringName:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s:%d:%s:weather" % [chapter, run_seed, run_id])
	if rng.randf() < CLEAR_CHANCE:
		return &""
	var kinds := COMMON.duplicate()
	if OWN.has(chapter):
		kinds.append(OWN[chapter])
	kinds = kinds.filter(func(k: StringName) -> bool: return k != last and (k != HERDS or herds))
	return kinds[rng.randi_range(0, kinds.size() - 1)]


## 敌池里有没有普通野兽
static func has_herds(pool: EnemyPool, enemies: EnemyDatabase) -> bool:
	return not _beasts(pool, enemies).is_empty()


static func _beasts(pool: EnemyPool, enemies: EnemyDatabase) -> Array[EnemyPoolEntry]:
	var out: Array[EnemyPoolEntry] = []
	for e in pool.entries if pool != null else []:
		if (e.node_types.is_empty() or e.node_types.has(&"battle")) and e.weight > 0.0:
			var def := enemies.enemy(e.enemy) if enemies != null else null
			if def != null and def.species == BEAST:
				out.append(e)
	return out


## 现在会出现的几种（试用台列这些）
static func current() -> Array[StringName]:
	return ALL if enabled else RainSnow.all()


## 认得的：旧的十种，加下雨、下雪
static func known(kind: StringName) -> bool:
	return ALL.has(kind) or RainSnow.KINDS.has(kind)


## 说给玩家的：名字、一好、一坏
static func title(kind: StringName) -> String:
	return UiText.t("weather.%s" % kind)


static func good(kind: StringName) -> String:
	match kind:
		FOG:
			return UiText.t("weather.fog_good") % FOG_SEARCHES
		FAIR:
			return UiText.t("weather.fair_good") % FAIR_STOCK
		SLOW:
			return UiText.t("weather.slow_bells_good") % roundi(SLOW_TIME * 100.0)
		LOW_WATER:
			return UiText.t("weather.low_water_good") % WATER_SEARCHES
		SAP:
			return UiText.t("weather.sap_season_good") % SAP_CELLS
	return UiText.t("weather.%s_good" % kind)


static func bad(kind: StringName) -> String:
	match kind:
		RAIN:
			return UiText.t("weather.rain_bad") % -RAIN_CAPACITY
		FAIR:
			return UiText.t("weather.fair_bad") % roundi((FAIR_BUY - 1.0) * 100.0)
		SLOW:
			return UiText.t("weather.slow_bells_bad") % -SLOW_STOCK
		LOW_WATER:
			return UiText.t("weather.low_water_bad") % WATER_SEARCHES
		SAP:
			return UiText.t("weather.sap_season_bad") % SAP_STEPS
	return UiText.t("weather.%s_bad" % kind)


static func tip(kind: StringName) -> String:
	if RainSnow.KINDS.has(kind):
		return RainSnow.tip(kind)
	return "%s\n%s\n%s" % [title(kind), good(kind), bad(kind)]
#endregion


#region 局内
## 进了隐藏区就不算
static func now(run: RunState) -> StringName:
	return run.weather if run != null and run.weather != &"" and not run.in_hideout() else &""


static func modify(run: RunState, ctx: RunContext) -> void:
	match now(run):
		FOG:
			ctx.extra_searches += FOG_SEARCHES
			if ctx.scout_range > 0.0:
				ctx.scout_range = maxf(1.0, ctx.scout_range - FOG_SCOUT_CUT)
		RAIN:
			ctx.search_echo = RAIN_TAGS
			ctx.carry_capacity_mult += RAIN_CAPACITY
		FAIR:
			ctx.fair_stock = FAIR_STOCK
			ctx.fair_buy = FAIR_BUY
			ctx.fair_sell = FAIR_SELL
		HERDS:
			ctx.herd_spoils = true
		SLOW:
			ctx.fair_stock = SLOW_STOCK


#region 专属的六种（WEATHER-02）
## 倒计时总数：出发页和局内同一个数
static func stretch(limit: int, kind: StringName) -> int:
	return roundi(limit * (1.0 + SLOW_TIME)) if kind == SLOW else limit


## 旧阵回光：一处宝箱换成休息点（开着神坛）；整张图不到两处宝箱就拿一处普通搜索点换。在配事件、定宝箱之前
static func light_altar(run: RunState) -> void:
	if run.weather != GLOW:
		return
	var chests: Array[int] = []
	var plain: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if run.map.entry_ids.has(id) or run.map.neighbors(id).any(func(n: int) -> bool: return run.map.get_node(n).type == &"rest"):
			continue
		if node.type == &"chest":
			chests.append(id)
		elif node.type == &"search" and not ResourceNodes.is_resource(node):
			plain.append(id)
	var total := run.map.node_ids().filter(func(id: int) -> bool: return run.map.get_node(id).type == &"chest").size()
	var pool := chests if total >= 2 and not chests.is_empty() else plain
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:glow" % run.run_seed)
	var spot := run.map.get_node(pool[rng.randi_range(0, pool.size() - 1)])
	spot.type = &"rest"
	spot.content.erase("event")
	spot.content.erase(ChestPlacer.KEY)


## 上升风：半山那个免费撤离点早关一点 —— 倒计时按层数平分，多留出一层的四分之一（早关一整层时，带出的只剩晴天的一半）
static func close_early(run: RunState, closing: int, limit: int) -> void:
	var rows := int(run.map.layout_meta.get("rows", 0)) if run != null and run.map != null else 0
	if run == null or run.weather != UPDRAFT or closing < 0 or rows <= 0:
		return
	var at := run.map.get_node(closing)
	@warning_ignore("integer_division")
	at.content["closes_at"] = mini(limit - 1, PaidExtracts.closes_at(at) + limit / rows / 4)


## 上升风：登上高一层的那一步不花时间
static func climbs(run: RunState, intent: MoveIntent) -> bool:
	return run.weather == UPDRAFT and intent.kind == MoveIntent.STEP and _row(run.map, intent.to_id) > _row(run.map, intent.from_id)


static func _row(graph: MapGraph, id: int) -> int:
	return int(graph.get_node(id).layout.get("row", -1)) if graph != null and graph.has_node(id) else -1


## 水退了：这个搜索点多搜（正）还是少搜（负）几次
static func water_searches(run: RunState, node: MapNode) -> int:
	if now(run) != LOW_WATER or node == null:
		return 0
	var rows: Array[int] = []
	for id in run.map.node_ids():
		if run.map.get_node(id).type == &"search":
			rows.append(_row(run.map, id))
	if rows.is_empty() or rows.min() == rows.max():
		return 0
	var here := _row(run.map, node.id)
	return WATER_SEARCHES if here >= int(rows.max()) else (-WATER_SEARCHES if here <= int(rows.min()) else 0)


## 暖冬：寒意慢一半
static func chill_rule(run: RunState, rule: ChillRule) -> ChillRule:
	if run.weather != MILD:
		return rule
	var out := rule.duplicate(true) as ChillRule
	out.steps_per_level *= MILD_STEPS
	return out


## 汁水旺：根须长得快，老根换得多
static func root_rule(run: RunState, rule: RootRule) -> RootRule:
	if run.weather != SAP:
		return rule
	var out := rule.duplicate(true) as RootRule
	out.steps_per_root = SAP_STEPS
	out.cells_per_knot = SAP_CELLS
	return out


## 冰面上的路：有一头在河上
static func is_ice(graph: MapGraph, e: MapEdge) -> bool:
	var river: Array = graph.layout_meta.get("walls", [])
	return e != null and not e.is_portal() and [e.from_id, e.to_id].any(func(id: int) -> bool:
		return graph.has_node(id) and river.has(int(graph.get_node(id).layout.get("col", -1))))


## 暖冬：真的走到了以后，刚走过的冰面断开。两头没有别的路连着的那条不断，所以谁也不会被困住。
## 断掉的记在图上（跟着存档），给地图画裂口。返回这一步断了哪几条
static func melt(run: RunState, intent: MoveIntent) -> Array[MapEdge]:
	if run.weather != MILD:
		return [] as Array[MapEdge]
	var out := crack(run.map, intent)
	for e in out:
		var gone: Array = run.map.layout_meta.get(MELTED, [])
		gone.append([e.from_id, e.to_id])
		run.map.layout_meta[MELTED] = gone
	return out


## 这一步踩断哪几条冰面，从 [param graph] 上拿掉
static func crack(graph: MapGraph, intent: MoveIntent) -> Array[MapEdge]:
	var out: Array[MapEdge] = []
	if intent.kind != MoveIntent.STEP:
		return out
	var chain: Array[int] = [intent.from_id]
	chain.append_array(intent.passes_through)
	chain.append(intent.to_id)
	for i in chain.size() - 1:
		var e := graph.edge_between(chain[i], chain[i + 1])
		if not is_ice(graph, e):
			continue
		graph.remove_edge(e)
		if not graph.spread({e.from_id: 0}, [e.from_id] as Array[int]).has(e.to_id):
			graph.add_edge(e)
			continue
		out.append(e)
	return out


## 预告连走几步用的图：暖冬时是一份副本，走一步 [method crack] 一步，真的那张不动；别的天候就是原图
static func ahead(run: RunState) -> MapGraph:
	if run.weather != MILD:
		return run.map
	var copy := MapGraph.new()
	copy.nodes = run.map.nodes
	copy.edges = run.map.edges.duplicate()
	copy.layout_meta = run.map.layout_meta
	return copy
#endregion


## 起雾、夜里（NIGHT-01）这个点是什么还看不看得见。首领、撤离点、走过的、出生点、路口照常
static func hidden(run: RunState, id: int) -> bool:
	if not dim(run) or run.map == null or not run.map.has_node(id):
		return false
	var node := run.map.get_node(id)
	if node.is_visited() or run.map.entry_ids.has(id) or MapNodeTypes.STRUCTURAL.has(node.type) or node.type in [&"core", &"extract", &"random", &"spawn"]:
		return false
	if run.fog_seen.has(id):
		return false
	if run.phase == RunState.Phase.PICK_SPAWN:     # 还没站上去：每个入口旁边一步都看得见
		for entry in run.map.entry_ids:
			if _around(run.map, entry, 1).has(id):
				return false
	return true


static func hidden_ids(run: RunState) -> Dictionary:
	var out := {}
	if dim(run) and run.map != null:
		for id in run.map.node_ids():
			if hidden(run, id):
				out[id] = true
	return out


## 有东西挡着视线：起雾，或者天黑
static func dim(run: RunState) -> bool:
	return run != null and (run.weather == FOG or Night.dark(run))


## 这时能看清几步以内：侦察（起雾已经扣过，[method modify]）和提灯取远的，提灯起雾时也少一步；最少一步
static func sight(run: RunState) -> int:
	if Night.black(run):     # NIGHT-02：灯灭着，只看得见相邻的
		return 1
	var lamp := Night.light(run) - (int(FOG_SCOUT_CUT) if run.weather == FOG else 0) if Night.dark(run) else 0
	return maxi(1, maxi(lamp, floori(run.buff_context().scout_range))) + SkyEvents.sight_extra(run)


## 走到 [param at]：看清 [method sight] 步以内，看过的一直记着
static func look(run: RunState, at: int) -> void:
	if dim(run):
		run.fog_seen.merge(_around(run.map, at, sight(run)))


## [param at] 起走 [param reach] 步以内的点：{编号: true}。路口不算一步，穿过去接着数（同 [method AtlasPerks.near]）
static func _around(graph: MapGraph, at: int, reach: int) -> Dictionary:
	var dist := {at: 0}
	var queue: Array[int] = [at]
	while not queue.is_empty():
		var here: int = queue.pop_front()
		for next in graph.neighbors(here):
			var steps := int(dist[here]) + (0 if graph.get_node(next).type == &"junction" else 1)
			if steps <= reach and steps < int(dist.get(next, 1 << 30)):
				dist[next] = steps
				queue.append(next)
	var out := {}
	for id in dist:
		out[int(id)] = true
	return out


## 兽群过境：普通战斗点有一半换成这张图的野兽，强度不变。只挑还不是野兽的来换
static func bring_herds(run: RunState, gear: DifficultyDef) -> void:
	if run.weather != HERDS or run.pool == null or run.enemies == null:
		return
	var spots: Array[int] = []
	var total := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if node.type != &"battle" or not EnemyKit.has_enemy(node.content):
			continue
		total += 1
		var here := run.enemies.enemy(StringName(String(node.content["enemy"])))
		if here == null or here.species != BEAST:
			spots.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:herds" % run.run_seed)
	var left := ceili(total * HERD_SHARE)
	while left > 0 and not spots.is_empty():
		var at := rng.randi_range(0, spots.size() - 1)
		if _swap(run, run.map.get_node(spots[at]), gear):
			left -= 1
		spots.remove_at(at)


static func _swap(run: RunState, node: MapNode, gear: DifficultyDef) -> bool:
	var fits := _beasts(run.pool, run.enemies).filter(func(e: EnemyPoolEntry) -> bool: return e.fits(node))
	if fits.is_empty():     # 这一圈没有野兽：从整张图的野兽里挑
		fits = _beasts(run.pool, run.enemies)
	if fits.is_empty():
		return false
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:herds" % node.content_seed)
	var weights: Array[float] = []
	for e in fits:
		weights.append(e.weight)
	return put_foe(run, node, run.enemies.enemy((fits[maxi(0, MapRng.pick_index(weights, rng))] as EnemyPoolEntry).enemy), rng, gear)


## 这个战斗点换成 [param def]，强度不变；造不出来就不动
static func put_foe(run: RunState, node: MapNode, def: EnemyDef, rng: RandomNumberGenerator, gear: DifficultyDef) -> bool:
	var built := EnemyPlacer.build_for(def, node.type, run.pool, run.items, int(node.content.get("strength", 1)), rng, run.carry_rule, run.bag_pool, gear)
	if built.is_empty():
		return false
	for key in EnemyPlacer.CONTENT_KEYS:
		node.content.erase(key)
	node.content.merge(built["content"], true)
	return true


## 打赢野兽多给的那一份：它身上最普通的一种兽材。不是野兽返回空
static func herd_drop(content: Dictionary, enemies: EnemyDatabase, items: ItemDatabase) -> StringName:
	var def := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	if def == null or def.species != BEAST or items == null:
		return &""
	var best: ItemDef = null
	for raw in content.get("items", []):
		var d := items.get_def(StringName(String((raw as Dictionary).get("id", "")))) if raw is Dictionary else items.get_def(StringName(String(raw)))
		if d != null and d.tags.has(BEAST_PART) and not d.is_unique() and (best == null or d.rarity < best.rarity or (d.rarity == best.rarity and String(d.id) < String(best.id))):
			best = d
	return best.id if best != null else HERD_DROP_FALLBACK
#endregion

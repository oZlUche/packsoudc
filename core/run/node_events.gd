## 踩到一个点，发生什么（架构文档 5.6 / 6.2 / 7.1，M4-4）。[MapTravel.on_node_event] 的真正接收方。
##
## 只接「节点类型 → 发生什么」的逻辑，界面与转场（M6）不在这里：每种结果发一个信号，谁画谁接。
## 数值一个都不写死 —— 输了扣多少、休息回多少、随机点变什么，全从 [NodeRules] 来（7.1）。
##
## - 战斗 / 精英 / 核心：拿玩家的战斗单位与节点里的敌人打一场 [BattleSim]（战斗中没有任何玩家操作，4.1）。
##   赢了掉落（[DropResolver]）装进尸体容器；输了扣体力（core 输了直接战败，不扣）；**不论输赢节点都消耗掉**（7.1）。
##   平局按输算：打不死也没打过。
##   **开打前先停一下**（084，[member pause_before_battle] 开着时）：把这一场记进 [member pending_battle]、发 [signal battle_pending]，
##   等玩家在战前准备屏整理完背包按「开战」（[method start_pending_battle]）才真打；关着（测试、批量工具、猎手）就同步打。
## - 搜索（084 作者定的循环）：事件屏上选「搜索」= 开会话（第一次）并**搜一次**，搜索屏把这一次的收获亮出来；玩家关闭搜索屏
##   （[method pause_search]）回到事件屏（规则 / 节点内容里定的 again / done 事件：再搜一次、或走）。掷中遭遇的那一次什么都翻不到，
##   直接过「遇敌」事件（迎战 = start_battle 打会话里的遭遇），打完过「搜索点被余波摧毁」事件，敌人的战利品照掉；这个点就用过了。
##   没配这些事件（老路 / 没有事件层）：关闭 = 离开、遭遇 = 直接开打。
## - 随机：先按权重变成一种类型（[NodeRules.random_pick]），是战斗就现造敌人，再当那种类型处理。
## - 休息回体力、商店与撤离只发信号、常规事件按权重出一种结果（占位）。
##
## 随机数只用节点的 `content_seed` 派生：同一局同一个点，结果一样。
class_name NodeEvents
extends RefCounted

signal revealed(node: MapNode, type: StringName)
signal battle_finished(node: MapNode, result: BattleResult, won: bool)
signal loot_ready(node: MapNode, corpse: GridInventory)
## 319：一局的计数加一笔（[member RunState.tally]）：shop_refresh / shop_refresh_coins = 换货几次、花了多少
signal counted(key: String, n: int)
## 087：核心点的 BOSS 倒下了（战利品已经交出去）：持有方据此直接撤离结算
signal boss_defeated(node: MapNode)
## NIGHT-01：走到一家夜里关门的店
signal shop_shut(node: MapNode)
## 作者 11-28（确认台 152 选 B）：掉了一张券 —— 直接进券夹（记在 tally 的 `ticket:<id>` 上，局终不论胜负都进局外），不占背包
signal ticket_won(node: MapNode, item_id: StringName)
signal search_opened(node: MapNode, session: SearchSession)
## 084：该给玩家看搜索屏了（每搜一次一回，第一次紧跟在 search_opened 后面）
signal search_shown(node: MapNode, session: SearchSession)
signal search_closed(node: MapNode, haul: GridInventory, reason: StringName)
signal rested(node: MapNode, restored: int)
## 打赢了进账多少（6.6）
signal rewarded(node: MapNode, amount: int)
## P07-L1-15：胜利发奖的真实一笔 —— {base 基础, merit 战斗修正后（[signal rewarded] 的那个数）, before 入账前余额, got 钱包实际增量（含钱包加成）, after 入账后余额}。
## 在 [signal rewarded] 之前发；不改 rewarded 原来的意思
signal battle_paid(node: MapNode, paid: Dictionary)
## 商店开门。session 为 null = 这一章没有经济规则，店是空的
signal shop_opened(node: MapNode, session: ShopSession)
signal shop_closed(node: MapNode)
## 092：踩上保险箱点（没锁就发；锁上了这个点算用过）
signal safe_opened(node: MapNode)
## 093：神坛（休息处的「神坛」选项）：开了
signal altar_opened(node: MapNode)
## 194：铸炉（休息点的「铸炉」选项）：开了
signal forge_opened(node: MapNode)
## 154：踩上没开锁的宝箱（开锁画面由持有方画；锁开了调 [method open_chest]）
signal chest_shown(node: MapNode)
## SEARCH-01：该给玩家看架子 / 枯井 / 兽窝了。[param what] 是刚发生的事：&"" 刚来、&"got" 拿到了、&"lowered" 放下去一层、&"broke" 绳子断了、&"won" 兽窝打赢了
signal spot_shown(node: MapNode, what: StringName)
## HANDS-01：该摆开小板子了（[HandsTable]）
signal hands_opened(node: MapNode)
## NIGHT-EVENT-01：摆桶接雨
signal buckets_opened(node: MapNode)
## SEARCH-01：兽窝打赢了，剩下的几件归玩家
signal spot_cleared(node: MapNode, ids: Array[StringName])
signal event_resolved(node: MapNode, outcome: StringName, detail: Dictionary)
## 到了撤离点。fee > 0 = 付费的（PaidExtracts），撤离动作（M6）先 pay_extract_fee
signal extract_reached(node: MapNode, fee: int)
## 战败：&"boss_lost"（核心输了）/ &"fatal_loss"（这一场写了必死）/ &"vitality_depleted"（体力归零）。结局由上层判（GameDirector，7.1）
signal defeated(reason: StringName)

## 088（作者定）：**战败代价跟战斗绑定**。进入战斗的函数带一个 `loss_cost`：没写（LOSS_DEFAULT = -1）按节点内容的 `loss_cost`、
## 再按节点规则的 `loss_cost[type]`（核心点默认必死）；写了就用写的 —— 0 = 无代价，LOSS_DEATH = 必死（直接战败），大于 1 = 扣那么多体力
const LOSS_DEFAULT := -1
const LOSS_DEATH := -2

var graph: MapGraph = null
var travel: MapTravel = null
var vitality: Vitality = null
var rules: NodeRules = null
var pool: EnemyPool = null
var enemies: EnemyDatabase = null
var items: ItemDatabase = null
var drop_rule: DropRule = null
## 126：现造的敌人（随机点揭成战斗、搜索遭遇）也按它带非战斗道具
var carry_rule: CarryRule = null
## 209：包池 —— 现造的敌人背什么包、打赢了第二段掉什么包、商店的包槽；null = 不掷包
var bag_pool: BagPool = null
## 127：这一局的进阶难度（搜索保底按它的等级挑阶梯表的行）
var difficulty_def: DifficultyDef = null
## 320 A1：普通敌人的生命倍率（[method RunState.enemy_hp_mult]）；现造的、开打的都写上，写的是最终值，重复写不叠
var enemy_hp_mult := 1.0
## LINK-01：第二张图的掉落更深一层 —— 宝箱按环数，搜索和首领按深度；平常的一局都是 0
var link_ring := 0
var link_depth := 0.0
## MAP-EVEN-01：这张图的收获整体深多少（[member ChapterDef.loot_depth]）
var map_depth := 0.0
## NIGHT-01：普通战斗点再乘几
var battle_hp_mult := 1.0
## 454：敌人耐力倍率（[method RunState.enemy_stamina_mult]），写法同上
var enemy_stamina_mult := 1.0
## 360 A6：核心点首领的生命倍率（乘在 [member enemy_hp_mult] 上）与速度倍率
var boss_hp_mult := 1.0
var boss_speed_mult := 1.0
## 360 第二批：现造的敌人（随机点、搜索遭遇）按这一档的配装加成（[method DifficultyDef.gear_boost]）；null = 不加
var gear_difficulty: DifficultyDef = null
## 钱（6.6）。null = 这一局不算钱
var wallet: Wallet = null
## 091：局外状态（旗标）；沙盒里 null
var meta: MetaState = null
var economy: EconomyRules = null
var difficulty: int = 0
## 事件方案 2026-11-11 §8.4：这一章的 id（主题奖励池按章节筛候选）；池本身第一次用时读盘（[method RewardPool.load_all]）
var chapter_id: StringName = &""
## 456：资源点上能不能自己选搜哪一种（[member RunState.resource_pick]）；不能 = 每次随机一种
var resource_pick: bool = false
var reward_pools: Dictionary = {}
var scale_id: StringName = &""
## 285：这一章核心 BOSS 必掉的券（[member ChapterDef.boss_ticket]）；空 = 不掉
var boss_ticket: StringName = &""
## UNIQUE-01：这一章的专属掉落（[member ChapterDef.map_drops]）
var map_drops: Dictionary = {}
## 券记在 tally 里的键前缀（`ticket:ticket_standard` → 张数）
const TICKET_TALLY := "ticket:"
## 101 第 3 刀：一局的能力都走这张带类型的表（编译玩家、掉落上下文、地图 buff、撤离、传送、保险箱、赐福、猎手……）。
## 默认那一份全是「没人接」的默认值，所以沙盒与测试不接也能跑；正式一局由 [RunState] 换成它自己的那份
var hooks: RunHooks = RunHooks.new()
## 377：这一局有没有信仰（[member RunState.faith_enabled]）。没有 = 战利品里不出信物与赐福道具（敌人照样带着用）
var faith_enabled := true
## 117：战斗的内部日志与回放存档。空 = 不记；[GameFlow] 按设置填 `{dir, run_seed, chapter}`（沙盒与测试不填）
var trace_info: Dictionary = {}

## 事件层（063）：定义表由持有方给（id → EventDef）。**空表 = 没有事件层**，每个点踩上去直接发生（老路）
var event_defs: Dictionary = {}
## 正在等玩家选的事件：{"node": id, "event": id, "type": 这个点算什么类型}。跟着存档走，读档回来还在这一屏
var pending: Dictionary = {}
## 作者 12-05：选项耗时那几步里猎手追上来了，这个选项剩下的事挂在这里（[method resume_held_option]）；跟着存档走
var held_option: Dictionary = {}
## 运行时合成的事件（猎手开打前的那一屏，071）：id → EventDef，和 event_defs 一起查。持有方装机制时登记
var extra_defs: Dictionary = {}
## 8-3：事件的条件与后果看得见的容器（有某道具 / 失去道具）。持有方给；null = 没有
var board: ItemContainer = null
var storage: ItemContainer = null
## 这一局已经在这里判了战败：之后不再挪人、不再开打
var over: bool = false
## 8-3：事件把这个点改成了别的类型（地图重画）
signal type_changed(node: MapNode, type: StringName)
## 8-3：事件里原地耗了几个行动点
signal waited(node: MapNode, actions: int)
## 踩上一个配了事件的点：先给玩家看，选了才往下走
signal event_pending(node: MapNode, def: EventDef)
## 082：玩家选了一个选项（条件过了、后果执行之后）；信力的「事件中选特定选项」看它的标签
signal option_chosen(node: MapNode, option: EventOption)
## 082：已经免罚了几次败仗（RunContext.free_losses 是配额）。跟着存档走
var losses_forgiven: int = 0
## 084：开打前要不要停下来等玩家（战前准备屏）。正式游戏（GameFlow）开；直接驱动 RunState 的测试与批量工具关，照旧同步打
var pause_before_battle: bool = false
## 084：等着开打的那一场：{"node": id, "type": 按什么类型打, "content": 敌人内容, "kind": "node" / "search"}。
## kind 决定打完接着做什么（点用过 / 收搜索会话）。跟着存档走；读档回来还停在战前准备屏
var pending_battle: Dictionary = {}
## 084：开打前先停下来了：战前准备屏画它（敌人的棋盘从 content 重建，[method EnemyKit.board_of]）
signal battle_pending(node: MapNode, type: StringName, content: Dictionary)
## 136：等着开打的那一场被「脱身」跳过了（点用过、没打）
signal battle_skipped(node: MapNode)
## 248：等着开打的那一场被「退回」推掉了（点没用过、敌人还在；人退回上一个点）
signal battle_retreated(node: MapNode)
## 256（安德烈乌斯「求饶」）：有人画天平才开价（[GameFlow] 开；直接驱动的测试与批量工具关，照旧扣体力）
var offer_ransom: bool = false
## 256：打输了、对方开了价、还没答复的那一场：{"node": id, "type": …, "content": 敌人内容, "cost": 原本要扣的体力, "price": 开价}。
## 跟着存档走；读档回来还停在天平上
var pending_ransom: Dictionary = {}
## 256：打输了，对方开价（体力先不扣，等 [method pay_ransom] / [method refuse_ransom]）
signal ransom_offered(node: MapNode, price: int)
## 256：求饶有了结果（paid = 成交）
signal ransom_settled(node: MapNode, paid: bool)

var current_search: SearchSession = null
## 154：踩上去才揭出来的宝箱用哪套皮肤（章节的 [member ChapterDef.chest_skin]，持有方设）
var chest_skin: StringName = &"ruins"
## CHEST-01：踩上去才揭出来的宝箱会不会换成特别的（[method RunState.tempers_chests]，持有方设）
var chest_tempers := false
var _default_chest_rules: ChestRules = null
var current_shop: ShopSession = null
## EXTRACT-01：这一局的商店会不会卖信号烟
var smoke_shop := false
## 最近一场的双方战斗单位：{"player": CombatantSpec, "enemy": CombatantSpec, "node": id}。
## 回放要把日志里的 uid 写成名字（4.8：名字是表现层的事，不进日志），从这里查
var race_cargo := {}
var race_wounded := false
var last_battle: Dictionary = {}
## BOOK-01：首领战开打那一刻包里的摆法（打的时候东西可能被抓走、用掉）；别的战斗 = 空
const LayoutBook := preload("res://core/meta/layout_book.gd")
var core_rows: Array[Dictionary] = []
## 最近一次「发生过事」的点（打了、搜了、开了店、休息了、出了事件）：走出它时地上清空（3.4 / 058）。
## 只是路过的点、出生点、岔路、撤离点不算。跟着存档走；离开后由 RunState 清回 -1
var last_handled_id: int = -1
var _depths: Dictionary = {}
## 已结束的搜索会话里一共搜了几次（正在搜的那个另算，见 searches_total）。跟着存档走
var searches_closed: int = 0


func _init(p_graph: MapGraph = null) -> void:
	graph = p_graph
	if graph != null:
		_depths = EnemyPlacer.depths_of(graph)


## 挂到一次旅程上
func bind(p_travel: MapTravel) -> void:
	travel = p_travel
	if travel != null:
		travel.on_node_event = handle
		if graph == null:
			graph = travel.graph
			_depths = EnemyPlacer.depths_of(graph)


## 踩上一个还没用过的点。配了事件的先停下等玩家选（[method choose]），没配的直接发生
func handle(node: MapNode) -> void:
	if node == null:
		return
	if hooks.moving_arrive(node):     # AREA-02
		return
	if hooks.well_arrive(node):     # AREA-03
		return
	if hooks.bee_arrive(node):     # AREA-04
		return
	var type := reveal(node) if node.type == &"random" else effective_type(node)     # 改过类型的（神坛改造、【扎营】）按改过的算
	if PuzzleSpot.waiting(node):
		offer_spot(node)
		return
	if node.content.has(Night.SHUT):     # NIGHT-01：关着门，什么也没发生，天亮了再来还能逛
		shop_shut.emit(node)
		return
	hooks.role_event(node, type)     # ROLE-EVENT-01
	var def := _event_for(node, type)
	if def != null:
		last_handled_id = node.id
		set_pending(node, def, type)
		return
	_proceed(node, type)


## 事件之后（或者根本没有事件）这个点按类型发生的事
func _proceed(node: MapNode, type: StringName) -> void:
	match type:
		&"battle", &"elite", &"core":
			last_handled_id = node.id
			_battle_at(node, type, node.content, "node")
		&"search":
			last_handled_id = node.id
			_open_search(node)
		&"rest":
			last_handled_id = node.id
			var got := vitality.restore(rules.rest_restore + hooks.run_context().rest_bonus + hooks.rest_extra(node), &"rest") if vitality != null and rules != null else 0     # 136：野地里长大
			node.content["used_rest"] = true
			rested.emit(node, got)
			settle_rest(node)
		&"shop":
			last_handled_id = node.id
			_open_shop(node)
		&"event":
			last_handled_id = node.id
			_event(node)
			_visited(node)
		&"extract":
			extract_reached.emit(node, extract_fee(node))
			_visited(node)
		&"chest":
			_arrive_chest(node)
		_:
			_visited(node)


## 175：这座休息点的铸炉铸过了（补充二：铸炉在休息点里，用一次就熄）
static func forge_used(node: MapNode) -> bool:
	return node != null and bool(node.content.get("used_forge", false))


## 休息点的「铁炉」还能进 —— 铸炉没铸过（改造 D：砧拆了，只剩铸炉）
static func hearth_open(node: MapNode) -> bool:
	return node != null and not forge_used(node)


## 175：铸炉用掉了：记在节点内容里（跟存档）。补充二：不影响休息点灰不灰（那是休息与神坛两份的事，[method settle_rest]）
static func use_forge(node: MapNode) -> void:
	if node != null:
		node.content["used_forge"] = true


## 反馈（休息点）：休息与神坛是两份独立的机会 —— [param part] 是 rest / altar，用过记在节点内容里（跟存档）
static func rest_part_used(node: MapNode, part: StringName) -> bool:
	return node != null and bool(node.content.get("used_%s" % part, false))


## 神坛这一份用掉了（献祭或特殊操作，二选一）
func use_altar(node: MapNode) -> void:
	if node == null:
		return
	node.content["used_altar"] = true
	settle_rest(node)


## SCAV-MAKE-01：休息点是走到第几个点时用完的（还站着没离开过 = 和 [member MapTravel.history] 的长度一样）
const SPENT_AT := "spent_at"


## 休息点两份都用完了（没激活信仰 = 神坛这一份不算数）才标用过、点变灰；否则不动，走开再回来还能用剩下的
func settle_rest(node: MapNode) -> void:
	if node == null or NodeEvents.effective_type(node) != &"rest":
		return
	var altar_done := rest_part_used(node, &"altar") or not hooks.has_faith()
	if rest_part_used(node, &"rest") and altar_done:
		if travel != null and not node.content.has(SPENT_AT):
			node.content[SPENT_AT] = travel.history.size()
		_visited(node)


## 093（大地之神：神坛上改造此点）：这个点从此算 [param type]，当没踩过 —— 清掉旧事件与选择，是战斗 / 精英就现造敌人；
## 站在上面的人关掉神坛就触发它（GameFlow.close_altar）
func retype(node: MapNode, type: StringName) -> void:
	if node == null or not MapNodeTypes.has(type):
		return
	node.content["resolved_type"] = String(type)
	node.content.erase(PEEKED)
	node.content.erase("event")
	node.content.erase("outcome")
	# retype-enemy-keys: drop every key the old enemy wrote (spoils, build and the beast flag too), the stamps and the
	# old pre-084 bag keys; before, spoils / build / wild stayed and a new enemy without spoils dropped the old beast's
	node.content.erase(PuzzleSpot.KEY)
	for key in EnemyPlacer.CONTENT_KEYS:
		node.content.erase(key)
	for key in [EnemyKit.HP_MULT, EnemyKit.STAMINA_MULT, EliteOrigin.KEY, Terrain.KEY, "bags", "bag"]:
		node.content.erase(key)
	if type in [&"battle", &"elite"]:
		var built := _enemy_for(node, type, _rng_for(node, "retype"))
		for key in built:
			node.content[key] = built[key]
	node.state = MapNode.State.UNVISITED
	if rules != null:
		var def := _event_for(node, type)
		if def != null:
			node.content["event"] = String(def.id)
	type_changed.emit(node, type)


## 259：图上禁止相邻的类型对（休息—休息等，[code]type_rules.no_adjacent[/code]）里，和邻点（随机点按揭开后的）撞的那些不揭
func _reveal_exclude(node: MapNode) -> Array:
	var out: Array = []
	if graph == null or not graph.has_node(node.id):
		return out
	var pairs: Array = (graph.layout_meta.get("type_rules", {}) as Dictionary).get("no_adjacent", [])
	if pairs.is_empty():
		return out
	for nb in graph.neighbors(node.id):
		var t := StringName(String(graph.get_node(nb).content.get(PEEKED, effective_type(graph.get_node(nb)))))
		for k in rules.random_weights:
			if not out.has(StringName(k)) and MapNodeTypes.pair_forbidden(pairs, StringName(k), t):
				out.append(StringName(k))
	return out


## 提前看过类别的随机点把看到的类别记在这个键里：走上去一定是它
const PEEKED := "peeked_type"


## 还没人知道是哪一类的随机点（没揭开、没走过、也没看过）
static func is_unread(node: MapNode) -> bool:
	return node != null and node.type == &"random" and not node.is_visited() and String(node.content.get("resolved_type", "")) == "" and not node.content.has(PEEKED)


## 查看一个点的类别（KIT-02 测距轮、足印拓板；BAG-FIELD-01 折页图囊共用这一处）：只说揭开后是哪一类，里面有什么不造也不说。
## 随机点看过就锁住类别（[param lock] = false 只算不锁）；别的点就是它自己的类别
func peek(node: MapNode, lock: bool = true) -> StringName:
	if node == null:
		return &""
	if node.type != &"random" or String(node.content.get("resolved_type", "")) != "":
		return effective_type(node)
	if node.content.has(PEEKED):
		return StringName(String(node.content[PEEKED]))
	var type := rules.random_pick(_rng_for(node, "reveal"), _reveal_exclude(node)) if rules != null else &"battle"
	if lock:
		node.content[PEEKED] = String(type)
	return type


## 随机点变成什么。记进内容里（`resolved_type`），是战斗就现造敌人
## FACTION-01：这个随机点现在揭开会是什么（只看不揭，和 [method reveal] 同一次抽法）
func peek_random(node: MapNode) -> StringName:
	var already := String(node.content.get("resolved_type", ""))
	if already != "" or rules == null:
		return StringName(already)
	return rules.random_pick(_rng_for(node, "reveal"), _reveal_exclude(node))


func reveal(node: MapNode) -> StringName:
	var already := String(node.content.get("resolved_type", ""))
	if already != "":
		return StringName(already)
	var type := peek(node, false)
	node.content.erase(PEEKED)
	node.content["resolved_type"] = String(type)
	if type == &"battle" and not EnemyKit.has_enemy(node.content):
		var built := _enemy_for(node, &"battle", _rng_for(node, "enemy"))
		for key in built:
			node.content[key] = built[key]
	if type == &"chest":
		ChestPlacer.roll_one(node, chest_rules(), chest_skin, chest_tempers, link_ring)     # 154：揭出宝箱时补上生成时那一步
	# 揭成什么就按什么类型配事件（生成时随机点没法配）
	if rules != null and String(node.content.get("event", "")) == "":
		var eid := EventPlacer.pick_for(node, type, rules, graph)
		if eid != &"":
			node.content["event"] = String(eid)
	revealed.emit(node, type)
	return type


#region 事件层
## 这个点配了哪个事件：先看内容里的（生成时定的、或被替换过的），没有再按规则表抽；表里没有、定义表里找不到都算没有
func _event_for(node: MapNode, type: StringName) -> EventDef:
	if event_defs.is_empty() or rules == null:
		return null
	if event_defs.has(FellMark.waiting(node)):
		return event_defs[FellMark.waiting(node)]     # FELL-01：先看插着的那根木棍，这个点自己的事排在后面
	var id := String(node.content.get("event", ""))
	if id == "":
		var picked := EventPlacer.pick_for(node, type, rules, graph)
		if picked == &"":
			return null
		id = String(picked)
		node.content["event"] = id
	return event_defs.get(StringName(id), null)


## 把一个事件挂起等玩家选、发 [signal event_pending]。[member pending] 的形状只在这里定：{"node", "event", "type"} + [param extra]
## （搜索循环的 `search_stage` / `search_encounter` / `encounter`、猎手的 `hunter`，跟着存档走）。持有方（开场事件、猎手）也走这里
func set_pending(node: MapNode, def: EventDef, type: StringName, extra: Dictionary = {}) -> void:
	def = LookTwo.variant(self, node, resource_variant(node, def))     # 456 / TECH-TREE-02
	pending = {"node": node.id, "event": String(def.id), "type": String(type)}
	pending.merge(extra)
	EventRewards.freeze_all(_event_ctx(node), def)     # 事件方案 2026-11-11：池奖励这时就抽好、冻结，预览和结算读同一份
	event_pending.emit(node, def)


func pending_event() -> EventDef:
	return def_by_id(StringName(String(pending.get("event", "")))) if not pending.is_empty() else null


## 内容里的或运行时合成的
func def_by_id(id: StringName) -> EventDef:
	var def: EventDef = event_defs.get(id, null)
	if def == null and not extra_defs.has(id) and String(id).contains(RESOURCE_SUFFIX):
		_resource_def(id)     # 456：资源点拆过选项的那份，读档回来按 id 现合成
	elif def == null and not extra_defs.has(id) and String(id).contains(LookTwo.SUFFIX):
		LookTwo.build(self, id)     # TECH-TREE-02：同上
	return def if def != null else extra_defs.get(id, null)


func pending_node() -> MapNode:
	return graph.get_node(int(pending["node"])) if not pending.is_empty() and graph != null and graph.has_node(int(pending["node"])) else null


## 第 i 个选项现在能不能选：{"ok": bool, "why": 不能选的原因}
func option_state(i: int) -> Dictionary:
	var def := pending_event()
	var node := pending_node()
	if def == null or node == null or i < 0 or i >= def.options.size():
		return {"ok": false, "why": UiText.t("node.no_option")}
	var why := (def.options[i] as EventOption).locked_reason(_event_ctx(node))
	return {"ok": why == "", "why": why}


## BELL-01：选第 i 项要在原地花几点时间。会免掉这份时间的效果在这里减，校钟和界面都问它
func option_time(i: int) -> int:
	var def := pending_event()
	var n := 0
	if def != null and i >= 0 and i < def.options.size():
		for o in (def.options[i] as EventOption).outcomes:
			if o is PassTime:
				n += maxi(0, (o as PassTime).actions)
	return _sooner(pending_node(), n) if n > 1 and _searches(def.options[i] as EventOption) else n


static func _searches(option: EventOption) -> bool:
	return option.outcomes.any(func(o: Variant) -> bool: return o is OpenSearch)


## STAR-LINES-02：搜索花 [param n] 点，星轨替它省几点，最少还花 1 点
func _sooner(node: MapNode, n: int) -> int:
	return maxi(1, n - hooks.search_sooner(node)) if n > 1 else n


## BELL-01：第 i 项的时间为什么不能先欠着（空串 = 能）
func owe_refusal(i: int) -> String:
	return hooks.owe_refusal(pending_node(), option_time(i)) if int(pending.get("hunter", -1)) < 0 else UiText.t("bell.no")


## 303：第 i 个选项文字里要看一局才知道的占位符 —— `{lose_name}`（会被拿走的那一件，[method LoseItem.preview]）
func option_params(i: int) -> Dictionary:
	var def := pending_event()
	var node := pending_node()
	var out := {}
	if def == null or node == null or i < 0 or i >= def.options.size():
		return out
	var ctx := _event_ctx(node)
	for o in (def.options[i] as EventOption).outcomes:
		if o is LoseItem and not out.has("lose_name"):
			var inst := (o as LoseItem).preview(ctx)
			# 303 复测：一件都拿不走时选项是灰的，也别露出占位符
			out["lose_name"] = TextTemplate.render("{item:%s}" % inst.def.id, {"_items": items}) if inst != null else UiText.t("event.lose_none")
		if o is MendPlace:
			out["mend_deal"] = MendedPlaces.deal_text(ctx)
	if searches_free(def.options[i] as EventOption):
		out["pass_time_actions"] = 0     # DISH-01：选项上写的就是这次真花的
	elif _searches(def.options[i] as EventOption) and hooks.search_sooner(node) > 0:
		out["pass_time_actions"] = option_time(i)     # STAR-LINES-02
	return out


## DISH-01：选这个会搜索，而且这一次不花时间
func searches_free(option: EventOption) -> bool:
	return _searches(option) and hooks.free_search()


## 玩家选了第 i 个选项：条件过了就依次执行后果，然后按旗子往下走（接下一个事件 / 开搜索 / 开店 / 开战 / 点用过）。
## [param owe] = 用校钟把这一项的时间先欠着（BELL-01）。返回 false = 没有待选的事件、选项不存在、条件没过、欠不了
func choose(i: int, owe: bool = false) -> bool:
	var def := pending_event()
	var node := pending_node()
	if def == null or node == null or i < 0 or i >= def.options.size():
		return false
	var option := def.options[i] as EventOption
	var ctx := _event_ctx(node)
	if option.locked_reason(ctx) != "" or (owe and owe_refusal(i) != ""):
		return false
	var type := StringName(String(pending.get("type", String(node.type))))
	var hunter_uid := int(pending.get("hunter", -1))
	var search_stage := bool(pending.get("search_stage", false))
	var saved_encounter: Dictionary = pending.get("encounter", {}) if pending.get("encounter", {}) is Dictionary else {}
	pending = {}
	for o in option.outcomes:
		if o != null:
			(o as EventOutcome).apply(ctx)
	option_chosen.emit(node, option)
	# 猎手（071）：这不是节点的事，点不标用过；逃跑先掷，没逃掉照打
	if hunter_uid >= 0:
		if ctx.hunter_flee:
			ctx.hunter_fight = not hooks.flee_hunter(node, hunter_uid, ctx)
		event_resolved.emit(node, StringName(option.label_for()), ctx.detail())
		if vitality != null and vitality.is_depleted():
			_defeat(&"vitality_depleted")
			return true
		if ctx.hunter_fight:
			hooks.fight_hunter(node, hunter_uid, ctx)
		return true
	# 248：被缠上了逃跑（搜索遭遇、伏击）：先掷 —— 逃掉照「脱身」收（下面），没逃掉付了代价照样开打
	var fled := false
	if ctx.flee_encounter:
		var fail := rules.flee_fail_vitality() if rules != null else 1
		fled = flee_roll(flee_chance(), fail, _rng_for(node, "flee:%d:%d" % [ctx.steps, searches_total()]), ctx, Callable(),
			node, _flee_foe(node, saved_encounter))
		ctx.start_battle = not fled
	# 8-3：改类型先落账，后面的「照常发生」「开战」都按新类型走（和随机点揭开是同一个记号）
	if ctx.new_type != &"" and ctx.new_type != type:
		node.content["resolved_type"] = String(ctx.new_type)
		type = ctx.new_type
		type_changed.emit(node, type)
	if ctx.open_search and ctx.wait_actions > 0 and hooks.free_search(true):
		ctx.wait_actions = 0     # DISH-01 发条糖
	elif ctx.open_search:
		ctx.wait_actions = _sooner(node, ctx.wait_actions)
	if owe and ctx.wait_actions > 0 and hooks.owe_time(node, ctx.wait_actions):     # BELL-01：钟不走，侵蚀和猎手也不动
		ctx.owed_actions = ctx.wait_actions
		ctx.wait_actions = 0
	event_resolved.emit(node, StringName(option.label_for()), ctx.detail())
	return _wait_then(node, type, ctx, fled, search_stage, saved_encounter)


## 原地耗时，再做选项剩下的事
func _wait_then(node: MapNode, type: StringName, ctx: EventContext, fled := false, search_stage := false, saved_encounter := {}) -> bool:
	# 8-3：原地耗时：计数、侵蚀推进、站的这个点照结算 —— 可能把体力耗光，所以在判战败之前
	if ctx.wait_actions > 0 and travel != null:
		travel.wait(ctx.wait_actions, &"event")
		waited.emit(node, ctx.wait_actions)
	if vitality != null and vitality.is_depleted():
		_defeat(&"vitality_depleted")
		_visited(node)
		return true
	# 作者 12-05：原地耗时的那几步里猎手追上来了（搜索点的「搜索」要花倒计时）：先打猎手，这个选项剩下的事（开搜索…）挂起，
	# 那一场了结、玩家还站在这个点上时由 [method resume_held_option] 接着做
	if int(pending.get("hunter", -1)) >= 0:
		held_option = _hold_of(node, type, ctx, fled, search_stage, saved_encounter)
		return true
	return _after_option(node, type, ctx, fled, search_stage, saved_encounter)


## 选项在耗时之后要做的事（开搜索 / 开店 / 开战 / 照常发生 / 传送……）。[method choose] 直接走，或猎手打完后 [method resume_held_option] 接着走
func _after_option(node: MapNode, type: StringName, ctx: EventContext, fled: bool, search_stage: bool, saved_encounter: Dictionary) -> bool:
	# 248：逃掉了：和「脱身」同一条路 —— 点用过、没有战利品；搜索遭遇的会话按 slipped 收（收获照交，不弹「被赶跑」）
	if fled:
		if current_search != null:
			_finish_search(node, current_search, &"slipped")
		_visited(node)
		return true
	# TECH-TREE-02：看两份不花时间，看完回到同一屏挑
	if ctx.look_two != &"":
		hooks.look_two(node)
		set_pending(node, def_by_id(ctx.look_two), type, {"search_stage": true} if search_stage else {})
		return true
	# 084：搜索循环里的「离开 / 搜完了」：没选再搜就是走，会话结束、收获交出去（_close_search 标用过）
	if search_stage and not ctx.open_search and current_search != null and current_search.active:
		current_search.leave()
		return true
	# 281：魔法之神的残余意识说完了：当场结算回基地
	if ctx.jimie_ascend:
		_visited(node)
		hooks.jimie_ascend()
		return true
	# 085：对话里选了「撤离」：交给持有方撤（付费点付不起就说一声、留在原地）
	if ctx.extract:
		_visited(node)
		if hooks.request_extract():
			return true
		# 反馈 11-21：关了就说关了（别说钱不够）；没关的（付不起）留着再弹，挣够了站着再开
		var closed := hooks.extract_closed(node)
		if not closed:
			node.content["revisit_event"] = true
		var why := UiText.t("notice.extract_closed") if closed else UiText.t("hull.ladder_out") if hooks.extract_out_of_reach(node) else UiText.t("node.extract_unaffordable") % CoinShort.coin(extract_fee(node))
		event_resolved.emit(node, StringName(UiText.t("node.short.extract")), {"log": [why]})
		return true
	# 287：撤离点上选了「托付」：开托付屏，点不算用过（关了站着点 / 走开回来都再弹撤离）
	if ctx.open_safe:
		node.content["revisit_event"] = true
		safe_opened.emit(node)
		return true
	# HANDS-01：摆小板子，没摆成不算用过
	if ctx.open_hands:
		node.content["revisit_event"] = true
		hands_opened.emit(node)
		return true
	if ctx.open_buckets:     # NIGHT-EVENT-01：同上
		node.content["revisit_event"] = true
		buckets_opened.emit(node)
		return true
	if ctx.open_stall >= 0:
		_open_stall(node, ctx.open_stall)
		return true
	# 作者 2026-10-12：先回地图 —— 不标用过，记一笔，回到这个点时再弹同一个事件（[method RunState._arrived_again]）
	if ctx.revisit:
		node.content["revisit_event"] = true
		return true
	if ctx.start_over:     # FELL-01
		handle(node)
		return true
	if ctx.next_event != &"":
		var next: EventDef = def_by_id(ctx.next_event)
		if next != null:
			set_pending(node, next, type)
			return true
	if ctx.open_search:
		_pick_kind(node, ctx.search_kind)     # 456：这一次搜哪一种
		_open_search(node, true)
	elif ctx.open_shop:
		_open_shop(node)
	elif ctx.start_battle:
		if current_search != null and not current_search.encounter.is_empty():
			# 084：搜索里遭遇的那一场（「遇敌」事件的「迎战」）：打会话里的遭遇。091：无代价（输了不扣体力），打赢接着搜
			_battle_at(node, &"search", current_search.encounter, "search", 0)
		elif not saved_encounter.is_empty():
			# 审查 B1：读档回来会话没了（不进存档），遭遇记在 pending 里：照样打那一场、照样无代价
			_battle_at(node, &"search", saved_encounter, "search", 0)
		else:
			var fight_type := type if type in [&"battle", &"elite", &"core"] else &"battle"
			var content := node.content if EnemyKit.has_enemy(node.content) else _enemy_for(node, &"battle", _rng_for(node, "event_enemy"))
			if ctx.battle_prize >= 0:
				content = content.duplicate(true)
				content[PRIZE_KEY] = ctx.battle_prize
			_battle_at(node, fight_type, content, "node")
	elif ctx.proceed:
		_proceed(node, type)
	elif type == &"rest":
		settle_rest(node)     # 反馈：休息点上选「继续赶路」/ 只开神坛不算用掉，回头还能来
	else:
		_visited(node)
	if ctx.open_altar and not over:
		last_handled_id = node.id
		altar_opened.emit(node)     # 093：休息完开神坛（选项里写 proceed + open_altar）
	elif ctx.open_forge and not over:
		last_handled_id = node.id
		forge_opened.emit(node)     # 194：铸炉和神坛并列，不算用掉休息那一份
	# 8-3 传送：这个点的事都完了才挪人（打输了、开着会话就不挪）。造一个 teleport 意图交给持有方 / 旅程，
	# 和走一条传送点边是同一条路：计数、侵蚀、落地那个点头一回踩上就触发它的事
	if ctx.teleport_to >= 0 and not over and travel != null and current_search == null and current_shop == null and pending_battle.is_empty():
		_visited(node)
		var intent := MoveIntent.teleport(node.id, ctx.teleport_to, ctx.teleport_cost)
		if hooks.has(&"relocate"):
			hooks.relocate(intent)
		else:
			travel.apply(intent)     # 没人接就自己走（沙盒 / 测试）
	return true


## HANDS-01：[param table] 摆成了，收工。[param picks] 见 [method HandsTable.pay]。没摆成返回 false，什么也不动
func finish_hands(table: HandsTable, picks: Array = []) -> bool:
	if over or table == null or travel == null or table.node.id != travel.current_id:
		return false
	var ctx := _event_ctx(table.node)
	if not table.pay(ctx, picks):
		return false
	var def := def_by_id(table.kind)
	event_resolved.emit(table.node, StringName(def.title_for() if def != null else ""), ctx.detail())
	_visited(table.node)
	return true


## NIGHT-EVENT-01：桶摆好了，收工。全接住了接着挑一件。没接够返回 false，什么也不动
func finish_buckets(node: MapNode, floor_board: GridInventory) -> bool:
	if over or node == null or travel == null or node.id != travel.current_id or RainBuckets.caught(node, floor_board) < RainBuckets.ENOUGH:
		return false
	var ctx := _event_ctx(node)
	var coins := ChangeMoney.new()
	coins.amount = RainBuckets.COINS
	coins.apply(ctx)
	node.content.erase("revisit_event")
	event_resolved.emit(node, StringName(def_by_id(SkyEvents.RAIN).title_for()), ctx.detail())
	if RainBuckets.caught(node, floor_board) == RainBuckets.LEAKS:
		set_pending(node, def_by_id(RainBuckets.PICK), &"event")
	else:
		_visited(node)
	return true


## 挂起时要记的：之后那段读得到的旗子（只存值，跟着存档走）
const HELD_FLAGS := ["open_search", "open_shop", "start_battle", "proceed", "revisit", "open_safe", "extract", "jimie_ascend",
	"open_altar", "open_forge", "start_over", "open_hands", "open_buckets"]


func _hold_of(node: MapNode, type: StringName, ctx: EventContext, fled: bool, search_stage: bool, saved_encounter: Dictionary) -> Dictionary:
	var d := {"node": node.id, "type": String(type), "fled": fled, "search_stage": search_stage,
		"next_event": String(ctx.next_event), "teleport_to": ctx.teleport_to, "teleport_cost": ctx.teleport_cost}
	if ctx.battle_prize >= 0:
		d[PRIZE_KEY] = ctx.battle_prize
	for f in HELD_FLAGS:
		if bool(ctx.get(f)):
			d[f] = true
	if not saved_encounter.is_empty():
		d["encounter"] = saved_encounter.duplicate(true)
	return d


## 作者 12-05：猎手那一场了结了（打赢、逃掉、击退），玩家还在这个点上：把挂起的那个选项剩下的事做完（比如开搜索屏）。
## 还有等着选的事件 / 等着开打的一场 / 天平时不接；人被赶走了、这一局结束了就丢掉。返回接没接
func resume_held_option() -> bool:
	if held_option.is_empty():
		return false
	if not pending.is_empty() or not pending_battle.is_empty() or not pending_ransom.is_empty():
		return false
	var held := held_option
	held_option = {}
	var nid := int(held.get("node", -1))
	if over or graph == null or not graph.has_node(nid) or (travel != null and travel.current_id != nid):
		return false     # 输给驱逐档被赶走了：这个点的事没发生（回来再踩照常）
	var node := graph.get_node(nid)
	var ctx := _event_ctx(node)
	for f in HELD_FLAGS:
		ctx.set(f, bool(held.get(f, false)))
	ctx.next_event = StringName(String(held.get("next_event", "")))
	ctx.teleport_to = int(held.get("teleport_to", -1))
	ctx.teleport_cost = int(held.get("teleport_cost", 0))
	ctx.battle_prize = int(held.get(PRIZE_KEY, -1))
	var enc: Dictionary = held.get("encounter", {}) if held.get("encounter", {}) is Dictionary else {}
	return _after_option(node, StringName(String(held.get("type", ""))), ctx, bool(held.get("fled", false)),
		bool(held.get("search_stage", false)), enc)


func _event_ctx(node: MapNode) -> EventContext:
	var ctx := EventContext.new()
	ctx.node = node
	ctx.rng = _rng_for(node, "event")
	ctx.vitality = vitality
	ctx.wallet = wallet
	ctx.items = items
	ctx.rules = rules
	ctx.depth = _depth_of(node)
	ctx.graph = graph
	ctx.steps = travel.clock.total if travel != null and travel.clock != null else 0
	ctx.board = board
	ctx.storage = storage
	ctx.meta = meta
	ctx.hooks = hooks
	if reward_pools.is_empty():
		reward_pools = RewardPool.load_all()
	ctx.reward_pools = reward_pools
	ctx.chapter = chapter_id
	ctx.difficulty_level = difficulty_def.level if difficulty_def != null else 0
	if travel != null and travel.erosion != null:
		var field := travel.erosion
		ctx.erosion_depth = func(n: MapNode) -> int: return field.depth_of(n)
	return ctx
#endregion


## 本局累计搜索次数（含正在搜的这个点已经搜过的）
func searches_total() -> int:
	return searches_closed + (current_search.searches_done if current_search != null else 0)


## 探索度：总步数与累计搜索次数。踩上去才造的敌人（随机点、搜索遭遇）按它抬档（StrengthRule 的探索度那一组）
func exploration() -> Dictionary:
	return {
		"steps": travel.clock.total if travel != null and travel.clock != null else 0,
		"searches": searches_total(),
	}


## 这个点现在算什么类型（随机点揭开之后）
static func effective_type(node: MapNode) -> StringName:
	var resolved := String(node.content.get("resolved_type", ""))
	return StringName(resolved) if resolved != "" else node.type


## BAG-FIELD-01：地图上该按什么类型画、写 —— 折页图囊看清了的随机点按看到的类别，别的同 [method effective_type]
static func shown_type(node: MapNode) -> StringName:
	if bool(node.content.get("seen_ahead", false)) and node.content.has(PEEKED):
		return StringName(String(node.content[PEEKED]))
	return effective_type(node)


#region 战前准备（084）
## 节点上的一场：开着 [member pause_before_battle] 就先停下等玩家，否则立刻打。打完（或根本没有敌人）按 [param kind] 收尾
func _battle_at(node: MapNode, type: StringName, content: Dictionary, kind: String, loss_cost: int = LOSS_DEFAULT, hp_mult: float = 1.0) -> void:
	EnemyKit.stamp_hp(content, hp_mult * enemy_hp_mult * (boss_hp_mult if type == &"core" else battle_hp_mult if type == &"battle" else 1.0))
	EnemyKit.stamp_stamina(content, enemy_stamina_mult)     # 454
	if type == &"core":
		EnemyKit.stamp_speed(content, boss_speed_mult)     # 360 A6
	if type == &"core":
		hooks.red_hold(node, type, content)     # 281：BOSS 可能拿着红武劣化版（记进点的内容，战前准备屏看得见）
	if pause_before_battle and _can_fight(content):
		pending_battle = {"node": node.id, "type": String(type), "content": content.duplicate(true), "kind": kind, "loss_cost": loss_cost}
		battle_pending.emit(node, type, content)
		return
	var won := _fight(node, type, content, null, loss_cost, kind == "node")
	_after_battle(node, kind, won)


## 这一场打得起来吗：有敌人、有玩家（没有就当走过，_fight 也是这么判的）
func _can_fight(content: Dictionary) -> bool:
	if content.is_empty() or not hooks.has(&"player_spec"):
		return false
	return EnemyKit.spec_of(content, enemies, pool, items, true) != null     # QA-Enemy-Preview-UID r2：只问打不打得起来，不占正式编号


## 打完这一场接着做的事：节点的战斗把点标用过。搜索遭遇（091，作者定）：**打赢了会话接着开、还能再搜** ——
## 回到「再搜 / 走」那一屏（搜满了是「搜完了」）；**打输了不扣体力**（这一场写了无代价），但会话收掉、收获交出去、
## 这个点用过、「余波」事件说一声不能再搜。整场战斗都包在事件里：遇敌事件 → 迎战 → 回放 → 战利品 → 回到搜索的事件屏
func _after_battle(node: MapNode, kind: String, won: bool) -> void:
	if kind == BELL_FIGHT:     # CHEST-01：铃招来的那一场打完，箱子还在、铃不再响：打赢了接着开，没赢回来再开
		if won:
			offer_chest(node)
		return
	if kind == AMBUSH_FIGHT:     # AREA-01：打完接着看这一摊
		if not over:
			hooks.lantern_arrive(node, true)
		return
	if kind == "search" and current_search != null:
		var session := current_search
		if won and not over:
			session.resume()
			var again := _search_event(node, session, "done" if session.is_exhausted() else "again")
			if again != null:
				set_pending(node, again, &"search", {"search_stage": true})
			else:
				search_shown.emit(node, session)
			return
		_finish_search(node, session, &"encounter")
	if kind == PuzzleSpot.DEN and won:
		_spot_won(node)
		return
	_visited(node)
	if kind in ["search", PuzzleSpot.DEN] and not over:
		# 084：搜索点被余波摧毁，不能再搜 —— 配了就说一声
		var def := _search_event(node, null, "destroyed")
		if def != null:
			set_pending(node, def, &"search")


## 等着开打的那个点
func pending_battle_node() -> MapNode:
	return graph.get_node(int(pending_battle["node"])) if not pending_battle.is_empty() and graph != null and graph.has_node(int(pending_battle["node"])) else null


## 等着开打的对手的战斗单位（战前准备屏的读数；和真打出来的是同一份编译；只读预览编号，不占正式物品编号）
func pending_battle_spec() -> CombatantSpec:
	var spec := EnemyKit.spec_of(hooks.enemy_content(pending_battle.get("content", {})), enemies, pool, items, true) if not pending_battle.is_empty() else null     # QA-Enemy-Preview-UID r2：读数用只读预览
	ColossusWeigh.weigh(spec, hooks.load_level())     # MAP04-C：战前读数按此刻负重称，和开战那一下同一个函数
	hooks.prepare_foe(spec)     # HUNTER-02
	if spec != null and spec.snatcher:
		spec.snatch_aim = hooks.snatch_aim()     # RIDGE-BOSS-02
	return spec


## RIDGE-BOSS-03：对手是喊山的人时，照此刻的背包打头十秒，抄下出手和回声（[method ValleyEcho.preview]）；种子和真打那一场同一个。别的对手 = 空
func echo_preview(spec: CombatantSpec) -> Dictionary:
	var node := pending_battle_node()
	if node == null or spec == null or spec.trick != &"valley_echo" or not hooks.has(&"preview_spec"):
		return {}
	return ValleyEcho.preview(hooks.preview_spec(), spec, _rng_for(node, "battle"))


## HOUR-BOSS-03：对手是少掉的一小时时，照此刻的背包数每件武器头两圈各出手几次（[method MissingHour.preview]）。别的对手 = 空
func hour_preview(spec: CombatantSpec) -> Dictionary:
	var node := pending_battle_node()
	if node == null or spec == null or spec.trick != MissingHour.ID or not hooks.has(&"preview_spec"):
		return {}
	return MissingHour.preview(hooks.preview_spec(), pending_battle_spec(), _rng_for(node, "battle"))


## 等着开打的对手的棋盘（战前准备屏画它；每次现建，只读预览编号，不交给战斗）
func pending_battle_board() -> GridInventory:
	if pending_battle.is_empty() or items == null:
		return null
	var content := hooks.enemy_content(pending_battle.get("content", {}))
	var out := EnemyKit.board_of(content, items, true, true)     # QA-Enemy-Preview-UID r2：每次现建只给人看，开战另建正式盘
	var def := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	out.set_meta(EnemyKit.HIT_META, EnemyKit.own_hit(def, content) * float(content.get(EnemyKit.DMG_MULT, 1.0)))
	if def != null:
		out.set_meta(EnemyKit.FOE_META, def)
	return out


## 玩家在战前准备屏按了「开战」：真打，然后按 kind 收尾。没有等着的一场返回 false
func start_pending_battle() -> bool:
	var node := pending_battle_node()
	if node == null:
		pending_battle = {}
		return false
	var type := StringName(String(pending_battle.get("type", "battle")))
	var content: Dictionary = pending_battle.get("content", {})
	var kind := String(pending_battle.get("kind", "node"))
	var loss_cost := int(pending_battle.get("loss_cost", LOSS_DEFAULT))
	hooks.fight_span(true)
	pending_battle = {}
	var won := _fight(node, type, content, null, loss_cost, kind == "node")
	hooks.fight_span(false)
	_after_battle(node, kind, won)
	return true
#endregion


## 093（蛮神 3 级）：秒杀等着开打的这一场 —— 不模拟，直接按赢了收尾（掉落、进账、回放屏是一份空回放）。没有等着的返回 false
func smite_pending_battle() -> bool:
	var node := pending_battle_node()
	if node == null:
		return false
	var type := StringName(String(pending_battle.get("type", "battle")))
	var content: Dictionary = pending_battle.get("content", {})
	var kind := String(pending_battle.get("kind", "node"))
	pending_battle = {}
	var fought := hooks.enemy_content(content)     # ELITE-01
	var enemy := EnemyKit.spec_of(fought, enemies, pool, items) if not content.is_empty() else null
	var me: CombatantSpec = hooks.player_spec()
	var result := BattleResult.new()
	result.winner = 0
	last_battle = {"player": me, "enemy": enemy, "node": node.id, "content": fought, "type": String(type), "smite": true}     # 148：秒杀不算打了一场（魔晶石不耗）
	battle_finished.emit(node, result, true)
	_settle_won(node, type, content, null, kind == "node")
	_after_battle(node, kind, true)
	return true


## 打赢的钱：经济规则算基数，136 的军功（RunContext.battle_reward_mult）乘在上面、四舍五入
func _pay_battle_reward(node: MapNode, content: Dictionary) -> void:
	if wallet == null or economy == null:
		return
	var base := economy.battle_reward(int(content.get("strength", 0)), _depth_of(node), difficulty)
	var amount := int(roundf(float(base) * hooks.run_context().battle_reward_mult)) + TollKeeper.extra_of(content)     # ELITE-02
	var before := wallet.balance
	var got := wallet.earn(amount, &"battle")
	battle_paid.emit(node, {"receipt": String(last_battle.get("receipt", "")), "base": base, "merit": amount, "before": before, "got": got,
		"after": before + got})     # P07-L1-15：钱包的返回值才是实收；QA-Battle-Receipt：带上这一场的结算身份
	rewarded.emit(node, amount)


## 136（脱身）：等着开打的这一场不打 —— 点算用过、没有战利品、不扣体力。搜索遭遇按打输收会话（收获照样交出去），但不弹「被赶跑」。
## 核心点不该走到这里（[SlipSkill] 先拦）。没有等着的一场返回 false
func skip_pending_battle() -> bool:
	var node := pending_battle_node()
	if node == null:
		return false
	var kind := String(pending_battle.get("kind", "node"))
	pending_battle = {}
	if kind == "search" and current_search != null:
		_finish_search(node, current_search, &"slipped")
	if kind not in [BELL_FIGHT, AMBUSH_FIGHT]:     # CHEST-01：躲开的是铃招来的人，箱子还在
		_visited(node)
	battle_skipped.emit(node)
	if kind == AMBUSH_FIGHT:
		hooks.lantern_arrive(node, true)
	return true


## 248：战前屏「退回」现在能不能按：空串 = 能。只给地图上看得见的战斗 / 精英点 —— 核心点的首领不能退（和 136 一致），
## 搜索遭遇、伏击、猎手那几场是被缠上的，走「逃跑」。序章的强制战斗由持有方另拦（[method GameFlow.retreat_reason]）
func retreat_reason() -> String:
	var node := pending_battle_node()
	if node == null:
		return UiText.t("pre.no_battle")
	if String(pending_battle.get("kind", "node")) != "node" or not effective_type(node) in [&"battle", &"elite"]:
		return UiText.t("pre.no_retreat")
	if travel == null or travel.current_id != node.id or travel.history.size() < 2 or travel.history[travel.history.size() - 2] == node.id:
		return UiText.t("pre.no_retreat")
	return ""


## 248：退回 —— 看见了再躲，不罚：等着的一场清掉，点**不**算用过（敌人留在原地、内容不变，回来再踩还是这一场），
## 人退回上一个点。这一退照走一步（踩进来一步 + 退回一步，时间就是代价）：走一步的那条路（计数、侵蚀、猎手的回合）。返回退没退
func retreat_pending_battle() -> bool:
	if retreat_reason() != "":
		return false
	var node := pending_battle_node()
	var back := travel.history[travel.history.size() - 2]
	pending_battle = {}
	var intent := MapNavigator.resolve_step(graph, node.id, back)
	if intent == null:
		intent = MoveIntent.teleport(node.id, back, 1)     # 来的那条路不能从这头走（单向边、传送进来的）：照样退、照算一步
	battle_retreated.emit(node)
	return hooks.relocate(intent) if hooks.has(&"relocate") else travel.apply(intent)


## ESCAPE-BAG-01：扔掉逃生袋退出地图上这一场 —— 敌人留在原地、点不算用过，人退到 [param to]，不花时间（猎手照样得一个回合）
func slip_back(to: int) -> bool:
	var node := pending_battle_node()
	if node == null or graph == null or not graph.has_node(to):
		return false
	pending_battle = {}
	battle_retreated.emit(node)
	var intent := MoveIntent.teleport(node.id, to, 0)
	return hooks.relocate(intent) if hooks.has(&"relocate") else travel.apply(intent)


## ESCAPE-BAG-01：等着选的这个事件是被缠上的一场（搜索遭遇、伏击：选项里有「逃跑」）吗
func can_slip_event() -> bool:
	var def := pending_event()
	return def != null and pending_node() != null and int(pending.get("hunter", -1)) < 0 \
		and def.options.any(func(o: EventOption) -> bool: return o.outcomes.any(func(x: Variant) -> bool: return x is FleeEncounter))


## ESCAPE-BAG-01：扔掉逃生袋脱身 —— 和「逃跑」掷成了同一条路（点算用过、没有战利品，搜索已经到手的照交），不掷、不扣体力
func slip_event() -> bool:
	if not can_slip_event():
		return false
	var node := pending_node()
	var type := StringName(String(pending.get("type", String(node.type))))
	pending = {}
	return _after_option(node, type, _event_ctx(node), true, false, {})


## P07-L1-16：脱身后还站在固定战点上，主动「再次挑战」—— 同一个敌人（点的内容不变）再等着开打一次，发 [signal battle_pending]。
## 不算进点（不重发到达、不走一步）。点用过了、不是普通 / 精英战点、人不在这个点上、已经有等着的一场返回 false
func rechallenge(node: MapNode) -> bool:
	if node == null or node.is_visited() or not pending_battle.is_empty() or travel == null or travel.current_id != node.id:
		return false
	var type := effective_type(node)
	if not type in [&"battle", &"elite"]:
		return false
	last_handled_id = node.id
	_battle_at(node, type, node.content, "node")
	return not pending_battle.is_empty()


## 248：被缠上了逃跑的成功率 —— 节点规则 `flee.chance` + buff 的逃跑加成，夹在 0～1
func flee_chance() -> float:
	var base := rules.flee_chance() if rules != null else 0.5
	return clampf(base + hooks.run_context().flee_bonus, 0.0, 1.0)


## 248：掷一把逃跑（搜索遭遇、伏击、猎手同一个）。逃掉返回 true；没逃掉扣 [param fail_vitality] 点体力
## （给了 [param spend] 就交它扣 —— 猎手要自己报战败）、背节点规则的 `flee.fail_buff`。日志与代价记进 [param ctx]
## 256：[param node] / [param foe] 给了（逃的是谁：开价按它打赢的钱算）就先问求饶 —— 开得出价就不扣，等天平；
## [param defeat] 是天平上不求饶、扣到底时报的战败原因（猎手报它自己的）
func flee_roll(chance: float, fail_vitality: int, rng: RandomNumberGenerator, ctx: EventContext, spend: Callable = Callable(),
		node: MapNode = null, foe: Dictionary = {}, defeat: StringName = &"vitality_depleted") -> bool:
	if rng.randf() < chance:
		ctx.log.append(UiText.t("flee.ok"))
		return true
	ctx.log.append(UiText.t("flee.fail"))
	if fail_vitality > 0:
		if node != null and _offer_ransom(node, FLEE, foe, fail_vitality, defeat):
			pass     # 256：先不扣，等天平
		elif spend.is_valid():
			spend.call(fail_vitality)
		elif vitality != null:
			vitality.spend(fail_vitality, &"flee")
		ctx.spent += fail_vitality
	var buff := rules.flee_fail_buff() if rules != null else &""
	if buff != &"" and hooks.grant_map_buff(buff):
		ctx.buffs_granted.append(String(buff))
	return false


## 平衡检测方案 §4.1：这一场的标识 = 局标识 + 战斗种子；没有局标识（测试里的裸节点事件）返回空
func battle_id_of(rng_seed: int) -> String:
	var run_id := String(trace_info.get("run_id", ""))
	return "%s:%d" % [run_id, rng_seed] if run_id != "" else ""


## 平衡检测方案 §8.2：此刻的体力、钱、包里件数、走了几步（战前一份、离开回放屏一份，对着看这一场的得失）；没有的项是 null
func state_brief() -> Dictionary:
	var out := {"vitality": null, "coins": null, "items": null, "steps": null}
	if vitality != null:
		out["vitality"] = vitality.current
	if wallet != null:
		out["coins"] = wallet.balance
	if board != null:
		out["items"] = board.items().size()
	if travel != null and travel.clock != null:
		out["steps"] = travel.clock.total
	return out


## 平衡检测方案 §5：开打前抓一份诊断包（双方完整编译结果 + 开打前的随机数状态），打完再补结果摘要
func _diag_capture(me: CombatantSpec, enemy: CombatantSpec, rng: RandomNumberGenerator, limit: float, overtime: OvertimeRules,
		node: MapNode, content: Dictionary, type: StringName) -> BattleDiagPack:
	var run_id := String(trace_info.get("run_id", ""))
	var info := ExperimentManifest.stamp({"engine": BuildInfo.engine(), "run_id": run_id,
		"battle_id": "%s:%d" % [run_id, rng.seed] if run_id != "" else "", "rng_seed": rng.seed, "chapter": String(trace_info.get("chapter", "")),
		"node": node.id, "node_type": String(type), "enemy": String(content.get("enemy", "")), "tier": int(content.get("strength", 0)),
		"steps": travel.clock.total if travel != null and travel.clock != null else 0,
		"when": Time.get_datetime_string_from_system(true) + "Z"}, CalibrationRecorder.current_source())
	return BattleDiagPack.capture(me, enemy, rng, limit, overtime, info)


## 117：把这一场写进 user://battle_logs（内部日志 + 回放存档），名字表按道具库查
func _write_trace(trace: BattleTrace, result: BattleResult, node: MapNode, content: Dictionary,
		me: CombatantSpec, enemy: CombatantSpec, limit: float, rng_seed: int) -> void:
	var info := {
		"run_seed": trace_info.get("run_seed", 0), "chapter": String(trace_info.get("chapter", "")), "node": node.id,
		"enemy": String(content.get("enemy", "")), "enemy_content": content.duplicate(true), "rng_seed": rng_seed, "time_limit": limit,
		"names": [_uid_names(me), _uid_names(enemy)],
		"boards": [me.board.to_dict() if me.board != null else {}, enemy.board.to_dict() if enemy.board != null else {}],
		# 245：系数假设那一行按这些筛（档位、步数、角色、难度），耐力回复抄我方基线
		"tier": int(content.get("strength", 0)), "steps": travel.clock.total if travel != null and travel.clock != null else 0,
		"character": String(trace_info.get("character", "")), "difficulty": String(trace_info.get("difficulty", "")),
		"stamina_regen": AssumptionStats.regen_of(me),
	}
	# 平衡检测方案 §4.1：这一场的标识 = 局标识 + 这一场的战斗种子（同一局里不重，重复导出也不变）
	var run_id := String(trace_info.get("run_id", ""))
	if run_id != "":
		info[ExperimentManifest.K_RUN] = run_id
		info[ExperimentManifest.K_BATTLE] = "%s:%d" % [run_id, rng_seed]
	ExperimentManifest.stamp(info, CalibrationRecorder.current_source())
	BattleTraceWriter.write(trace, result, info, String(trace_info.get("dir", BattleArchive.DIR)), BattleArchive.KEEP,
		AssumptionStats.recorder(String(trace_info.get("assumptions", ""))))


## uid → 显示名（日志与回放把「uid 3」写成「小刀#3」）
func _uid_names(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec == null:
		return out
	return CombatantSpec.item_names(spec, items) if items != null else out     # 148：同一张表（棋盘上的那一件带前缀）


## 095：掉落定了之后按掉落规则的概率把普通道具换成赐福版（激活了信仰只换那位神的）
func _bless_rolled(node: MapNode, rolled: Dictionary) -> void:
	if not hooks.has(&"bless_substitute") or drop_rule == null:
		return
	var dropped: Array[StringName] = rolled.get("dropped", [] as Array[StringName])
	if dropped.is_empty():
		return
	# 309（v5.85 体验 E01）：节点写死的必掉（`guaranteed_drops`，序章的教学供给）原样给，不换赐福版 ——
	# 换成赐福匕首就和后面教的配方对不上了。随机掉的照旧按概率换
	var sources: Array = rolled.get("core_sources", [])
	var tracing := rolled.has("core_sources")
	var keep: Array[StringName] = []
	var rest: Array[StringName] = dropped.duplicate()
	for raw in node.content.get("guaranteed_drops", []) if node != null else []:
		var gid := StringName(String(raw))
		if rest.has(gid):
			if tracing:
				sources.remove_at(rest.find(gid))
			rest.erase(gid)
			keep.append(gid)
	var out: Array[StringName] = []
	if not rest.is_empty():
		out.assign(hooks.bless_substitute(rest, drop_rule.bless_chance, drop_rule.bless_chance_active, _rng_for(node, "bless")))
	if tracing:
		if rest.size() != out.size():
			rolled.erase("core_sources")
		else:
			for i in out.size():
				if out[i] != rest[i]:
					sources[i] = {}
			for ignored in keep:
				sources.append({})
	out.append_array(keep)     # 必掉的本来就排在最后（[method DropResolver.roll]）
	rolled["dropped"] = out


## 377：信仰没开的局，掉落里拿掉归某位神的东西（信物、赐福版、手写的赐福道具）
func _strip_faith(rolled: Dictionary) -> void:
	if items == null:
		return
	for key in ["dropped", "treasure", "bounty"]:
		if not rolled.has(key):
			continue
		var kept: Array[StringName] = []
		var tracking: bool = key == "dropped" and rolled.has("core_sources")
		var sources: Array[Dictionary] = []
		for i in rolled[key].size():
			var id: Variant = rolled[key][i]
			var d := items.get_def(StringName(String(id)))
			if d == null or not d.has_faith():
				kept.append(StringName(String(id)))
				if tracking:
					sources.append(rolled.core_sources[i])
		if tracking:
			rolled.core_sources = sources
		rolled[key] = kept


## 打一场（猎手系统也走这条路：给它自己的掉落上下文与自己的战败代价）。返回赢没赢
func fight_content(node: MapNode, type: StringName, content: Dictionary, loot_ctx: LootContext = null, loss_cost: int = LOSS_DEFAULT) -> bool:
	return _fight(node, type, content, loot_ctx, loss_cost)


## 这一场输了扣多少：参数写了就用参数；没写看节点内容的 `loss_cost`；再没有：核心点必死，其余按节点规则的表
## 搜索遭遇固定 0（091 / 135），进战斗时直接传，不看表
func loss_cost_for(type: StringName, content: Dictionary, loss_cost: int = LOSS_DEFAULT) -> int:
	if loss_cost != LOSS_DEFAULT:
		return loss_cost
	if content.has("loss_cost"):
		return int(content["loss_cost"])
	if type == &"core":
		return LOSS_DEATH     # 规则不是数值：BOSS 输了直接战败（7.1）
	return rules.loss_cost_of(type) if rules != null else 1


## GLOVE-01：眼前（或正在编的）这一场是不是走进战斗点的那一场 —— 搜索遭遇、伏击、猎手的不算
## TERRAIN-01：战前和开战那一刻脚下的地形；不在打 = 空
func terrain_now() -> Dictionary:
	return fight_terrain if not fight_terrain.is_empty() else Terrain.of(pending_battle.get("content", {}))


func at_battle_node() -> bool:
	return node_fight or (not pending_battle.is_empty() and String(pending_battle.get("kind", "node")) == "node")


var node_fight := false
## P07-L1-08：正在开战的那个点（只在 [method _fight] 调开战钩子的那一刻有值）
var fight_node: MapNode = null
## FELL-01：正在开战的对手是谁（同上，只在那一刻有值）
var fight_enemy: StringName = &""
## TRANSFORM-01：正在开战的对手 id（同上，只在编译我方的那一刻有值）
var fight_foe := ""
## TERRAIN-01：正在开战的这一场在什么地形上（同上，到开战钩子跑完为止）
var fight_terrain: Dictionary = {}


func _fight(node: MapNode, type: StringName, content: Dictionary, loot_ctx: LootContext = null, loss_cost: int = LOSS_DEFAULT, from_node: bool = false) -> bool:
	var fought := hooks.enemy_content(content)     # ELITE-01：这一场的配装副本；掉落、求饶照旧认原内容
	var enemy := EnemyKit.spec_of(fought, enemies, pool, items) if not content.is_empty() else null
	ColossusWeigh.weigh(enemy, hooks.load_level())     # MAP04-C：开战那一刻称包
	hooks.prepare_foe(enemy)     # HUNTER-02
	if enemy == null or not hooks.has(&"player_spec"):
		return false     # 没有敌人（这一章没有敌人池）或没有玩家：点空着，当走过
	node_fight = from_node
	fight_foe = String(content.get("enemy", ""))
	fight_terrain = Terrain.of(content)
	var me: CombatantSpec = hooks.battle_player_spec()
	node_fight = false
	fight_foe = ""
	fight_enemy = StringName(String(content.get("enemy", "")))     # FELL-01
	fight_node = node     # P07-L1-08：开战钩子要知道这一场是哪个点的
	if enemy.snatcher:     # RIDGE-BOSS-02：开战那一刻定下抓哪件
		me.snatch_plan = hooks.snatch_plan()
	if enemy.trick == BagCatalog.ID:
		me.catalog_plan = hooks.catalog_plan()     # RUINS-BOSS-03
	if enemy.snares:     # MAP06-D：枝条缠哪把，和战前标的同一个函数
		me.snare_target = hooks.snare_target(me)
	core_rows = LayoutBook.rows_of(me.board) if type == &"core" else ([] as Array[Dictionary])     # BOOK-01
	hooks.before_battle(me, enemy, type)
	hooks.fight_stake(me, loss_cost_for(type, content, loss_cost))
	fight_node = null
	fight_enemy = &""
	fight_terrain = {}
	var limit := rules.battle_time_limit if rules != null else BattleSim.DEFAULT_TIME_LIMIT
	var rng := _rng_for(node, "battle")
	var rng_seed := rng.seed
	var before := state_brief()     # 平衡检测方案 §8.2：战前的体力、钱、件数、步数（回放屏离开时再记一份战后的）
	var trace: BattleTrace = BattleTrace.new() if not trace_info.is_empty() and BattleArchive.enabled else null
	var overtime := rules.overtime if rules != null else null
	var diag: BattleDiagPack = _diag_capture(me, enemy, rng, limit, overtime, node, fought, type) if BattleDiagnostics.on() else null
	var result := BattleSim.run(me, enemy, rng, limit, overtime, trace)
	hooks.fight_settled(result)
	if trace != null:
		_write_trace(trace, result, node, fought, me, enemy, limit, rng_seed)
	if diag != null:
		diag.expected = BattleDiagPack.summary(result)
		diag.learn(me, enemy)
		BattleDiagnostics.write(diag, BattleDiagnostics.stem_of(diag.meta))
	for fighter: CombatantSpec in [me, enemy]:
		if fighter.throws != null:
			fighter.throws.close()     # THROW-01
	var won := result.winner == 0
	if not race_cargo.is_empty():
		var ratio: Variant = BattleMetrics.hp_ratio(result,1)
		race_wounded = ratio != null and ratio > 0 and ratio <= 0.5
	last_battle = {"player": me, "enemy": enemy, "node": node.id, "content": fought, "type": String(type),
		"battle_id": battle_id_of(rng_seed), "before": before, "rng_seed": rng_seed}
	battle_finished.emit(node, result, won)
	FoePrepare.settle_coins(wallet, enemy, result, won)     # RUINS-FOE-01
	if won:
		_settle_won(node, type, content, loot_ctx, from_node)
		if result.borrowed and vitality != null:     # UNIQUE-02【借命灯】：赢是赢了，欠的一点体力现在还
			vitality.spend(1, RuleBreakers.FLAME)
			if vitality.is_depleted():
				_defeat(&"vitality_depleted")
	else:
		var cost := loss_cost_for(type, content, loss_cost)
		if cost == LOSS_DEATH:
			_defeat(&"boss_lost" if type == &"core" else &"fatal_loss")     # 必死：直接战败，连 spend 都不调（7.1）
		elif cost > 0 and vitality != null and _offer_ransom(node, type, content, cost):
			pass     # 256：先不扣，等天平
		elif cost > 0 and vitality != null:
			# 082：角色技能的免罚败仗 —— 只对节点敌人，配额在上下文里、已免几次在这里记。
			# 088（作者定）：输给猎手也扣体力（默认按 loss_cost 里的 hunter，猎手定义可以自己写），猎手定义里的战败后果另算
			if type != HunterSystem.TYPE and losses_forgiven < hooks.run_context().free_losses:
				losses_forgiven += 1
			else:
				# 149：科技「不屈」少扣几点，最少还是扣一点
				vitality.spend(hooks.spare_loss(maxi(1, cost - hooks.run_context().loss_discount)), &"battle_lost")
			if vitality.is_depleted():
				_defeat(&"vitality_depleted")
		# cost == 0：这一场写了无代价
	return won


#region 求饶（256）
## 求饶时 [member pending_ransom] 的 `type`：逃跑失败（不是打输了：不求饶时照扣逃跑那几点，不吃「不屈」的少扣）
const FLEE := &"flee"


## 有对手的扣体力能不能求饶（作者 15:28「只要扣体力就能求饶」：打输了、逃跑失败；事件里自愿付的不算）：
## 有 `ransom` 效果、不是核心点也不是搜索遭遇的败仗（那两个本来不扣 / 必死）、开得出价。开得出就记下等玩家，返回 true
func _offer_ransom(node: MapNode, type: StringName, content: Dictionary, cost: int, defeat: StringName = &"vitality_depleted") -> bool:
	var mult := hooks.run_context().ransom_mult
	if not offer_ransom or mult <= 0.0 or type == &"core" or type == &"search" or wallet == null:
		return false
	var price := ransom_price(node, content, mult)
	if price <= 0:
		return false
	if not pending_ransom.is_empty():
		# 逃跑失败、接着那一场又输了（猎手）：一次天平算两笔 —— 开价相加，不求饶两笔照扣
		var more: Array = pending_ransom.get("more", [])
		more.append({"type": String(type), "cost": cost})
		pending_ransom["more"] = more
		pending_ransom["price"] = int(pending_ransom["price"]) + price
		ransom_offered.emit(node, int(pending_ransom["price"]))
		return true
	pending_ransom = {"node": node.id, "type": String(type), "content": content.duplicate(true), "cost": cost, "price": price}
	if defeat != &"vitality_depleted":
		pending_ransom["defeat"] = String(defeat)
	ransom_offered.emit(node, price)
	return true


## 248 / 256：被缠上的那一场的对手（开价按它算）：搜索里的遭遇、读档回来记在 pending 里的遭遇、点上的敌人；都没有按最低档
func _flee_foe(node: MapNode, saved_encounter: Dictionary) -> Dictionary:
	if current_search != null and not current_search.encounter.is_empty():
		return current_search.encounter
	if not saved_encounter.is_empty():
		return saved_encounter
	return node.content if EnemyKit.has_enemy(node.content) else {}


## 开价 = 这一场打赢的钱（地图难度与敌人档位都在里面）× [param mult]
func ransom_price(node: MapNode, content: Dictionary, mult: float) -> int:
	if economy == null:
		return 0
	return roundi(float(economy.battle_reward(int(content.get("strength", 0)), _depth_of(node), difficulty)) * mult)


func ransom_node() -> MapNode:
	return graph.get_node(int(pending_ransom["node"])) if not pending_ransom.is_empty() and graph != null and graph.has_node(int(pending_ransom["node"])) else null


## 道具在天平上有多重：局内出售价（碎了打折，和商店收购同一套）
func ransom_value_of(inst: ItemInstance) -> int:
	if inst == null:
		return 0
	return ShopSession.sell_price_for(inst.def, inst, economy)


## 左盘一共多重：金币一枚 1，道具按 [method ransom_value_of]
func ransom_weight(coins: int, given: Array) -> int:
	var w := maxi(0, coins)
	for inst in given:
		w += ransom_value_of(inst as ItemInstance)
	return w


## 成交：从钱包拿 [param coins]，[param given] 里的道具归对方（调用方已经从包里拿出来放在托盘上，成交后丢掉），体力不扣。
## 不够开价、钱不够、没有等着的：返回原因，什么都不动
## P07-L1-04：[param credit] = 安德烈乌斯的谈判 / 讨个价在左盘上多抵的（[method P07FaithlessRun.plan] 算好；不找零）
func pay_ransom(coins: int, given: Array = [], credit: int = 0) -> String:
	if pending_ransom.is_empty():
		return UiText.t("ransom.none")
	coins = maxi(0, coins)
	if wallet == null or not wallet.can_afford(coins):
		return UiText.t("ransom.short")
	if ransom_weight(coins, given) + maxi(0, credit) < int(pending_ransom.get("price", 0)):
		return UiText.t("ransom.short")
	var node := ransom_node()
	if coins > 0:
		wallet.spend(coins, &"ransom")
	pending_ransom = {}
	ransom_settled.emit(node, true)
	return ""


## 不求饶（关窗也是）：照原来那样扣体力，扣到底就战败。没有等着的返回 false
func refuse_ransom() -> bool:
	if pending_ransom.is_empty():
		return false
	var node := ransom_node()
	var parts: Array = [{"type": pending_ransom.get("type", ""), "cost": pending_ransom.get("cost", 1)}]
	parts.append_array(pending_ransom.get("more", []))
	var defeat := StringName(String(pending_ransom.get("defeat", "vitality_depleted")))
	pending_ransom = {}
	if vitality != null:
		for part in parts:
			var cost := int((part as Dictionary).get("cost", 1))
			if StringName(String((part as Dictionary).get("type", ""))) == FLEE:
				vitality.spend(cost, &"flee")     # 逃跑失败那几点原样扣
			else:
				vitality.spend(hooks.spare_loss(maxi(1, cost - hooks.run_context().loss_discount)), &"battle_lost")
		if vitality.is_depleted():
			_defeat(defeat)
	ransom_settled.emit(node, false)
	return true
#endregion


## 打赢了之后（节点的一场、搜索遭遇、猎手、秒杀都走这里）：掉落 → 赐福替换 → 尸体容器交出去 → 进账 → 核心点的 BOSS 倒下。
## [param loot_ctx] 没给就问 hook（猎手系统给自己的那份）
func _settle_won(node: MapNode, type: StringName, content: Dictionary, loot_ctx: LootContext = null, from_node: bool = false) -> void:
	var ctx := loot_ctx if loot_ctx != null else _loot_ctx()
	# 087：核心点的 BOSS 保底一件金色（DropRule.boss_rarity）
	var reward: Dictionary = last_battle.get("core_reward", {})
	last_battle.erase("core_reward")
	var eligible: bool = from_node and type == &"core" and not reward.is_empty() and not reward.spent and reward.node == node.id and reward.enemy == content.get("enemy")
	if eligible:
		reward.spent = true
	var rolled := won_rolled(node, type, content, ctx, reward if eligible else {})
	if hooks.run_context().beast_spoils and Weather.herd_drop(content, enemies, items) != &"":
		counted.emit(Sides.BEAST_TALLY, 1)     # DISPUTE-01：一局只算头两场
	var decision: Dictionary = rolled.get(CORE_DECISION, {})
	rolled.erase(CORE_DECISION)
	var bonus := bounty_drop(node, type)
	var bonus_in_chest := bonus != &"" and _gets_elite_chest(node, type, ctx)
	if type == &"core" and boss_ticket != &"" and items != null and items.get_def(boss_ticket) != null:     # 285：核心 BOSS 必掉一张券
		counted.emit(TICKET_TALLY + String(boss_ticket), 1)     # 作者 11-28 选 B：直接进券夹，不进尸体，死了也不丢
		ticket_won.emit(node, boss_ticket)
	if node != null and bool(content.get(DifficultyMap.GUARD_KEY, false)):
		DifficultyMap.guard_down(graph, node.id)     # 360 A12：首领的增援撤掉（失效版已在 won_rolled 里）
	var corpse := CoreRewards.pack(content, rolled, items, decision)
	if eligible:
		reward.result = decision
		last_battle["core_reward_settled"] = true
	corpse = hooks.won_corpse(node, corpse)     # P07-L1-17：偷过的敌人 = 原批次去掉已偷走的
	if from_node and type == &"battle" and content.get("enemy") == node.content.get("enemy"):
		DisasterEve.pay(node, travel, items, corpse)
	if type == &"hunter" and not race_cargo.is_empty() and SupplyRace.defeat(race_cargo):
		SupplyRace.add_to(corpse,items,race_cargo)
	loot_ready.emit(node, corpse)
	_leave_elite_chest(node, type, content, ctx, bonus if bonus_in_chest else &"")     # 404：战利品屏之后接宝箱
	_pay_battle_reward(node, content)
	if type == &"core":
		boss_defeated.emit(node)


## [method won_rolled] 把核心奖励的裁定放在这个键里交回（[method _settle_won] 取走，不进尸体）
const CORE_DECISION := "_core_decision"
## MAP07-F：事件里开的这一场，打赢另给一件搜索物，记的是保底稀有度（[member StartBattle.prize_rarity]）
const PRIZE_KEY := "event_prize"


## 打赢 [param node] 这一场尸体里会有的东西（只算，不发信号、不动地图）：掉落、劣化版（281）、精英与首领多给的那一件（不进宝箱的）、守卫的失效版、
## 赐福替换、无信仰剔除、装包。每一步用这个点自己的随机流，同一时刻算几次都一样。P07-L1-17 偷取前锁定原批次用它。
## [param reward] 非空 = 这一场领核心奖励（只由 [method _settle_won] 传；裁定放在 [constant CORE_DECISION]）
func won_rolled(node: MapNode, type: StringName, content: Dictionary, ctx: LootContext = null, reward: Dictionary = {}) -> Dictionary:
	if ctx == null:
		ctx = _loot_ctx()
	var eligible := not reward.is_empty()
	var rolled := DropResolver.roll(content, drop_rule, ctx, items, _rng_for(node, "loot"), type == &"core", type == &"elite", is_regular(type), eligible) \
		if drop_rule != null else {"dropped": [] as Array[StringName], "treasure": [] as Array[StringName]}
	var before_red: Array = rolled.dropped.duplicate() if eligible else []
	hooks.red_drop(node, content, rolled)
	if rolled.has("core_sources"):
		CoreRewards.align(rolled, before_red)     # 281
	# 413（作者 11-28）：精英 / 首领多给的那一件自带（原来要点科技），随机数另起一条（不挪别的掉落）。
	# 精英留宝箱的，这一件放进宝箱；首领（和不留宝箱的精英）直接进战利品
	var bonus := bounty_drop(node, type)
	if bonus != &"" and not _gets_elite_chest(node, type, ctx):
		(rolled["treasure"] as Array).append(bonus)
		rolled["bounty"] = [bonus]
	if node != null:
		_guard_spent(content, rolled)     # 360 A12
	_bless_rolled(node, rolled)
	if node != null and type == &"elite":     # ELITE-MOD-01：有来头的多掉一两件，随机数另起一条
		(rolled["treasure"] as Array).append_array(EliteOrigin.extra_drops(content, rolled["dropped"], drop_rule, items, _rng_for(node, "elite_origin")))
		var in_dark := hooks.night_more(node, content, rolled["dropped"])     # NIGHT-02
		if in_dark != &"":
			(rolled["treasure"] as Array).append(in_dark)
	if node != null and node.content.has(GateCallers.MORE_KEY):     # GATE-01：老猎人说的那个多掉一件
		var told := DropResolver.bounty_pick(drop_rule, items, &"elite", _rng_for(node, "gate_more"))
		if told != &"":
			(rolled["treasure"] as Array).append(told)
	if not faith_enabled:
		_strip_faith(rolled)
	if node != null:     # UNIQUE-01：专属掉落（只有精英、首领有几率）另掷，随机数另起一条，不挪别的掉落
		(rolled["treasure"] as Array).append_array(map_drop_ids(node, type))
	var odd := hooks.cursed(node, type) if node != null else &""     # CURSE-01
	if odd != &"":
		(rolled["treasure"] as Array).append(odd)
	var prize := _event_prize(node, content)
	if prize != &"":
		(rolled["treasure"] as Array).append(prize)
	var spoil := Weather.herd_drop(content, enemies, items) if hooks.run_context().herd_spoils else &""     # WEATHER-01 兽群过境
	if spoil != &"":
		(rolled["treasure"] as Array).append(spoil)
	if hooks.run_context().beast_spoils:     # DISPUTE-01 给它们留着
		var more := Weather.herd_drop(content, enemies, items)
		if more != &"":
			(rolled["treasure"] as Array).append(more)
	var decision := {}
	if eligible:
		var level := difficulty_def.level if difficulty_def != null else 0
		decision = CoreRewards.resolve(StringName(reward.enemy), level, reward.known, content, rolled, items, _rng_for(node, "core_reward"))
	# 209：第二段 —— 按包池掷「用哪些包装这些东西」（没有包的魔兽 / 机关不掉包；随机数另起一条）
	rolled["bags"] = DropResolver.bags_for(rolled, content, enemies, pool, bag_pool, items, _rng_for(node, "loot_bags"), type == &"core")
	if eligible:
		rolled[CORE_DECISION] = decision
	return rolled


## MAP07-F：事件里说好打赢另给的那一件（没说 = 空）。随机数另起一条，不挪别的掉落
func _event_prize(node: MapNode, content: Dictionary) -> StringName:
	if node == null or not content.has(PRIZE_KEY) or rules == null or rules.search == null or items == null:
		return &""
	var least := int(content[PRIZE_KEY])
	for id in SearchSession.draw_items(rules.search, items, _depth_of(node), node.danger, _rng_for(node, PRIZE_KEY), -1, [least] as Array[int], node.produce):
		if items.get_def(id).rarity >= least:
			return id
	return &""


## UNIQUE-01：精英 / 首领这一场掷中的专属掉落
func map_drop_ids(node: MapNode, type: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	var ids: Array = map_drops.keys()
	ids.sort()
	for raw in ids:
		var chance := float((map_drops[raw] as Dictionary).get(String(type), 0.0))
		var id := StringName(String(raw))
		if chance > 0.0 and items != null and items.get_def(id) != null and _rng_for(node, "map_drop:%s" % id).randf() < chance:
			out.append(id)
	return out


## 404（作者 11-28）：打赢精英，原地留一个精英宝箱（档 = 难度的精英稀有度，没写用掉落规则的；-1 = 不留）。
## 必出的那一件现在就定（挑法同原来的保底，随机数另起一条），开锁后和随机的几件一起出（[method open_chest]）。
## 留下了就给看开锁画面；不开就走，宝箱留在点上，回来还能开（[method offer_chest]）
func _leave_elite_chest(node: MapNode, type: StringName, content: Dictionary, ctx: LootContext, bonus: StringName = &"") -> void:
	if not _gets_elite_chest(node, type, ctx):
		return
	var r := DropResolver.elite_rarity_of(drop_rule, ctx)
	var prize := DropResolver.rarity_guarantee(r, drop_rule, items, DropResolver.carried_ids(content), _rng_for(node, "elite_chest"))
	ChestPlacer.place_elite(node, r, chest_skin, _faith_ok(prize), _faith_ok(bonus))
	chest_shown.emit(node)


## 404：这一场打完留不留精英宝箱（精英、点上还没有宝箱、有精英稀有度）
## MOD-07：地图开关关了精英箱（map.elite_chest）。宿主在开局与读档时设；抽箱前判，难度自带的精英箱（A9 起）同样不留
var no_elite_chest := false


func _gets_elite_chest(node: MapNode, type: StringName, ctx: LootContext) -> bool:
	if no_elite_chest:
		return false
	return type == &"elite" and node != null and drop_rule != null and items != null and ChestPlacer.own_of(node).is_empty() \
		and DropResolver.elite_rarity_of(drop_rule, ctx) >= 0


## HUNTER-BAG-01：打赢猎手，他背着的那只箱子是几档 —— 比同档精英留下的低一级，最低 0。一档以下、难度或地图开关关了精英箱 = -1（没有）
func foe_chest_rarity(strength: int, ctx: LootContext = null) -> int:
	if strength < 1 or no_elite_chest or drop_rule == null or items == null:
		return -1
	var top := DropResolver.elite_rarity_of(drop_rule, ctx if ctx != null else _loot_ctx())
	return maxi(0, top - 1) if top >= 0 else -1


## 箱子留在 [param node]，必出的那一件这时定好。[param seed_] 由猎手给，同一个点来两名也不一样
func leave_foe_chest(node: MapNode, content: Dictionary, ctx: LootContext, seed_: int) -> void:
	var r := foe_chest_rarity(int(content.get("strength", 0)), ctx)
	if node == null or r < 0 or over:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:prize" % seed_)
	ChestPlacer.place_foe(node, r, chest_skin, _faith_ok(DropResolver.rarity_guarantee(r, drop_rule, items, DropResolver.carried_ids(content), rng)), seed_)
	chest_shown.emit(node)


## 377：没信仰的局不出归某位神的东西 —— 是的话换成空
func _faith_ok(id: StringName) -> StringName:
	if id != &"" and not faith_enabled and items.get_def(id) != null and items.get_def(id).has_faith():
		return &""
	return id


## 404：回到留着没开的精英宝箱上：再给看开锁画面。没有等着开的返回 false
func offer_chest(node: MapNode) -> bool:
	if over or not ChestPlacer.waiting(node):
		return false
	last_handled_id = node.id
	chest_shown.emit(node)
	return true


## 360 A12：打赢守卫 —— 联动道具的失效版另起一件给（一件能卖能炼的贵重品，不带战斗效果）；增援撤掉在 [method _settle_won]
func _guard_won(node: MapNode, content: Dictionary, rolled: Dictionary) -> void:
	if node == null or not bool(content.get(DifficultyMap.GUARD_KEY, false)):
		return
	DifficultyMap.guard_down(graph, node.id)
	_guard_spent(content, rolled)


func _guard_spent(content: Dictionary, rolled: Dictionary) -> void:
	if not bool(content.get(DifficultyMap.GUARD_KEY, false)):
		return
	var spent := StringName(String(content.get(DifficultyMap.LINK_KEY, "")) + DifficultyMap.SPENT_SUFFIX)
	if items != null and items.get_def(spent) != null:
		(rolled["treasure"] as Array).append(spent)


## 360：普通敌人的一场（普通战、搜索遭遇）—— 持有物最低掉落占比只管这些；精英、核心、猎手不管
static func is_regular(type: StringName) -> bool:
	return type == &"battle" or type == &"search"


## 319 / 413：这个点打赢了多给的那一件（精英稀有及以上、首领史诗及以上；别的类型、掉落规则没配返回空）。同一个点同一局每次算出来一样
func bounty_drop(node: MapNode, type: StringName) -> StringName:
	if drop_rule == null or items == null or not type in [&"elite", &"core"]:
		return &""
	return DropResolver.bounty_pick(drop_rule, items, type, _rng_for(node, "bounty"), link_depth)


## 按这个点现在的样子造一个搜索会话（随机数、保底、产物、神赐替换、遭遇都接好），不登记、不发信号
func _search_session(node: MapNode) -> SearchSession:
	var search_rng := _rng_for(node, "search")
	if resume_search_rng:
		SearchSession.resume_rng(node, SearchSession.RNG_KEY, search_rng)     # P04-5 返修（A3）：接着这个点上次抽到的地方
	var session := SearchSession.new(node, rules.search, items, search_rng, _loot_depth(node))
	session.keep_rng = resume_search_rng
	session.extra_searches = hooks.run_context().extra_searches
	session.echo_tags = hooks.run_context().search_echo     # WEATHER-01 下雨
	session.water_searches = hooks.water_searches(node)     # WEATHER-02 水退了
	session.search_floor = SearchSession.floor_for(node, rules.search, difficulty_def)     # 127
	session.produce = node.produce     # 267 B
	_apply_kind(session, node)     # 267 C
	hooks.side_search(session)     # DISPUTE-01
	# 237：闭包里只拿会话的弱引用 —— 会话自己的信号回调 / encounter_builder 抓着自己就成了环，一局里每个搜索点的会话都放不掉
	var wr: WeakRef = weakref(session)
	var sr := rules.search
	var bless_rng := _rng_for(node, "bless_search")
	var keep := resume_search_rng
	if keep:
		SearchSession.resume_rng(node, BLESS_RNG_KEY, bless_rng)
	session.substitute = func(ids: Array[StringName]) -> Array[StringName]:
		var out := hooks.bless_substitute(ids, sr.bless_chance, sr.bless_chance_active, bless_rng)     # 095
		if keep:
			SearchSession.keep_rng_state(node, BLESS_RNG_KEY, bless_rng)
		return out
	session.encounter_builder = func() -> Dictionary:
		# 083：节点内容里写死的遭遇（教程点）优先；没有才按池现造
		var fixed = node.content.get("encounter", null)
		if fixed is Dictionary and EnemyKit.has_enemy(fixed):
			return (fixed as Dictionary).duplicate(true)
		var live := wr.get_ref() as SearchSession     # 会话自己在调，一定还活着
		return _enemy_for(node, &"search", _rng_for(node, "ambush:%d" % (live.searches_done if live != null else 0)))
	return session


## COLLECTOR-04 收买情报：在 [param node] 上搜，头一次翻到的会是哪几件。全程在节点副本上算，原来的点、随机数都不动。
## [param prepare]：`func(session)`，补上开搜索时由别处设的那几项（[method RunState.peek_search] 给）
func peek_search(node: MapNode, prepare: Callable = Callable()) -> Array[StringName]:
	if node == null or rules == null or rules.search == null or items == null:
		return [] as Array[StringName]
	return copy_session(node, prepare).peek()


## [param node] 的副本上的一个会话：怎么抽都不动原来的点
func copy_session(node: MapNode, prepare: Callable = Callable()) -> SearchSession:
	var session := _search_session(MapNode.from_dict(node.to_dict().duplicate(true)))
	if prepare.is_valid():
		prepare.call(session)
	return session


## 开搜索。[param auto] = 事件屏上选了「搜索」（084）：第一次开会话，然后**搜一次**；没遭遇就给看搜索屏，遭遇了会话自己结束、走 _close_search。
## 没有事件层的老路（踩上去直接开）不自动搜，只开会话、给看屏
func _open_search(node: MapNode, auto: bool = false) -> void:
	if rules == null or rules.search == null:
		_visited(node)
		return
	if auto and PuzzleSpot.on(node):
		_spot_go(node)
		return
	var session := current_search
	if session == null or session.node != node:
		session = _search_session(node)
		var wr: WeakRef = weakref(session)     # 237：不让会话绑住自己
		session.ended.connect(func(reason: StringName): _close_search(node, wr.get_ref() as SearchSession, reason))
		current_search = session
		search_opened.emit(node, session)
	if not auto:
		search_shown.emit(node, session)
		return
	if not session.can_search():
		return
	_apply_kind(session, node)     # 456：资源点每次按选的那一种搜
	session.search()
	if session.active:
		search_shown.emit(node, session)


## 关掉这一次的搜索屏以后是哪一屏；null = 关了就走
func after_search(session: SearchSession) -> EventDef:
	if session.detached or effective_type(session.node) == &"chest" or ChestPlacer.is_elite(session.node):
		return null
	return _search_event(session.node, session, "done" if session.is_exhausted() else "again")


## 玩家关闭了搜索屏（084）：回到事件屏 —— 搜满了是 done 事件，没搜满是 again 事件（再搜 / 走）。
## 没配事件就直接离开（收获交出去）。没有开着的会话返回 false
func pause_search() -> bool:
	var session := current_search
	if session == null or not session.active:
		return false
	var def := after_search(session)
	if def == null:     # 154：宝箱只开一次，关屏就是拿完走人（不过「再搜 / 走」）
		session.leave()
		return true
	set_pending(session.node, def, &"search", {"search_stage": true})
	return true


## 搜索循环里的某一屏配的是哪个事件：节点内容覆盖（`search_again_events[k]` / `search_done_event` / `search_encounter_event` /
## `search_destroyed_event`），没有按 [SearchRules]；都没有 = null
func _search_event(node: MapNode, session: SearchSession, which: String) -> EventDef:
	var id := ""
	var sr: SearchRules = rules.search if rules != null else null
	match which:
		"again":
			var list: Array = node.content.get("search_again_events", [])
			var k := (session.searches_done - 1) if session != null else -1
			if k >= 0 and k < list.size():
				id = String(list[k])
			elif not list.is_empty() and k >= list.size():
				id = String(list[-1])
			if id == "" and sr != null:
				id = String(sr.again_event)
		"done":
			id = String(node.content.get("search_done_event", ""))
			if id == "" and sr != null:
				id = String(sr.done_event)
		"encounter":
			id = String(node.content.get("search_encounter_event", ""))
			if id == "" and sr != null:
				id = String(sr.encounter_event)
		"destroyed":
			id = String(node.content.get("search_destroyed_event", ""))
			if id == "" and sr != null:
				id = String(sr.destroyed_event)
	return def_by_id(StringName(id)) if id != "" else null


#region 架子、枯井、兽窝（SEARCH-01，规则在 [PuzzleSpot]）
## 走到了，或者站着再打开
func offer_spot(node: MapNode) -> bool:
	if over or not PuzzleSpot.waiting(node) or rules == null or rules.search == null or items == null:
		return false
	last_handled_id = node.id
	_spot_fill(node)
	spot_shown.emit(node, &"")
	return true


## 第一次看见时定下架子、窝里有什么
func _spot_fill(node: MapNode) -> void:
	var kind := PuzzleSpot.kind_of(node)
	var s := PuzzleSpot.state(node)
	if kind in [PuzzleSpot.WELL, PuzzleSpot.LINE] or s.has("items"):
		return
	var rng := _rng_for(node, "spot_items")
	var ids := PuzzleSpot.items_of(kind, rules.search, items, _loot_depth(node), node, SearchSession.floor_for(node, rules.search, difficulty_def), rng)
	ids.assign(hooks.bless_substitute(ids, rules.search.bless_chance, rules.search.bless_chance_active, rng))     # 095：赐福版照换
	s["items"] = CrystalRoll.reroll_ids(ids, items, rng).map(func(id: StringName) -> String: return String(id))
	s["taken"] = []
	if kind == PuzzleSpot.DEN:
		s["foe"] = String(_den_foe(node).get("enemy", ""))


## 架子多拿几件
func spot_extra() -> int:
	return hooks.run_context().extra_searches


## 动一次手：和搜一次一样先花时间，时间里猎手追上来就先打猎手，回来接着做（[method resume_held_option]）
func spot_act(node: MapNode, act: StringName, arg := 0) -> bool:
	if over or node == null or not pending.is_empty() or not pending_battle.is_empty() or not pending_ransom.is_empty():
		return false
	if travel == null or travel.current_id != node.id or not PuzzleSpot.can_act(node, act, arg, spot_extra()):
		return false
	_spot_fill(node)
	PuzzleSpot.state(node)["next"] = arg
	var ctx := _event_ctx(node)
	ctx.wait_actions = SPOT_ACTIONS if act != PuzzleSpot.PULL else LineTable.ACTIONS
	if act == PuzzleSpot.PULL and LineTable.use(node):
		end_spot(node)     # 用满了先收掉：等的时候被赶走，回来也不会当没搜过的点
	ctx.open_search = true
	return _wait_then(node, &"search", ctx)


## 和搜索事件的「倒计时 −1」一样
const SPOT_ACTIONS := 1


func _spot_go(node: MapNode) -> void:
	var s := PuzzleSpot.state(node)
	if not s.has("next"):
		return
	var arg := int(s["next"])
	s.erase("next")
	if PuzzleSpot.kind_of(node) == PuzzleSpot.WELL:
		_well_lower(node, s)
		return
	if PuzzleSpot.kind_of(node) == PuzzleSpot.LINE:
		spot_shown.emit(node, &"ran")
		return
	var wakes := PuzzleSpot.kind_of(node) == PuzzleSpot.DEN and spot_goes_wrong(node)
	(s["taken"] as Array).append(arg)
	_spot_search(node, rules.search, [StringName(String(s["items"][arg]))])
	if wakes:
		_battle_at(node, &"search", _den_foe(node), PuzzleSpot.DEN, 0)
		return
	if PuzzleSpot.takes_left(node, spot_extra()) == 0:
		end_spot(node)
	spot_shown.emit(node, &"got")     # 拿完了也看一眼最后那件是什么


## 这一手会不会惊醒野兽、扯断绳子：概率就是界面上写的那个，按种子和第几手定
func spot_goes_wrong(node: MapNode) -> bool:
	var well := PuzzleSpot.kind_of(node) == PuzzleSpot.WELL
	var k := PuzzleSpot.layer(node) if well else PuzzleSpot.taken(node).size()
	return _rng_for(node, "spot_luck:%d" % k).randf() < (PuzzleSpot.rope_chance(node) if well else PuzzleSpot.wake_chance(node))


## 搜一次。[param ids] 空 = 照 [param sr] 抽。东西落到脚下；[param well_layer] > 0 = 枯井的这一层，不落地，交给调用的人
func _spot_search(node: MapNode, sr: SearchRules, ids: Array[StringName], well_layer := 0) -> GridInventory:
	var session := _search_session(node)
	var k := session.searches_done
	session.rules = sr.duplicate()
	session.rules.max_searches = k + 1
	session.rules.encounter_curve = [0.0] as Array[float]
	session.rng = _rng_for(node, "spot:%d" % k)     # 一手一条，和前几手抽了多少无关
	session.keep_rng = false
	session.given = ids
	if well_layer > 0:
		session.search_floor = PuzzleSpot.layer_floors(session.search_floor, well_layer)
	current_search = session
	search_opened.emit(node, session)
	session.search()
	session.choices.clear()
	var got := session.haul_box
	if well_layer > 0:
		session.haul_box = GridInventory.new(got.size, 0, false)
	searches_closed -= k     # 会话记的是这个点累计几次，前几手已经进过总账
	_finish_search(node, session, PuzzleSpot.REASON)
	return got


func _well_lower(node: MapNode, s: Dictionary) -> void:
	var n := PuzzleSpot.layer(node) + 1
	if spot_goes_wrong(node):
		s.erase("found")
		s.erase("bucket")
		end_spot(node)
		spot_shown.emit(node, &"broke")
		return
	var found := _spot_search(node, PuzzleSpot.layer_rules(rules.search, n), [] as Array[StringName], n)
	s["layer"] = n
	PuzzleSpot.keep_boxes(node, found, PuzzleSpot.box(node, "bucket", items))
	spot_shown.emit(node, &"lowered")


## 提上来：桶里的落到脚下，这口井结束
func well_raise(node: MapNode) -> bool:
	if over or PuzzleSpot.kind_of(node) != PuzzleSpot.WELL or not PuzzleSpot.waiting(node) or PuzzleSpot.layer(node) == 0:
		return false
	if travel == null or travel.current_id != node.id or not pending.is_empty():
		return false
	var bucket := PuzzleSpot.box(node, "bucket", items)
	PuzzleSpot.state(node).erase("found")
	PuzzleSpot.state(node).erase("bucket")
	end_spot(node)
	search_closed.emit(node, bucket, PuzzleSpot.REASON)
	return true


func end_spot(node: MapNode) -> void:
	PuzzleSpot.state(node)["done"] = true
	_visited(node)


## 窝里那一只：这个点打得到的普通野兽里按权重抽，档位照搜索遭遇（走得越远越强）
func _den_foe(node: MapNode) -> Dictionary:
	var some := pool.duplicate() as EnemyPool if pool != null else null
	if some == null:
		return {}
	some.entries = PuzzleSpot.beasts(pool, enemies, node)
	var who := String(PuzzleSpot.state(node).get("foe", ""))
	if who != "":
		some.entries = some.entries.filter(func(e: EnemyPoolEntry) -> bool: return String(e.enemy) == who)
	var whole := pool
	pool = some
	var out := _enemy_for(node, &"battle", _rng_for(node, "spot_foe"))
	pool = whole
	return out


func _spot_won(node: MapNode) -> void:
	var s := PuzzleSpot.state(node)
	var rest: Array[StringName] = []
	for i in (s["items"] as Array).size():
		if not (s["taken"] as Array).has(i):
			rest.append(StringName(String(s["items"][i])))
			(s["taken"] as Array).append(i)
	end_spot(node)
	if not rest.is_empty():
		spot_cleared.emit(node, rest)
	spot_shown.emit(node, &"won")
#endregion


#region 宝箱（154）
## 这一局的宝箱规则（节点规则里没写就用默认）
func chest_rules() -> ChestRules:
	if rules != null and rules.chest != null:
		return rules.chest
	if _default_chest_rules == null:
		_default_chest_rules = ChestRules.new()
	return _default_chest_rules


## 踩上宝箱点：没开锁 → 给看开锁画面（没开就走不算用过，回来还能开）；锁开过了（存档时视为离开，收获已经交出去）→ 用过
func _arrive_chest(node: MapNode) -> void:
	ChestPlacer.roll_one(node, chest_rules(), chest_skin, false, link_ring)     # 预设图里画的、测试里改的：没定就现在定
	if ChestPlacer.is_opened(node) and not ChestTemper.lower_waiting(node):
		if current_search != null and current_search.node == node and current_search.active:
			search_shown.emit(node, current_search)
		else:
			_visited(node)
		return
	last_handled_id = node.id
	chest_shown.emit(node)


## 这个宝箱开锁要按几秒
func chest_hold_seconds(node: MapNode) -> float:
	return chest_rules().hold_time(ChestPlacer.rarity_of(node))


## 锁开了：用一份改过的搜索规则开会话并立刻搜一次 —— 只搜一次、不遭遇、能出珍宝、每件不低于下限（作者定：宝箱稀有度 − 1，前两档 0）。
## 收获走现有的搜索屏；关屏（[method pause_search]）就是拿完走人，点用过。不是没开锁的宝箱、或别的会话开着返回 false。
## 404：精英宝箱按 [member ChestRules.elite_random_items] 随机几件、不设下限，另加打赢时定好的那一件
func open_chest(node: MapNode) -> bool:
	if node == null or over or not ChestPlacer.waiting(node):
		return false
	if current_search != null or rules == null or rules.search == null or items == null:
		return false
	if ChestPlacer.has_foe(node):
		return _open_foe_chest(node)
	var elite := ChestPlacer.is_elite(node)
	if not elite:
		ChestPlacer.roll_one(node, chest_rules(), chest_skin, false, link_ring)
	var cr := chest_rules()
	var rarity := ChestPlacer.rarity_of(node)
	var temper := ChestTemper.of(node)
	if ChestTemper.lower_waiting(node) or (temper == ChestTemper.SCALE and not ChestTemper.flag(node, "paid")):
		return false     # CHEST-01：夹层走 [method open_lower]；秤盘箱放够了才开（[method ChestTemper.pay]）
	if ChestTemper.will_ring(node):
		ChestTemper.put(node, "rung", true)
		if _ring_bell(node):
			return true
	var rng := _rng_for(node, "chest_open")
	var span := cr.elite_random_items if elite else cr.item_range(rarity)     # 404：精英宝箱用自己的小表
	if temper == ChestTemper.SCALE and rarity < cr.scale_items.size():
		span = cr.scale_items[rarity]
	var n := rng.randi_range(span.x, maxi(span.x, span.y)) + (cr.bell_extra if temper == ChestTemper.BELL else 0)
	var f := 0 if elite else cr.floor_of(rarity)     # 404：精英宝箱随机的几件不设下限
	if temper == ChestTemper.SCALE:
		f = mini(5, f + cr.scale_floor)
	var fixed: Array[StringName] = []
	if elite:
		for id in [ChestPlacer.prize_of(node), ChestPlacer.bonus_of(node)]:     # 404：必出的那一件；413：多给的那一件
			if items.get_def(id) != null:
				fixed.append(id)
	var odd := hooks.cursed(node, CursedRun.DEEP_CHEST) if not elite else &""     # CURSE-01：最深一层才有
	if odd != &"":
		fixed.append(odd)
	if temper == ChestTemper.TWIN:     # 夹层里是什么这时就定，读档、走开再回来都一样
		var low := _chest_search_rules(cr.lower_items, cr.include_treasure)
		var row: Array[int] = []
		row.resize(cr.lower_items)
		row.fill(f)
		ChestTemper.put(node, "lower", SearchSession.draw_items(low, items, _loot_depth(node), node.danger, _rng_for(node, "chest_lower"), -1, row, node.produce).map(
			func(id: StringName) -> String: return String(id)))
	if not ChestTemper.flag(node, "opened"):
		counted.emit(Regulars.CHESTS, 1)     # NPC-01
	ChestTemper.put(node, "opened", true)
	_chest_session(node, _chest_search_rules(n, cr.elite_include_treasure if elite else cr.include_treasure), rng, n if f > 0 else 0, f, fixed)
	if temper != &"":
		counted.emit(Feats.mark_key(Feats.CHESTS, temper), 1)     # ACH-02
	return true


## HUNTER-BAG-01：开法和精英的一样（随机一两件，加必出的那一件）。开了就从点上抹掉，点自己的宝箱、搜过几次、用没用过都不动
func _open_foe_chest(node: MapNode) -> bool:
	var chest := ChestPlacer.foe_of(node)
	node.content.erase(ChestPlacer.FOE_KEY)
	var cr := chest_rules()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:open" % int(chest.get("seed", 0)))
	var fixed: Array[StringName] = []
	if items.get_def(StringName(String(chest.get("prize", "")))) != null:
		fixed.append(StringName(String(chest["prize"])))
	counted.emit(Regulars.CHESTS, 1)     # NPC-01
	var n := rng.randi_range(cr.elite_random_items.x, maxi(cr.elite_random_items.x, cr.elite_random_items.y))
	_chest_session(node, _chest_search_rules(n, cr.elite_include_treasure), rng, 0, 0, fixed, clampi(int(chest.get("rarity", 0)), 0, 5))
	return true


## CHEST-01：撬开夹层，里面就是早先看见轮廓的那几件（行动钟由 [method ChestTemper.pry] 先花）
func open_lower(node: MapNode) -> bool:
	if node == null or over or current_search != null or not ChestTemper.lower_waiting(node):
		return false
	ChestTemper.put(node, "pried", true)
	node.content.erase("searches")     # 上层那一次不占夹层的次数
	_chest_session(node, _chest_search_rules(0, false), _rng_for(node, "chest_lower_open"), 0, 0, ChestTemper.lower(node))
	return true


## CHEST-01：铃招来的一场（[member pending_battle] 的 kind）
const BELL_FIGHT := "bell"
## AREA-01：集市里跟上来的一场
const AMBUSH_FIGHT := "ambush"


## AREA-01：走到 [param node] 时被人拦下，和这个点自己的事无关。打不起来返回 false
func ambush(node: MapNode, type: StringName, foe: Dictionary, hp_mult: float) -> bool:
	if not _can_fight(foe):
		return false
	last_handled_id = node.id
	_battle_at(node, type, foe, AMBUSH_FIGHT, LOSS_DEFAULT, hp_mult)
	return true


## 铃响了：最近的猎手知道你在哪；没有猎手时一半概率立刻打一场。返回打起来了没有
func _ring_bell(node: MapNode) -> bool:
	if hooks.hunter_hear(node.id):
		return false
	var rng := _rng_for(node, "chest_bell")
	if rng.randf() >= chest_rules().bell_fight:
		return false
	var foe := _enemy_for(node, &"search", rng)
	if not _can_fight(foe):
		return false
	last_handled_id = node.id
	_battle_at(node, &"search", foe, BELL_FIGHT)
	return true


## 开宝箱用的搜索规则：只搜一次、不遭遇、出 [param n] 件
func _chest_search_rules(n: int, treasure: bool) -> SearchRules:
	var cr := chest_rules()
	var sr := rules.search.duplicate() as SearchRules
	sr.max_searches = 1
	sr.encounter_curve = [0.0] as Array[float]
	sr.items_per_search = Vector2i(n, n)
	if not cr.item_rarity_weights.is_empty():
		sr.rarity_weights = cr.item_rarity_weights.duplicate()     # 474：宝箱自己的档权重
	var excl: Array[StringName] = sr.exclude_tags.duplicate()
	if treasure:
		excl.erase(&"treasure")
	sr.exclude_tags = excl
	sr.haul_board = cr.haul_board
	sr.search_floors = []
	return sr


## 开宝箱的会话：立刻搜一次、给看收获。前 [param floored] 件不低于 [param f]，[param fixed] 是定好必出的
func _chest_session(node: MapNode, sr: SearchRules, rng: RandomNumberGenerator, floored: int, f: int, fixed: Array[StringName], foe: int = -1) -> void:
	var session := SearchSession.new(node, sr, items, rng, _loot_depth(node))
	if foe >= 0:
		session.foe_chest = foe
		session.detached = true
		session.searches_done = 0
	var floor_row: Array[int] = []
	for i in floored:
		floor_row.append(f)
	session.search_floor = floor_row
	session.produce = node.produce     # 267：宝箱也按环的产物表加权，不按材料节点过滤
	session.fixed_finds = fixed
	var bless_rng := _rng_for(node, "bless_chest")
	var base := rules.search
	session.substitute = func(ids: Array[StringName]) -> Array[StringName]:
		return hooks.bless_substitute(ids, base.bless_chance, base.bless_chance_active, bless_rng)     # 095：赐福版照换
	var wr: WeakRef = weakref(session)     # 237：同上，不让会话绑住自己
	session.ended.connect(func(reason: StringName): _close_search(node, wr.get_ref() as SearchSession, reason))
	session.kind = SearchSession.KIND_CHEST     # P04：宝箱不是普通搜索
	last_handled_id = node.id
	current_search = session
	search_opened.emit(node, session)
	session.search()
	if session.active:
		search_shown.emit(node, session)
#endregion


## 大地之神【发掘】：在 [param node] 当场搜一次 —— 只搜一次、不会遇敌，只出 [param only] 那一系（空 = 普通搜索）。
## 照常走搜索屏；不算这个点搜过的次数，关屏就是拿完走人（不过「再搜 / 走」）。规则没配、或别的会话开着返回 false
func open_dig(node: MapNode, only: Array, rng: RandomNumberGenerator) -> SearchSession:
	if rules == null or rules.search == null or items == null or current_search != null:
		return null
	var sr := rules.search.duplicate() as SearchRules
	sr.max_searches = 1
	sr.encounter_curve = [0.0] as Array[float]
	var session := SearchSession.new(node, sr, items, rng, _loot_depth(node) if node != null else 0.0)
	session.detached = true
	session.kind = SearchSession.KIND_DIG     # P04：发掘不是普通搜索
	session.searches_done = 0
	session.only_tags = only.duplicate()
	session.produce = node.produce if node != null else {}
	var bless_rng := RandomNumberGenerator.new()
	bless_rng.seed = hash([rng.seed, "bless_dig"])
	var base := rules.search
	session.substitute = func(ids: Array[StringName]) -> Array[StringName]:
		return hooks.bless_substitute(ids, base.bless_chance, base.bless_chance_active, bless_rng)     # 095：赐福版照换
	var wr: WeakRef = weakref(session)     # 237：不让会话绑住自己
	session.ended.connect(func(reason: StringName): _finish_search(node, wr.get_ref() as SearchSession, reason))
	current_search = session
	search_opened.emit(node, session)
	session.search()
	if session.active:
		search_shown.emit(node, session)
	return session


## 商店：开一个会话，玩家买、刷新、走；走了才算用过
func trade_caravan(node: MapNode) -> bool:
	if not CaravanStop.can_trade(self, node):
		return false
	_open_shop(node, true)
	return true


## COLLECTOR-03 私人商店：[param node] 是不在图上的随行商人（内容跟着存档走），按 [param depth] 定钱袋。
## 和商队一样不算进点（不记访问、不触发事件）；刷新不限次数。开不了返回 null
## [param picker]：普通货怎么抽（[member ShopSession.picker]）
func open_private_shop(node: MapNode, depth: float, picker: Callable = Callable()) -> ShopSession:
	if node == null or current_shop != null or over or economy == null or wallet == null or items == null:
		return null
	_open_shop(node, true, depth, picker)
	return current_shop


func _open_shop(node: MapNode, caravan: bool = false, depth: float = -1.0, picker: Callable = Callable()) -> void:
	if hooks.lantern_arrive(node):     # AREA-01：没有人的集市
		return
	if economy == null or wallet == null or items == null:
		shop_opened.emit(node, null)
		_visited(node)
		return
	var private := depth >= 0.0
	if not private and not caravan and OddShop.of(node) == &"":
		hooks.shop_open(node)     # FAIR-01
	var ctx := hooks.run_context()     # WEATHER-01 赶集：随行商人不赶集
	var session := ShopSession.new(node, economy, items, wallet, depth if private else _depth_of(node), ctx.shop_price_mult * (1.0 if private else ctx.fair_buy), bag_pool,
		ctx.scrap_stall and not private, picker, 0 if private else ctx.fair_stock, smoke_shop and not private, ctx.shop_remedy and not private and not caravan, 0 if private else ctx.epic_stock)
	session.sell_mult = 1.0 if private else ctx.fair_sell
	session.refreshes = 1 << 30 if private else hooks.run_context().shop_refreshes     # 319；COLLECTOR-03 随行商人不限次数
	session.first_mult = hooks.run_context().shop_first_mult     # TECH-TREE-01【大单】
	session.private = private
	if session.odd != &"":     # SHOP-KIND-01：怪店不参加打折；只有论斤的换得了货
		session.first_mult = 1.0
		session.refreshes = session.refreshes if session.odd == OddShop.WEIGH else 0
	session.bundle_rank = hooks.run_context().bundle_rank     # 07A06：按捆卖
	session.restocked.connect(func(price: int) -> void:
		counted.emit("shop_refresh", 1)
		counted.emit("shop_refresh_coins", price))
	if hooks.has(&"belt_grant"):
		session.belt_grant = hooks.belt_grant     # 160 补一：「随身」那一排买了直接进腰带
	show_shop(node, session, caravan)


## 开着这一家，直到它自己收了。[param caravan] = 不算这个点的事（不记访问）
func show_shop(node: MapNode, session: ShopSession, caravan: bool = false) -> void:
	session.closed.connect(func():
		current_shop = null
		shop_closed.emit(node)
		if not caravan:
			_visited(node))
	current_shop = session
	shop_opened.emit(node, session)


## 这个点没有别的事了
func finish_node(node: MapNode) -> void:
	_visited(node)


## NIGHT-01 夜市：开第 [param i] 个摊子，看完回到同一个事件；夜市点不标用过，走开再来还能逛
func _open_stall(node: MapNode, i: int) -> void:
	node.content["revisit_event"] = true
	var stall := Night.stall(node, i)
	if stall == null:
		return
	_open_shop(stall, true)
	if current_shop == null:
		return
	current_shop.refreshes = 0     # 夜市的货定了就不换
	shop_closed.connect(func(_n: MapNode) -> void:     # 听这个信号、不听会话的：得赶在流程翻页之前把夜市排上
		if not over and pending.is_empty() and travel != null and travel.current_id == node.id:
			node.content.erase("revisit_event")
			handle(node), CONNECT_ONE_SHOT)


## 091（作者定）：回到走过的商店点，店再开起来（[ShopSession] 从节点内容里接着上次的刷新次数与卖掉的记录）
func reopen_shop(node: MapNode) -> void:
	if node == null or current_shop != null or over:
		return
	last_handled_id = node.id
	_open_shop(node)


## 这个撤离点收多少
func extract_fee(node: MapNode) -> int:
	var fee := PaidExtracts.fee_of(node)
	var cut := hooks.exit_cut() if fee > 0 else 0
	return maxi(1, fee - cut) if cut > 0 else fee     # ESCAPE-BAG-01：扔逃生袋换来的少付，最低付 1


## 付撤离费。免费的直接 true；付不起 false、一分不动。撤离动作本身是 M6 的事，它先调这个
func pay_extract_fee(node: MapNode) -> bool:
	var fee := extract_fee(node)
	if fee <= 0:
		return true
	return wallet != null and (wallet.spend(fee, &"extract") or hooks.fee_in_goods(fee, true) > 0)


func _close_search(node: MapNode, session: SearchSession, reason: StringName) -> void:
	if reason == &"encounter":
		var notice := _search_event(node, session, "encounter")
		if notice != null:
			# 084：先过「遇敌」事件，选「迎战」（start_battle）才打；会话留在 current_search，遭遇与收获都在里面
			# 审查 B1：遭遇的内容也记在 pending 里（会话不进存档）—— 读档回来选「迎战」打的还是这一场
			set_pending(node, notice, &"search", {"search_encounter": true, "encounter": session.encounter.duplicate(true)})
			return
		# 没配「遇敌」事件就直接打这一场（091：无代价）：开着 pause_before_battle 先停在战前准备屏；
		# 打完由 _after_battle("search") 决定：赢了接着搜、输了收会话
		_battle_at(node, &"search", session.encounter, "search", 0)
		return
	_finish_search(node, session, reason)
	if session.foe_chest >= 0:
		if ChestPlacer.is_elite(node):
			offer_chest(node)     # HUNTER-BAG-01：同一个点上精英留下的那只接着开
		return
	_visited(node)
	if ChestTemper.lower_waiting(node):
		offer_chest(node)     # CHEST-01：上层拿完，露出夹层


## 搜索会话收掉（自己走的、搜满了走的、遭遇打输了、脱身）：搜过的次数记进总账、收获交出去（[signal search_closed]）
func _finish_search(node: MapNode, session: SearchSession, reason: StringName) -> void:
	searches_closed += session.searches_done
	current_search = null
	search_closed.emit(node, session.haul(), reason)


func _event(node: MapNode) -> void:
	var outcome := rules.event_pick(_rng_for(node, "event")) if rules != null else &"story"
	var detail := {}
	match outcome:
		&"restore":
			detail["restored"] = vitality.restore(rules.event_restore, &"event") if vitality != null else 0
		&"item":
			var got := SearchSession.draw_items(rules.search, items, _depth_of(node), node.danger,
				_rng_for(node, "event_item"), rules.event_item_rarity_cap, [] as Array[int], node.produce) if rules.search != null else [] as Array[StringName]
			detail["items"] = got.slice(0, 1)
	node.content["outcome"] = String(outcome)
	event_resolved.emit(node, outcome, detail)


## 267 C：材料节点那一种的规则 `{tags, other_share}`（[member NodeRules.search_kinds]）；普通搜索点 / 本章没配 = 空。
## 456：资源点按这一次选的那一种（[method ResourceNodes.kind_of]）
func search_kind_of(node: MapNode) -> Dictionary:
	var kind := ResourceNodes.kind_of(node) if node != null and node.type == &"search" else ""
	if kind == "" and node != null:
		kind = String(node.content.get("search_kind", ""))
	if kind == "" or rules == null:
		return {}
	return rules.search_kinds.get(kind, {})


## 456：会话按这个点现在的种类设标签（资源点每搜一次前都设一遍：玩家可能换了一种）
func _apply_kind(session: SearchSession, node: MapNode) -> void:
	var kind := search_kind_of(node)
	session.only_tags = kind.get("tags", [])
	session.other_share = float(kind.get("other_share", 0.0))


#region 资源点（456）
## 合成事件 id 的后缀：`<原事件 id>@res:<种类>,<种类>`
const RESOURCE_SUFFIX := "@res:"


## 资源点上的搜索类事件：把「开搜索」那一项按能搜的种类拆成每种一项（【搜矿脉】【搜林地】…），别的选项照旧。
## 不是资源点、只有一种、事件里没有开搜索的项 = 原样返回
func resource_variant(node: MapNode, def: EventDef) -> EventDef:
	if def == null or String(def.id).contains(RESOURCE_SUFFIX) or not ResourceNodes.is_resource(node):
		return def
	var kinds := ResourceNodes.kinds_of(node)
	if not resource_pick or kinds.size() < 2 or not has_plain_search(def):
		return def
	var id := StringName(String(def.id) + RESOURCE_SUFFIX + ",".join(kinds))
	var made := def_by_id(id)
	return made if made != null else def


## 这一次搜哪一种：选了的（能搜）照选的；没选、又不让选（倾向没开）= 随机一种（按这个点、第几次搜定，读档重来一样）
func _pick_kind(node: MapNode, chosen: String) -> void:
	if not ResourceNodes.is_resource(node):
		return
	if chosen != "" and ResourceNodes.offers(node, chosen):
		node.content[ResourceNodes.PICK] = chosen
		return
	var kinds := ResourceNodes.kinds_of(node)
	if resource_pick or kinds.size() < 2:
		return
	var rng := _rng_for(node, "resource_kind:%d" % int(node.content.get("searches", 0)))
	node.content[ResourceNodes.PICK] = String(kinds[rng.randi_range(0, kinds.size() - 1)])


func has_plain_search(def: EventDef) -> bool:
	for opt in def.options:
		for o in (opt as EventOption).outcomes:
			if o is OpenSearch and (o as OpenSearch).kind == "":
				return true
	return false


## 按 id 合成并登记进 [member extra_defs]；原事件找不到 = 不合成
func _resource_def(id: StringName) -> void:
	var parts := String(id).split(RESOURCE_SUFFIX)
	var base: EventDef = event_defs.get(StringName(parts[0]), null)
	if base == null or parts.size() < 2:
		return
	var ev := base.duplicate() as EventDef
	ev.id = id
	var opts: Array[EventOption] = []
	for opt in base.options:
		var o := opt as EventOption
		var search_at := -1
		for j in o.outcomes.size():
			if o.outcomes[j] is OpenSearch and (o.outcomes[j] as OpenSearch).kind == "":
				search_at = j
		if search_at < 0:
			opts.append(o)
			continue
		for kind in parts[1].split(",", false):
			var c := o.duplicate() as EventOption
			c.outcomes = o.outcomes.duplicate()
			var pick := OpenSearch.new()
			pick.kind = kind
			c.outcomes[search_at] = pick
			c.label = _kind_label(o.label, "zh", kind)
			var labels := {}
			for lang in o.labels:
				labels[lang] = _kind_label(String(o.labels[lang]), String(lang), kind)
			c.labels = labels
			opts.append(c)
	ev.options = opts
	extra_defs[id] = ev


## 「搜索（倒计时 −N）」→「搜矿脉（倒计时 −N）」：原文括号里的（代价）留着，前面换成【搜 + 种类名】（[param lang] 那种语言）
static func _kind_label(original: String, lang: String, kind: String) -> String:
	var key := "search_" + kind
	var name_row: Variant = UiText.TEXT.get("node.label." + key, null)
	var kind_name := String(NodeText.KIND_LABELS.get(StringName(key), kind))
	if name_row is Dictionary:
		kind_name = String((name_row as Dictionary).get(lang, (name_row as Dictionary).get("zh", kind_name)))
	return search_label(original, lang, kind_name, "node.search_kind_option")


static func search_label(original: String, lang: String, kind_name: String, template: String) -> String:
	var tpl_row: Dictionary = UiText.TEXT[template]
	var tpl := String(tpl_row.get(lang, tpl_row["zh"]))
	var cut := original.find("（")
	if cut < 0:
		cut = original.find(" (")
	return (tpl % kind_name) + (original.substr(cut) if cut >= 0 else "")
#endregion


## GATE-01：把 [param node] 当 [param as_type] 造一个敌人（不动这个点）
func enemy_as(node: MapNode, as_type: StringName, rng: RandomNumberGenerator) -> Dictionary:
	return _enemy_for(node, as_type, rng)


## 现造一个敌人：把这个点当 [param as_type] 看（随机点揭成战斗、搜索点遭遇）
func _enemy_for(node: MapNode, as_type: StringName, rng: RandomNumberGenerator) -> Dictionary:
	if pool == null or enemies == null or items == null:
		return {}
	var view := MapNode.from_dict(node.to_dict())
	view.type = as_type
	# 踩上去才造的敌人跟探索度挂钩：走得越远、搜得越多，遇到的越强
	var built := EnemyPlacer.place_one(view, pool, enemies, items, _depth_of(node), difficulty, scale_id, rng, exploration(), carry_rule, bag_pool, gear_difficulty)
	var content: Dictionary = built.get("content", {})
	EnemyKit.stamp_hp(content, enemy_hp_mult)
	EnemyKit.stamp_stamina(content, enemy_stamina_mult)     # 454
	return content


## 掉落上下文：没人接就自己造一个只带难度的（难度只有这里知道，所以不能像 run_context 那样放进 [RunHooks] 当默认值）
func _loot_ctx() -> LootContext:
	var from_hook := hooks.loot_context()
	if from_hook != null:
		return from_hook
	var ctx := LootContext.new()
	ctx.difficulty = difficulty
	ctx.apply_difficulty(difficulty_def)
	return ctx


func _defeat(reason: StringName) -> void:
	over = true
	defeated.emit(reason)


## MOD-313：点用掉 = 这件一次性的事做完了，消费之前「先回地图」留下的暂离标记（走回首访路时还留着，不消费就会在
## [method RunState._arrived_again] 再弹、再领 / 再交一次）。之后还要再弹的分支（撤离付不起）在这之后照写
func _visited(node: MapNode) -> void:
	node.content.erase("revisit_event")
	if travel != null:
		travel.mark_visited(node.id)
	else:
		node.state = MapNode.State.VISITED


## 这个点的深度 0～1（[method EnemyPlacer.depths_of]）；不在图上算 0
## 这个点在这张图上有多深（0 起）；COLLECTOR-03 随行商人按玩家所在的点定钱袋
func depth_at(node: MapNode) -> float:
	return _depth_of(node)


func _depth_of(node: MapNode) -> float:
	return float(_depths.get(node.id, 0.0))


## 搜索、宝箱、发掘抽东西用的深度：接着走的第二张图按更深一环算（LINK-01）
func _loot_depth(node: MapNode) -> float:
	return _depth_of(node) + link_depth + map_depth


## P04-5 返修（A3）：搜索时神赐替换那一条随机数的状态，同 [constant SearchSession.RNG_KEY]
const BLESS_RNG_KEY := "bless_rng"
## P04-5 返修（A3，Codex 196e8d143）：只有开了构筑小样入口的新局（[member RunState.build_sample]）记、接着用搜索随机数的状态；
## 旧局、没开入口的章节照旧（重开会话从头抽），不写节点键。由 [RunState] 设
var resume_search_rng: bool = false


func _rng_for(node: MapNode, tag: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%s" % [node.content_seed, tag])
	return rng

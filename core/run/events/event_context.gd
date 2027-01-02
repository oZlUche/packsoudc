## 事件的条件与后果看得见的那一部分一局状态（063；8-3 加了地图、步数、容器、段位与侵蚀深度）。[NodeEvents] 造它、把后果的旗子接着走。
##
## 直接动的：体力、钱、棋盘与地上的东西。经由回调动的：地图 buff（在 [RunState] 手里）。给东西不在这里发 —— 记在 [member items_given]，
## [NodeEvents] 用 `event_resolved` 的 detail 报出去，[RunState] 收到地上（和以前的事件一样）。
## 挪人、等时间、改类型、照常发生这几件事也只立旗：怎么走由 [NodeEvents] 定（顺序、计数、猎手的回合都在它与持有方手里）。
class_name EventContext
extends RefCounted

var node: MapNode = null
var rng: RandomNumberGenerator = null
var vitality: Vitality = null
var wallet: Wallet = null
var items: ItemDatabase = null
var rules: NodeRules = null
var depth: float = 0.0
## 地图（8-3）：传送要挑目的地、条件要看类型与距离
var graph: MapGraph = null
## 到现在为止花了多少行动点
var steps: int = 0
## 棋盘与地上（可以为 null：没接容器的测试）。「有某道具」看它们，「失去道具」从它们拿
var board: ItemContainer = null
var storage: ItemContainer = null
## 091：局外状态（旗标在里面）。沙盒 / 测试里可能为 null：看旗标的条件永远不满足、立旗标的后果什么也不做
var meta: MetaState = null
## 某个点被侵蚀了几层（075）：`(node) -> int`，没被侵蚀 -1。没接（没有侵蚀）= -1。
## 这一条是节点自己的事（[NodeEvents] 从 `travel.erosion` 现接），不走 [RunHooks]
var erosion_depth: Callable = Callable()
## 一局的能力（101 第 3 刀）：地图 buff 的给 / 去 / 查、buff 标签、段位、信仰阶与 id、赐福。
## 条件与后果经它问一局；默认那一份全是「没人接」的默认值，所以不接也能跑
var hooks: RunHooks = RunHooks.new()
## 事件方案 2026-11-11 §8.4：主题奖励池（id → [RewardPool]）与抽它时看的章节、难度档（[EventRewards]）
var reward_pools: Dictionary = {}
var chapter: StringName = &""
var difficulty_level: int = 0

## 后果立的旗子，NodeEvents 看着走
var open_search: bool = false
## 456：资源点上选了搜哪一种（[OpenSearch] 写）
var search_kind: String = ""
## TECH-TREE-02：先看两份再搜，看完回到哪个事件（[LookTwoStep] 写）
var look_two: StringName = &""
var open_shop: bool = false
## NIGHT-01 夜市：逛第几个摊子（-1 = 不逛；[OpenStall] 写）
var open_stall: int = -1
var start_battle: bool = false
var next_event: StringName = &""
## 猎手（071）：迎战 / 逃跑
var hunter_fight: bool = false
var hunter_flee: bool = false
## 136：逃跑用的是哪个局内技能（「脱身」：必定逃掉，记一次技能的账）；空 = 普通逃跑
var flee_skill: StringName = &""
## 248：被缠上了逃跑（搜索遭遇、伏击）：[NodeEvents] 掷成功率，逃掉照「脱身」收，没逃掉付代价接着打
var flee_encounter: bool = false
## 作者 2026-10-12：先回地图 —— 这个点不算用过，走开再回来同一个事件再弹（[RevisitLater]）
var revisit: bool = false
## 8-3：这个点照它的类型照常发生（休息就回体力、商店就开店……）
var proceed: bool = false
## FELL-01：前面那一段说完了，这个点当作刚走上来，从头照常
var start_over: bool = false
## 093：打开神坛
var open_altar: bool = false
## 194：打开铸炉
var open_forge: bool = false
## HANDS-01：摆开这则事件的小板子
var open_hands: bool = false
## NIGHT-EVENT-01：摆开接雨的那块地
var open_buckets: bool = false
## 287：撤离点上的「托付」—— 打开托付屏（保险箱屏），这个点不算用过，关了回来再弹
var open_safe: bool = false
## 085：从这个撤离点撤离（事件对话里的「撤离」选项）
var extract: bool = false
## 281：寂灭的献祭说完了 —— 当场结算回基地
var jimie_ascend: bool = false
## MAP07-F：开的这一场打赢另给一件，至少这个稀有度（-1 = 没有）
var battle_prize: int = -1
## 8-3：这个点从此算这种类型（空 = 不改）
var new_type: StringName = &""
## 8-3：传送到哪个点（-1 = 不传）、花几点
var teleport_to: int = -1
var teleport_cost: int = 0
## 8-3：原地耗掉几个行动点（侵蚀照推进）
var wait_actions: int = 0
## BELL-01：这一次先欠着的时间（没欠 = 0）
var owed_actions: int = 0

## 后果做了什么（给结果页与日志）
var items_given: Array[StringName] = []
## ROLE-EVENT-01：[member items_given] 里哪几件只管这一趟
var trip_items: Array[StringName] = []
## 160 补一：放进腰带的随身技能（「烟雾弹 ×1」，给 detail 与日志）
var belts_given: Array[String] = []
var items_lost: Array[String] = []
## MAP03-E：从棋盘掉到地上的（还在，能捡回来）
var items_dropped: Array[String] = []
## 这次从池里发的：奖励 key → 道具 id（[Say] 的 `{reward_name}` 用）
var reward_names: Dictionary = {}
var restored: int = 0
## 372：这一次加的经验值（[GainXp]）
var xp_gained: int = 0
var spent: int = 0
var money: int = 0
## EVENT-MORE-02：声望真的动了多少，`{阵营 id: 加减}`
var reputation: Dictionary = {}
var buffs_granted: Array[String] = []
var buffs_removed: Array[String] = []
@warning_ignore("shadowed_global_identifier")
var log: Array[String] = []


func depth_at(n: MapNode) -> int:
	return int(erosion_depth.call(n)) if erosion_depth.is_valid() and n != null else -1


## 棋盘 / 地上某道具有几件（id 为空 = 任何道具；tag 给了就只算带这个标签的）。[param where]：0 棋盘、1 地上、2 两处。
## [param takeable_only]：只算事件拿得走的（[method takeable]）—— 「有」和「失去」得是同一批，不然条件过了却扣不掉、奖励照发
## 312：[param family] = 原件 [param id] 的赐福版也算（教学认原件家族，方案 §5；别处照旧精确）
## MAP03-E：[param all_tags] 非空时这些标签都得带（「自然」+「素材」= 自然材料）
func count_item(id: StringName, where: int = 2, tag: StringName = &"", takeable_only: bool = false, family: bool = false, all_tags: Array = []) -> int:
	var n := 0
	for c in containers(where):
		for inst in (c as ItemContainer).items():
			var def := (inst as ItemInstance).def
			if (id == &"" or def.id == id or (family and FusionResolve.base_of(def) == id)) and (tag == &"" or def.tags.has(tag)) and (not takeable_only or takeable(inst)) and has_tags(def, all_tags):
				n += preload("res://core/run/scavenger_bundle.gd").units(inst)     # CHK-1225-150：一捆几件算几件
	return n


## MAP03-E：[param all_tags] 里的标签这件全带（空 = 不限）。材质也算（MAP05-F：「素材」+「木」= 木材料，[method ItemDef.has_tag]）
static func has_tags(def: ItemDef, all_tags: Array) -> bool:
	for t in all_tags:
		if not def.has_tag(StringName(t)):
			return false
	return true


## 事件方案 2026-11-11 §2.6：事件能不能把这件拿走 —— 玩家锁定的（230：锁住的不献祭）、独一的（281）不拿，包默认不拿（包没了里面全散）
static func takeable(inst: ItemInstance, include_bags: bool = false) -> bool:
	return inst != null and not inst.is_locked_by_player() and not inst.def.has_tag(&"unique") and (include_bags or not inst.def.is_bag) and not P07ExpeditionBags.is_loan(inst) \
		and not LoanCase.is_loan(inst)     # P07-L1-19：借包本体事件拿不走；NOTE-02：借来的货捆、箱子也不


func containers(where: int) -> Array:
	var out: Array = []
	if where != 1 and board != null:
		out.append(board)
	if where != 0 and storage != null:
		out.append(storage)
	return out


## 只带非空项的账，给 `event_resolved` 的 detail
func detail() -> Dictionary:
	var d := {}
	if not items_given.is_empty():
		var ids: Array = []
		for id in items_given:
			ids.append(String(id))
		d["items"] = ids
	if not trip_items.is_empty():
		d["trip_items"] = trip_items.map(func(id: StringName) -> String: return String(id))
	if not belts_given.is_empty():
		d["belt"] = belts_given.duplicate()
	if not items_lost.is_empty():
		d["items_lost"] = items_lost.duplicate()
	if not items_dropped.is_empty():
		d["items_dropped"] = items_dropped.duplicate()
	if restored != 0:
		d["restored"] = restored
	if xp_gained != 0:
		d["xp"] = xp_gained
	if spent != 0:
		d["spent"] = spent
	if money != 0:
		d["money"] = money
	if not reputation.is_empty():
		d["rep"] = reputation.duplicate()
	if not buffs_granted.is_empty():
		d["buffs"] = buffs_granted.duplicate()
	if not buffs_removed.is_empty():
		d["buffs_removed"] = buffs_removed.duplicate()
	if wait_actions > 0:
		d["waited"] = wait_actions
	if owed_actions > 0:
		d["owed"] = owed_actions
	if new_type != &"":
		d["type_changed"] = String(new_type)
	if teleport_to >= 0:
		d["teleported"] = teleport_to
	if not log.is_empty():
		d["log"] = log.duplicate()
	return d

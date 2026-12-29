## 一个战斗单位在战场上的完整状态（架构文档 4.5）。
##
## [b]运行时属性 = 编译快照 + 活跃 buff。[/b]
## [member base] 来自 [BattleCompiler]，全程不可变；buff 在其之上叠加。
## 参战属性在进入战斗时只读取一次 —— 战斗中改动背包不影响本场战斗，
## 而且战斗期间背包 UI 本就禁用（4.1），玩家碰不到。
class_name CombatantRuntime
extends RefCounted

var side: int = 0
## 编译产物，全程不可变
var base: StatSet = null
var buffs: Array[BuffInstance] = []
var resources: ResourcePool = null
var rules: Array[RuleRuntime] = []
## MOD-453：本方已登记过的规则条数（只增不减），用作次序键里的登记序号
var _order_seq: int = 0

## uid -> 该物品的编译期属性（不可变）。
## **必须按物品保留粒度** —— 「磨刀石只给旁边那把武器加伤害」是这个品类的核心，
## 全部并成单位级属性表会把它抹平。
var item_base: Dictionary = {}

## uid -> 与它连结的物品 uid 列表（增益／受益格）。[OnItemFired] 的 LINKED 来源查它。
var item_links: Dictionary = {}
## FLASK-01：瓶罐 uid → 它指着的 uid（[member CompiledItem.above]）
var item_above: Dictionary = {}
## 132：uid → 道具标签（`on_item_fired.source_tags`）
var item_tags: Dictionary = {}
## RIDGE-BOSS-03：uid → 道具 id（喊山的人认「同名」的武器）
var item_defs: Dictionary = {}
## 175：uid → 这把法杖顺时针装着的晶石（[member CompiledItem.loaded]），[FireLoaded] 按轮次取
var item_loaded: Dictionary = {}
## 273：uid → 威力系数（定点，[member CompiledItem.power_mult]；只记不是 1 的）
var item_power: Dictionary = {}
## P04-4（Q66/67）：驱动 uid → 被调用 uid（[member CompiledItem.calls]）
var item_calls: Dictionary = {}
## WEAPON-01：uid → 命中后推动谁（[member CompiledItem.push]）；有没有「对手出手就缩短冷却」的武器
var item_push: Dictionary = {}
## MINE-BOSS-03：uid → 开战头几秒急速加几成（[member CompiledItem.early]）
var item_early: Dictionary[int, int] = {}
## STAGGER-01：uid → 第一次往后挪多少（[member CompiledItem.late]）
var item_late: Dictionary = {}
var hurries := false
## FUSE-01：身上有没有「自己命中就缩短冷却」的规则（[member CooldownCadence.hurry_on_hit]）
var hurries_self := false
## 独立伤害增幅器（[member CombatantSpec.amps]，场上还可以再加）；「只用一次」用掉的：[编号, uid] → true
var amps: Array[DamageAmp] = []
var amps_used: Dictionary = {}
## 角色专属的战斗部分这一场的一份（[member CombatantSpec.role]）；没有 = null
var role: RoleBattle = null
## 星轨这一场的一份；没有 = null
var stars: StarLines = null
## 被当弹药打出去的实物 uid，按打出的先后
var fired: Array[int] = []
## GARDENER-02、GARDENER-03：第一次耗耐力的武器出手少耗百分之几，用过一次就清零
var first_cost_pct := 0
var breakers: Dictionary = {}     # UNIQUE-01（[member CombatantSpec.breakers]）
var shuttle: Dictionary = {}     # BAG-PACK-03（[member CombatantSpec.shuttle]）
## 轮转架，一只一份（[member CombatantSpec.racks]）
var racks: Array[RotaryRack] = []
## P04-4：停掉自主的件（被调用物）uid → true（[method BattleContext.schedule_rule] 不排它的自发型规则）
var stopped_uids: Dictionary = {}
## 247：装载格上站着还在供给的东西的件（uid → true；[member CombatantSpec.loads] 的宿主）—— [member AbilityRule.free_when_loaded] 查它
var loaded_holders: Dictionary = {}
## 279：uid → 这件攒着的「下一下 +N」（定点，[PrimeNextHit] 写、[DealDamage] 出手时取走；不叠，取较大的）
var item_primed: Dictionary = {}
## ARROW-01：这一方的武器上次被钩绳箭推迟的时刻（uid → 定点）
var hooked_at: Dictionary = {}
## INSTR-01：上次被手铃推迟的时刻（uid → 定点）；带着的乐器（uid → 名字）；刚响过的（[Instruments]）
var rung_at: Dictionary = {}
var instruments: Dictionary = {}
var rings: Array = []
## ARROW-01：这一场已经掷过「收回来」的箭（uid → true）
var arrow_rolled: Dictionary = {}

## 标准轴（4.3，103 4e）：axis → [内容层, 系统层]，带符号；结算在 [method _rebuild] 末尾
var axes: Dictionary = {}

## 153（作者定）：格挡层 —— 每面盾一层（值 = 那面盾编译后的格挡），敌人基线的格挡算一层「天生」（uid 0）。
## **只有最高的一层生效**，其余保留（最高那层没了就轮到次高）；格挡轴（加固 / 破绽）加在生效层之上。
## `{uid: int, id: StringName（道具 def id，天生是 &"innate"）, value: int（定点）}`，按值从高到低
var block_layers: Array[Dictionary] = []
## 411【庇护】：每件带庇护的道具一层、效果给的（锻造词条）一层，只取最高（[method aegis_value]）
var aegis_layers: Array[Dictionary] = []
## 逆摆监工正摆固定减伤（整点生命），零表示未启用。
var pendulum_cut: int = 0
var pendulum_window: int = -1
## 校时台：本场开场先反摆（只在 [member pendulum_cut] 有效时生效）。
var pendulum_reverse: bool = false
## Q115：大钟蒸汽阀的本场施加计次与暂存状态；非大钟或无可计数阀为空。
var mirror: MagusMirror
## MAP04-C：菌床母体的复苏；巨像开战称包的档数（-1 = 不是巨像）
var revive: MotherRevive
var colossus_load: int = -1
## MAP05-D：白角鹿王的角卡住；霜冠的冷风
var elk: ElkAntler
var frost: FrostCrown
## MAP06-D：合抱老树的枝条、挨缠的是哪把（uid；0 = 没得缠）；驮蜂巢的熊的蜂
var snare: BranchSnare = null
var snare_target := 0
var hive: HiveSwarm = null
var clock_vent: ClockVent = null
## MAP03-C：落雷；这一方不会落雷、也没有金属物品 = 空
var thunder: ThunderFall = null
## 被停住的道具：uid → 停到几时（[ItemHold]）
var held: Dictionary = {}
## FORD-BOSS-03：掉下去、这一场再也不动的几件（uid → true，[IceFall]）；它们挂在邻居身上的规则也停
var fallen: Dictionary = {}
## HUNTER-02：自带的一手本事（没有 = null）
var trick: FoeTrick = null
## MAP07-D：急速被压低的道具：uid → 百分之几（[TideRise] 泡在水里的武器）
var slowed: Dictionary = {}
## HULK-BOSS-03：耐力消耗被减掉的道具：uid → 百分之几（[HullChoir] 泡在水里的）
var eased: Dictionary = {}
## RIDGE-BOSS-02：会俯冲的一方；挨抓的一方抓哪件的差额、这会儿不在的那件（uid；0 = 都在）和几时回来
var snatcher: FeatherSnatch = null
var snatch_plan: Dictionary = {}
## RUINS-BOSS-03：被登记的道具 uid → 效果少百分之几（[method dull]）；登记之后给别人的加成少多少
var dulled: Dictionary = {}
var catalog_plan: Array[Dictionary] = []
## TERRAIN-01：脚下的地形；[member terrain_beats] = 地板转了几次、厚苔回了几口
var terrain: Dictionary = {}
var terrain_beats := 0
var away_uid := 0
var away_until := 0
## THROW-01：扔出去还没回来的；没带会扔的 = 空
var throws: Throws = null
## ELITE-01：司拍的拍子、拉车人的矿车；没有 = 空
var beat: BeatClash = null
var carts: OreCarts = null
## Q115：待补回预留护甲、到期时刻与是否已结算。
var guardian_reserve: int = 0
var guardian_reserve_due: int = -1
var guardian_reserve_paid: bool = false
## P07-L1-20：[member CombatantSpec.block_rule]（空 = 原规则，只取最高一层）
var block_rule: Callable = Callable()
## 210：免疫的状态 id（[member CombatantSpec.immune_buffs]）
var immune_buffs: Array[StringName] = []
## AILMENT-01：只吃一半的状态 id（[member CombatantSpec.halved_buffs]），和各自攒着的那半层（状态 id → 0 / 1）
var halved_buffs: Array[StringName] = []
var _half_left: Dictionary = {}
## 355：灰灯食堂水果的每秒回血（定点）：固定值、按生命上限的比例（0.01 = 1%）。不进属性表，[method settle_regen] 直接加
var meal_regen_hp: int = 0
var meal_regen_hp_pct: int = 0
## 281：只受这一种伤害（[member CombatantSpec.only_damage_type]）
var only_damage_type: StringName = &""
## 426：元素之躯（[member CombatantSpec.element_body]）；另外两种元素的倍率（定点）
var element_body: StringName = &""
var element_body_factor: int = StatMath.ONE
## P07-L1-07（安德烈乌斯【藏身】）：对方第一次直接命中、过完格挡与护甲后仍要扣的生命，最多抵消这么多（定点）；
## 抵消一次就清零（抵得比它少也清），全挡、持续伤害不碰它。开战规则设，0 = 没有
var hit_ward: int = 0

var _merged: StatSet = null
var _merged_items: Dictionary = {}
var _dirty: bool = true

## 对 BattleContext 的弱引用。
##
## 必须是弱引用：ctx 持有 sides，若 sides 上的信号回调又强持 ctx，
## 就成了引用环，RefCounted 永远不释放（表现为退出时 "resources still in use"）。
var _ctx_ref: WeakRef = null


static func from_spec(spec: CombatantSpec, p_side: int) -> CombatantRuntime:
	var rt := CombatantRuntime.new()
	rt.side = p_side
	rt.base = spec.baseline.clone() if spec.baseline != null else StatSet.new()
	rt.resources = ResourcePool.new()
	rt.amps = spec.amps.duplicate()
	rt.amps.append_array(RuleBreakers.amps(spec.breakers))     # UNIQUE-01 逆秤
	rt.amps.append_array(Outfits.amps(spec.breakers))     # SET-01
	rt.first_cost_pct = spec.first_cost_pct
	rt.breakers = spec.breakers.duplicate(true)
	rt.shuttle = spec.shuttle.duplicate()
	rt.racks = RotaryRack.open(spec.racks)

	# 把各物品的属性并成一份单位级属性表。
	# 物品级的乘区已在编译期结算完毕，这里只汇总终值，不再二次相乘。
	for holder in spec.loads.values():
		rt.loaded_holders[int(holder)] = true
	for item in spec.items:
		var it := item as CompiledItem
		rt.item_base[it.source_uid] = it.stats
		if not it.linked_uids.is_empty():
			rt.item_links[it.source_uid] = it.linked_uids
		if not it.above.is_empty():
			rt.item_above[it.source_uid] = it.above
		if not it.tags.is_empty():
			rt.item_tags[it.source_uid] = it.tags
			rt.item_defs[it.source_uid] = it.def_id
			if it.tags.has(Instruments.TAG):
				rt.instruments[it.source_uid] = it.def_id
		if not it.loaded.is_empty():
			rt.item_loaded[it.source_uid] = it.loaded
		if it.power_mult != StatMath.ONE:
			rt.item_power[it.source_uid] = it.power_mult     # 273
		if it.calls != 0:
			rt.item_calls[it.source_uid] = it.calls     # P04-4
		if it.stopped:
			rt.stopped_uids[it.source_uid] = true
		if not it.push.is_empty():
			rt.item_push[it.source_uid] = it.push
		if it.early > 0:
			rt.item_early[it.source_uid] = it.early
		if it.late > 0:
			rt.item_late[it.source_uid] = it.late
		for r in it.rules:
			var cd := r.cadence as CooldownCadence if r != null else null
			rt.hurries = rt.hurries or (cd != null and cd.hurry_on_foe > 0.0)
			rt.hurries_self = rt.hurries_self or (cd != null and cd.hurry_on_hit > 0.0)
		var blk := it.stats.total_of(BattleStats.BLOCK)
		if blk > 0:
			rt.block_layers.append({"uid": it.source_uid, "id": it.def_id, "value": blk, "ranged": it.stats.total_of(BattleStats.BLOCK_RANGED)})
		var aeg := it.stats.total_of(BattleStats.AEGIS)
		if aeg > 0:
			rt.aegis_layers.append({"uid": it.source_uid, "id": it.def_id, "value": aeg})
		for key in it.stats.keys():
			if key == BattleStats.BLOCK or key == BattleStats.AEGIS or key == BattleStats.BLOCK_RANGED:
				continue     # 153：格挡不跨件相加，每面盾是一层；411 庇护同理
			# **乘法单位元类属性不能跨物品累加。** haste 每件都是 1.0，
			# 逐件相加会得出「N 件物品 = N 倍速度」；而且单位级 haste 的含义是
			# 「不属于任何物品的规则（套装、buff）用什么速率」，本就该是 1.0 起。
			if BattleStats.default_base(key) != 0 or BattleStats.ITEM_ONLY.has(key):
				continue     # 175：轮读的两项只属于那把法杖
			rt.base.ensure(key).base += it.stats.total_of(key)
	# MOD-628：编译结果已含基线修饰和物品，换成只有基值的新项，克隆来的加算 / 乘算不再算第二次
	rt.base.erase(BattleStats.MAX_HP)
	rt.base.ensure(BattleStats.MAX_HP).base = spec.max_hp
	# 153：基线的格挡（敌人天生的）也是一层，和盾一起取最高；单位表里不再留这一项
	var innate := rt.base.total_of(BattleStats.BLOCK)
	if innate > 0:
		rt.block_layers.append({"uid": 0, "id": &"innate", "value": innate})
	rt.base.erase(BattleStats.BLOCK)
	rt.block_layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"])))
	rt.block_rule = spec.block_rule     # P07-L1-20
	rt.undying_sec = StatMath.from_float(spec.undying_sec)     # 093：蛮神 4 级
	rt.taken_pct = spec.taken_pct     # 395
	rt.taken_by_type = spec.taken_by_type.duplicate()     # RAIN-SNOW-02
	rt.pendulum_cut = spec.pendulum_cut
	rt.pendulum_reverse = spec.pendulum_reverse
	if spec.magus_mirror:
		rt.mirror = MagusMirror.new()
		rt.mirror.short_first = spec.magus_short
	rt.clock_vent = ClockVent.from_spec(spec)
	if spec.mother_revive:
		rt.revive = MotherRevive.attach(rt)
	if spec.colossus:
		rt.colossus_load = spec.colossus_load
	rt.thunder = ThunderFall.from_spec(spec)
	if spec.elk_antler >= 0:
		rt.elk = ElkAntler.attach(spec.elk_antler)
	if spec.frost_crown:
		rt.frost = FrostCrown.attach(rt)
	if spec.snares:
		rt.snare = BranchSnare.new()
	rt.snare_target = spec.snare_target
	rt.hive = HiveSwarm.from_spec(spec)
	if spec.beat:
		rt.beat = BeatClash.new()
	rt.carts = OreCarts.from_spec(spec)
	if spec.snatcher:
		rt.snatcher = FeatherSnatch.new()
	rt.snatch_plan = spec.snatch_plan
	if spec.throws != null:
		rt.throws = Throws.attach(rt, spec.throws)
	rt.catalog_plan = spec.catalog_plan
	rt.terrain = spec.terrain
	rt.trick = FoeTrick.from_spec(spec, p_side)
	rt.guardian_reserve = spec.guardian_reserve
	rt.guardian_reserve_due = spec.guardian_reserve_due
	rt.immune_buffs = spec.immune_buffs.duplicate()     # 210
	rt.halved_buffs = spec.halved_buffs.duplicate()     # AILMENT-01
	rt.meal_regen_hp = StatMath.from_float(spec.meal_regen_hp)     # 355：水果的每秒回血（独立一项）
	rt.meal_regen_hp_pct = StatMath.from_float(spec.meal_regen_hp_pct / 100.0)
	rt.only_damage_type = spec.only_damage_type     # 281
	rt.element_body = spec.element_body     # 426
	rt.element_body_factor = StatMath.from_float(spec.element_body_taken)
	# 105：编译期带来的轴层数种进**系统层**（103 第 6 条：常驻加成不是 buff、不走净化）
	for axis in spec.axes:
		rt.shift_axis(axis, int(spec.axes[axis]), true)

	var closing: Array[RuleRuntime] = []     # GEAR-02：[member OnBattleStart.last] 的，等套装和一局级的都登记完再排
	for item in spec.items:
		var it2 := item as CompiledItem
		var givers := {}     # 第几条规则是哪件邻居给的
		for a in it2.attached:
			if a.has("from"):
				givers[int(a["rule_index"])] = int(a["from"])
		for i in it2.rules.size():
			var one := RuleRuntime.create(it2.rules[i], it2.source_uid, null, p_side)
			one.giver = int(givers.get(i, 0))
			if one.rule != null and one.rule.trigger is OnBattleStart and (one.rule.trigger as OnBattleStart).last:
				closing.append(one)
				continue
			rt._register(one)
	# 套装规则不属于任何物品，来源 uid 为 0
	for rule in spec.set_rules:
		rt._register(RuleRuntime.create(rule, 0, null, p_side))
	for late in closing:
		rt._register(late)

	if rt.throws != null:
		rt.throws.add_sleepers(rt)
	rt._rebuild()
	rt._apply_guardian_reserve_opening()
	if spec.role != null:
		rt.role = spec.role.fresh()
		rt.role.started(rt)
	if spec.stars != null:
		rt.stars = spec.stars.fresh()
	return rt


#region 属性
## 按 4.3 公式把 base 与所有 buff 的 mods 合并后的终值。
func stat(key: StringName, fallback: int = 0) -> int:
	if _dirty:
		_rebuild()
	return _merged.total_of(key, fallback)


func stat_int(key: StringName, fallback: int = 0) -> int:
	return StatMath.to_int(stat(key, fallback))


## buff 增减后必须调用。整表重算而非按键脏标记 ——
## 物品数量在几十这个量级，重算一次远比维护细粒度依赖便宜。
func mark_dirty() -> void:
	_dirty = true


## 某件物品的属性终值 = 它自己的编译期属性 + 单位级 buff。
##
## 与 [method stat] 的区别：伤害、冷却、消耗这类**属于单件物品**的属性走这里；
## 生命上限、护甲这类**属于整个单位**的走 [method stat]。
func item_stat(uid: int, key: StringName, fallback: int = 0) -> int:
	if _dirty:
		_rebuild()
	var merged: StatSet = _merged_items.get(uid, null)
	if merged == null:
		return stat(key, fallback)
	return merged.total_of(key, fallback)


## 256：写死在规则上的耐力消耗（[ResourceCost] 没有 amount_stat）的因子（定点）—— 这件的 `stamina_cost` 乘算（操练、军功牌、buff）
## × 灵巧 / 笨拙轴。按属性取的那种已经在 [method item_stat] 里算过，不走这里
func item_cost_factor(uid: int) -> int:
	if _dirty:
		_rebuild()
	var merged: StatSet = _merged_items.get(uid, _merged)
	var f := merged.percent_factor(BattleStats.STAMINA_COST)
	var stacks := axis_total(StatAxes.STAMINA_COST)
	return StatMath.mul(f, StatAxes.factor(StatAxes.STAMINA_COST, stacks)) if stacks != 0 else f


func item_stat_int(uid: int, key: StringName, fallback: int = 0) -> int:
	return StatMath.to_int(item_stat(uid, key, fallback))


func _rebuild() -> void:
	_dirty = false
	_merged = base.clone()
	_merged_items = {}
	for uid in item_base:
		_merged_items[uid] = (item_base[uid] as StatSet).clone()
	for buff in buffs:
		for mod in buff.def.mods:
			if not buff.def.weapons_only:
				(mod as StatModifier).apply_to(_merged, buff.stacks)
			for uid in _merged_items:
				if buff.def.weapons_only and not SkillMomentum.is_weapon(self, uid):
					continue     # TRINKET-01
				(mod as StatModifier).apply_to(_merged_items[uid], buff.stacks)
	for uid: int in slowed:
		if _merged_items.has(uid):
			StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, -float(slowed[uid])).apply_to(_merged_items[uid])
	if not block_layers.is_empty():     # 153：生效的那层（最高），轴的修正在 _apply_axes 里加上去
		_merged.ensure(BattleStats.BLOCK).base = block_effective_layer()
	_apply_axes()
	_sync_resource_maxes()


## GEAR-01：[param uid] 那面盾自己的格挡加 [param value]（定点），重新排一次最高。没有这面盾 = 不动，返回 false
func raise_item_block(uid: int, value: int) -> bool:
	for layer in block_layers:
		if int(layer["uid"]) == uid and uid > 0:
			layer["value"] = int(layer["value"]) + value
			_sort_blocks()
			mark_dirty()
			return true
	return false


func _sort_blocks() -> void:
	block_layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"])))


## 作者 11-26 17:03：不是盾给的格挡来源（技巧之神【以攻待守】）也是一层，和盾一起取最高。[param value]（定点）≤ 0 = 拿掉。变了才重排、标脏
func set_block_layer(id: StringName, value: int) -> void:
	var at := -1
	for i in block_layers.size():
		if block_layers[i]["id"] == id and int(block_layers[i]["uid"]) < 0:
			at = i
			break
	if value <= 0:
		if at < 0:
			return
		block_layers.remove_at(at)
	elif at >= 0:
		if int(block_layers[at]["value"]) == value:
			return
		block_layers[at]["value"] = value
	else:
		block_layers.append({"uid": -1, "id": id, "value": value})
	block_layers.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"])))
	mark_dirty()


## 411：效果给的一层【庇护】（[GrantAegis]），按 [param id] 记、固定值不叠层；[param value]（定点）≤ 0 = 拿掉
func set_aegis_layer(id: StringName, value: int) -> void:
	for i in aegis_layers.size():
		if aegis_layers[i]["id"] == id and int(aegis_layers[i]["uid"]) < 0:
			if value <= 0:
				aegis_layers.remove_at(i)
			else:
				aegis_layers[i]["value"] = value
			return
	if value > 0:
		aegis_layers.append({"uid": -1, "id": id, "value": value})


## 411：生效的【庇护】（最高的一层；没有 = 0）
func aegis_value() -> int:
	var best := 0
	for l in aegis_layers:
		best = maxi(best, int(l["value"]))
	return best


## 153：生效的那层格挡（最高；没有层 = 0）。P07-L1-20：挂了 [member block_rule] 的单位按它取（马库斯协防：盾组与独立来源取高）
func block_effective_layer() -> int:
	if block_rule.is_valid():
		return maxi(0, int(block_pick().get("value", 0)))
	return maxi(0, int(block_layers[0]["value"])) if not block_layers.is_empty() else 0


## ARMOR-01：挨远程武器这一下时怎么挡 —— 每面盾先加上自己的「对远程」再照常排，返回 {extra: 生效的格挡比平时多几点（定点）, uid: 挡的是哪面}。
## 没有一面盾写了「对远程」= 空表，照平时算
func block_vs_ranged() -> Dictionary:
	if not block_layers.any(func(l: Dictionary) -> bool: return int(l.get("ranged", 0)) != 0):
		return {}
	var usual := block_layers
	var before := block_effective_layer()
	var raised: Array[Dictionary] = []
	for l in usual:
		var one := l.duplicate()
		one["value"] = int(l["value"]) + int(l.get("ranged", 0))
		raised.append(one)
	raised.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["value"]) > int(b["value"]) or (int(a["value"]) == int(b["value"]) and int(a["uid"]) < int(b["uid"])))
	block_layers = raised
	var out := {"extra": block_effective_layer() - before, "uid": int(raised[0]["uid"])}
	block_layers = usual
	return out


## Q115：开战前直接从当前护甲扣出预留部分；此时尚未绑定 BattleContext，不产生受伤、破甲或治疗触发。
func _apply_guardian_reserve_opening() -> void:
	if guardian_reserve <= 0:
		return
	var key: StringName = BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
	if key == &"" or not resources.has(key):
		return
	var current: int = resources.current(key)
	var amount: int = mini(guardian_reserve, current)
	if amount > 0:
		resources.change(key, -amount, GuardianReserve.OPEN_REASON)


## Q115：下一次要结算预留补甲的时刻；未启用、已结算或已死亡返回 -1。
func next_guardian_reserve() -> int:
	if guardian_reserve <= 0 or guardian_reserve_paid or dead or guardian_reserve_due < 0:
		return -1
	return guardian_reserve_due


## Q115：到期一次补回预留量，按当时上限截断、溢出作废；实际变动走资源事实。
func settle_guardian_reserve(ctx: BattleContext = null) -> int:
	if guardian_reserve <= 0 or guardian_reserve_paid:
		return 0
	if ctx != null and ctx.now < guardian_reserve_due:
		return 0
	guardian_reserve_paid = true
	if dead or not is_alive():
		return 0
	var key: StringName = BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
	if key == &"" or not resources.has(key):
		return 0
	var room: int = maxi(0, resources.maximum(key) - resources.current(key))
	var amount: int = mini(guardian_reserve, room)
	if amount <= 0:
		return 0
	return resources.change(key, amount, GuardianReserve.SETTLE_REASON)


## P07-L1-20：这一刻实际生效的格挡来源编号（盾组胜出 = 主盾；0 天生；−1 临时；没有层 = −999）。一次受击只记这一个
func block_uid() -> int:
	if block_rule.is_valid():
		return int(block_pick().get("uid", -999))
	return int(block_layers[0]["uid"]) if not block_layers.is_empty() else -999


## P07-L1-20：[member block_rule] 这一刻的完整结果（主盾、副盾折算、其他来源、胜出）；没挂规则 = 空
func block_pick() -> Dictionary:
	return block_rule.call(self) if block_rule.is_valid() else {}


#region 标准轴
## 内容层 / 系统层 / 合计层数
func axis_stacks(axis: StringName) -> int:
	return int((axes.get(axis, [0, 0]) as Array)[0])


func axis_system(axis: StringName) -> int:
	return int((axes.get(axis, [0, 0]) as Array)[1])


## 152：身上的 buff 带的层数（每层带几层 × buff 层数，[member BuffDef.axes]）—— 跟着 buff 走，不记在 [member axes] 里
func axis_carried(axis: StringName) -> int:
	var n := 0
	for b in buffs:
		if not b.def.axes.is_empty():
			n += b.def.axis_stacks_per(axis) * b.stacks
	return n


## 合计 = 内容层 + 系统层 + buff 带的
func axis_total(axis: StringName) -> int:
	return axis_stacks(axis) + axis_system(axis) + axis_carried(axis)


## 百分比轴的当前因子（定点）。受到伤害这条由伤害管线直接读
func axis_factor(axis: StringName) -> int:
	return StatAxes.factor(axis, axis_total(axis))


## 改一条轴。[param system] = 系统层（加时这类；净化不动它）。返回实际改了多少
func shift_axis(axis: StringName, delta: int, system: bool = false) -> int:
	if delta == 0 or not StatAxes.has(axis):
		return 0
	var pair: Array = axes.get(axis, [0, 0])
	pair[1 if system else 0] = int(pair[1 if system else 0]) + delta
	axes[axis] = pair
	mark_dirty()
	return delta


## 4.3 公式的最后一步：按轴表把因子 / 固定值落到单位与每件道具的属性终值上
func _apply_axes() -> void:
	var touched: Array = axes.keys()
	for b in buffs:     # 152：buff 带的轴不在 axes 表里，也要结算
		for a in b.def.axes:
			if a != null and not touched.has((a as BuffAxis).axis):
				touched.append((a as BuffAxis).axis)
	var regen_pct := 0
	for axis in touched:
		var total := axis_total(axis)
		if total == 0:
			continue
		var key := StatAxes.stat_of(axis)
		if axis == StatAxes.REGEN_HP_PCT:
			regen_pct = total     # 要等【生长】【衰颓】改完上限再算，不看谁先挂上
			continue
		if key == &"":
			continue
		if StatAxes.is_factor(axis):     # 105 第十节：连乘轴和百分比轴走同一条路，只是因子算法不同
			var f := StatAxes.factor(axis, total)
			_scale_final(_merged, key, f)
			for uid in _merged_items:
				_scale_final(_merged_items[uid], key, f)
		else:
			var add := StatMath.from_float(total * StatAxes.step_of(axis))
			_merged.ensure(key).add_flat(add)
			if StatAxes.on_items(axis):
				for uid in _merged_items:
					(_merged_items[uid] as StatSet).ensure(key).add_flat(add)
	if regen_pct != 0:     # 按生命上限的百分比每秒回血：折进 regen_hp 的速率（只落在单位上）
		_merged.ensure(BattleStats.REGEN_HP).add_flat(StatMath.mul(_merged.total_of(BattleStats.MAX_HP), StatMath.from_float(regen_pct * StatAxes.step_of(StatAxes.REGEN_HP_PCT) / 100.0)))


## 把一项属性的终值乘上 [param f]（定点）：差额补进固定值 —— 终值 = 原终值 × f
static func _scale_final(p_set: StatSet, key: StringName, f: int) -> void:
	if f == StatMath.ONE or (not p_set.has(key) and BattleStats.default_base(key) == 0):
		return
	var v := p_set.ensure(key)
	var before := v.total()
	v.add_flat(StatMath.mul(before, f) - before)
#endregion


## 388：战斗里直接加减的上限（日出当作、凋零、丰饶、血甲……），资源 key → 定点差额。属性重算时照样算上（不然重算一次就没了）
var max_bonus: Dictionary = {}


## 388：资源 [param res] 的上限在这一场里加 [param delta]（定点，可负），不低于 [param at_least]。上限加了当前值同量加（[method ResourcePool.set_max]）
func add_max(res: StringName, delta: int, at_least: int = 0) -> void:
	if delta == 0:
		return
	var before := resources.maximum(res) if resources.has(res) else 0
	var after := maxi(at_least, before + delta)
	max_bonus[res] = int(max_bonus.get(res, 0)) + after - before
	if not resources.has(res):
		resources.define(res, 0)
	resources.set_max(res, after)


## 资源由 max_* 属性自动派生：有 max_armor 就有 shield 资源。
func _sync_resource_maxes() -> void:
	for key in _merged.keys():
		var res := BattleStats.resource_of_max(key)
		if res == &"":
			continue
		var cap := maxi(0, _merged.total_of(key) + int(max_bonus.get(res, 0)))
		if resources.has(res):
			resources.set_max(res, cap)
		else:
			resources.define(res, cap)
#endregion


## 把所有带回复速率的资源补算到 [param now]。
##
## [b]懒结算，没有定时器。[/b] 推进器每到一个时刻调一次，
## 按「距上次结算过了多久 × 当刻速率」补上 —— 事件驱动的模拟里没有「每秒」这回事。
##
## 速率取自 regen_xxx 属性，因此**它自动吃 buff**：
## 「某某 buff 让耐力回得更快」就是一条作用于 regen_stamina 的普通 StatModifier，
## 和增伤走同一条 4.3 公式，不需要任何新机制。
##
## 速率为 0 也要结算（回 0），把起点推到现在：否则中途才开始回复时，下一次结算会从开战那一刻起补，
## 把没有回复的那段也算进去（回血从 0 补算）
func settle_regen(now: int) -> void:
	for key in resources.keys():
		var rate := stat(BattleStats.regen_of_resource(key), 0)
		if key == BattleStats.RES_HP:
			# 175：燃血 / 菌血期间回血也打折；打到 0 也要结算一下，把起点推到现在（否则到期后会把这段补回来）
			# 355：水果那份独立，不打折、不吃加成
			resources.settle_regen(key, (StatMath.mul(rate, heal_kept()) if rate > 0 else 0) + meal_hp_rate(), now)
			continue
		resources.settle_regen(key, StatMath.mul(rate, regen_kept(key)) if rate > 0 else 0, now)


## 355：水果那份每秒回血（定点）：固定值 + 生命上限 × 比例
func meal_hp_rate() -> int:
	if meal_regen_hp <= 0 and meal_regen_hp_pct <= 0:
		return 0
	return meal_regen_hp + StatMath.mul(stat(BattleStats.MAX_HP), meal_regen_hp_pct)


## 某件物品通过增益／受益格连结到的其他物品 uid
func links_of(uid: int) -> Array[int]:
	return item_links.get(uid, [] as Array[int])


## 132：某件物品的标签（没有 = 空）
func tags_of(uid: int) -> Array[StringName]:
	return item_tags.get(uid, [] as Array[StringName])


## RUINS-BOSS-03：[param uid] 给出的 [param value]（定点）登记过就少几成
func dull(uid: int, value: int) -> int:
	return StatMath.mul(value, StatMath.from_percent(100 - int(dulled[uid]))) if dulled.has(uid) else value


## 某件物品是哪种道具（不认得 = 空）
func def_id_of(uid: int) -> StringName:
	return item_defs.get(uid, &"")


## 175：某把法杖装着的晶石（顺时针；没有 = 空 → 木棍）
## 273：uid 这件的威力系数（定点；没写 = 1）
func power_of(uid: int) -> int:
	return int(item_power.get(uid, StatMath.ONE))


func loaded_of(uid: int) -> Array[Dictionary]:
	return item_loaded.get(uid, [] as Array[Dictionary])


## 279：给 [param uid] 攒「下一下 +[param amount]」（定点）。不叠：已有的更大就不动
func prime(uid: int, amount: int) -> void:
	if uid != 0 and amount > int(item_primed.get(uid, 0)):
		item_primed[uid] = amount


## 279：取走 [param uid] 攒着的加值（没有 = 0）
func take_primed(uid: int) -> int:
	var v := int(item_primed.get(uid, 0))
	item_primed.erase(uid)
	return v


## 247：[param uid] 的装载格上有没有在供给的东西（魔晶石；碎了的不算）
func is_loaded(uid: int) -> bool:
	return loaded_holders.has(uid)


#region buff
func stacks_of(buff_id: StringName) -> int:
	var b := find_buff(buff_id)
	return b.stacks if b != null else 0


func find_buff(buff_id: StringName) -> BuffInstance:
	for b in buffs:
		if b.def.id == buff_id:
			return b
	return null


## 施加 buff。已存在则叠层，否则新建。返回实际增加的层数。
##
## [b]会改变规则集[/b]（buff 可携带 rules），调用方必须随后重算事件掩码，
## 否则新规则订阅的事件可能尚未开启，那条规则会静默失效。
## 210：这个状态对我无效（机关不流血不中毒）
func is_immune(id: StringName) -> bool:
	return immune_buffs.has(id)


## AILMENT-01：要叠 [param n] 层 [param id]，减半以后真上几层。单数剩下的半层留到下一次，一层一层叠也正好是一半
func halve(id: StringName, n: int) -> int:
	if n <= 0 or not halved_buffs.has(id):
		return n
	var total := n + int(_half_left.get(id, 0))
	_half_left[id] = total % 2
	return total >> 1


## 426（作者 12-01）：元素之躯始终带着本属性的印 —— 不受这个状态影响，只在元素反应里算数（[method ReactionResolver.mark_stacks]）
func has_element_aura(element: StringName) -> bool:
	return element_body != &"" and element == element_body


func apply_buff(def: BuffDef, stacks: int = 1, now: int = 0) -> int:
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	if is_immune(def.id) or has_element_aura(def.element):     # 426: an elemental body already carries its own element, more of it never sticks
		if ctx != null and ctx.trace != null:
			_trace_buff(ctx, def.id, 0, 0, "immune")     # 210：不叠、不发事件，追踪记一笔
		return 0
	if ctx != null and not ctx.seen_buffs.has(def.id):
		ctx.seen_buffs[def.id] = def     # 103 第 6 条：上过身的都登记，回放的 buff 栏靠它认得所有 buff
	var existing := find_buff(def.id)
	var added := 0
	if existing != null:
		added = existing.add_stacks(stacks, now)
	else:
		var inst := BuffInstance.create(def, stacks, now)
		buffs.append(inst)
		added = inst.stacks
		var added_rules: Array[RuleRuntime] = []
		var all_rules: Array = def.rules.duplicate()
		if def.decay_rule() != null:
			all_rules.append(def.decay_rule())     # 175 补充四：按层计时的倒数，排在自己的规则后面
		for rule in all_rules:
			var new_rt := RuleRuntime.create(rule, 0, inst, side)
			new_rt.born = ctx.event_seq if ctx != null else 0     # 175：只听之后发出的事件
			_register(new_rt)
			added_rules.append(new_rt)
		_notify_rules_changed(added_rules)
	mark_dirty()
	if ctx != null and ctx.trace != null:
		var inst2 := find_buff(def.id)
		_trace_buff(ctx, def.id, added, inst2.stacks if inst2 != null else 0, "apply", inst2.expires_at if inst2 != null else -1)
	return added


## 117：内部日志的一条 buff 变动（叠层、移除、到期），带剩余层数与到期时刻
func _trace_buff(ctx: BattleContext, id: StringName, delta: int, stacks: int, reason: String, expires_at: int = -1) -> void:
	ctx.trace.record(ctx.now, side, BattleTrace.BUFF, {"buff": String(id), "delta": delta, "stacks": stacks,
		"reason": reason, "expires_at": expires_at})


## 移除层数，返回实际移除的层数。层数归零时整条 buff 连同其规则一并移除。
## 175 补充四：不低于保底层数（[member BuffInstance.guard]，凝毒 / 冻疮）—— 移除效果、解毒剂、转化、反应消耗都一样
func remove_buff_stacks(buff_id: StringName, count: int) -> int:
	var inst := find_buff(buff_id)
	if inst == null or count <= 0 or inst.def.system:
		return 0     # 103：系统效果（鏖战、衰竭）不可解除
	var removed := mini(count, inst.removable())
	if removed <= 0:
		return 0
	inst.stacks -= removed
	if inst.stacks <= 0:
		_drop_buff(inst)
	mark_dirty()
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	if ctx != null and ctx.trace != null:
		_trace_buff(ctx, buff_id, -removed, maxi(0, inst.stacks), "remove", inst.expires_at)
	return removed


## 175 补充四：衰减 —— 把 [param inst] 压到 [param to] 层（不低于保底；0 = 移除），发 status_unstacked（reason 默认 `decay`）。返回扣掉几层
func decay_buff(ctx: BattleContext, inst: BuffInstance, to: int, reason: String = "decay") -> int:
	if inst == null or not buffs.has(inst):
		return 0
	var target := maxi(inst.guard, maxi(0, to))
	var removed := inst.stacks - target
	if removed <= 0:
		return 0
	inst.stacks = target
	if inst.stacks <= 0:
		_drop_buff(inst)
	mark_dirty()
	if ctx != null:
		if ctx.trace != null:
			_trace_buff(ctx, inst.def.id, -removed, inst.stacks, reason, inst.expires_at)
		ctx.emit(BattleEvent.STATUS_UNSTACKED, side, {"buff": String(inst.def.id), "delta": -removed, "stacks": inst.stacks, "reason": reason})
	return removed


## 175 补充四：身上 [member BuffDef.decay_halve_on] 是 [param when] 的状态合计加几成（每层 [member BuffDef.per_stack_percent]，百分数）——
## 寒冷 `weapon_fired`：武器这一次的冷却；麻痹 `stamina_paid`：这一次的耐力消耗。读完再调 [method halve_on]
func percent_on(when: StringName) -> float:
	var pct := 0.0
	for b in buffs:
		if b.def.decay_halve_on == when:
			pct += b.stacks * b.def.per_stack_percent
	return pct


## 175 补充四：[param when] 这个时机到了：身上按它减半的状态层数减半（向下取整，不低于保底）
func halve_on(ctx: BattleContext, when: StringName) -> void:
	var hit: Array[BuffInstance] = []
	for b in buffs:
		if b.def.decay_halve_on == when:
			hit.append(b)
	for b in hit:
		@warning_ignore("integer_division")
		decay_buff(ctx, b, b.stacks / 2)


## 175 补充四：保底 —— [param def] 的保底层数加 [param n]（凝毒 / 冻疮）。身上没有就新挂一份；层数低于保底就补到保底（待定 补 4.5 A）。
## 直接挂，不经 [method ApplyStatus.give]（这是反应的结果，不再引发反应）。返回补上的层数
func guard_buff(ctx: BattleContext, def: BuffDef, n: int) -> int:
	if def == null or n <= 0 or not def.is_stackable():
		return 0
	var inst := find_buff(def.id)
	var added := 0
	if inst == null:
		added = apply_buff(def, n, ctx.now if ctx != null else 0)
		inst = find_buff(def.id)
		if inst == null:
			return 0
		inst.guard = n
	else:
		inst.guard += n
		if inst.stacks < inst.guard:
			added = inst.add_stacks(inst.guard - inst.stacks)
			mark_dirty()
	if ctx != null:     # 层数没变也发一条：回放靠 guard 键写「其中 N 层不可解除」
		var payload := {"buff": String(def.id), "delta": added, "stacks": inst.stacks, "guard": inst.guard}
		payload.merge(inst.timer_payload())     # 185 补充一
		ctx.emit(BattleEvent.STATUS_STACKED, side, payload)
	return added


## 175 补充四：受到 [param type] 伤害时合计加几成（百分数，[member BuffDef.damage_taken_by_type] × 层数；剧毒）
func taken_by_type_percent(type: StringName) -> float:
	var pct := taken_pct + float(taken_by_type.get(String(type), 0.0))     # 395：器官的「受到的伤害 +%」不分类型；RAIN-SNOW-02：天候
	for b in buffs:
		if not b.def.damage_taken_by_type.is_empty():
			pct += b.stacks * float(b.def.damage_taken_by_type.get(String(type), b.def.damage_taken_by_type.get(type, 0.0)))
	return pct


## 435：治疗被身上的状态截走（实际少回的量）时发的 effect_resolved 的 effect 名 {buff, amount}；伤害统计记成「阻止治疗」
const HEAL_CUT_EFFECT := "heal_cut"


## 175：恢复生命**唯一的入口** —— 治疗效果、反转成治疗的伤害都走这里。先按身上的 [member BuffDef.heal_cut] 截走
## （逐个 buff、按登记顺序，每个截剩下的那部分），然后补血；补完按身上的 [member BuffDef.heal_echo] 叠状态
## （175 补充一，菌血：实际回了几点就叠几层中毒，施加方是对手）。返回实际回了多少（定点）。[param reason] 照旧写进 resource_changed
## 255：[param source_tags] 是给这口治疗的道具的标签（[member BuffDef.heal_cut_tags] 按它挑截不截）
func heal(ctx: BattleContext, amount: int, reason: StringName = BattleEvent.REASON_HEAL, source_tags: Array[StringName] = []) -> int:
	if amount <= 0 or dead or borrowed_until >= 0:
		return 0
	var room := maxi(0, resources.maximum(BattleStats.RES_HP) - resources.current(BattleStats.RES_HP))
	var cuts: Array = []     # 435：[[状态 id, 截走的量], …]，伤害统计按「实际生效」记
	for b in buffs:
		if b.def.heal_cut <= 0 or amount <= 0:
			continue
		if not b.def.heal_cut_tags.is_empty() and not b.def.heal_cut_tags.any(func(t: StringName) -> bool: return source_tags.has(t)):
			continue     # 255：只截某几类道具的治疗
		var cut := mini(amount, StatMath.mul(amount, StatMath.from_percent(clampi(b.def.heal_cut, 0, 100))))
		var lost := mini(amount, room) - mini(amount - cut, room)     # 截走的部分里本来真能回上的那些（满血时截了也不算）
		if lost > 0:
			cuts.append([String(b.def.id), lost])
		amount -= cut
	if ctx != null:
		for c in cuts:
			ctx.emit(BattleEvent.EFFECT_RESOLVED, side, {"effect": HEAL_CUT_EFFECT, "uid": 0, "buff": c[0], "amount": c[1]})
	if role != null:
		amount = role.healing(self, amount)
	var actual := resources.change(BattleStats.RES_HP, amount, reason) if amount > 0 else 0
	var more := role.heal_more(self) if actual > 0 and role != null else 0     # 478
	if actual > 0:     # BREW-01
		var boost := 0
		for b in buffs:
			boost = maxi(boost, b.def.heal_boost)
		more += StatMath.mul(actual, StatMath.from_percent(boost))
	if more > 0:
		actual += resources.change(BattleStats.RES_HP, more, reason)
	if ctx != null and actual > 0 and role != null:
		role.healed(ctx, self, actual)
	if ctx != null and actual > 0:
		var echoes: Array = []     # [[状态, 层数], …] —— 先记下再施加：施加可能引发反应、改动 buffs
		for b in buffs:
			if b.def.heal_echo != &"":
				var n := floori(StatMath.to_float(actual) * b.def.heal_echo_per_point)
				var def := ReactionResolver.mark_buff(b.def.heal_echo)
				if n > 0 and def != null:
					echoes.append([def, n])
		for e in echoes:
			ApplyStatus.give(ReactionResolver.foe_context(ctx, self), self, e[0], int(e[1]))
	return actual


## 175：身上的 buff 合计截走几成治疗（定点比例，0..1）—— 每秒回血按它打折（截走的不转伤害：回血是连续的，不是一次次「恢复」）
func heal_kept() -> int:
	var kept := StatMath.ONE
	for b in buffs:
		if b.def.heal_cut > 0 and b.def.heal_cut_tags.is_empty():     # 255：只截某类道具治疗的不碰每秒回血
			kept = StatMath.mul(kept, StatMath.ONE - StatMath.from_percent(clampi(b.def.heal_cut, 0, 100)))
	return maxi(0, kept)


## 255：[param key] 这种资源的每秒回复还剩几成（定点比例，0..1）—— 身上 [member BuffDef.regen_cut] 的 buff 逐个截；
## 有 [member BuffDef.regen_cut_below] 的只在这种资源低于上限那个百分比时截
func regen_kept(key: StringName) -> int:
	var kept := StatMath.ONE
	for b in buffs:
		var cut := int(b.def.regen_cut.get(String(key), b.def.regen_cut.get(key, 0)))
		if cut <= 0:
			continue
		if b.def.regen_cut_below > 0:
			var cap := resources.maximum(key)
			if cap <= 0 or resources.current(key) * 100 >= cap * b.def.regen_cut_below:
				continue
		kept = StatMath.mul(kept, StatMath.ONE - StatMath.from_percent(clampi(cut, 0, 100)))
	return maxi(0, kept)


func _drop_buff(inst: BuffInstance) -> void:
	buffs.erase(inst)
	var before := rules.size()
	var kept: Array[RuleRuntime] = []
	for rt in rules:
		if rt.buff != inst:
			kept.append(rt)
	rules = kept
	if rules.size() != before:
		_notify_rules_changed()


## 登记一条规则并写入次序键。
##
## MOD-453：序号取本方只增不减的登记计数，不取规则表长度 —— 移除规则后表变短，
## 新规则若按表长取号，会与仍在场的规则同键，同刻先后就只看入堆历史。
func _register(rt: RuleRuntime) -> void:
	rt.order = side * RuleRuntime.SIDE_STRIDE + _order_seq
	_order_seq += 1
	rules.append(rt)


## 规则集一变就重建事件索引，并把新增的自发型规则排进时间轮。
##
## [b]放在这里而不是让调用方各自记得调。[/b] 施加 buff 时漏掉只是少触发，
## 移除 buff 时漏掉却会让已删除的规则继续被派发 —— 后者是真 bug，
## 而且「有时候某个效果还在生效」极难定位。集中在这一处就不可能漏。
##
## 被移除的规则不从堆里摘 —— 堆删任意元素代价高，改由弹出时惰性丢弃。
func _notify_rules_changed(added: Array[RuleRuntime] = [] as Array[RuleRuntime]) -> void:
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	if ctx == null:
		return
	ctx.refresh_event_index()
	for rt in added:
		ctx.schedule_rule(self, rt)


## 该规则是否仍在本单位的规则表里。时间轮弹出时用它做惰性删除。
func owns_rule(rt: RuleRuntime) -> bool:
	return rules.has(rt)


## 移除所有在 now 已到期的 buff，返回被移除的列表。
func expire_buffs(now: int) -> Array[BuffInstance]:
	var expired: Array[BuffInstance] = []
	for b in buffs:
		if b.is_expired_at(now):
			expired.append(b)
	for b in expired:
		_drop_buff(b)
	if not expired.is_empty():
		mark_dirty()
		var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
		if ctx != null and ctx.trace != null:
			for b in expired:
				_trace_buff(ctx, b.def.id, -b.stacks, 0, "expired", b.expires_at)
	return expired


## 下一个 buff 到期的时刻；没有限时 buff 则返回 -1。
## 模拟器把它排进时间轮，不需要逐帧扫描。
func next_expiry() -> int:
	var soonest := -1
	for b in buffs:
		if b.is_permanent():
			continue
		if soonest < 0 or b.expires_at < soonest:
			soonest = b.expires_at
	if undying_until >= 0 and (soonest < 0 or undying_until < soonest):
		soonest = undying_until     # 093：坚持期到期也是一个要醒来的时刻
	if borrowed_until >= 0 and (soonest < 0 or borrowed_until < soonest):
		soonest = borrowed_until
	return soonest
#endregion


## 把资源变动接到事件总线上。由 [method BattleContext.create] 调用。
func bind_context(ctx: BattleContext) -> void:
	_ctx_ref = weakref(ctx)
	if not resources.changed.is_connected(_on_resource_changed):
		resources.changed.connect(_on_resource_changed)
	if not resources.max_changed.is_connected(_on_max_changed):
		resources.max_changed.connect(_on_max_changed)


## 上限单变（当前值没动）：只给回放记一条，不发 resource_changed，资源规则（OnResourceBelow 等）与统计都不受影响
func _on_max_changed(key: StringName) -> void:
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	if ctx != null:
		ctx.emit(BattleEvent.RESOURCE_MAX, side, {"key": String(key), "current": resources.current(key), "max": resources.maximum(key)})


func _on_resource_changed(key: StringName, delta: int, reason: StringName) -> void:
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	if ctx == null:
		return
	# 带上变化【之后】的当前值与上限：回放层因此不必自己累加增量，
	# 也不会因为漏掉一次上限变动（强壮之类的 buff）而让血条的分母失真。
	# 093（蛮神 4 级）：不死期间耐力无限 —— 花掉多少立刻补回
	if undying_active() and key == BattleStats.RES_STAMINA and delta < 0:
		resources.change(key, -delta, BattleEvent.REASON_REGEN)
	ctx.emit(BattleEvent.RESOURCE_CHANGED, side, {
		"key": String(key), "delta": delta, "reason": String(reason),
		"current": resources.current(key), "max": resources.maximum(key),
	})
	if key == BattleStats.RES_HP and delta > 0 and (reason == BattleEvent.REASON_HEAL or reason == BattleEvent.REASON_REGEN):
		var foe := ctx.opponent_of(self)
		if foe != null and foe.trick != null:
			foe.trick.foe_healed(ctx, delta, reason == BattleEvent.REASON_HEAL)     # ELITE-04 掏鸟窝的
	# 103（衰竭）：生命上限掉到把当前血压成 0 也是倒下。走 mark_dead，所以蛮神的不死照常进坚持期
	if key == BattleStats.RES_HP and reason == BattleEvent.REASON_MAX_CHANGED:
		settle_death(ctx)


## 087（作者反馈：敌人倒下两次、倒下时血没归零）：**倒下是终局**。血一到 0 就记死，之后的治疗（伤药的「濒死回血」）不再把它救回来，
## 也不再发第二次 DIED。回放里看到的「倒下时血没归零」就是同一时刻先倒下、再被治回来、面板停在治疗后的数
var dead: bool = false
## 396 技巧之神【化刚为巧】：暴击照掷，但不乘暴击伤害（另打一下由 [SkillMomentum] 给）
var crit_plain: bool = false
## 蛮神【竭力】（作者 11-28）：耐力不够付这一次时，改扣等量生命（[ResourceCost]）；由 [BruteRage] 开场打开
var stamina_from_hp: bool = false
## 093（蛮神 4 级）：血归零后还能坚持几秒（定点；0 = 没有这条），只用一次；不死期间 undying_until 是到期时刻
var undying_sec: int = 0
## 395：受到的伤害另加百分之几（器官），并进 [method taken_by_type_percent]
var taken_pct: float = 0.0
## RAIN-SNOW-02：受到的某种伤害另加百分之几（天候），也并进去
var taken_by_type: Dictionary = {}
var undying_until: int = -1
var undying_used: bool = false
## UNIQUE-02【借命灯】：借来的时间到几时（定点；-1 = 没在借）
var borrowed_until: int = -1


func is_alive() -> bool:
	return not dead and (resources.current(BattleStats.RES_HP) > 0 or holding_on())


func undying_active() -> bool:
	return undying_until >= 0 and not dead


## 血是 0 但还没倒：蛮神的坚持期，或【借命灯】借来的那几秒
func holding_on() -> bool:
	return undying_active() or (borrowed_until >= 0 and not dead)


## 血到 0 时由伤害管线 / 资源效果调：第一次返回 true（该发 DIED），之后 false。
## 093：有「不死」且还没用过 → 不死、不发 DIED，进入坚持期（发 EFFECT_RESOLVED undying 给回放看），到期由 [method settle_undying] 判
func mark_dead() -> bool:
	if dead:
		return false
	if holding_on():
		return false     # 坚持期里血再归零：还没到时候
	if role != null and role.saves(_ctx_ref.get_ref() if _ctx_ref != null else null, self):
		return false
	if undying_sec > 0 and not undying_used:
		undying_used = true
		var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
		var now := ctx.now if ctx != null else 0
		undying_until = now + undying_sec
		if ctx != null:
			ctx.emit(BattleEvent.EFFECT_RESOLVED, side, {"effect": "undying", "uid": 0, "until": undying_until, "seconds": StatMath.to_float(undying_sec)})
		return false
	if _last_chance():
		return false
	dead = true
	return true


## 角色和神明的保命都用完了，最后靠道具：先【最后一页】，再【借命灯】
func _last_chance() -> bool:
	var ctx: BattleContext = _ctx_ref.get_ref() if _ctx_ref != null else null
	return Cursed.save(self, ctx) or RuleBreakers.borrow(self, ctx)


## 血到 0 就倒下并发 DIED（087：倒下是终局）。伤害管线、以血为代价的资源效果、上限变动三处都走这里，
## 判定点只有这一个；返回这次是不是真倒下了（不死的坚持期里是 false）
func settle_death(ctx: BattleContext) -> bool:
	if resources.current(BattleStats.RES_HP) > 0 or not mark_dead():
		return false
	ctx.emit(BattleEvent.DIED, side, {})
	return true


## 093：坚持期到了没。到了：血还是 0 就真死（返回 true，该发 DIED）；被治回来了就活着继续
func settle_undying(now: int) -> bool:
	if borrowed_until >= 0 and now >= borrowed_until:
		borrowed_until = -1     # 借来的时间到了，还没赢
		dead = true
		return true
	if undying_until < 0 or now < undying_until:
		return false
	undying_until = -1
	if resources.current(BattleStats.RES_HP) > 0 or _last_chance():
		return false
	dead = true
	return true


func snapshot() -> Dictionary:
	var buff_snap := {}
	for b in buffs:
		buff_snap[String(b.def.id)] = b.stacks
	var axis_snap := {}
	for a in axes:
		if axis_total(a) != 0 or axis_system(a) != 0:
			axis_snap[String(a)] = [axis_stacks(a), axis_system(a)]
	var layers: Array = []
	for l in block_layers:
		layers.append({"uid": int(l["uid"]), "id": String(l["id"]), "value": int(l["value"])})
	var out := {"side": side, "resources": resources.snapshot(), "buffs": buff_snap, "axes": axis_snap}
	if not layers.is_empty():
		out["block_layers"] = layers     # 153
		if block_rule.is_valid():
			out["block_pick"] = block_pick()     # P07-L1-20：回放与面板画主盾、副盾折算、胜出
	return out

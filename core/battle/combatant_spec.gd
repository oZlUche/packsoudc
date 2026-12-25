## 一个战斗单位的完整编译结果。[BattleSim] 只吃它，不碰背包。
class_name CombatantSpec
extends RefCounted

var magus_mirror := false
## MAP04-C：菌床母体的复苏（[MotherRevive]）
var mother_revive := false
## MAP04-C：秤砣巨像（[ColossusWeigh]）；[member colossus_load] = 开战称包时的超重档（0..2），-1 = 还没称
var colossus := false
var colossus_load: int = -1
## MAP05-D：白角鹿王顶角的编号（[ElkAntler]；-1 = 没有）；霜冠的冷风（[FrostCrown]）
var elk_antler: int = -1
var frost_crown := false
## MAP06-D：合抱老树会不会伸枝条（[BranchSnare]），战前敌情写会缠哪把（只给人看）；挨缠的一方缠哪把（uid；0 = 没得缠）
var snares := false
var snare_aim := ""
var snare_target: int = 0
## MAP06-D：驮蜂巢的熊，一群蜂一下多少（定点；0 = 没有蜂，[HiveSwarm]）
var hive_sting: int = 0
var magus_short := false

## MAP03-C 落雷（[ThunderFall]）：这一方落雷一下多少（定点；0 = 不会）
var thunder_damage: int = 0
## 这一方背包里最高的金属物品（uid；0 = 没有）—— 对手落雷劈的就是它
var top_metal: int = 0

## HUNTER-02 敌人自带的一手本事（[FoeTrick]）：哪一手；开战前按玩家的背包算好的数、几件东西；名字只给敌情看
var trick: StringName = &""
var trick_value := 0
var trick_uids: Array[int] = []
var trick_names: Array[String] = []
## MAP07-D 涨潮夫人：和 [member trick_uids] 一一对应，水涨到第几行碰到它（[TideRise]）
var trick_rows: Array[int] = []
## MINE-BOSS-03 提灯的监工：灯依次照哪几块（[method LampSweep.plan]）；船底的合唱：水依次淹哪几段（[method HullChoir.plan]）。每块前面是数，最后一格是 uid
var trick_blocks: Array[Array] = []

## RIDGE-BOSS-02 俯冲（[FeatherSnatch]）：这一方会不会抓东西；战前敌情写第一次抓哪件（只给人看）
var snatcher := false
var snatch_aim := ""
## 挨抓的一方：抓哪件、没有它时别的东西差多少（[method FeatherSnatch.plan]；空 = 没得抓）
var snatch_plan: Dictionary = {}
## RUINS-BOSS-03 挨登记的一方：每一次登记之后，那类东西给别的东西的加成少多少（[method BagCatalog.plan]）
var catalog_plan: Array[Dictionary] = []
## TERRAIN-01：这一方脚下的地形，[method Terrain.compile_into] 写；空 = 平地
var terrain: Dictionary = {}

## ELITE-01：司拍敲拍子（[BeatClash]）；拉车人第一车多重（定点；0 = 没有矿车，[OreCarts]）
var beat := false
var ore_cart: int = 0
## 仿剑客，和它学到的那把（空 = 没得学，用自己的长剑）—— 只给战前敌情看，打的时候照编译好的道具
var mimic := false
var mimic_of: ItemDef = null
## ELITE-02：收路钱的这一场多了几点护甲（-1 = 不是它），也只给战前敌情看
var toll := -1

var max_hp: int = 0                  ## 定点
## 093（蛮神 4 级）：生命归零后还能坚持几秒；0 = 没有。
##
## 101 第 5 刀：原来是 `flags: Dictionary` 里的一个字符串键 —— 结算规则（不是效果）留在内核，但**按带类型的字段读**：
## 拼错键名不会再默默失效。写它的是 [UndyingPerk]，读它的是 [CombatantRuntime]
var undying_sec: float = 0.0
## 395：受到的伤害另加百分之几（器官狼心的坏处），在易伤之后和按类型的易伤一起算
var taken_pct: float = 0.0
## RAIN-SNOW-02：受到的某种伤害另加百分之几（伤害类型 → 百分数），和上一条加在一起
var taken_by_type: Dictionary = {}
## 逆摆监工正摆固定减伤（整点生命），零表示未启用。
var pendulum_cut: int = 0
## 校时台：本局逆摆监工开场先反摆（默认正摆）。
var pendulum_reverse: bool = false
## Q115：大钟蒸汽阀的真实道具 uid（按编译顺序）；空 = 本场没有可计数的原规则施加。
var clock_vent_valves: Array[int] = []
## Q115：本局已排汽——蒸汽阀的灼伤逐次立即生效。
var clock_vent_vented: bool = false
## Q115：开战时从护甲资源中预留的固定点量；到期补回，至多补回这份且不超上限。
var guardian_reserve: int = 0
## 到期时刻（固定点时间）；-1 = 未启用。
var guardian_reserve_due: int = -1
## 210：免疫的状态 id —— [method CombatantRuntime.apply_buff] 直接不叠（机关不流血不中毒）
var immune_buffs: Array[StringName] = []
## AILMENT-01：只吃一半的状态 id —— [method CombatantRuntime.halve]
var halved_buffs: Array[StringName] = []
## 281：只受这一种伤害（[DamageResolver] 第 3 步之后判）；空 = 不限
var only_damage_type: StringName = &""
## 426：元素之躯 —— 这一种元素（`fire` / `ice` / `lightning`）的伤害免疫，另外两种元素的伤害乘 [member element_body_taken]
## （[DamageResolver] 第 3 步最后单独一个乘区）；空 = 没有。身体的特性，不是状态
var element_body: StringName = &""
var element_body_taken: float = 1.5
## 信仰重构 A：编译时的有效信仰（对象标签；空 = 不奉神 / 联系中断 / 魔兽）。这是这一场的信仰快照 ——
## 战后的信力结算、战记、回放都读它，不回头看此刻的背包
var faith: StringName = &""

## 355：灰灯食堂的水果 —— 战斗中每秒回血（固定值，点 / 秒；百分比，每秒回生命上限的百分之几）。
## 独立的一项：不进属性表、不吃治疗与回复的加成（也不被燃血这类打折），[CombatantRuntime] 在回复结算时直接加上
var meal_regen_hp: float = 0.0
var meal_regen_hp_pct: float = 0.0

## 105：开战时就带着的标准轴层数（4.3）：轴 → 层数。来源是编译期的单位级增益
## （祈祷攒的火焰加成、将来的局内 / 局外 / 套装 / 技能）。[CombatantRuntime] 把它种进**系统层** ——
## 这一场的常驻加成，对手的净化洗不掉
var axes: Dictionary = {}

## 角色自带的基础属性（生命上限、耐力上限…），不属于任何道具。
## 为 null 时该单位没有任何自带属性 —— 手搓的测试假人就是这样。
var baseline: StatSet = null
## 按 source_uid 升序，顺序稳定
var items: Array[CompiledItem] = []
## 独立伤害增幅器（报告 478）：角色牌、道具给的独立加成都放这里，[DamageAmp] 在伤害管线里一次读完
var amps: Array[DamageAmp] = []
## 角色专属的战斗部分（报告 478）；没有 = null
var role: RoleBattle = null
## 星轨（STAR-LINES-01）；没有一条成形 = null
var stars: StarLines = null
## GARDENER-02：第一件要耗耐力的武器头一次出手少付百分之几（葱香豆饭、【配菜】），用过就没了
var first_cost_pct := 0
## SKILL-HUNDRED-01：这一场的【百器】（战前预告、战记里的名字读它；结算走 [member set_rules]）
var hundred: HundredArms = null
## UNIQUE-01：打破规则的装备这一场管着谁（[RuleBreakers] 的键）；没带为空
var breakers: Dictionary = {}
## THROW-01：带着会扔出去的东西时，它们不在的时候别的差多少；没带为空
var throws: ThrowPlan = null
## BAG-PACK-03 穿梭匣（[ShuttleCase]）：右边的武器 uid → 左件 uid
var shuttle: Dictionary = {}
## 穿梭匣里自己不再出手的左件 uid（右边没有武器的也在内）。只给每秒伤害的估算用，结算不读
var shuttled: Array[int] = []
## 轮转架（[RotaryRack]）：每只架上的武器 uid，按出手先后
var racks: Array[Array] = []

## 套装带来的规则。不属于任何物品，来源 uid 为 0，取属性时退回单位级。
var set_rules: Array[AbilityRule] = []

## 103 第 6 条：编译期并进来的外来加成（信仰阶、套装档位、局外 buff、技能被动），给 buff 栏画「常驻」格用；结算内核不读
var passives: Array[PassiveNote] = []

## 103 第 7 条：编译它的那张棋盘（回放画双方棋盘、盖冷却遮罩用；uid 就是日志里的 uid）。结算内核不读
var board: GridInventory = null
## 148：这一场站在别人装载格上（171 前是受益格）、真的供给了的道具（魔晶石）uid，升序。[WearModule] 按它扣耐久
var fed_uids: Array[int] = []
## 171：装载归属 —— 晶石 uid → 拿到它的法杖 uid（[method BattleCompiler.load_assignments]）。悬浮窗的装载行 / 「装在」读它
var loads: Dictionary = {}

## P07-1D：编译实际采用的大地守护贡献（[method BuildLayers.earth_guard_grants] 的那一份：[{from, to, amount, role}]）。
## 只给战后记账与反馈读，结算内核不读；没奉大地 / 没有临时层为空
var earth_grants: Array = []
## P07-1E：算大地守护时的参战与休眠（{fighters: Array[int], dormant: {uid: true}}），选牌时给 1A 预览当前摆法用；不是有效奉大地为空
var earth_input: Dictionary = {}

## P07-L1-20：这个单位的格挡怎么从各层里取（马库斯协防）。空 = 原规则（只取最高一层）。
## 由一局那一侧在编译后挂上：`func(rt: CombatantRuntime) -> {value: 定点, uid: 生效来源编号, ...}`，结算内核只调用、不认规则
var block_rule: Callable = Callable()

var _by_uid: Dictionary = {}


func add(item: CompiledItem) -> void:
	items.append(item)
	_by_uid[item.source_uid] = item


func stats_of(uid: int) -> StatSet:
	var it: CompiledItem = _by_uid.get(uid, null)
	return it.stats if it != null else null


func item_of(uid: int) -> CompiledItem:
	return _by_uid.get(uid, null)


## uid → 显示名（回放把「uid 2 出手」写成「手枪 出手」）；[param spec] 为 null 返回空表。结算内核不读
static func item_names(spec: CombatantSpec, p_items: ItemDatabase) -> Dictionary:
	var out := {}
	if spec == null:
		return out
	for item in spec.items:
		var inst := spec.board.get_item(item.source_uid) if spec.board != null else null
		if inst != null and inst.def != null and inst.def.id == item.def_id:
			out[item.source_uid] = Names.of_item(inst)     # 148：棋盘上那一件的名字（魔晶石带前缀）
			continue
		var def := p_items.get_def(item.def_id)
		out[item.source_uid] = Names.of(def) if def != null else String(item.def_id)
	RotaryRack.number_twins(spec, out)
	if spec.hundred != null and spec.board != null:     # 百器：不参战的东西也会出招
		for raw in spec.board.items():
			var one := raw as ItemInstance
			if one != null and one.def != null and not out.has(one.uid):
				out[one.uid] = Names.of_item(one)
	return out


## 272：法杖轮读的晶石（法杖 uid → [晶石 uid…]，按轮读顺序）—— 战记把法杖那一下写成「法杖·晶石」
static func loads_of(spec: CombatantSpec) -> Dictionary:
	var out := {}
	if spec == null:
		return out
	for item in spec.items:
		if item.loaded.is_empty():
			continue
		var beads: Array = []
		for e in item.loaded:
			beads.append(int((e as Dictionary).get("uid", 0)))
		out[item.source_uid] = beads
	return out


## 有规则的物品
func active_items() -> Array[CompiledItem]:
	var out: Array[CompiledItem] = []
	for it in items:
		if it.is_active():
			out.append(it)
	return out


func max_hp_int() -> int:
	return StatMath.to_int(max_hp)


## 087：开战即上身、作用于自己的 buff 的属性修饰（开战时 + 必然 + apply_status 给自己）—— 血怒这类。
## 返回 [[StatModifier, 层数], …]。运行时 [CombatantRuntime] 会把 buff 的 mods 施加到每件道具的属性上，预估也照做，
## 否则护符的增伤在统计里看不见（作者问的：不是没生效，是统计没算）。buff 有时长也按全程算 —— 只是预估
func opening_mods() -> Array:
	var out: Array = []
	for pair in _opening_buffs():
		for m in (pair[0] as BuffDef).mods:
			out.append([m, pair[1]])
	return out


## 152：同一批开战 buff 带的标准轴层数（axis → 层数）。预估照运行时那样把它们当公式的最后一步
func opening_axes() -> Dictionary:
	var out: Dictionary = {}
	for pair in _opening_buffs():
		for a in (pair[0] as BuffDef).axes:
			if a != null:
				var k := (a as BuffAxis).axis
				out[k] = int(out.get(k, 0)) + (a as BuffAxis).stacks * int(pair[1])
	return out


## 开战即上身、作用于自己的 buff（开战时 + 必然 + apply_status 给自己）：[[BuffDef, 层数], …]，道具的规则在前、套装的在后
func _opening_buffs() -> Array:
	var out: Array = []
	var pool: Array = []
	for it in items:
		pool.append_array(it.rules)
	pool.append_array(set_rules)
	for r in pool:
		var rule := r as AbilityRule
		if rule == null or not (rule.trigger is OnBattleStart) or not (rule.cadence == null or rule.cadence is Always):
			continue
		for e in rule.effects:
			var ap := e as ApplyStatus
			if ap != null and ap.buff != null and ap.target == CombatEffect.Target.SELF:
				out.append([ap.buff, maxi(1, ap.stacks)])
	return out


## 一件道具算上开战 buff 之后的属性
func stats_with_opening(it: CompiledItem) -> StatSet:
	var mods := opening_mods()
	var axes_ := opening_axes()
	if (mods.is_empty() and axes_.is_empty()) or it.stats == null:
		return it.stats
	var copy := it.stats.clone()
	for pair in mods:
		(pair[0] as StatModifier).apply_to(copy, int(pair[1]))
	for axis in axes_:     # 152：和 [method CombatantRuntime._apply_axes] 同一种落法（只落属性轴）
		var key := StatAxes.stat_of(axis)
		if key == &"" or int(axes_[axis]) == 0:
			continue
		if StatAxes.is_factor(axis):
			CombatantRuntime._scale_final(copy, key, StatAxes.factor(axis, int(axes_[axis])))
		elif StatAxes.on_items(axis):
			copy.ensure(key).add_flat(StatMath.from_float(int(axes_[axis]) * StatAxes.step_of(axis)))
	return copy


## 一件道具的预估 DPS（算上开战 buff）
func estimated_dps_of(it: CompiledItem) -> float:
	var dps := it.estimated_dps(stats_with_opening(it))
	if dps > 0.0 and not racks.is_empty():
		dps *= RotaryRack.pace(self, it.source_uid, _self_hz) * RotaryRack.follow_mult(self, it.source_uid)
	return dps * _shuttle_pace(it) if dps > 0.0 and shuttled.has(it.source_uid) else dps


## 架上这件每秒出手几次，是它自己出手时的几倍；不在架上 = 1（耐力估算读它）
func rack_pace(uid: int) -> float:
	return RotaryRack.pace(self, uid, _self_hz) if not racks.is_empty() else 1.0


## 穿梭匣左件的每秒伤害是它自己出手时的几成：等右边哪把武器出手时它正好冷却完，带出来的那一下更疼。右边没有武器 = 0
func _shuttle_pace(left: CompiledItem) -> float:
	var own := _self_hz(left)
	var pulls := 0.0
	for it in items:
		if int(shuttle.get(it.source_uid, 0)) == left.source_uid:
			pulls += _self_hz(it)
	return (1.0 + ShuttleCase.HIT_PCT / 100.0) * pulls / (own * ceilf(pulls / own - 0.001)) if own > 0.0 and pulls > 0.0 else 0.0


## 一件东西一秒自己出手几次（几条规则取最快的）
func _self_hz(it: CompiledItem) -> float:
	var best := 0.0
	var stats := stats_with_opening(it)
	for r in it.rules:
		if r != null and r.cadence != null and r.trigger != null and r.trigger.is_self_driven():
			best = maxf(best, r.estimated_hz(stats))
	return best


func rough_dps() -> float:
	var total := 0.0
	for it in items:
		total += estimated_dps_of(it)
	return total


func _to_string() -> String:
	return "CombatantSpec(HP=%d, %d 件物品 / %d 件主动, 约 %.1f DPS)" % [
		max_hp_int(), items.size(), active_items().size(), rough_dps()
	]

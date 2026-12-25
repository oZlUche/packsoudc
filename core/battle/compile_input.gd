## 编译一个战斗单位要的全部外来加成（报告 105 第三节）。
##
## [b]战斗单位只有一个来源[/b]：`core/run` 把套装、一局 buff、信力、信仰效果全部翻译成这一份输入，
## [BattleCompiler] 自己并；谁都不再拿着编译结果改。在它之前，信仰的 8 条 perk 是编译完再
## `modify_spec(spec)` —— 同一个单位两个来源，预估与真打也就有了两套代码路径。
##
## 编译器不认识 [RunState]：随机挑选要的那点随机性以 [member seed] 的形式传进来，
## 所以 `compile` 仍是纯函数 —— 同样的棋盘 + 同样的这份输入，永远同样的结果。
class_name CompileInput
extends RefCounted

## 角色自带的那份属性；null = 用 [method CombatantBaseline.default_baseline]
var baseline: CombatantBaseline = null
## 信仰重构 A：这一场的**有效信仰**（对象标签 `faith:xxx`；空 = 不奉神 / 联系中断）。编译器不再自己扫棋盘猜，
## 别的信仰的道具按它休眠。玩家由 [method RunState.compile_player] 填有效信仰；敌人与台架由组装结果填（[method FaithState.assembled_tag]）
var faith: StringName = &""

## 整单位：给每一件参战道具（套装、一局 buff）
var mods: Array[StatModifier] = []
## 单位级规则（套装、一局 buff、低血增伤、加时回春）：挂在单位上，来源 uid 为 0
var rules: Array[AbilityRule] = []
## 施加到基线（食物护甲、`stat_mod(baseline)`）。第 9 步才算 `max_hp`，所以改基线生命不用再手工补账
var baseline_mods: Array[StatModifier] = []
## 458：带这些标签的道具不参战（玩家的食物吃了才算，带着不给属性；敌人不填）
var skip_tags: Array[StringName] = []
## 按件（3.2）：按下标顺序施加
var scoped: Array[ScopedMod] = []
## 信仰重构 C：按 uid 给某几件的修饰（大地的承托按摆放算出来，[ScopedMod] 按标签筛不出）：uid → Array[StatModifier]。第 7 步和按件修饰一起并
var item_mods: Dictionary = {}

## 标准轴（4.3）→ 开战时的层数。种进**系统层**：这一场的常驻加成，对手的净化洗不掉
var axes: Dictionary = {}

## 2026-12-04：神的牌开战给的属性（自强不息、生机、食补……）→ buff 栏的常驻格（[PassiveNote]），
## 只给玩家这一方看（[method RunState.compile_player] 交给 [BattlePassives]），不进编译
var notes: Array = []

## 结算旗子（093 蛮神 4 级）：生命归零后还能坚持几秒。多个来源取最大
var undying_sec: float = 0.0
## 395：受到的伤害另加百分之几（器官的特性）
var taken_pct: float = 0.0
## RAIN-SNOW-02：受到的某种伤害另加百分之几（伤害类型 → 百分数，可以是负的；天候 [method RainSnow.taken]）
var taken_by_type: Dictionary = {}

## 212：魔兽的棋盘 —— 道具用 [member ItemDef.wild] 那一面，不跑信仰、邻接、`applies`，跑 `wild_applies`
var wild: bool = false
## 210：免疫的状态 id（机关不流血不中毒）—— 原样进 [member CombatantSpec.immune_buffs]
var immune_buffs: Array[StringName] = []
## AILMENT-01：只吃一半的状态 id —— 原样进 [member CombatantSpec.halved_buffs]
var halved_buffs: Array[StringName] = []
## 281（寂灭的试炼）：只受这一种伤害，其余（真实伤害也算）归零；空 = 不限 —— 原样进 [member CombatantSpec.only_damage_type]
var only_damage_type: StringName = &""
## 426：元素之躯（[member EnemyDef.element_body]）与另外两种元素的倍率 —— 原样进 [member CombatantSpec.element_body]
var element_body: StringName = &""
var element_body_taken: float = 1.5

## 按件随机挑选用。调用方算好（`hash(run_seed, "compile", clock.total)`），一局之内不变 ——
## 所以拖动预估挑的和真打挑的是同一批
@warning_ignore("shadowed_global_identifier")
var seed: int = 0
## RIDGE-BOSS-02：邻接当这件不在（uid；0 = 都在）。只有雷羽母鹫算差额时填（[method FeatherSnatch.plan]）
var adjacency_without := 0
## TERRAIN-01：这一场的地形（[method Terrain.of]）；空 = 平地
var terrain: Dictionary = {}
## THROW-01：只有 [ThrowPlan] 拿掉扔出去的那几件重编时填：正在重编；不在的各有几件（定义 id → 几件）；原样编译时按件随机挑中的那几件（照用，不重挑）
var replanning := false
var thrown_ids: Dictionary = {}
var picked: Dictionary = {}

## P07-1E：本趟接受了「分担防护」试用时由一局那边填进来的换算函数
## （board, fighters, dormant, grants）→ grants；空的就是没试用。战斗这边不认识一局的类，所以只拿一个函数
var earth_share: Callable = Callable()


## 六个参数的老签名用的那条路（测试与只关心棋盘的调用方）
static func of(
	p_baseline: CombatantBaseline = null,
	p_mods: Array[StatModifier] = [] as Array[StatModifier],
	p_rules: Array[AbilityRule] = [] as Array[AbilityRule]
) -> CompileInput:
	var input := CompileInput.new()
	input.baseline = p_baseline
	input.mods = p_mods
	input.rules = p_rules
	return input


## 多个来源的坚持时间取最大（而不是相加）
func keep_undying(seconds: float) -> void:
	undying_sec = maxf(undying_sec, seconds)


## 往一条轴上加层
func shift_axis(axis: StringName, stacks: int) -> void:
	if stacks == 0:
		return
	axes[axis] = int(axes.get(axis, 0)) + stacks

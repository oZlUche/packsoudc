## 敌人自带的一手本事（HUNTER-02，设计稿 docs/plans/2026-12-23-hunters-and-ruins-foes.md）：一手一个文件，敌人数据里写 [member EnemyDef.trick] 就有。
##
## 这里是基类：战斗里几个会问到它的时刻，默认都不管。实例只活一场，状态写在自己身上。
## 开战前要看玩家才知道的数（背了几件材料、最下一行是谁）由一局那边填进 [member CombatantSpec.trick_value] / [member CombatantSpec.trick_uids]；
## 战前敌情用同一份算，写的就是打的。
class_name FoeTrick
extends RefCounted

const ALL := {
	&"spring_wind": "res://core/battle/tricks/spring_wind.gd",
	&"rope_cut": "res://core/battle/tricks/rope_cut.gd",
	&"cargo_weight": "res://core/battle/tricks/cargo_weight.gd",
	&"cold_bite": "res://core/battle/tricks/cold_bite.gd",
	&"root_drink": "res://core/battle/tricks/root_drink.gd",     # MAP06-C
	&"echo_guard": "res://core/battle/tricks/echo_guard.gd",
	&"resin_coat": "res://core/battle/tricks/resin_coat.gd",
}
## 战记、战斗画面认这一条：效果名都是它，`trick` 写是哪一手
const EFFECT := &"foe_trick"

## 哪一手、哪一方的
var id: StringName = &""
var side := 1
var value := 0
var uids: Array[int] = []


static func from_spec(spec: CombatantSpec, p_side: int) -> FoeTrick:
	if spec.trick == &"" or not ALL.has(spec.trick):
		return null
	var t := (load(ALL[spec.trick]) as GDScript).new() as FoeTrick
	t.id = spec.trick
	t.side = p_side
	t.value = spec.trick_value
	t.uids = spec.trick_uids.duplicate()
	t.setup(spec)
	return t


## 战前敌情那一行（没有本事 = 空）
static func intel(spec: CombatantSpec) -> String:
	if spec == null:
		return ""
	var t := from_spec(spec, 1)
	return t.describe(spec) if t != null else ""


## 两边最早一次到点（没有 = -1）
static func next_due(ctx: BattleContext) -> int:
	var best := -1
	for s in ctx.sides:
		var t := (s as CombatantRuntime).trick
		if t != null and t.due() >= 0 and (best < 0 or t.due() < best):
			best = t.due()
	return best


static func resolve_due(ctx: BattleContext) -> void:
	for s in ctx.sides:
		var t := (s as CombatantRuntime).trick
		if t != null and t.due() >= 0 and t.due() <= ctx.now:
			t.resolve(ctx, s as CombatantRuntime)
			ctx.drain()


## 战记那一行；[param item] 把 uid 变成道具名
static func message(e: BattleEvent, item: Callable) -> String:
	var path: String = ALL.get(e.get_name(&"trick"), "")
	return ((load(path) as GDScript).new() as FoeTrick).line(e, item) if path != "" else ""


#region 每一手自己填
func setup(_spec: CombatantSpec) -> void:
	pass


func describe(_spec: CombatantSpec) -> String:
	return ""


func line(_e: BattleEvent, _item: Callable) -> String:
	return ""


## 下一次自己到点的时刻（-1 = 没有）和到点做什么
func due() -> int:
	return -1


func resolve(_ctx: BattleContext, _owner: CombatantRuntime) -> void:
	pass


## 自己的武器打出去的一下：改 [member DamagePacket.raw]（受伤前效果、格挡都在它之后）
func strike(_ctx: BattleContext, _packet: DamagePacket) -> void:
	pass


## 自己的武器打中了（没被取消）
func landed(_ctx: BattleContext, _packet: DamagePacket) -> void:
	pass


## MAP06-C：挨到对面武器的一下，减伤算完、格挡之前（[param amount] = 这时还剩多少）；返回改过的量。真实伤害也问，但减不动
func struck(_ctx: BattleContext, _packet: DamagePacket, amount: int) -> int:
	return amount


## 自己的规则这一次的冷却
func period(_rc: RuleContext, base: int) -> int:
	return base


## 自己的规则到点求值完（[param fired] 假 = 付不起耐力），排下一次之前
func after_fire(_rc: RuleContext, _fired: bool) -> void:
	pass


## 自己有道具被停住了（[ItemHold]）
func halted(_ctx: BattleContext) -> void:
	pass
#endregion


func note(ctx: BattleContext, at: int, data: Dictionary) -> void:
	var payload := {"effect": String(EFFECT), "trick": String(id)}
	payload.merge(data)
	ctx.emit(BattleEvent.EFFECT_RESOLVED, at, payload)

## 角色在一场战斗里的专属部分（报告 478，作者 2026-12-23）：一个角色一个文件，继承这里，只改自己用得上的时刻。
##
## 局内那一半（[RoleRun]）开战前建好、填好牌的层数，放进 [member CombatantSpec.role]；开打时每个单位拿一份自己的（[method fresh]）。
## **共用的战斗代码只在固定的时刻叫一声，不问是谁。** 默认什么都不做。
## 单纯让伤害多乘一次的牌不写在这里：给一条 [DamageAmp] 就够了
class_name RoleBattle
extends RefCounted


## 这一场用的一份：牌的数值照抄，场上的状态从头来
func fresh() -> RoleBattle:
	return get_script().new() as RoleBattle


## 单位建好、属性算完之后
func started(_me: CombatantRuntime) -> void:
	pass


## 下一次自己到点的时刻（−1 = 没有）；到点时结算
func next_due(_ctx: BattleContext, _me: CombatantRuntime) -> int:
	return -1


func resolve_due(_ctx: BattleContext, _me: CombatantRuntime) -> void:
	pass


## 要回这么多生命：返回改过的量
func healing(_me: CombatantRuntime, amount: int) -> int:
	return amount


## 刚付了 [param paid] 点（定点）资源 [param key]
func paid(_rc: RuleContext, _key: StringName, _paid: int) -> void:
	pass


## 挨了一下、扣完血（还没判死）：[param hp_before] 扣之前的生命，[param to_hp] 该落到生命上的量
func hurt(_ctx: BattleContext, _me: CombatantRuntime, _packet: DamagePacket, _hp_before: int, _to_hp: int) -> void:
	pass


## 生命归零、要倒下了：返回真 = 这一次不倒（自己把生命补回 1 点以上）。排在别的免死前面
func saves(_ctx: BattleContext, _me: CombatantRuntime) -> bool:
	return false

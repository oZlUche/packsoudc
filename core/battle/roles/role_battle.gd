## 角色在一场战斗里的专属部分（报告 478，作者 2026-12-23）：一个角色一个文件，继承这里，只改自己用得上的时刻。
##
## 局内那一半（[RoleRun]）开战前建好、填好牌的层数，放进 [member CombatantSpec.role]；开打时每个单位拿一份自己的（[method fresh]）。
## **共用的战斗代码只在固定的时刻叫一声，不问是谁。** 默认什么都不做。
## 单纯让伤害多乘一次的牌不写在这里：给一条 [DamageAmp] 就够了
class_name RoleBattle
extends RefCounted

## 数值要写进战斗诊断包的角色（[BattleInputCodec]）：解包时挨个问这些键是不是自己的
const CODED: Array[String] = [
	"res://core/battle/roles/tamer_battle.gd",
	"res://core/battle/roles/gardener_battle.gd",
]
## 要在战记里单写一行的事件（`effect` 的值）→ 写这一行的角色文件：[code]static func told(e, who, item) -> String[/code]
const TOLD: Dictionary[String, String] = {
	"brutus_burn": "res://core/battle/roles/brutus_battle.gd",
	"garden_graft": "res://core/battle/roles/gardener_battle.gd",
	"tamer_swap": "res://core/battle/roles/tamer_battle.gd",
}


## 从诊断包里认出是哪个角色的一份；没有 = null
static func from_data(d: Dictionary) -> RoleBattle:
	for path in CODED:
		var role: RoleBattle = load(path).new()
		if role.read(d):
			return role
	return null


## 写进诊断包的键（空 = 不写）
func data() -> Dictionary:
	return {}


## 从诊断包读回来（JSON 走过一圈，数字和键要变回整数）；没有自己的键 = false
func read(_d: Dictionary) -> bool:
	return false


## 这一场用的一份：牌的数值照抄，场上的状态从头来
func fresh() -> RoleBattle:
	return get_script().new() as RoleBattle


## STAR-LINES-01：角色自己就有星轨 [param _id] 那一手时，写它的百分数；没有 = 0。两份只算强的
func own_line(_id: String) -> int:
	return 0


## STAR-TUNE-01：星轨那一份更强，自己这一手这场不用
func yield_line(_id: String) -> void:
	pass


## 单位建好、属性算完之后
func started(_me: CombatantRuntime) -> void:
	pass


## 所有出手排进时间轮之前：改首次出手的时刻
func opening(_ctx: BattleContext, _me: CombatantRuntime) -> void:
	pass


## 一条冷却规则第一次要等 [param wait]（定点秒）：返回改过的
func first_wait(_rc: RuleContext, wait: int) -> int:
	return wait


## 冷却型的规则这一轮的基础时长 [param wait]（定点秒，急速还没算）：返回改过的
func period(_rc: RuleContext, wait: int) -> int:
	return wait


## 出手了，下一轮要等 [param _wait]（寒冷也算完了）
func recharging(_rc: RuleContext, _wait: int) -> void:
	pass


## 自发的规则要排进时间轮了，时刻也可以在这里改：返回 规则 → 顶替的先后号，同一刻谁先出手按它排（空 = 照原来）
func line_up(_ctx: BattleContext, _me: CombatantRuntime) -> Dictionary:
	return {}


## 开战的事件都发完了，第一下还没打
func entered(_ctx: BattleContext, _me: CombatantRuntime) -> void:
	pass


## 下一次自己到点的时刻（−1 = 没有）；到点时结算
func next_due(_ctx: BattleContext, _me: CombatantRuntime) -> int:
	return -1


func resolve_due(_ctx: BattleContext, _me: CombatantRuntime) -> void:
	pass


## 同一刻里每弹出一条自发规则之前都问一次：做了事返回 true
func interject(_ctx: BattleContext, _me: CombatantRuntime) -> bool:
	return false


## 要回这么多生命：返回改过的量
func healing(_me: CombatantRuntime, amount: int) -> int:
	return amount


## 真的回上生命了，另外再多回几点（定点）
func heal_more(_me: CombatantRuntime) -> int:
	return 0


## 真的回上了 [param actual] 点生命
func healed(_ctx: BattleContext, _me: CombatantRuntime, _actual: int) -> void:
	pass


## 这一下要付 [param amount] 点（定点）资源 [param key]：返回改过的量。看付不付得起也走这里，不许改状态
func price(_rc: RuleContext, _key: StringName, amount: int) -> int:
	return amount


## 刚付了 [param paid] 点（定点）资源 [param key]
func paid(_rc: RuleContext, _key: StringName, _paid: int) -> void:
	pass


## 这一下出手要不要盯着：要的话按先后叫 [method launching]、[method before_effects]、[method after_effects]、[method launched]
func tracks(_rc: RuleContext) -> bool:
	return false


## 消耗付完了，还没报「出手」；[param stamina] = 这一下实际付的耐力
func launching(_rc: RuleContext, _stamina: int) -> void:
	pass


func before_effects(_rc: RuleContext) -> void:
	pass


## [param stamina] = 这一下实际付的耐力
func after_effects(_rc: RuleContext, _stamina: int) -> void:
	pass


## 这一下的效果全放完了（再响一次的也算完）
func launched(_rc: RuleContext) -> void:
	pass


## 被带动的那一下打 [param hit] 点（定点，倍数已经乘了）：返回改过的
func call_damage(_rc: RuleContext, hit: float) -> float:
	return hit


## 角色自己发起的带动没成：[param _short] 这一笔付不起；[param _rc] 是被带动的那一下，[param _costs] 是它全部的消耗
func call_refused(_driver: RuleContext, _rc: RuleContext, _costs: Array, _short: Cost) -> void:
	pass


## 自己的一件自主出手成了，下一次还没排（状态的规则不算）
func acted(_rc: RuleContext) -> void:
	pass


## 自己的一件自主出手成了，下一次也排好了（状态的规则不算）
func fired(_rc: RuleContext) -> void:
	pass


## 挨了一下（持续伤害也算），格挡和减伤都算完、还没扣护甲：返回改过的量
func shield(_ctx: BattleContext, _me: CombatantRuntime, _packet: DamagePacket, amount: int) -> int:
	return amount


## 场上有人（[param victim]，可能是自己也可能是对手）挨了一下、扣完了：什么伤害都算。先叫挨打的一方，再叫另一方。
## [param hp_before]、[param hp_now] = 这一下前后的生命
func landed(_ctx: BattleContext, _me: CombatantRuntime, _victim: CombatantRuntime, _packet: DamagePacket, _hp_before: int, _hp_now: int) -> void:
	pass


## 自己直接打中对手一下；[param hp_before] = 对手落血前的生命
func dealt(_ctx: BattleContext, _me: CombatantRuntime, _packet: DamagePacket, _hp_before: int) -> void:
	pass


## 被对手直接打中一下，护甲和血都扣完了
func struck(_ctx: BattleContext, _me: CombatantRuntime, _packet: DamagePacket) -> void:
	pass


## 挨了一下、扣完血（还没判死）：[param hp_before] 扣之前的生命，[param to_hp] 该落到生命上的量
func hurt(_ctx: BattleContext, _me: CombatantRuntime, _packet: DamagePacket, _hp_before: int, _to_hp: int) -> void:
	pass


## 场上有人挨了一下，事件都发完了（还没判死）：什么伤害都算。先叫挨打的一方，再叫另一方
func aftermath(_ctx: BattleContext, _me: CombatantRuntime, _victim: CombatantRuntime, _packet: DamagePacket) -> void:
	pass


## 生命归零、要倒下了：返回真 = 这一次不倒（自己把生命补回 1 点以上）。排在别的免死前面
func saves(_ctx: BattleContext, _me: CombatantRuntime) -> bool:
	return false

## 一条规则求值时的上下文。时机、频率、消耗、效果四层共用它。
##
## 它是效果访问战场的**唯一入口** —— 效果不持有 [BattleSim] 的引用，
## 也不知道模拟循环怎么跑，这样循环重构时效果无需改动。
class_name RuleContext
extends RefCounted

var paid_positive := false
## 478：只给这一次出手的独立伤害加成（[method DamageAmp.swing]）
var amps: Array[DamageAmp] = []

var battle: BattleContext
var owner: CombatantRuntime
var runtime: RuleRuntime
## 130：这次求值是被哪条事件触发的（自发型为 null）。[method source_stacks] 读施加了几层
var event: BattleEvent = null
## 175：反应结算时被吃掉的印的层数（爆燃「按中毒层数一次火伤」读它）；0 = 不是反应
var reaction_stacks: int = 0
## P04-4（Q108）：这次发动的类型（[constant RuleEngine.KIND_AUTO] 自主 / chain 连带 / enchant 附魔 / extra 额外 / call 调用）、
## 父事件、根事件、自己这一下出手事件的 seq（没发出手事件 = -1）
var kind: StringName = &"auto"
var parent: int = -1
var root: int = -1
var fire_seq: int = -1
## P04-4（A7）：这一下已经调用过了（同一下带两个 [CallItem] 也只调一次）
var drive_mult := 1.0
## UNIQUE-02【迟到扣】：这一下是攒着打出来的，道具自己的伤害 ×几
var clasp_mult := 1.0
## HULK-BOSS-03 泡过水的谱子：这一下耐力不够，减半付、减半打（[method RuleBreakers.thins]）
var thin := false
## STAR-LINES-01：星轨【接力】追加的这一下，道具自己的伤害 ×几
var main_mult := 1.0
var call_done: bool = false
## WEAPON-01：这一次的伤害打中了没有。写在伤害后面的效果据此决定跟不跟
var landed := false


static func create(p_battle: BattleContext, p_owner: CombatantRuntime, p_rt: RuleRuntime) -> RuleContext:
	var c := RuleContext.new()
	c.battle = p_battle
	c.owner = p_owner
	c.runtime = p_rt
	return c


func opponent() -> CombatantRuntime:
	return battle.opponent_of(owner)


## 「看自己还是对手」：条件与扳机上的 on_self 开关都用它取人（对手不在场时 null）
func side_of(on_self: bool) -> CombatantRuntime:
	return owner if on_self else opponent()


## 这条事件是不是发生在 on_self 指的那一方身上
func event_on(p_event: BattleEvent, on_self: bool) -> bool:
	return (p_event.side == owner.side) == on_self


## 取属性值。规则来自物品时按该物品的粒度取（伤害、冷却、消耗都属于单件物品）；
## 规则来自 buff 或套装时 uid 是 0、不是任何物品，[method CombatantRuntime.item_stat] 自己退回单位级
func item_stat(key: StringName, fallback: int = 0) -> int:
	var value := owner.item_stat(runtime.source_uid, key, fallback)
	if kind == RuleEngine.KIND_CALL and key == BattleStats.DAMAGE and value > 0:
		var hit := value * drive_mult
		return roundi(owner.role.call_damage(self, hit) if owner.role != null else hit)     # 478
	if thin and key == BattleStats.DAMAGE and value > 0:
		value = roundi(value * RuleBreakers.THIN_PCT / 100.0)
	if clasp_mult != 1.0 and key == BattleStats.DAMAGE and value > 0:
		return roundi(value * clasp_mult)
	if main_mult != 1.0 and key == BattleStats.DAMAGE and value > 0:
		return roundi(value * main_mult)
	return value


## RUINS-BOSS-03：这条规则给出的 [param value]（定点）按来源道具被压低几成；邻居挂过来的规则认给它的那件
func dull(value: int) -> int:
	return owner.dull(runtime.giver if runtime.giver != 0 else runtime.source_uid, value)


## 117：取随机数并记进内部日志（[method BattleContext.roll]）。战斗里的掷骰都走它
func roll(purpose: String, lo: int, hi: int, need: int = -1) -> int:
	return battle.roll(purpose, lo, hi, need)


## 本条规则的持久状态（冷却进度、命中计数…）。
## 同一条 AbilityRule 资源可能被多件物品共用，状态只能存在这里。
func state() -> Dictionary:
	return runtime.state


## 来源物品 uid；0 表示这条规则来自 buff 或套装
func source_uid() -> int:
	return runtime.source_uid


## 规则来自 buff 时，这里是该 buff 的实例（供「每层 N 点伤害」取层数）
func source_buff() -> BuffInstance:
	return runtime.buff


## 规则来自 buff 时是该 buff 的层数；130：被「某状态被施加时」触发的是这次施加了几层；175 补充三：反应里是反应的量 N（min(已有印, 新来的)）；其余为 1
func source_stacks() -> int:
	if reaction_stacks > 0:
		return reaction_stacks
	if runtime.buff != null:
		return runtime.buff.stacks
	if event != null and event.name == BattleEvent.STATUS_APPLIED:
		return maxi(1, event.get_int(&"delta", 1))
	return 1


## 正在结算的那一包伤害；不在受伤前阶段时为 null。
##
## [ModifyDamage] 靠它改写伤害。放在上下文上而不是事件载荷里，
## 是因为效果拿到的只有上下文 —— 事件在时机层就被消费掉了。
func damage() -> DamagePacket:
	return battle.current_damage()

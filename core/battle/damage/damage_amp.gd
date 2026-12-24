## 独立伤害增幅器（报告 478，作者 2026-12-23）：一条 = 一个来源给的独立伤害加成。
##
## 牌、道具、规则想让伤害多乘一次，就往 [member CombatantSpec.amps] 里放一条，写明数值、条件和范围；
## 伤害管线到了对应的时刻从头到尾乘一遍（[method apply]），不需要改管线。
## **编号相同的相加**（同一张牌的几层），**编号不同的相乘**，按放进来的先后逐个乘、逐个取整。
##
## 一条建好之后不再改，双方、几场战斗之间可以共用；「只用一次」用掉的记在 [member CombatantRuntime.amps_used]
class_name DamageAmp
extends RefCounted

## 什么时候乘。中间隔着会往这一下上加固定值的效果，所以三个时刻不能合成一个
enum At {
	SWING,       ## 出手那一刻，伤害包还没造出来
	STRIKE,      ## 进伤害管线：类型加成之后、受伤前效果之前
	CONFIRMED,   ## 受伤前效果之后，确认这一下没有被免疫
}
## 条件，乘的那一刻现看
enum When {
	ALWAYS,
	SELF_HALF,        ## 自己的生命不高于一半
	FOE_UNDER_HALF,   ## 对手的生命低于一半
	PER_TENTH_LOST,   ## 自己每掉一成生命算一份
}

## 来源编号：同号的相加
var id: StringName = &""
## 加几成（定点，1 = 100%）
var bonus: int = 0
var at: At = At.STRIKE
var when: When = When.ALWAYS
## 只给这些道具打出去的（uid → 加几成），每件各记各的；空 = 都给，用 [member bonus]
var by_item: Dictionary = {}
## 来源道具要带的标签；空 = 不看
var tag: StringName = &""
## 每件道具只用一次（配 [member by_item]）
var once: bool = false
## 配 [member once]：几件合起来只用一次，谁先打中算谁的
var shared: bool = false
## 只认武器自己到点的那一下，被带出来的不算
var auto_only: bool = false


## 对敌的直接伤害都给：[param percent] 是百分数
static func make(p_id: StringName, percent: float, p_when: When = When.ALWAYS, p_at: At = At.STRIKE) -> DamageAmp:
	var a := DamageAmp.new()
	a.id = p_id
	a.bonus = StatMath.from_float(percent / 100.0)
	a.when = p_when
	a.at = p_at
	return a


## 只给指定的几件：[param percents] 是 uid → 百分数
static func for_items(p_id: StringName, percents: Dictionary, p_at: At = At.STRIKE) -> DamageAmp:
	var a := DamageAmp.new()
	a.id = p_id
	a.at = p_at
	for uid in percents:
		a.by_item[int(uid)] = StatMath.from_float(float(percents[uid]) / 100.0)
	return a


## 伤害管线里乘一遍：[param packet] 的出手方 [param owner] 身上、时刻 [param p_at] 的每一条。只管打在对手身上的直接伤害，真实伤害不碰
static func apply(p_at: At, owner: CombatantRuntime, packet: DamagePacket) -> void:
	if owner == null or owner.amps.is_empty() or packet.raw <= 0 or packet.pure or not packet.is_attack():
		return
	if packet.source_side != owner.side or packet.source_side == packet.victim_side():
		return
	var live: Array[DamageAmp] = []
	for a in owner.amps:
		if a.at == p_at and a._holds(owner, packet):
			live.append(a)
	for a in live:
		if a.once:
			owner.amps_used[[a.id, 0 if a.shared else packet.source_uid]] = true
	packet.raw = _multiply(live, packet.raw, packet.source_uid, owner)


## 出手那一刻乘一遍：单位身上 [constant At.SWING] 的，加上这一次出手自己带的 [param extra]。[param raw] 是定点伤害
static func swing(owner: CombatantRuntime, raw: int, extra: Array[DamageAmp] = []) -> int:
	var live: Array[DamageAmp] = extra.duplicate()
	if owner != null:
		for a in owner.amps:
			if a.at == At.SWING:
				live.append(a)
	return _multiply(live, raw, 0, owner)


func _holds(owner: CombatantRuntime, packet: DamagePacket) -> bool:
	if not by_item.is_empty() and not by_item.has(packet.source_uid):
		return false
	if auto_only and not packet.auto_weapon:
		return false
	if tag != &"" and not owner.tags_of(packet.source_uid).has(tag):
		return false
	if once and owner.amps_used.has([id, 0 if shared else packet.source_uid]):
		return false
	match when:
		When.SELF_HALF:
			return owner.resources.maximum(BattleStats.RES_HP) > 0 \
				and owner.resources.current(BattleStats.RES_HP) * 2 <= owner.resources.maximum(BattleStats.RES_HP)
		When.FOE_UNDER_HALF:
			var foe := packet.victim
			return foe.resources.current(BattleStats.RES_HP) * 2 < foe.resources.maximum(BattleStats.RES_HP)
	return true


## 这一刻算几份：掉了几成生命（不满一成不算）；别的条件都是一份
func _shares(owner: CombatantRuntime) -> int:
	if when != When.PER_TENTH_LOST or owner == null:
		return 1
	var most := maxi(1, owner.resources.maximum(BattleStats.RES_HP))
	@warning_ignore("integer_division")
	return (most - owner.resources.current(BattleStats.RES_HP)) * 10 / most


static func _multiply(live: Array[DamageAmp], raw: int, uid: int, owner: CombatantRuntime) -> int:
	var sums := {}     # 编号 → 加几成；字典按放进去的先后走
	for a in live:
		sums[a.id] = int(sums.get(a.id, 0)) + int(a.by_item.get(uid, a.bonus)) * a._shares(owner)
	for id_ in sums:
		raw = maxi(0, StatMath.mul(raw, StatMath.ONE + int(sums[id_])))
	return raw

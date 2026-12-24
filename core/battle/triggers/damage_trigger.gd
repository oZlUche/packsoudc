## 伤害相关扳机的共同部分：方向、类型、点数门槛。
##
## [OnDamage]（受伤后）与 [OnBeforeDamage]（受伤前）只差订阅哪条事件，
## 筛选逻辑完全相同，因此提到这里。
@abstract
class_name DamageTrigger
extends Trigger

enum Direction {
	TAKEN,  ## 本方承受
	DEALT,  ## 本方施加
	FOE_TAKEN,  ## 411：对手承受（不论是谁造成的 —— 腐蚀香炉「对手受到毒素伤害时」，持续伤害无来源也认）
}

@export var direction: Direction = Direction.TAKEN

## 伤害类型；留空表示不限。
##
## [b]留空、途径不限定时只认攻击[/b]（411；以前写作「只认会招致反应的类型」[member DamageTypeDef.provokes]）。中毒、流血、反伤、流失都不在其列：
## 持续伤害每秒跳一次，若能招致反伤，一个中毒 buff 就把反伤刷成了主要输出；
## 反伤若能招致反伤，两件反伤道具会互相引燃。
##
## 想专门监听其中某一种，把本字段**显式**填成那个类型名即可 ——
## 写下类型名就表示作者知道自己在监听什么。这是留给联动效果的口子。
@export var damage_type: StringName = &""

## 至少这么多点才算数。按**实际扣除量**判定，不是原始值 ——
## 被护甲全吸收掉的一下不该点亮反伤。
@export var min_amount: float = 0.0

## 148：只认**这件道具自己**打出的那一下（伤害包的来源 uid = 规则的主人）。魔晶石挂到法杖上的「伤害改成火焰」靠它：
## 不勾的话，同一边别的武器打出的伤害也会被改
@export var own_only: bool = false

## 175 补充五：只认**打中了**的那一下 —— 被受伤前效果整个取消的包（damage 事件带 `cancelled`）不算。
## 道具的「造成伤害后施加」（[member ItemDef.applies]）、晶石的施加元素靠它：没打中不施加
@export var landed_only: bool = false
## 366：只认被格挡减掉了至少 1 点的直接攻击（伤害事件的 `block` > 0 且 `direct`）—— 反击小盾、守誓徽记用。只对「受到」有意义
@export var blocked_only: bool = false
## TRANSFORM-01：只认格挡把这一下整个挡住的（生命、护甲都没掉）。配 [member blocked_only]
@export var stopped_only: bool = false

## 411（作者 11-28）：按**造成者**筛，从规则主人看 —— 自己 / 敌人 / 无来源（持续伤害、环境）。不限 = 都认
enum SourceFilter { ANY, SELF, ENEMY, NONE }
@export var source_filter: SourceFilter = SourceFilter.ANY

## 411：按**途径**筛。默认：没写伤害类型时只认攻击（和原来「只认会招致反应的类型」一个用意 ——
## 持续伤害、反伤、元素反应、神牌直接打的都不点亮「受到伤害时」）；写了伤害类型就不限途径（联动的口子照旧）
enum RouteFilter { DEFAULT, ATTACK, DOT, REACTION, EFFECT, ANY }
@export var route_filter: RouteFilter = RouteFilter.DEFAULT


## 伤害事件的 side 是【承受方】，source_side 是【施加方】。两个子类只差订阅哪条事件（与 [OnDamage] 的暴击筛选）
func matches(ctx: RuleContext, event: BattleEvent) -> bool:
	var hit := event.side == ctx.owner.side
	var dealt := event.get_int(&"source_side") == ctx.owner.side
	match direction:
		Direction.TAKEN:
			if not hit:
				return false
		Direction.FOE_TAKEN:
			if hit or event.side < 0:
				return false
		_:
			if not dealt or hit:
				return false  # 打到自己不算「造成伤害」
	if own_only and event.get_int(&"uid") != ctx.source_uid():
		return false
	if landed_only and event.get_bool(&"cancelled", false):
		return false
	if blocked_only and (event.get_int(&"block") <= 0 or not DamagePacket.event_is_attack(event)):
		return false
	if stopped_only and (event.get_int(&"amount") > 0 or event.get_int(&"absorbed") > 0 or event.get_bool(&"cancelled", false)):
		return false
	if not _source_ok(ctx, event.get_int(&"source_side", -1)):
		return false
	var route := DamagePacket.route_of_event(event)
	match route_filter:
		RouteFilter.DEFAULT:
			if damage_type == &"" and route != DamagePacket.Route.ATTACK:
				return false
		RouteFilter.ATTACK:
			if route != DamagePacket.Route.ATTACK:
				return false
		RouteFilter.DOT:
			if route != DamagePacket.Route.DOT:
				return false
		RouteFilter.REACTION:
			if route != DamagePacket.Route.REACTION:
				return false
		RouteFilter.EFFECT:
			if route != DamagePacket.Route.EFFECT:
				return false
	if damage_type != &"":
		if event.get_name(&"type") != damage_type:
			return false
	elif route_filter == RouteFilter.DEFAULT and not event.get_bool(&"provokes", true):
		return false
	return event.get_int(&"amount") >= StatMath.from_float(min_amount)


func _source_ok(ctx: RuleContext, src: int) -> bool:
	match source_filter:
		SourceFilter.SELF:
			return src == ctx.owner.side
		SourceFilter.ENEMY:
			return src >= 0 and src != ctx.owner.side
		SourceFilter.NONE:
			return src < 0
	return true


## 142：「受到攻击前」「造成物理伤害前」「受到流血伤害时」—— 方向、类型、门槛都从字段来；[method _phase] 由子类给
func describe() -> String:
	var taken := direction == Direction.TAKEN
	var line := ""
	if damage_type == &"":
		line = _hit_line(taken)
	else:
		line = _type_line(taken) % Glossary.damage_type_name(damage_type)
	if blocked_only:
		line = UiText.t("trig.stopped" if stopped_only else "trig.blocked")
	if route_filter != RouteFilter.DEFAULT and route_filter != RouteFilter.ATTACK:
		line = UiText.t("trig.route_only") % [line, UiText.t("trig.route_%d" % int(route_filter))]
	if source_filter != SourceFilter.ANY:
		line = UiText.t("trig.source_only") % [line, UiText.t("trig.source_%d" % int(source_filter))]
	if own_only:
		line = UiText.t("trig.own_only") % line
	if min_amount > 0.0:
		line += UiText.t("trig.min_amount") % TextTemplate.num(min_amount)
	return line


## Sentence phase, given by subclasses: after (on), before, or after a crit
const PHASE_ON := 0
const PHASE_BEFORE := 1
const PHASE_CRIT := 2


func _phase() -> int:
	return PHASE_ON


func _hit_line(taken: bool) -> String:
	if direction == Direction.FOE_TAKEN:
		return UiText.t("trig.foe_hit_taken_before" if _phase() == PHASE_BEFORE else "trig.foe_hit_taken")
	match _phase():
		PHASE_BEFORE:
			return UiText.t("trig.hit_taken_before" if taken else "trig.hit_dealt_before")
		PHASE_CRIT:
			return UiText.t("trig.crit_taken" if taken else "trig.crit_dealt")
	return UiText.t("trig.hit_taken" if taken else "trig.hit_dealt")


## One %s: the damage type name
func _type_line(taken: bool) -> String:
	if direction == Direction.FOE_TAKEN:
		return UiText.t("trig.foe_type_taken_before" if _phase() == PHASE_BEFORE else "trig.foe_type_taken")
	match _phase():
		PHASE_BEFORE:
			return UiText.t("trig.type_taken_before" if taken else "trig.type_dealt_before")
		PHASE_CRIT:
			return UiText.t("trig.type_crit_taken" if taken else "trig.type_crit_dealt")
	return UiText.t("trig.type_taken" if taken else "trig.type_dealt")


## 151：一秒命中几次 —— 受击按假定受击频率，出手按自己的出手频率
func estimated_rate(ctx: PowerContext, _cadence_hz: float) -> float:
	return ctx.hits_taken() if direction == Direction.TAKEN else ctx.hz()     # 411 对手受到：按自己的出手频率估

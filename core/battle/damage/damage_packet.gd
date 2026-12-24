## 一次伤害结算的可变账本（架构文档 4.6）。
##
## 从产生到落到血量为止，这一包伤害在管线里被逐步改写。受伤前效果拿到的就是它。
##
## [b]为什么要有这个对象[/b]：减伤不能写成「护甲」一个数。
## 「消耗 2 层格挡减免 10 点」「喝了解毒剂时中毒伤害反转成治疗」这类效果有前置条件，
## 塞不进任何一个固定字段；它们需要的是一个能在结算中途被改的账本。
##
## 全部数值都是定点。
class_name DamagePacket
extends RefCounted

var fire_seq := -1
## MARCUS-02：这一包来自武器的自主出手（连带、附魔、额外、调用、状态都不算）。【守住阵线】只认它提前释放
var auto_weapon := false
var mirror_before := 0
var mirror_after := 0

#region 输入，创建后不再改
var type: StringName = DamageTypes.PHYSICAL
## 原始值，尚未经过任何削减
var raw: int = 0
var victim: CombatantRuntime = null
## 施加方阵营；-1 表示无主（环境伤害）
var source_side: int = -1
## 来源物品 uid；0 表示来自 buff 或套装
var source_uid: int = 0
## 104：这一包是暴击（[DealDamage] 造包时掷的，raw 已经乘过暴击伤害）
var crit: bool = false
## 411（作者 11-28）：这一包伤害的**途径**。攻击 = 武器（道具的规则）出手打的那一下（含附魔追加的）；
## 持续伤害 = 状态每秒跳的；元素反应 = 反应当场打的；效果 = 其余的（反伤、神牌直接打的、【化刚为巧】补的、以血为代价）。
## 造包的效果用 [method CombatEffect.route_of] 填它
enum Route { ATTACK, DOT, REACTION, EFFECT }
var route: int = Route.EFFECT
## 106 第八节 → 411：**直接伤害 = 途径是攻击**，不再另设开关。格挡只对它生效
var direct: bool:
	get:
		return route == Route.ATTACK
## 279：这一包是真实伤害（[member DealDamage.pure]）—— 和真实伤害类型（流血）一样跳过加成、护甲、受伤前、格挡与受到伤害轴
var pure: bool = false
## 305（作者 2026-11-11 17:12）：穿透 —— 只跳过护甲吸收；火焰加成、受伤前效果、减伤、格挡、易伤照算
var penetration: bool = false
## 388 蛮神【破甲】：这一下对护甲额外增效几成（百分数）——护甲按放大后的量扣，扣完剩下的按原比例落血（先算增效，对出手方有利）
var armor_bonus: int = 0
## 388 蛮神【破甲】升级：无视守方减伤的几成（百分数；只削减伤，不碰易伤）
var ignore_reduction: int = 0
## 388 破甲升级：[member ignore_reduction] 也让格挡少算几成（开关，作者待定）
var ignore_block: bool = false
## GEAR-01：这一下整个无视格挡（和庇护，同 388）—— 蟹钳剪的第三下。进伤害事件，战报写得出来
var pierce_block: bool = false
## ARMOR-01：这一下实际由哪面盾挡（0 = 平时最高的那层）
var block_by: int = 0
## 396 技巧之神【识破】：无视几点固定减伤（定点）—— 先抵受伤前的固定减伤，剩下的抵格挡
var ignore_flat: int = 0
## SKILL-HUNDRED-01【百器】的缠手、碰撞：只让格挡（庇护）少算几点（定点），不碰别的减伤
var ignore_block_flat: int = 0
## 388 蛮神【痛觉残留】：这一下落血的几成改成之后慢慢扣（百分数；受伤前由挨打一方写）
var defer_percent: int = 0
## 411：正在跑「出手方改类型」那一遍受伤前派发（[DamageResolver] 第 1a 步）。[OnBeforeDamage] 据此只放行改类型的规则
var converting: bool = false
## 435：伤害统计用的出处（道具出手的那一下空着，靠 [member source_uid] 认）：`buff:<状态 id>`（持续伤害）、
## `card:<神牌 id>`（神的牌直接打的）、`fx:<效果类名>`（其余没有来源道具的）。只进伤害事件，不参与任何结算
var origin: String = ""
## 这一下不惊动别的规则：伤害照结算，但「挨打后」的扳机不响，也不触发挡在护甲前面的角色规则
var quiet: bool = false
#endregion

#region 管线中途写入
## 被护甲吸收掉的量（305：从减伤、格挡、易伤都算完之后的最终伤害里扣）
var absorbed: int = 0
## 本击换向增减及格挡前的对照值（定点）。
var pendulum: int = 0
var pendulum_before: int = 0
var pendulum_after: int = 0
## 受伤前效果的固定增减，负为减伤
var flat: int = 0
## 受伤前效果的百分比增减（定点），-ONE/2 即减半
var percent: int = 0
## 反转：最终结果取反，伤害变治疗
var inverted: bool = false
## 完全取消这一次
var cancelled: bool = false
## SET-01：这一下是闪过去的（取消的一种）。同一次出手的几段只有头一段记
var dodged: bool = false
## 426：是被【元素之躯】免疫掉的（飘「免疫」）
var element_immune: bool = false
## 实际被格挡挡掉的量（153：原名 armor；破绽为负）
var block: int = 0
## 411：实际被【庇护】挡掉的量（庇护比格挡高时用庇护，这时 [member block] 是 0）
var aegis: int = 0
## 最终结算量（305：护甲之前），正为伤害、负为回血；落到血量的是 final - absorbed
var final: int = 0
## 落到资源上的实际变化量（可能被上限或归零截断）
var applied: int = 0
## 388：[member defer_percent] 挪走、没当场落血的量
var deferred: int = 0
## P07-L1-07：这一下被【藏身】抵消的生命（[member CombatantRuntime.hit_ward]），不落血
var warded: int = 0
#endregion


static func create(
	p_type: StringName, p_raw: int, p_victim: CombatantRuntime,
	p_source_side: int = -1, p_source_uid: int = 0, p_route: int = Route.EFFECT, is_penetration: bool = false
) -> DamagePacket:
	var p := DamagePacket.new()
	p.type = p_type
	p.raw = p_raw
	p.victim = p_victim
	p.source_side = p_source_side
	p.source_uid = p_source_uid
	p.route = p_route
	p.penetration = is_penetration
	return p


## 411：途径是攻击（= 直接伤害）
func is_attack() -> bool:
	return route == Route.ATTACK


## 411：伤害事件 / 受伤前事件里的途径（旧日志没有 route，按 direct 推）
static func route_of_event(e: BattleEvent) -> int:
	if e.payload.has("route"):
		return int(e.payload["route"])
	return Route.ATTACK if e.get_bool(&"direct") else Route.EFFECT


static func event_is_attack(e: BattleEvent) -> bool:
	return route_of_event(e) == Route.ATTACK


func victim_side() -> int:
	return victim.side if victim != null else -1


## 受伤前效果看到的待结算量。受伤前效果据此判断「这一下够不够狠」。
## 305：护甲挪到最后，这时还没吸收 —— 就是这一下原本多重（火焰加成之后）
func pending() -> int:
	return maxi(0, raw)


func def() -> DamageTypeDef:
	return DamageTypes.get_def(type)


#region 供受伤前效果调用
func add_flat(v: int) -> void:
	flat += v


func add_percent(p: int) -> void:
	percent += p


func invert() -> void:
	inverted = not inverted


func cancel() -> void:
	cancelled = true
#endregion


func _to_string() -> String:
	return "DamagePacket(%s 原始 %.1f → 格挡 -%.1f → 最终 %.1f → 护甲 -%.1f)" % [
		type, StatMath.to_float(raw), StatMath.to_float(block),
		StatMath.to_float(final), StatMath.to_float(absorbed),
	]

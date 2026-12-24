## 园丁在战斗里的专属部分（报告 478；docs/plans/2026-12-18-gardener-cards.md 06M05、06P07、06P08）。
##
## 数由 [GardenerCards] 开战前按摆法填好：
## - [member graft]：武器每次自己出手（到点或被驱动）触发当前那一项，再轮到下一项；落空也轮，出手失败不轮。
##   主食返还这一下实际耗的耐力 30%；蔬菜得到实际直接伤害 20% 的护甲；水果治疗 15%；药材存 30% 的毒，之后三秒每秒发作一份
## - [member thorn]：每场第一次被敌方直接攻击打掉护甲，按掉的护甲反击一次
## - [member prune]：首次出手的等待缩短
class_name GardenerBattle
extends RoleBattle

const EFFECT := "garden_graft"
const ORIGIN_GRAFT := "card:card_gardener_graft"
const ORIGIN_THORN := "card:card_gardener_thorn"
const STAPLE_PCT := 30
const VEG_PCT := 20
const FRUIT_PCT := 15
const HERB_PCT := 30
const HERB_TICKS := 3

#region 牌（开战前填好）
## 【嫁接】武器 uid → [{id, group}…]
var graft: Dictionary = {}
## 【荆棘】【疏枝】的百分点；疏枝按武器 uid
var thorn := 0
var prune: Dictionary = {}
#endregion

#region 场上的状态
## 正在结算的那一下打出的直接伤害 {uid, seq, sum}；空 = 没在记
var tally: Dictionary = {}
## 武器 uid → 轮到第几项
var step: Dictionary = {}
## 药材的毒，每次一份 {at, left, ticks}
var poison: Array = []
var thorned := false
#endregion


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> GardenerBattle:
	var role := holder.get("role") as GardenerBattle
	if role == null:
		role = GardenerBattle.new()
		holder.set("role", role)
	return role


func fresh() -> RoleBattle:
	var r := GardenerBattle.new()
	r.graft = graft.duplicate(true)
	r.thorn = thorn
	r.prune = prune.duplicate()
	return r


## 有的才写
func cards() -> Dictionary:
	var out := {}
	if not graft.is_empty():
		out["graft"] = graft.duplicate(true)
	if thorn > 0:
		out["thorn"] = thorn
	if not prune.is_empty():
		out["prune"] = prune.duplicate()
	return out


func data() -> Dictionary:
	var on := cards()
	return {"garden": on} if not on.is_empty() else {}


func read(d: Dictionary) -> bool:
	var on: Dictionary = d.get("garden", {})
	thorn = int(on.get("thorn", 0))
	var rows: Dictionary = on.get("graft", {})
	for uid in rows:
		graft[int(uid)] = (rows[uid] as Array).duplicate(true)
	var cuts: Dictionary = on.get("prune", {})
	for uid in cuts:
		prune[int(uid)] = int(cuts[uid])
	return not on.is_empty()


#region 嫁接
func tracks(rc: RuleContext) -> bool:
	return rc.kind in [RuleEngine.KIND_AUTO, RuleEngine.KIND_CALL] and rc.runtime.buff == null and graft.has(rc.source_uid())


func before_effects(rc: RuleContext) -> void:
	tally = {"uid": rc.source_uid(), "seq": rc.fire_seq, "sum": 0}


## 触发当前那一项，轮到下一项
func after_effects(rc: RuleContext, stamina: int) -> void:
	var ctx := rc.battle
	var owner := rc.owner
	var dealt_fp := int(tally.get("sum", 0))
	tally = {}
	var uid := rc.source_uid()
	var row: Array = graft[uid]
	var at := int(step.get(uid, 0))
	step[uid] = (at + 1) % row.size()
	if not owner.is_alive():
		return
	var entry: Dictionary = row[at]
	var got := 0
	match String(entry["group"]):
		"staple":
			if owner.resources.has(BattleStats.RES_STAMINA):
				got = owner.resources.change(BattleStats.RES_STAMINA, _pct(stamina, STAPLE_PCT), BattleEvent.REASON_REGEN) if stamina > 0 else 0
		"veg":
			got = _pct(dealt_fp, VEG_PCT)
			DamageResolver.expand_resource(owner, BattleStats.RES_ARMOR, got, &"gardener_graft")
		"fruit":
			var hp := owner.resources.current(BattleStats.RES_HP)
			if dealt_fp > 0:
				owner.heal(ctx, _pct(dealt_fp, FRUIT_PCT))
			got = owner.resources.current(BattleStats.RES_HP) - hp
		_:
			got = _pct(dealt_fp, HERB_PCT)
			if got > 0:
				poison.append({"at": ctx.now + StatMath.ONE, "left": got, "ticks": HERB_TICKS})
	if got > 0:
		ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": EFFECT, "uid": uid, "crop": entry["id"], "group": entry["group"], "fp": got})


static func _pct(v: int, pct: int) -> int:
	@warning_ignore("integer_division")
	return maxi(0, v * pct / 100)


## 药材的毒：下一份什么时候发作
func next_due(ctx: BattleContext, _me: CombatantRuntime) -> int:
	var best := -1
	for pool: Dictionary in poison:
		if best < 0 or int(pool["at"]) < best:
			best = maxi(int(pool["at"]), ctx.now)
	return best


## 每次药材各走各的三份，最后一份带上零头
func resolve_due(ctx: BattleContext, me: CombatantRuntime) -> void:
	for pool: Dictionary in poison:
		while int(pool["ticks"]) > 0 and int(pool["at"]) <= ctx.now:
			@warning_ignore("integer_division")
			var part := int(pool["left"]) / int(pool["ticks"])
			pool["left"] = int(pool["left"]) - part
			pool["ticks"] = int(pool["ticks"]) - 1
			pool["at"] = int(pool["at"]) + StatMath.ONE
			var foe := ctx.opponent_of(me)
			if part > 0 and foe != null and foe.is_alive():
				DamageResolver.deal(ctx, foe, part, DamageTypes.POISON, -1, 0, DamagePacket.Route.DOT, ORIGIN_GRAFT)
				ctx.drain()
	poison = poison.filter(func(p: Dictionary) -> bool: return int(p["ticks"]) > 0)
#endregion


## 记嫁接要的直接伤害
func dealt(_ctx: BattleContext, _me: CombatantRuntime, packet: DamagePacket, hp_before: int) -> void:
	if not tally.is_empty() and packet.source_uid == int(tally["uid"]) and packet.fire_seq == int(tally["seq"]):
		tally["sum"] = int(tally["sum"]) + packet.absorbed + clampi(-packet.applied, 0, maxi(0, hp_before))


## 【荆棘】
func struck(ctx: BattleContext, me: CombatantRuntime, packet: DamagePacket) -> void:
	if thorn <= 0 or packet.absorbed <= 0 or thorned:
		return
	thorned = true
	var foe := ctx.opponent_of(me)
	if me.is_alive() and foe != null and foe.is_alive():
		DamageResolver.deal(ctx, foe, _pct(packet.absorbed, thorn), DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.EFFECT, ORIGIN_THORN)


## 【疏枝】：挨着作物的武器各自首次出手的等待缩短
func opening(ctx: BattleContext, me: CombatantRuntime) -> void:
	for raw in me.rules:
		var rt := raw as RuleRuntime
		if not prune.has(rt.source_uid) or rt.rule == null or not rt.rule.is_valid() or me.stopped_uids.has(rt.source_uid) \
				or not rt.rule.trigger.is_self_driven() or not rt.rule.cadence is CooldownCadence:
			continue
		var t := int(rt.state.get(CooldownCadence.READY_AT, rt.rule.cadence.next_time(RuleContext.create(ctx, me, rt), 0)))
		if t != Cadence.NEVER:
			rt.state[CooldownCadence.READY_AT] = maxi(0, roundi(t * (100 - int(prune[rt.source_uid])) / 100.0))


## 战记一行；[param item] = 出手的武器
## 战记里【嫁接】那一行
static func told(e: BattleEvent, who: String, item: String) -> String:
	return who + " " + message(e, item)


static func message(e: BattleEvent, item: String) -> String:
	return UiText.t("log.graft_%s" % e.get_name(&"group")) % [item, TextTemplate.num(snappedf(StatMath.to_float(e.get_int(&"fp")), 0.1))]

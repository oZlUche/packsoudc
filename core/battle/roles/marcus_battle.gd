## 马库斯在战斗里的专属部分（报告 478；docs/plans/2026-12-16-marcus.md）。牌的层数由 [MarcusRun] 开战前填好。
##
## - 【坚守】：实际格挡下来的量按比例回耐力
## - 轮击那一组（磨合、协同、轮休、整队、接力、轮番上阵）：看自主出手的先后，见 [method fire]
## - 【齐步】：贴着军功牌的几件一起首动，见 [method line_up]
## - 【守住阵线】：格挡储反攻，见 [method _hold_line]
## 稳手是 [DamageAmp]，不在这里
class_name MarcusBattle
extends RoleBattle

## 【守住阵线】挡下量的这么多百分比储为反攻；储到有效格挡的这么多百分比自动释放
const STORE_PCT := 40
const FULL_PCT := 200
## 释放那一下的来源标记（伤害日志 / 回放认它；储备不吃这一下）
const LINE_ORIGIN := "marcus_line"

#region 牌（开战前填好）
## 【坚守】层数
var hold := 0
## 轮击那一组的层数：{fit, combined, rotation, formation, relay, rotation_relay}。场上的先后也记在这里（每场一份）
var team: Dictionary = {}
## 【齐步】贴牌武器 uid → 朝哪边（0 上 1 右 2 下 3 左）
var directions: Dictionary = {}
## 【守纪】贴着军功牌的盾 uid → true（协防读它把副盾改成 80%、加 120% 保底）
var heads: Dictionary = {}
## 【守住阵线】
var line := false
#endregion

## 【守住阵线】这一场储下的反攻（定点）
var stored := 0
## 【接力】这一下要请谁再出一手；【轮番上阵】之后推进哪两条
var _relay: Dictionary = {}
var _followers: Array = []


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> MarcusBattle:
	var role := holder.get("role") as MarcusBattle
	if role == null:
		role = MarcusBattle.new()
		holder.set("role", role)
	return role


## 只看不放：【守纪】的贴牌盾（没有 = 空）
static func heads_of(spec: CombatantSpec) -> Dictionary:
	var role := spec.role as MarcusBattle
	return role.heads if role != null else {}


func fresh() -> RoleBattle:
	var r := MarcusBattle.new()
	r.hold = hold
	r.team = team.duplicate(true)
	r.directions = directions.duplicate()
	r.line = line
	return r


## 【整队】【接力】和星轨上的同一手
func own_line(id: String) -> int:
	match id:
		"ABCDA":
			return 25 if team.get("formation", false) else 0
		"ADCBA":
			if int(team.get("rotation_relay", 0)) > 0:
				return 1000     # 还带着换防：星轨上的没有这个，总是用自己的
			return 100 if team.get("relay", false) else 0
	return 0


func yield_line(id: String) -> void:
	team["formation" if id == "ABCDA" else "relay"] = false


#region 齐步
## 只从新建战斗单位读取首拍候选，不开战、不模拟支付。返回出手先后的 uid（不够两件 = 空）
static func opening_preview(spec: CombatantSpec) -> Array[int]:
	var out: Array[int] = []
	if spec == null or not spec.role is MarcusBattle or (spec.role as MarcusBattle).directions.size() < 2:
		return out
	var me := CombatantRuntime.from_spec(spec, 0)
	var first := (me.role as MarcusBattle)._opening_team(BattleContext.new(), me)
	if first.size() > 1:
		for pick: Dictionary in first:
			out.append(int(pick.rule.source_uid))
	return out


func line_up(ctx: BattleContext, me: CombatantRuntime) -> Dictionary:
	var first := _opening_team(ctx, me)
	var out := {}
	if first.size() < 2:
		return out
	var earliest := int(first[0].at)
	var orders: Array[int] = []
	for pick: Dictionary in first:
		earliest = mini(earliest, int(pick.at))
		orders.append(pick.rule.order)
	orders.sort()
	for i in first.size():
		var rt: RuleRuntime = first[i].rule
		rt.state[CooldownCadence.READY_AT] = earliest
		out[rt] = orders[i]
	return out


func _opening_team(ctx: BattleContext, me: CombatantRuntime) -> Array:
	var by_weapon := {}
	if directions.size() > 1:
		for rt: RuleRuntime in me.rules:
			var uid := rt.source_uid
			if not directions.has(uid) or me.stopped_uids.has(uid) or rt.buff != null:
				continue
			if rt.rule == null or not rt.rule.is_valid() or not rt.rule.trigger.is_self_driven():
				continue
			var cadence := rt.rule.cadence as CooldownCadence
			if cadence == null:
				continue
			var at := cadence.next_time(RuleContext.create(ctx, me, rt), ctx.now)
			if at == Cadence.NEVER:
				continue
			if not by_weapon.has(uid) or at < int(by_weapon[uid].at):
				by_weapon[uid] = {"at": at, "rule": rt}
	var out: Array = by_weapon.values()
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := int(directions[a.rule.source_uid])
		var db := int(directions[b.rule.source_uid])
		return da < db or (da == db and a.rule.order < b.rule.order)
	)
	return out
#endregion


#region 轮击
func tracks(rc: RuleContext) -> bool:
	return not team.is_empty() and rc.kind == RuleEngine.KIND_AUTO and rc.event == null and rc.runtime.buff == null \
		and rc.owner.tags_of(rc.source_uid()).has(&"weapon")


func launching(rc: RuleContext, stamina: int) -> void:
	_relay = fire(rc.owner, rc, rc.source_uid(), stamina, rc.runtime)


func launched(rc: RuleContext) -> void:
	var request := _relay
	_relay = {}
	if not request.has("relay_uid"):
		return
	_run_relay(rc, request)
	_followers = request.get("relay_followers", [])


func fired(rc: RuleContext) -> void:
	if _followers.is_empty():
		return
	var next := _followers
	_followers = []
	_advance(rc, next)


## 每场每侧独立。成功付款后只登记一次，伤害修正留在本次自主出手上下文
func fire(owner: CombatantRuntime, rc: RuleContext, uid: int, paid_stamina: int, rt: RuleRuntime = null) -> Dictionary:
	var tags := owner.tags_of(uid)
	var category := int(tags.has(&"melee")) - int(tags.has(&"ranged"))
	if category != 0 and category == -int(team.get("category", 0)):
		rc.amps = [DamageAmp.make(&"marcus_combined", 10 * int(team.combined), DamageAmp.When.ALWAYS, DamageAmp.At.SWING)]
	var changed: bool = team.has("last") and team.last != uid
	team.last = uid
	team.category = category

	if changed and paid_stamina > 0:
		var fit := int(team.get("fit", 0))
		var refund := roundi(paid_stamina * 0.05 * mini(5, fit)) if fit > 0 else 0
		if team.get("formation", false):
			refund += roundi(paid_stamina * 0.25)
		if refund > 0:
			var room := owner.resources.maximum(BattleStats.RES_STAMINA) - owner.resources.current(BattleStats.RES_STAMINA)
			owner.resources.change(BattleStats.RES_STAMINA, mini(refund, room), (&"marcus_team" if team.get("formation", false) else &"marcus_fit"))

	if int(team.get("rotation", 0)) > 0:
		var seen: Array = team.get("seen", [])
		if seen.size() < 3 and not seen.has(uid):
			seen.append(uid)
			team.seen = seen
			var regen := owner.base.ensure(BattleStats.REGEN_STAMINA)
			if not team.has("initial"):
				team.initial = regen.base
			regen.base = team.initial + roundi(int(team.initial) * 0.03 * mini(3, int(team.rotation)) * seen.size())
			owner.mark_dirty()

	return _relay_call(uid, rt) if team.get("relay", false) else {}


## 【接力】：最近三手来自三件不同的武器，就请第一件再出一手，三手的账清掉
func _relay_call(uid: int, rt: RuleRuntime) -> Dictionary:
	var slots: Array = team.get("relay_slots", [])
	slots.append({"uid": uid, "rt": rt})
	if slots.size() > 3:
		slots.remove_at(0)
	team.relay_slots = slots
	if slots.size() < 3:
		return {}
	var ids := {}
	for slot in slots:
		ids[int(slot["uid"])] = true
	if ids.size() < 3:
		return {}
	var out := {"relay_uid": int(slots[0]["uid"]), "relay_rt": slots[0]["rt"]}
	if int(team.get("rotation_relay", 0)) > 0:
		out["relay_followers"] = [slots[1]["rt"], slots[2]["rt"]]
	team.erase("relay_slots")
	return out


## 02P7 接力：把选出的那个来源作为额外行动立即结算一次。只免耐力、照付其他当前消耗；不动该来源自己的冷却或排程
func _run_relay(rc: RuleContext, request: Dictionary) -> void:
	var owner := rc.owner
	var foe := rc.opponent()
	if owner.dead or not owner.is_alive() or foe == null or foe.dead or not foe.is_alive():
		return
	var rt := request.get("relay_rt") as RuleRuntime
	if rt == null or rt.source_uid != int(request["relay_uid"]) or rt.rule == null or not rt.rule.is_valid() or not owner.owns_rule(rt):
		return
	var extra := RuleContext.create(rc.battle, owner, rt)
	extra.kind = RuleEngine.KIND_EXTRA
	extra.parent = rc.fire_seq
	extra.root = rc.root
	RuleEngine._settle(rc.battle, owner, rt, extra, null)


## 轮番上阵只推进已在队列中的第二、第三条实际自主规则
func _advance(rc: RuleContext, followers: Array) -> void:
	var ctx := rc.battle
	var owner := rc.owner
	if not owner.is_alive() or rc.opponent() == null or not rc.opponent().is_alive():
		return
	var rate := StatMath.from_float(0.18 * clampi(int(team.get("rotation_relay", 0)), 0, 5))
	for value in followers:
		var candidate := value as RuleRuntime
		if candidate == null or not owner.owns_rule(candidate) or owner.stopped_uids.has(candidate.source_uid):
			continue
		if candidate.rule == null or not candidate.rule.is_valid() or not candidate.rule.cadence is CooldownCadence:
			continue
		var delta := StatMath.mul(int(candidate.state.get(CooldownCadence.LAST_FULL, 0)), rate)
		if delta <= 0:
			continue
		var previous := int(candidate.state.get(CooldownCadence.READY_AT, -1))
		var ready := ctx.schedule.advance_time(candidate, delta, ctx.now)
		if ready < 0 or ready == previous:
			continue
		candidate.state[CooldownCadence.READY_AT] = ready
		ctx.log.append(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, ctx.now, owner.side, {
			"effect": &"marcus_relay_rotation", "uid": candidate.source_uid,
			"previous_ready": previous, "ready_at": ready,
		}))
#endregion


#region 格挡
func aftermath(ctx: BattleContext, me: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket) -> void:
	if me == victim:
		_recover(me, packet)
	if line and packet.origin != LINE_ORIGIN:
		_hold_line(ctx, me, victim, packet)


## 【坚守】：挡下来的每层回 10% 耐力。庇护挡的不算
func _recover(me: CombatantRuntime, packet: DamagePacket) -> void:
	if hold <= 0 or packet.block <= 0 or packet.aegis > 0 or not me.resources.has(BattleStats.RES_STAMINA):
		return
	var room := me.resources.maximum(BattleStats.RES_STAMINA) - me.resources.current(BattleStats.RES_STAMINA)
	var gain := mini(StatMath.mul(packet.block, StatMath.from_percent(10 * hold)), maxi(0, room))
	if gain > 0:
		me.resources.change(BattleStats.RES_STAMINA, gain, &"hold_guard")


## MARCUS-02【守住阵线】（质变 02P8）：每次实际格挡，把挡下量的 40% 储为反攻；储到此刻有效格挡的 200% 立即自动释放，
## 或下一次自己的武器自主出手命中时提前释放（[member DamagePacket.auto_weapon]，接力等额外发动不算）。
## 庇护、护甲、闪避不积累；每下最多储一次
func _hold_line(ctx: BattleContext, me: CombatantRuntime, victim: CombatantRuntime, packet: DamagePacket) -> void:
	if me == victim:
		if packet.block > 0 and packet.aegis <= 0 and me.is_alive():
			stored += StatMath.mul(packet.block, StatMath.from_percent(STORE_PCT))
			var full := StatMath.mul(maxi(0, me.stat(BattleStats.BLOCK)), StatMath.from_percent(FULL_PCT))
			if full > 0 and stored >= full:
				_release(ctx, me)
	elif packet.auto_weapon and packet.route == DamagePacket.Route.ATTACK and packet.source_side == me.side \
			and stored > 0 and me.is_alive() and packet.final > 0:
		_release(ctx, me)


## 释放 = 一次等于储备的普通物理攻击（来源编号 0），然后清空。不耗耐、不算出手（不发 ITEM_FIRED，所以不算轮击 / 接力），
## 这一下被挡也不会再储（不连锁）
func _release(ctx: BattleContext, me: CombatantRuntime) -> void:
	var amount := stored
	stored = 0
	var foe := ctx.opponent_of(me)
	if amount > 0 and foe != null and not foe.dead:
		DamageResolver.deal(ctx, foe, amount, DamageTypes.PHYSICAL, me.side, 0, DamagePacket.Route.ATTACK, LINE_ORIGIN)
#endregion

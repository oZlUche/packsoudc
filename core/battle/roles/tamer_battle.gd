## 驯兽师在战斗里的专属部分（报告 478）。数由 [TamerCards] 开战前填好。
##
## 【训哨】宠物首次出手提前（最早开战时）；【头狼】头狼每次自主出手，其余宠物的冷却各推进自身间隔的 10%。
## 只推进已排进队列的冷却型规则；被推进的那一下照常出手，不再引出另一次推进（只有头狼的自主出手会推进）
class_name TamerBattle
extends RoleBattle

const EFFECT := &"tamer_lead"
const PCT := 10

## 【训哨】宠物 uid → 首次出手提前多少（定点秒）
var early: Dictionary = {}
## 【头狼】的 uid（0 = 没有）、其余宠物
var lead := 0
var pack: Array[int] = []


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> TamerBattle:
	var role := holder.get("role") as TamerBattle
	if role == null:
		role = TamerBattle.new()
		holder.set("role", role)
	return role


func fresh() -> RoleBattle:
	var r := TamerBattle.new()
	r.early = early.duplicate()
	r.lead = lead
	r.pack = pack.duplicate()
	return r


func data() -> Dictionary:
	var out := {}
	if not early.is_empty():
		out["pet_early"] = early.duplicate()
	if lead != 0:
		out["tamer_lead"] = {"uid": lead, "pets": pack.duplicate()}
	return out


func read(d: Dictionary) -> bool:
	var raw: Dictionary = d.get("pet_early", {})
	for k in raw:
		early[int(k)] = int(raw[k])
	var row: Dictionary = d.get("tamer_lead", {})
	lead = int(row.get("uid", 0))
	for u in row.get("pets", []):
		pack.append(int(u))
	return not raw.is_empty() or lead != 0


func first_wait(rc: RuleContext, wait: int) -> int:
	return maxi(0, wait - int(early.get(rc.source_uid(), 0)))


func fired(rc: RuleContext) -> void:
	if lead == 0 or lead != rc.source_uid():
		return
	var ctx := rc.battle
	var owner := rc.owner
	for candidate: RuleRuntime in owner.rules:
		if candidate.buff != null or not pack.has(candidate.source_uid) or owner.stopped_uids.has(candidate.source_uid):
			continue
		if candidate.rule == null or not candidate.rule.is_valid() or not candidate.rule.cadence is CooldownCadence:
			continue
		var previous := int(candidate.state.get(CooldownCadence.READY_AT, -1))
		if previous < 0:
			continue
		var its := RuleContext.create(ctx, owner, candidate)
		@warning_ignore("integer_division")
		var delta := (candidate.rule.cadence as CooldownCadence)._duration(its) * PCT / 100
		if delta <= 0:
			continue
		var ready := ctx.schedule.advance_time(candidate, delta, ctx.now)
		if ready < 0 or ready == previous:
			continue
		candidate.state[CooldownCadence.READY_AT] = ready
		ctx.log.append(BattleEvent.make(BattleEvent.EFFECT_RESOLVED, ctx.now, owner.side, {
			"effect": EFFECT, "uid": candidate.source_uid, "previous_ready": previous, "ready_at": ready,
		}))

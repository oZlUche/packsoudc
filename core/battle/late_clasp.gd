## UNIQUE-02【迟到扣】（设计稿 docs/plans/2026-12-23-rule-breakers-2.md）：增益槽上的武器前 [constant HOLD] 不出手，
## 到点把攒下的次数一口气打出来，攒了几下每一下就加几个 [constant EACH_PCT]%，每下隔 [constant GAP]、照付消耗；付不起就停，剩下的作废。之后接着原来的节拍走。
##
## 攒几下不另外算：武器自己的冷却照走，每轮到一次记一下（[method hold]），所以开场的急速、预紧、轮读都算在内。
## 没挥出去的那几下不碰【寒冷】：不被它拖慢，也不消耗它的层数
class_name LateClasp
extends RefCounted

const HOLD := 4 * StatMath.ONE
@warning_ignore("integer_division")
const GAP := StatMath.ONE / 5
## 每攒一下，打出来的每一下伤害加百分之几（攒得越多越重）
const EACH_PCT := 20

## 规则状态里的键
const SAVED := &"clasp_saved"     # 攒了几下
const WAIT := &"clasp_wait"       # 下一次轮到已经在 4 秒之后，只等到点
const TOTAL := &"clasp_total"     # 一共攒了几下
const DONE := &"clasp_done"       # 已经放开
const LEFT := &"clasp_left"       # 还剩几下没打
const NEXT := &"clasp_next"       # 没有它的话，4 秒之后头一次轮到是几时


static func _manages(owner: CombatantRuntime, rt: RuleRuntime) -> bool:
	return rt.buff == null and not owner.breakers.is_empty() and rt.rule.cadence is CooldownCadence \
		and (owner.breakers.get(RuleBreakers.CLASPED, {}) as Dictionary).has(rt.source_uid)


## 前 4 秒这件武器什么都不做：被别的事带动、被调用、白送的一下都不行。「开战时」不是出手，照旧
static func holds(owner: CombatantRuntime, rt: RuleRuntime, now: int, event: BattleEvent = null) -> bool:
	return now < HOLD and rt.buff == null and not owner.breakers.is_empty() \
		and (owner.breakers.get(RuleBreakers.CLASPED, {}) as Dictionary).has(rt.source_uid) \
		and (event == null or event.name != BattleEvent.BATTLE_START)


## 时间轮轮到它了。返回 true = 这一下攒着（已经重新排好队），false = 照常出手
static func hold(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> bool:
	if not _manages(owner, rt) or rt.state.has(DONE):
		return false
	var st := rt.state
	var waiting := bool(st.get(WAIT, false))
	var saved := int(st.get(SAVED, 0))
	if ctx.now < HOLD:
		if not waiting:
			(rt.rule.cadence as CooldownCadence).idle(rc, ctx.now)
			st[SAVED] = saved + 1
		var next := int(st.get(CooldownCadence.READY_AT, HOLD))
		if waiting or next > HOLD:
			if not waiting:
				st[NEXT] = next
			st[WAIT] = true
			next = HOLD
		st[CooldownCadence.READY_AT] = next
		ctx.schedule.push(maxi(next, ctx.now + 1), rt)
		_emit(ctx, owner, rt, {"phase": "save", "ready_at": next})
		return true
	st[DONE] = true
	if saved == 0 and not waiting:
		return false     # 头一下本来就在 4 秒之后：没有攒下的，照原样
	if not waiting:
		saved += 1     # 正好第 4 秒轮到的那一下
		(rt.rule.cadence as CooldownCadence).idle(rc, ctx.now)
		st[NEXT] = st[CooldownCadence.READY_AT]
	st[LEFT] = saved
	st[TOTAL] = saved
	st.erase(CycleCadence.INDEX)     # 轮读的从第一颗读起
	st[CooldownCadence.READY_AT] = ctx.now
	_emit(ctx, owner, rt, {"phase": "burst", "count": saved})
	return false


## 冷却刚提交：后面还有攒下的，下一次就是 0.2 秒后；打完了接回原来的节拍
static func after_commit(ctx: BattleContext, rt: RuleRuntime, rc: RuleContext) -> void:
	var left := int(rt.state.get(LEFT, 0))
	if left <= 0:
		return
	rt.state[LEFT] = left - 1
	rc.clasp_mult = 1.0 + int(rt.state[TOTAL]) * EACH_PCT / 100.0
	rt.state[CooldownCadence.READY_AT] = ctx.now + GAP if left > 1 else _back(ctx, rt)


static func _back(ctx: BattleContext, rt: RuleRuntime) -> int:
	return maxi(int(rt.state[NEXT]), ctx.now + GAP)


## 付不起：剩下的作废，接回原来的节拍
static func after_settle(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, fired: bool) -> void:
	var left := int(rt.state.get(LEFT, 0))
	if fired or left <= 0:
		return
	rt.state[LEFT] = 0
	rt.state[CooldownCadence.READY_AT] = _back(ctx, rt)
	_emit(ctx, owner, rt, {"phase": "lost", "count": left + 1, "ready_at": rt.state[CooldownCadence.READY_AT]})


static func _emit(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, more: Dictionary) -> void:
	more.merge({"effect": String(RuleBreakers.CLASP), "uid": rt.source_uid})
	ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, more)

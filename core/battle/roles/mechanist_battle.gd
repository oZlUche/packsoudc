## 机关师在战斗里的专属部分（报告 478）。机关匣里谁带谁、各牌几层由 [MechanistRun] 开战前填好。
##
## 匣内右侧的主动件自主出手一次 = 一轮：按顺序带动左侧各件（各付各的耐力），成功的再沿匣外的齿轮传出去。
## 传动的路线在 [code]core/battle/gear_train.gd[/code]，左侧放材料时的效果在 [code]core/battle/gear_material_effect.gd[/code]
class_name MechanistBattle
extends RoleBattle

const Train := preload("res://core/battle/gear_train.gd")
const Matter := preload("res://core/battle/gear_material_effect.gd")
## 记在主动件规则状态里：这一轮、上一轮原定等几秒（蓄力按它算，接续和擒纵改的是就绪时刻）
const PLAN_CUR := &"cd_plan_cur"
const PLAN_PREV := &"cd_plan_prev"

#region 牌（开战前填好）
## 牌名 → 层数，另有 materials（左侧材料 uid → 种类）、network（匣外的传动图）、energy / loss（进化攒下的）
var cards: Dictionary = {}
## 主动件 uid → 它带动的各件（按先后）
var drives: Dictionary = {}
## 主动件 uid → 冷却 ×几
var periods: Dictionary = {}
## 【飞轮】uid → 被带动时伤害多百分之几
var bonus: Dictionary = {}
## 【预紧】首次等待减半
var preload_first := false
## 【调校】被带动时少耗百分之几耐力
var discount := 0
## 【双向传动】从动件 uid → 自己出手时只付百分之几耐力
var own_pay: Dictionary = {}
#endregion

#region 场上的状态
## 已经带动成功过的件（【增压】只加第一次）
var used: Dictionary = {}
## 【离合】从动件 uid → 欠着的那一下 {need, source, factor, parent, root}
var pending: Dictionary = {}
## 材料攒下的零头
var material: Dictionary = {}
## 【回收】主动件这一下自己付了多少耐力；这一轮有没有件因为缺耐力没带动
var driver_paid := 0
var _short := false
## 正在往匣外传（不吃调校）；正在补欠着的那一下
var _outer := false
var _resuming := false
#endregion


## [CombatantSpec] 或 [CombatantRuntime] 上的那一份；没有就现放一份
static func of(holder: RefCounted) -> MechanistBattle:
	var role := holder.get("role") as MechanistBattle
	if role == null:
		role = MechanistBattle.new()
		holder.set("role", role)
	return role


func fresh() -> RoleBattle:
	var r := MechanistBattle.new()
	r.cards = cards
	r.drives = drives.duplicate()
	r.periods = periods.duplicate()
	r.bonus = bonus.duplicate()
	r.preload_first = preload_first
	r.discount = discount
	r.own_pay = own_pay
	return r


#region 主动件的冷却
func period(rc: RuleContext, wait: int) -> int:
	return maxi(1, roundi(wait * float(periods[rc.source_uid()]))) if periods.has(rc.source_uid()) else wait


func first_wait(rc: RuleContext, wait: int) -> int:
	var uid := rc.source_uid()
	if drives.has(uid):
		rc.state()[PLAN_CUR] = StatMath.to_float(wait)
	return maxi(1, roundi(wait * 0.5)) if preload_first and periods.has(uid) else wait


func recharging(rc: RuleContext, wait: int) -> void:
	if drives.has(rc.source_uid()):
		var st := rc.state()
		st[PLAN_PREV] = st.get(PLAN_CUR, StatMath.to_float(wait))
		st[PLAN_CUR] = StatMath.to_float(wait)
#endregion


#region 带动一轮
func tracks(rc: RuleContext) -> bool:
	return int(cards.get("recycle", 0)) > 0 and rc.kind == RuleEngine.KIND_AUTO and rc.event == null and drives.has(rc.source_uid())


func launching(_rc: RuleContext, stamina: int) -> void:
	driver_paid = stamina


func acted(rc: RuleContext) -> void:
	if drives.has(rc.source_uid()):
		drive(rc, drives[rc.source_uid()])


## 只有自主动作发起一轮，复动不参与计拍。顺序由机关匣局部坐标决定。
func drive(driver: RuleContext, targets: Array) -> void:
	_short = false
	var own_paid := driver_paid
	driver_paid = 0
	if targets.is_empty():
		return
	var me := driver.owner
	var state := driver.state()
	var shift := int(cards.get("shift", 0))
	if shift > 0:
		state["half"] = not state.get("half", false)
		if state.half:
			state["half_period"] = state.get(PLAN_PREV, 0.0)
			_escape(driver, state)
			return
	var turn := int(state.get("rounds", 0)) + 1
	state["rounds"] = turn
	var success: Array[int] = []
	var multipliers := {}
	var paid_total := 0
	var charge := charge_factor(driver, shift)
	for uid: int in targets:
		if pending.has(uid):
			continue
		var factor := 1.6 if shift > 0 else 1.0
		factor *= charge
		if not used.has(uid):
			factor *= 1.0 + 0.18 * int(cards.get("pressure", 0))
		if not success.is_empty():
			factor *= 1.0 + 0.08 * int(cards.get("resonance", 0))
		elif turn % 3 == 0:
			factor *= 1.0 + 0.20 * int(cards.get("pawl", 0))
		var idx := driver.battle.calls.size()
		if _call(driver, uid, factor):
			var record := driver.battle.calls[idx]
			paid_total += int(record.spent.get(String(BattleStats.RES_STAMINA), 0))
			success.append(uid)
			multipliers[uid] = factor
			used[uid] = true
	if cards.has("network"):
		_outer = true
		Train.send(cards, success, charge * (1.6 if shift > 0 else 1.0), func(uid: int, power: float) -> bool: return _call(driver, uid, power))
		_outer = false
	var complete := success.size() == targets.size()
	if int(cards.get("timing", 0)) > 0:
		state["streak"] = int(state.get("streak", 0)) + 1 if complete else 0
		state["cost"] = int(state.get("cost", 0)) + paid_total if complete else 0
		if state.streak == 3:
			me.resources.change(BattleStats.RES_STAMINA, roundi(state.cost * 0.25), &"gear_timing")
			state.streak = 0
			state.cost = 0
	if int(cards.get("relay", 0)) > 0 and complete and driver.kind == RuleEngine.KIND_AUTO:
		_relay(driver, state)
	if not success.is_empty() and int(cards.get("repeat", 0)) > 0 and driver.roll("gear_repeat", 1, 100) <= int(cards.get("repeat", 0)) * 10:
		for uid in success:
			_call(driver, uid, multipliers[uid])
	if _short and own_paid > 0:
		var refund := roundi(own_paid * 0.25 * int(cards.get("recycle", 0)))
		if refund > 0:
			me.resources.change(BattleStats.RES_STAMINA, refund, &"gear_recycle")


## 带动一件：左侧放的是材料就放材料的效果，否则让那件自己出一手
func _call(driver: RuleContext, uid: int, factor: float) -> bool:
	var kind := String((cards.get("materials", {}) as Dictionary).get(uid, ""))
	if kind == "" or driver.call_done or driver.kind != RuleEngine.KIND_AUTO or driver.owner.dead:
		return RuleEngine._call_target(driver, uid, factor, false, _resuming)
	var rec := RuleEngine._call_rec(driver, uid)
	rec["material"] = kind
	rec["spent"] = {}
	rec["ok"] = Matter.fire(driver.battle, driver.owner, uid, kind, factor)
	return RuleEngine._record_call(driver.battle, driver.owner, rec)


func price(rc: RuleContext, key: StringName, amount: int) -> int:
	if key == BattleStats.RES_STAMINA and rc.kind == RuleEngine.KIND_AUTO and own_pay.has(rc.source_uid()):
		return roundi(amount * int(own_pay[rc.source_uid()]) / 100.0)
	if rc.kind != RuleEngine.KIND_CALL or _outer or key != BattleStats.RES_STAMINA:
		return amount
	return roundi(amount * (100 - discount) / 100.0 * pow(0.9, int(cards.get("energy", 0))))


func call_damage(rc: RuleContext, hit: float) -> float:
	return hit * (100 + int(bonus.get(rc.source_uid(), 0))) / 100.0


## 蓄力：按发出本轮的来源计划间隔放大左件。换挡取实际排程两拍之和，预紧首拍仍按完整冷却。
func charge_factor(driver: RuleContext, shift: int) -> float:
	if int(cards.get("charge", 0)) <= 0 or driver.kind != RuleEngine.KIND_AUTO or not driver.runtime.rule.cadence is CooldownCadence:
		return 1.0
	var state := driver.state()
	var seconds := float(state.get(PLAN_PREV, 0.0))
	if shift > 0:
		seconds += float(state.get("half_period", 0.0))
	return pow(2.0, maxf(0.0, seconds - 0.6) / 1.5) if seconds > 0.0 else 1.0


## 接续：仅在完整成功轮后把该来源下一次自主间隔缩短 10%。只改下一拍，不累乘。
func _relay(driver: RuleContext, state: Dictionary) -> void:
	if _hasten(driver, state, 0.9):
		state[PLAN_CUR] = StatMath.to_float(int(state[CooldownCadence.READY_AT]) - driver.battle.now)


## 擒纵：每个定时来源前 N 次成功换挡跳拍后，把下一次自主等待缩短 30%。
## 只改就绪时刻，不改计划间隔，所以蓄力仍按原定两拍计算。
func _escape(driver: RuleContext, state: Dictionary) -> void:
	var jumps := int(state.get(&"escape_jumps", 0))
	if driver.kind == RuleEngine.KIND_AUTO and jumps < clampi(int(cards.get("escape", 0)), 0, 3) and _hasten(driver, state, 0.7):
		state[&"escape_jumps"] = jumps + 1


## 这个来源还要等的时间 ×[param keep]；不是冷却型、已经到点就不动
static func _hasten(driver: RuleContext, state: Dictionary, keep: float) -> bool:
	var next := int(state.get(CooldownCadence.READY_AT, -1))
	var now := driver.battle.now
	if not driver.runtime.rule.cadence is CooldownCadence or next <= now:
		return false
	state[CooldownCadence.READY_AT] = now + maxi(1, roundi(float(next - now) * keep))
	return true
#endregion


#region 离合与回收
## 缺耐力没带动：记一笔给【回收】；有【离合】、别的消耗都付得起，就欠着等耐力回来
func call_refused(driver: RuleContext, rc: RuleContext, costs: Array, short: Cost) -> void:
	if _outer or _resuming or not short is ResourceCost or (short as ResourceCost).resource_key != BattleStats.RES_STAMINA:
		return
	_short = true
	if int(cards.get("clutch", 0)) <= 0:
		return
	var rest: Array = []
	var need := 0
	for cost: Cost in costs:
		if cost is ResourceCost and (cost as ResourceCost).resource_key == BattleStats.RES_STAMINA:
			need += (cost as ResourceCost).need(rc)
		else:
			rest.append(cost)
	if RuleEngine.unpaid(rest, rc) == null and need > rc.owner.resources.current(BattleStats.RES_STAMINA):
		pending[rc.source_uid()] = {"need": need, "source": driver.source_uid(),
			"factor": rc.drive_mult, "parent": driver.fire_seq, "root": driver.root}


## 耐力够了就补上欠着的，按首次挂起顺序。同一调用不重复积攒次数或触发驱动。
func interject(ctx: BattleContext, me: CombatantRuntime) -> bool:
	if pending.is_empty():
		return false
	for uid: int in pending.keys():
		if me.dead or pending.is_empty():
			break
		var row: Dictionary = pending[uid]
		if me.resources.current(BattleStats.RES_STAMINA) < int(row.need):
			continue
		var source := RuleEngine._own_rule(me, row.source)
		if source != null and ItemHold.holds(me, source, ctx.now):
			continue     # 停着的那件等停完再推
		pending.erase(uid)
		if source == null:
			continue
		var driver := RuleContext.create(ctx, me, source)
		driver.fire_seq = row.parent
		driver.root = row.root
		_resuming = true
		if _call(driver, uid, row.factor):
			used[uid] = true
		_resuming = false
	return true


## 按现在的回复速度，欠着的最早哪一刻付得起；带它的那件停着，就等停完那一刻（CHK-1225-187：报「现在」会让时间不再往前走）
func next_due(ctx: BattleContext, me: CombatantRuntime) -> int:
	if pending.is_empty() or me.dead:
		return -1
	var key := BattleStats.RES_STAMINA
	var rate := StatMath.mul(me.stat(BattleStats.regen_of_resource(key), 0), me.regen_kept(key))
	var best := -1
	for row: Dictionary in pending.values():
		var need := int(row.need)
		var gap := need - me.resources.current(key)
		var due := ctx.now
		if gap > 0:
			if rate <= 0 or need > me.resources.maximum(key):
				continue
			due += ceili(float(gap) * StatMath.ONE / rate)
		var source := RuleEngine._own_rule(me, row.source)
		if source != null and ItemHold.holds(me, source, due):
			due = maxi(due, int(me.held.get(source.source_uid, 0)))
			if ItemHold.holds(me, source, due):
				continue     # 掉到冰下、被抓走、扔出去的：回来那一刻另有时刻
		if best < 0 or due < best:
			best = due
	return best
#endregion

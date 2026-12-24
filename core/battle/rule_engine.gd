## 四层规则的求值（架构文档 4.4）。[BattleSim] 只负责推进时间，求值全在这里。
class_name RuleEngine
extends RefCounted

#region 发动类型（P04-4，Q108）
## 自己按频率到点发动（时间轮弹出）。只有它能驱动调用（Q67）
const KIND_AUTO := &"auto"
## 听别的事件连带发动（「其他道具出手时」「受伤时」…）
const KIND_CHAIN := &"chain"
## 附在宿主上、听宿主自己出手的那几条（附魔、毒箭挂给弓的，108）
const KIND_ENCHANT := &"enchant"
## 额外行动：不付消耗、不动冷却的立即出手（蛮神【以血还血】、技巧之神，[method fire_free]）
const KIND_EXTRA := &"extra"
## 被调用（[CallItem]，[method call_linked]）
const KIND_CALL := &"call"
## 复制：现有内容里没有复制机制，类型先留着，回放和统计按它分类
const KIND_COPY := &"copy"
#endregion

const Garden := preload("res://core/battle/garden_battle.gd")


## 把一条事件派发给双方的所有规则。
##
## 遍历顺序固定：先 side 0 后 side 1，各方内部按规则登记顺序 ——
## 登记顺序来自编译期按 uid 升序的物品遍历，因此整体是确定性的。
## 自发型规则：不经由事件，直接求值（跳过时机层）。由 [BattleSim] 在排定时刻调用。
##
## [b]无论最终是否真的放出效果，都会重新排进时间轮。[/b]
## 这正是「每次尝试使用后都重算冷却」—— 消耗付不起也照样走冷却。
static func fire_scheduled(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime) -> bool:
	var rule := rt.rule
	if rule == null or not rule.is_valid():
		return false
	var rc := RuleContext.create(ctx, owner, rt)
	rc.kind = KIND_AUTO
	if LateClasp.hold(ctx, owner, rt, rc):
		return false     # UNIQUE-02：攒着，到第 4 秒再打

	if not rule.cadence.can_fire(rc, ctx.now):
		# 理论上不该发生（是按就绪时刻弹出的）。保险起见也要重新入堆，
		# 否则这条规则会永远消失
		_reschedule(ctx, owner, rt, rc)
		if ctx.trace != null:
			_trace(ctx, rt, rc, BattleTrace.RULE_SKIP, {"reason": "cadence"})
		return false
	rule.cadence.commit(rc, ctx.now)
	LateClasp.after_commit(ctx, rt, rc)
	var relay_followers := []
	var fired := _settle(ctx, owner, rt, rc, null, relay_followers)
	LateClasp.after_settle(ctx, owner, rt, fired)
	if fired and owner.orion and rt.buff == null and owner.tags_of(rt.source_uid).has(&"weapon"):
		owner.orion = false
		if owner.is_alive() and rc.opponent() != null and rc.opponent().is_alive() and owner.owns_rule(rt):
			var bonus := RuleContext.create(ctx, owner, rt)
			bonus.kind = KIND_EXTRA
			bonus.root = rc.root
			bonus.parent = rc.fire_seq
			_settle(ctx, owner, rt, bonus, null)
	if fired and rt.buff == null and owner.gear_drives.has(rt.source_uid):
		_drive(rc, owner.gear_drives[rt.source_uid])
	if fired and rt.buff == null and owner.shuttle.has(rt.source_uid):
		ShuttleCase.pull(rc)     # BAG-PACK-03
	if owner.trick != null:
		owner.trick.after_fire(rc, fired)     # HUNTER-02
	_reschedule(ctx, owner, rt, rc)
	if fired and rt.buff == null and not owner.exhibit.is_empty():
		preload("res://core/battle/exhibit_battle.gd").on_fire(ctx, owner, rt.source_uid)     # COLLECTOR-08 发条盒
	if fired and rt.buff == null and not owner.tamer_lead.is_empty() and int(owner.tamer_lead.get("uid", 0)) == rt.source_uid:
		preload("res://core/battle/tamer_lead.gd").advance(ctx, owner)     # TAMER-02【头狼】
	if not relay_followers.is_empty():
		_advance_marcus_relay(ctx, owner, rc.opponent(), relay_followers)
	# 175 补充四：流血这类「每次结算后减半」的状态 —— 自己的周期规则跳完一次就减半（扣层那条不算）
	if fired and rt.buff != null and rt.buff.def.decay_halve_on == BuffDef.HALVE_TICK and rt.rule != rt.buff.def.decay_rule():
		@warning_ignore("integer_division")
		owner.decay_buff(ctx, rt.buff, rt.buff.stacks / 2)
	return fired


## 只遍历**订阅了该事件**的规则，而不是全部规则。
##
## 朴素做法是扫全部规则再让每条自己判断，那样每个事件都要给每条规则分配一个
## RuleContext，绝大多数当场丢弃。索引把它降到 O(订阅者)。
static func dispatch(ctx: BattleContext, event: BattleEvent) -> void:
	var subs := ctx.subscribers_of(event.name)
	if subs.is_empty():
		return
	# 复制一份再遍历：效果可能施加或移除 buff 从而重建索引，
	# 边遍历边改会漏掉或重复。规则集的变化从下一条事件开始生效。
	for rule_rt in subs.duplicate():
		var rt := rule_rt as RuleRuntime
		if rt.born > event.seq:
			continue     # 175：这条规则是在这条事件发出之后才出生的（被这一下施加的 buff），不听它
		evaluate(ctx, ctx.sides[rt.owner_side], rt, event)


## 四层求值。返回是否真的执行了效果。
##
## [b]顺序不可调换，且消耗与频率刻意不原子：[/b]
## 冷却先提交（清零），再检查消耗；付不起则跳过效果，冷却已经走了。
## 否则武器会在耐力回满的那一瞬间立刻打出，耐力不足毫无代价。
## 这不是疏忽，见架构文档 4.4。
static func evaluate(
	ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, event: BattleEvent
) -> bool:
	var rule := rt.rule
	if rule == null or not rule.is_valid():
		return false

	if ItemHold.holds(owner, rt, ctx.now):
		return false     # 被停住的那件（落雷、司拍），这段时间不会被带动
	if LateClasp.holds(owner, rt, ctx.now, event):
		return false     # UNIQUE-02
	var rc := RuleContext.create(ctx, owner, rt)
	rc.event = event
	# P04-4：听宿主自己出手的是附魔类，别的都是连带；父事件就是触发它的这条
	var own_fire := event.name == BattleEvent.ITEM_FIRED and event.side == owner.side and event.get_int(&"uid") == rt.source_uid and rt.source_uid != 0
	rc.kind = KIND_ENCHANT if own_fire else KIND_CHAIN
	rc.parent = event.seq
	rc.root = ctx.root_of(event.seq)
	ctx.note_root(event)

	# 1. 时机
	if not rule.trigger.matches(rc, event):
		return false

	# 2. 频率（计数类的「攒够 N 次」在消耗层，见 [Cost.on_attempt]；附加规则不许有消耗，就用 [method Cadence.on_chance] 数）
	rule.cadence.on_chance(rc, ctx.now)
	if not rule.cadence.can_fire(rc, ctx.now):
		if ctx.trace != null:
			_trace(ctx, rt, rc, BattleTrace.RULE_SKIP, {"reason": "cadence", "event": String(event.name)})
		return false
	rule.cadence.commit(rc, ctx.now)

	# 3、4. 消耗与内容
	return _settle(ctx, owner, rt, rc, event)


## 频率放行之后的后半段，自发型与事件型共用：消耗 → 出手事件 → 效果。返回是否真的执行了效果。
## 消耗这一层内部原子：全过才逐个扣，不允许半付款；但与上面的频率刻意不原子（冷却已经清零），见 [method evaluate]
static func _settle(
	ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext,
	event: BattleEvent, relay_followers: Array = []
) -> bool:
	var rule := rt.rule
	var all_costs := rule.effective_costs()
	if rc.kind == KIND_EXTRA:
		all_costs = all_costs.filter(func(c: Cost) -> bool: return not (c is ResourceCost and c.resource_key == BattleStats.RES_STAMINA))
	if rule.free_when_loaded and owner.is_loaded(rt.source_uid):
		all_costs = _conditions_only(all_costs)     # 247：装着晶石的法杖不耗耐力
	for cost in all_costs:
		(cost as Cost).on_attempt(rc)
	var team_auto := not owner.marcus_team.is_empty() and rc.kind == KIND_AUTO and event == null and rt.buff == null and owner.tags_of(rt.source_uid).has(&"weapon")
	var short := unpaid(all_costs, rc)
	if short != null:
		if ctx.trace != null:
			_trace(ctx, rt, rc, BattleTrace.RULE_SKIP, {"reason": "cost", "cost": short.trace_info(rc), "kind": String(rc.kind), "parent": rc.parent})
		_emit_skipped(ctx, owner, rt, rc, short)
		return false
	var recycle := owner.gear_cards.get("recycle", 0) as int
	var track_payment := rc.opponent() != null and rc.opponent().mirror != null
	var graft := not owner.garden.is_empty() and Garden.grafts(owner, rc)     # GARDENER-03
	var before := _resources_of(owner) if ctx.trace != null or track_payment or recycle > 0 or team_auto or graft else {}
	for cost in all_costs:
		(cost as Cost).pay(rc)
	var stamina_paid := 0
	if before.has("stamina"):
		stamina_paid = maxi(0, int(before.get("stamina", 0)) - owner.resources.current(BattleStats.RES_STAMINA))
	var relay_request := {}
	if recycle > 0:
		rc.drive_paid = stamina_paid
	if track_payment:
		rc.paid_positive = _spent(before, _resources_of(owner)).values().any(func(v): return v > 0)
	if ctx.trace != null:
		_trace(ctx, rt, rc, BattleTrace.RULE_FIRE, {"costs": all_costs.map(func(c): return (c as Cost).trace_info(rc)),
			"kind": String(rc.kind), "parent": rc.parent, "spent": _spent(before, _resources_of(owner))})

	if team_auto:
		relay_request = preload("res://core/battle/marcus_team.gd").fire(owner, rc, rt.source_uid, stamina_paid, rt)

	# 物品出手。连带触发靠监听这条事件，不需要任何特例。
	# 108：**听自己出手的规则不算再出手一次** —— 附加规则（毒箭挂给弓的、日神附魔）以宿主身份跑、听的就是宿主的出手；
	# 它要是再发一条宿主的 ITEM_FIRED，就会再触发自己，一直连锁到 max_chain 被截断（一击挂几十层毒 / 几十次附火）。
	# 自发型（event 为 null）天然不是
	# 292：再推一步 —— 一次出手带起来的这一串里，每件最多出手一次；已经出过手的件再被这一串触发，效果照放、不再发出手。
	# 两把阔剑互相「其他道具出手时」攒下一下：不拦就 A→B→A→B 直到 max_chain 截断，同一刻别的事件也一起被清掉
	if rt.source_uid != 0:
		var root := _claim(ctx, event, chain_key(owner.side, rt.source_uid))
		if root != CLAIMED:
			var payload := _fired_payload(rt, rc)
			if root >= 0:
				payload[CHAIN] = root
			_emit_fired(ctx, owner, rt, rc, payload)
		else:
			_note_loop(ctx, owner, rt, rc)

	# 内容。同一条规则的多个效果共用上面那一次消耗
	if graft:
		Garden.begin(owner, rc)
	_apply_effects(ctx, rc, rule.effects)
	if graft:
		Garden.finish(ctx, owner, rc, stamina_paid)
	if RuleBreakers.echoes(rc):
		_echo(ctx, owner, rc, rule.effects)
	if team_auto and relay_request.has("relay_uid"):
		_run_marcus_relay(ctx, owner, rc, relay_request)
		relay_followers.append_array(relay_request.get("relay_followers", []))
	_again(ctx, owner, rt, rc)
	return true


## GLOVE-01 左手的手套：掷中了，同一件不耗耐再出一次
static func _again(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> void:
	var more := Gloves.again(rc)
	if more != null:
		_settle(ctx, owner, rt, more, null)


## P04-4：发出手事件，带上发动类型、父事件、根事件，记进 [member BattleContext.event_meta]。自主那一下自己就是根
static func _emit_fired(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext, payload: Dictionary) -> void:
	var seq := ctx.event_seq
	if rc.root < 0:
		rc.root = seq
	payload["kind"] = String(rc.kind)
	payload["root"] = rc.root
	if rc.parent >= 0:
		payload["parent"] = rc.parent
	ctx.event_meta[seq] = {"parent": rc.parent, "root": rc.root, "name": String(BattleEvent.ITEM_FIRED), "kind": String(rc.kind), "uid": rt.source_uid, "side": owner.side}
	ctx.emit(BattleEvent.ITEM_FIRED, owner.side, payload)
	for side: CombatantRuntime in ctx.sides:     # ELITE-03 提鸟笼的、听冰人
		if side.trick != null:
			side.trick.item_fired(ctx, owner.side, rt.source_uid, owner.tags_of(rt.source_uid).has(&"weapon"))
	rc.fire_seq = seq
	WeaponHabits.on_fired(ctx, owner, rt)     # WEAPON-01 拦路长枪
	WeaponHabits.on_strike(ctx, owner, rt)
	Gloves.on_fired(ctx, owner, rc)     # GLOVE-01 铁手套
	if rc.paid_positive and rc.opponent() != null and rc.opponent().mirror != null:
		rc.opponent().mirror.register(rc)


## P04-4：效果在这一下的因果里放（效果发出的事件都挂在它下面）。没发出手事件的（buff、套装规则、被 292 拦下的）挂在父事件下；都没有就不挂
static func _apply_effects(ctx: BattleContext, rc: RuleContext, effects: Array) -> void:
	var at := rc.fire_seq if rc.fire_seq >= 0 else rc.parent
	if at >= 0:
		ctx.push_cause(at, rc.root if rc.root >= 0 else at)
	for effect in effects:
		(effect as Effect).apply(rc)
	if rc.paid_positive and rc.opponent() != null and rc.opponent().mirror != null:
		rc.opponent().mirror.paid.erase(rc.fire_seq)
	if at >= 0:
		ctx.pop_cause()


## UNIQUE-01【空心环】：环心那件这一下再结算一次。不再付消耗、不发出手事件；这一次引出的事件只进战记，规则听不到，所以不会连锁
static func _echo(ctx: BattleContext, owner: CombatantRuntime, rc: RuleContext, effects: Array) -> void:
	if not owner.is_alive() or rc.opponent() == null or not rc.opponent().is_alive():
		return
	ctx.echoing += 1
	ctx.emit(BattleEvent.EFFECT_RESOLVED, owner.side, {"effect": String(RuleBreakers.RING), "uid": rc.source_uid()})
	_apply_effects(ctx, rc, effects)
	ctx.echoing -= 1


## P04-4（Q108）：292 拦下了这一串里的第二次出手（A→B→A 回环）。效果照放、不再发出手（原规则不变），这里只记诊断：种子与父链
static func _note_loop(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext) -> void:
	var row := {"at": ctx.now, "side": owner.side, "uid": rt.source_uid, "root": rc.root, "parent": rc.parent,
		"chain": ctx.parent_chain(rc.parent), "seed": ctx.seed_value()}
	ctx.loops.append(row)
	if ctx.trace != null:
		ctx.trace.record(ctx.now, owner.side, BattleTrace.RULE_SKIP, {"uid": rt.source_uid, "reason": "loop", "root": rc.root, "parent": rc.parent})


## P04-4（A7）：消耗层付不起的那一笔（全付得起 = null）。先一笔一笔看，再把同一种资源的几笔加起来看 ——
## 两笔各 6、余额 10 的要拒绝（不然第二笔扣到 0 就停，少付了）。只有一笔的照旧，行为不变
static func unpaid(costs: Array, rc: RuleContext) -> Cost:
	var totals := {}     # 资源键 → [合计, 笔数, 最后一笔]
	for cost in costs:
		if not (cost as Cost).can_pay(rc):
			return cost as Cost
		if cost is ResourceCost:
			var rcost := cost as ResourceCost
			var row: Array = totals.get(rcost.resource_key, [0, 0, null])
			totals[rcost.resource_key] = [int(row[0]) + rcost.need(rc), int(row[1]) + 1, rcost]
	for key in totals:
		var row: Array = totals[key]
		if int(row[1]) > 1 and not (row[2] as ResourceCost).can_pay_total(rc, int(row[0])):
			return (row[2] as ResourceCost).as_total(int(row[0]), int(row[1]))     # 拒绝原因写合计（Codex b9d231d9f）
	return null


## 资源快照（耐力、生命、法力）：记「实际扣了多少」用
static func _resources_of(owner: CombatantRuntime) -> Dictionary:
	var out := {}
	for key in [BattleStats.RES_STAMINA, BattleStats.RES_HP, BattleStats.RES_MANA]:
		out[String(key)] = owner.resources.current(key)
	return out


static func _spent(before: Dictionary, after: Dictionary) -> Dictionary:
	var out := {}
	for k in before:
		var d := int(before[k]) - int(after.get(k, before[k]))
		if d != 0:
			out[k] = d
	return out


## 388 蛮神【以血还血】：这条（武器的）规则立即放一次 —— 不付消耗、不动它的冷却（排定的下一次照旧），照常发出手事件。返回放了没有
static func fire_free(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime) -> bool:
	if rt == null or rt.rule == null or not rt.rule.is_valid() or owner == null or owner.dead or not owner.owns_rule(rt) or ItemHold.holds(owner, rt, ctx.now) or LateClasp.holds(owner, rt, ctx.now):
		return false
	var rc := RuleContext.create(ctx, owner, rt)
	rc.kind = KIND_EXTRA     # P04-4：额外行动。照旧不付消耗、不动冷却、不进 292 的连带串（行为不变，只多记来源）
	var cause := ctx.current_cause()
	if not cause.is_empty():
		rc.parent = int(cause[0])
		rc.root = int(cause[1])
	if ctx.trace != null:
		_trace(ctx, rt, rc, BattleTrace.RULE_FIRE, {"costs": [], "free": true, "kind": String(rc.kind), "parent": rc.parent})
	if rt.source_uid != 0:
		var payload := _fired_payload(rt, rc)
		payload["free"] = true
		_emit_fired(ctx, owner, rt, rc, payload)
	_apply_effects(ctx, rc, rt.rule.effects)
	return true


## 02P7 接力：把 marcus_team 选出的那个来源作为额外行动立即结算一次。
## 只免耐力、照付其他当前消耗；不动该来源自己的冷却或排程。
static func _run_marcus_relay(ctx: BattleContext, owner: CombatantRuntime, rc: RuleContext, request: Dictionary) -> void:
	if owner.dead or not owner.is_alive():
		return
	var foe: CombatantRuntime = rc.opponent()
	if foe == null or foe.dead or not foe.is_alive():
		return
	var rt := request.get("relay_rt") as RuleRuntime
	var relay_uid := int(request.get("relay_uid", 0))
	if rt == null or rt.source_uid != relay_uid or rt.rule == null or not rt.rule.is_valid() or not owner.owns_rule(rt):
		return
	var extra := RuleContext.create(ctx, owner, rt)
	extra.kind = KIND_EXTRA
	extra.parent = rc.fire_seq
	extra.root = rc.root
	_settle(ctx, owner, rt, extra, null)


## P04-4（Q66/67）：[param driver] 这一下（自主）调用它的被调用物一次。左侧只忽略自己的冷却（不查不动），
## 耐力、次数、充能和必要条件照查，全过才一次扣完（原子）；拒绝不扣左、也不退右。被调用算一次「轮到」（[method Cost.on_attempt]）。
## 只有自主发动能驱动 —— 连带、附魔、额外、调用、复制来的都不行（调用不能递归）。成功和拒绝都记进 [member BattleContext.calls]
static func call_linked(driver: RuleContext) -> bool:
	var callee := int(driver.owner.item_calls.get(driver.source_uid(), 0))
	return _call_target(driver, callee, 1.0, true)


## BAG-PACK-03 穿梭匣：和 [method call_linked] 同一条路，只是调用谁由匣子定、冷却已经由它走过
static func call_uid(driver: RuleContext, callee: int) -> bool:
	return _call_target(driver, callee, 1.0, true)


## 只有自主动作发起一轮，复动不参与计拍。顺序由机关匣局部坐标决定。
static func _drive(driver: RuleContext, targets: Array) -> void:
	if targets.is_empty():
		return
	var owner := driver.owner
	var cards := owner.gear_cards
	var state := driver.state()
	var shift := int(cards.get("shift", 0))
	if shift > 0:
		state["half"] = not state.get("half", false)
		if state.half:
			state["half_period"] = state.get(CooldownCadence.PLAN_PREV, 0.0)
			_apply_escape(driver, cards, state)
			return
	var turn := int(state.get("rounds", 0)) + 1
	state["rounds"] = turn
	var success: Array[int] = []
	var multipliers := {}
	var paid := 0
	var charge_factor := _charge_multiplier(driver, cards, shift, turn)
	for uid in targets:
		if owner.gear_pending.has(uid):
			continue
		var factor := 1.6 if shift > 0 else 1.0
		factor *= charge_factor
		if not owner.gear_used.has(uid):
			factor *= 1.0 + 0.15 * int(cards.get("pressure", 0))
		if not success.is_empty():
			factor *= 1.0 + 0.08 * int(cards.get("resonance", 0))
		elif turn % 3 == 0:
			factor *= 1.0 + 0.20 * int(cards.get("pawl", 0))
		var idx := driver.battle.calls.size()
		if _call_target(driver, uid, factor):
			var record := driver.battle.calls[idx]
			paid += int(record.spent.get(String(BattleStats.RES_STAMINA), 0))
			success.append(uid)
			multipliers[uid] = factor
			owner.gear_used[uid] = true
	if cards.has("network"):
		var boosted := charge_factor * (1.6 if shift > 0 else 1.0)
		preload("res://core/battle/gear_train.gd").send(cards, success, boosted, func(uid: int, power: float) -> bool:
			return _call_target(driver, uid, power, false, false, true))
	var complete := success.size() == targets.size()
	if int(cards.get("timing", 0)) > 0:
		state["streak"] = int(state.get("streak", 0)) + 1 if complete else 0
		state["cost"] = int(state.get("cost", 0)) + paid if complete else 0
		if state.streak == 3:
			owner.resources.change(BattleStats.RES_STAMINA, roundi(state.cost * 0.25), &"gear_timing")
			state.streak = 0
			state.cost = 0
	if int(cards.get("relay", 0)) > 0 and complete and driver.kind == RuleEngine.KIND_AUTO:
		_apply_relay(driver, state)
	if not success.is_empty() and int(cards.get("repeat", 0)) > 0 and driver.roll("gear_repeat", 1, 100) <= int(cards.get("repeat", 0)) * 10:
		for uid in success:
			_call_target(driver, uid, multipliers[uid])
	if driver.drive_short and driver.drive_paid > 0:
		var refund := roundi(driver.drive_paid * 0.25 * int(cards.get("recycle", 0)))
		if refund > 0:
			owner.resources.change(BattleStats.RES_STAMINA, refund, &"gear_recycle")


## 蓄力：按发出本轮的来源计划间隔放大左件。换挡取实际排程两拍之和，预紧首拍仍按完整冷却。
static func _charge_multiplier(driver: RuleContext, cards: Dictionary, shift: int, _turn: int) -> float:
	if int(cards.get("charge", 0)) <= 0 or driver.kind != RuleEngine.KIND_AUTO:
		return 1.0
	if not (driver.runtime.rule.cadence is CooldownCadence):
		return 1.0
	var state := driver.state()
	var t_seconds := float(state.get(CooldownCadence.PLAN_PREV, 0.0))
	if shift > 0:
		t_seconds += float(state.get("half_period", 0.0))
	if t_seconds <= 0.0:
		return 1.0
	return pow(2.0, maxf(0.0, t_seconds - 0.6) / 1.2)


## 接续：仅在完整成功轮后把该来源下一次自主间隔缩短 10%。只改下一拍，不累乘。
static func _apply_relay(driver: RuleContext, state: Dictionary) -> void:
	if not (driver.runtime.rule.cadence is CooldownCadence):
		return
	var next := int(state.get(CooldownCadence.READY_AT, -1))
	var now := driver.battle.now
	if next <= now:
		return
	state[CooldownCadence.READY_AT] = now + maxi(1, roundi(float(next - now) * 0.9))
	state[CooldownCadence.PLAN_CUR] = StatMath.to_float(int(state[CooldownCadence.READY_AT]) - now)


## 擒纵：每个定时来源前 N 次成功换挡跳拍后，把下一次自主等待缩短 25%。
## 只改就绪时刻，不改计划间隔 —— 蓄力仍按原定两拍计算。
static func _apply_escape(driver: RuleContext, cards: Dictionary, state: Dictionary) -> void:
	if driver.kind != KIND_AUTO or not (driver.runtime.rule.cadence is CooldownCadence):
		return
	var layers := clampi(int(cards.get("escape", 0)), 0, 3)
	if layers <= 0:
		return
	var used := int(state.get(&"escape_jumps", 0))
	if used >= layers:
		return
	var next := int(state.get(CooldownCadence.READY_AT, -1))
	var now := driver.battle.now
	if next <= now:
		return
	state[&"escape_jumps"] = used + 1
	state[CooldownCadence.READY_AT] = now + maxi(1, roundi(float(next - now) * 0.75))


## 按首次挂起顺序结算。同一调用不重复积攒次数或触发驱动。
static func resume_clutch(ctx: BattleContext, owner: CombatantRuntime) -> void:
	for uid in owner.gear_pending.keys():
		if owner.dead or owner.gear_pending.is_empty():
			return
		var row: Dictionary = owner.gear_pending[uid]
		if owner.resources.current(BattleStats.RES_STAMINA) < int(row.need):
			continue
		owner.gear_pending.erase(uid)
		var source := _own_rule(owner, row.source)
		if source == null:
			continue
		var driver := RuleContext.create(ctx, owner, source)
		driver.fire_seq = row.parent
		driver.root = row.root
		if _call_target(driver, uid, row.factor, false, true):
			owner.gear_used[uid] = true


static func next_clutch(owner: CombatantRuntime, now: int) -> int:
	if owner.gear_pending.is_empty() or owner.dead:
		return -1
	var key := BattleStats.RES_STAMINA
	var rate := StatMath.mul(owner.stat(BattleStats.regen_of_resource(key), 0), owner.regen_kept(key))
	var best := -1
	for row in owner.gear_pending.values():
		var need := int(row.need)
		var gap := need - owner.resources.current(key)
		if gap <= 0:
			return now
		if rate <= 0 or need > owner.resources.maximum(key):
			continue
		var due := now + ceili(float(gap) * StatMath.ONE / rate)
		if best < 0 or due < best:
			best = due
	return best


static func _call_target(driver: RuleContext, callee: int, factor: float, linked := false, resumed := false, outer := false) -> bool:
	var ctx := driver.battle
	var owner := driver.owner
	var rec := {"at": ctx.now, "side": owner.side, "driver": driver.source_uid(), "callee": callee,
		"parent": driver.fire_seq if driver.fire_seq >= 0 else driver.parent, "root": driver.root, "kind": String(driver.kind), "ok": false, "seed": ctx.seed_value()}
	# P04-5 返修（A8）：附魔类不发自己的出手事件（fire_seq 为 -1），父事件记触发它的那一条（宿主那一下），父链才接得上
	var rt: RuleRuntime = null
	if driver.call_done:
		rec["reason"] = "already_called"     # 同一下带两个调用效果：只调第一次
	elif driver.kind != KIND_AUTO:
		rec["reason"] = "not_auto"
	elif callee == 0:
		rec["reason"] = "no_callee"
	elif owner.dead:
		rec["reason"] = "dead"
	elif not linked and owner.gear_cards.get("materials", {}).has(callee):
		var kind: String = owner.gear_cards.materials[callee]
		rec["material"] = kind
		rec["spent"] = {}
		rec["ok"] = preload("res://core/battle/gear_material_effect.gd").fire(ctx, owner, callee, kind, factor)
		return _record_call(ctx, owner, rec)
	else:
		rt = _own_rule(owner, callee)
		if rt == null:
			rec["reason"] = "no_rule"
		elif LateClasp.holds(owner, rt, ctx.now):
			rec["reason"] = "held"     # UNIQUE-02
			rt = null
	if rt == null:
		return _record_call(ctx, owner, rec)
	if linked:
		driver.call_done = true
	var rc := RuleContext.create(ctx, owner, rt)
	rc.outer_drive = outer
	rc.drive_mult = factor
	rc.kind = KIND_CALL
	rc.parent = driver.fire_seq
	rc.root = driver.root
	var all_costs := rt.rule.effective_costs()
	if rt.rule.free_when_loaded and owner.is_loaded(callee):
		all_costs = _conditions_only(all_costs)
	rec["stamina_before"] = owner.resources.current(BattleStats.RES_STAMINA)
	# 被调用算一次「轮到它」（和自主到点一样）：「攒够 N 次放一发」照攒。攒的是机会，不是扣费 —— 拒绝时也攒，同自主。
	# 记录里分开写：opportunity = 攒了多少机会（规则状态的变化），paid_state = 真扣掉的次数 / 充能，spent = 真扣掉的资源
	var state0 := rt.state.duplicate(true)
	if not resumed:
		for cost in all_costs:
			(cost as Cost).on_attempt(rc)
	var state1 := rt.state.duplicate(true)
	rec["opportunity"] = _state_delta(state0, state1)
	var short := unpaid(all_costs, rc)
	if short != null:
		if not outer and not linked and not resumed and short is ResourceCost and short.resource_key == BattleStats.RES_STAMINA:
			driver.drive_short = true
			if int(owner.gear_cards.get("clutch", 0)) > 0:
				var rest: Array = []
				var need := 0
				for cost in all_costs:
					if cost is ResourceCost and cost.resource_key == BattleStats.RES_STAMINA:
						need += cost.need(rc)
					else:
						rest.append(cost)
				if unpaid(rest, rc) == null and need > owner.resources.current(BattleStats.RES_STAMINA):
					owner.gear_pending[callee] = {"need": need, "source": driver.source_uid(),
						"factor": factor, "parent": driver.fire_seq, "root": driver.root}
		rec["reason"] = "cost"
		rec["cost"] = short.trace_info(rc)
		rec["stamina_after"] = owner.resources.current(BattleStats.RES_STAMINA)
		rec["paid_state"] = {}
		rec["spent"] = {}
		if ctx.trace != null:
			_trace(ctx, rt, rc, BattleTrace.RULE_SKIP, {"reason": "cost", "cost": rec["cost"], "kind": String(rc.kind), "parent": rc.parent})
		return _record_call(ctx, owner, rec)
	var before := _resources_of(owner)
	for cost in all_costs:
		(cost as Cost).pay(rc)
	rec["stamina_after"] = owner.resources.current(BattleStats.RES_STAMINA)
	rec["spent"] = _spent(before, _resources_of(owner))
	rc.paid_positive = rec["spent"].values().any(func(v): return v > 0)
	rec["paid_state"] = _state_delta(state1, rt.state)
	if ctx.trace != null:
		_trace(ctx, rt, rc, BattleTrace.RULE_FIRE, {"costs": all_costs.map(func(c): return (c as Cost).trace_info(rc)),
			"kind": String(rc.kind), "parent": rc.parent, "spent": rec["spent"]})
	# 和驱动的那一下同一串（292）：被调用物这一串里算出过手，别的件「其他道具出手时」连带它也不会再发出手
	var chain := driver.fire_seq
	if driver.event != null and driver.event.name == BattleEvent.ITEM_FIRED:
		chain = int(driver.event.payload.get(CHAIN, driver.event.seq))
	var payload := _fired_payload(rt, rc)
	if chain >= 0:
		payload[CHAIN] = chain
		(ctx.cascade.get_or_add(chain, {}) as Dictionary)[chain_key(owner.side, driver.source_uid())] = true
		(ctx.cascade[chain] as Dictionary)[chain_key(owner.side, callee)] = true
	_emit_fired(ctx, owner, rt, rc, payload)
	rec["ok"] = true
	rec["fire"] = rc.fire_seq
	_record_call(ctx, owner, rec)
	var graft := not owner.garden.is_empty() and Garden.grafts(owner, rc)     # GARDENER-03
	if graft:
		Garden.begin(owner, rc)
	_apply_effects(ctx, rc, rt.rule.effects)
	if graft:
		Garden.finish(ctx, owner, rc, maxi(0, int(rec["stamina_before"]) - int(rec["stamina_after"])))
	_again(ctx, owner, rt, rc)
	return true


## 规则状态里整数项的变化（充能 +1、次数 +1、充能清零 −3…）；没变的不写
static func _state_delta(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k in b:
		if (b[k] is int or b[k] is float) and not (a.get(k, 0) is Array):
			var d := int(b[k]) - int(a.get(k, 0))
			if d != 0:
				out[String(k)] = d
	return out


## 被调用物自己那条自发型规则（按登记顺序第一条）
static func _own_rule(owner: CombatantRuntime, uid: int) -> RuleRuntime:
	for r in owner.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == uid and rt.buff == null and rt.rule != null and rt.rule.is_valid() and rt.rule.trigger.is_self_driven():
			return rt
	return null


static func _record_call(ctx: BattleContext, owner: CombatantRuntime, rec: Dictionary) -> bool:
	ctx.calls.append(rec)
	if ctx.trace != null:
		ctx.trace.record(ctx.now, owner.side, BattleTrace.RULE_FIRE if bool(rec["ok"]) else BattleTrace.RULE_SKIP,
			{"uid": int(rec["callee"]), "call": rec.duplicate(true)})
	return bool(rec["ok"])


## P04-4（A9）：跳过事件里「缺哪种资源」的键（stamina / mana…）；条件、次数、充能没过的不带
const SHORT := &"short"


## 292：连带出手事件带上这一串的根（最先那一下出手事件的 seq）；自发的那一下不带
const CHAIN := &"chain"
## [method _claim] 的返回：这件在这一串里已经出过手了
const CLAIMED := -2


## 292：一件道具在连带出手串里的记号。两边的 uid 各自从头编，得带上哪一方
static func chain_key(side: int, uid: int) -> int:
	return uid * 2 + side


## 292：[param key] 这件要因 [param event] 出手。不是出手事件（不在哪一串里）→ -1；
## 这一串里它已经出过手 → [constant CLAIMED]；否则记下它，返回这一串的根
static func _claim(ctx: BattleContext, event: BattleEvent, key: int) -> int:
	if event == null or event.name != BattleEvent.ITEM_FIRED:
		return -1
	var root := int(event.payload.get(CHAIN, event.seq))
	if not ctx.cascade.has(root):
		ctx.cascade[root] = {chain_key(event.side, event.get_int(&"uid")): true}
	var fired: Dictionary = ctx.cascade[root]
	if fired.has(key):
		return CLAIMED
	fired[key] = true
	return root


## 247：只留条件（[method Cost.is_condition]），真要付的都去掉
static func _conditions_only(costs: Array[Cost]) -> Array[Cost]:
	var out: Array[Cost] = []
	for c in costs:
		if (c as Cost).is_condition():
			out.append(c)
	return out


## 103 第 7 条：出手事件带上这条规则下一次就绪的时刻（定点），回放层据此画冷却遮罩；没有冷却的规则不带
static func _fired_payload(rt: RuleRuntime, rc: RuleContext) -> Dictionary:
	var out := {"uid": rt.source_uid}
	var ready := ready_at_of(rt, rc)
	if ready >= 0:
		out["ready_at"] = ready
	_cycle_payload(rt, rc, out)
	return out


## 175：轮读的法杖再带上这一下读的第几颗（`step`，0 起）、一轮几颗（`steps`）、下一下读第几颗（`next`）—— 回放在法杖上标罗马数字
static func _cycle_payload(rt: RuleRuntime, rc: RuleContext, out: Dictionary) -> void:
	if not (rt.rule.cadence is CycleCadence) or rt.source_uid == 0:
		return
	var steps := rc.owner.loaded_of(rt.source_uid).size()
	if steps <= 0:
		return
	out["step"] = int(rc.state().get(CycleCadence.FIRED, 0))
	out["steps"] = steps
	out["next"] = int(rc.state().get(CycleCadence.INDEX, 0))


## 冷却已经走了、耐力不够没出手：也告诉回放「新一轮开始了」，否则遮罩会在这一刻断掉
static func _emit_skipped(ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext, failed: Cost = null) -> void:
	if rt.source_uid == 0:
		return
	var ready := ready_at_of(rt, rc)
	if ready >= 0:
		var d := {"uid": rt.source_uid, "ready_at": ready}
		if failed is ResourceCost:
			d[SHORT] = String((failed as ResourceCost).resource_key)     # P04-4（A9）：缺的是哪种资源（战后「耐力不够错过出手」只认它）
		_cycle_payload(rt, rc, d)
		ctx.emit(BattleEvent.ITEM_SKIPPED, owner.side, d)


## 117：内部日志的一条出手 / 跳过：哪件道具（或哪个 buff）的哪条规则、什么时机、下一次就绪
static func _trace(ctx: BattleContext, rt: RuleRuntime, rc: RuleContext, kind: String, extra: Dictionary) -> void:
	var d := {"uid": rt.source_uid, "order": rt.order, "trigger": RegistryLookup.class_of(rt.rule.trigger),
		"cadence": RegistryLookup.class_of(rt.rule.cadence)}
	if rt.buff != null and rt.buff.def != null:
		d["buff"] = String(rt.buff.def.id)
	var ready := ready_at_of(rt, rc)
	if ready >= 0:
		d["ready_at"] = ready
	d.merge(extra, true)
	ctx.trace.record(ctx.now, rt.owner_side, kind, d)


## 冷却型频率的下一次就绪时刻；不是冷却型 -1
static func ready_at_of(rt: RuleRuntime, rc: RuleContext) -> int:
	if rt.rule == null or not (rt.rule.cadence is CooldownCadence):
		return -1
	return int(rc.state().get(CooldownCadence.READY_AT, -1))


## 出手（或尝试出手）之后重新排队。
##
## 时刻必须严格大于当前时刻，否则同刻会被反复弹出，推进器再也走不动。
static func _reschedule(
	ctx: BattleContext, owner: CombatantRuntime, rt: RuleRuntime, rc: RuleContext
) -> void:
	var t: int = rt.rule.cadence.next_time(rc, ctx.now)
	if t == Cadence.NEVER:
		return
	var scheduled := maxi(t, ctx.now + 1)
	if int(owner.marcus_team.get("rotation_relay", 0)) > 0 and rt.rule.cadence is CooldownCadence:
		rt.state[CooldownCadence.LAST_FULL] = scheduled - ctx.now
	ctx.schedule.push(scheduled, rt)


## 轮番上阵只推进已在队列中的第二、第三条实际自主规则。
static func _advance_marcus_relay(
	ctx: BattleContext, owner: CombatantRuntime, opponent: CombatantRuntime, followers: Array
) -> void:
	if not owner.is_alive() or opponent == null or not opponent.is_alive():
		return
	var rank := clampi(int(owner.marcus_team.get("rotation_relay", 0)), 0, 5)
	var rate := StatMath.from_float(0.15 * rank)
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

## 战场的公共状态与事件总线（架构文档 4.4）。
##
## [b]日志与派发是两件事。[/b] [member log] 只收回放视图需要的事件，与掩码无关；
## 掩码只决定要不要把事件派发给规则。不这样分开的话，
## 「掩码开／关两条路径产出逐条相同」这个不变式根本不可能成立 ——
## 而那条不变式是掩码能长期保持为「纯优化」的唯一保证。
class_name BattleContext
extends RefCounted

## 当前时刻，定点秒。事件驱动模拟，**没有帧**。
var now: int = 0
var rng: RandomNumberGenerator = null
var sides: Array[CombatantRuntime] = []

## 回放日志。内容与掩码无关。
@warning_ignore("shadowed_global_identifier")
var log: Array[BattleEvent] = []

## 117：内部日志（全量、带时间，写文件给作者查）。null = 关着 —— 每个记录点只多一行判断。
## 记录不碰战斗状态、不取随机数：开不开同一场逐条一样
var trace: BattleTrace = null

## 103 第 6 条：这场上过身的所有 buff（id → 定义），不管来自自己、对手、信仰、局外还是系统。
## [CombatantRuntime.apply_buff] 登记，[BattleResult.buffs] 带出去 —— 回放的 buff 栏不用再猜有哪些
var seen_buffs: Dictionary = {}

## 103 第 4 条：加时与衰竭的规则（null = 不加时，只有手搓的测试上下文会这样）；下一次叠层的序号
var overtime: OvertimeRules = null
var overtime_index: int = 0
var decay_index: int = 0

## 关掉后，未被订阅的事件也照样构造并入队。
## 测试用它比对两条路径 —— 派发本身仍走索引，没有订阅者的事件自然是空操作，
## 所以结果必须完全一致。
var mask_enabled: bool = true

## 175：派发序号 —— 每发一条事件（含同步派发的受伤前）加一，不看有没有人听，所以掩码开关两条路径一样。
## 战斗中出生的规则记下出生时的值（[member RuleRuntime.born]），只听之后的事件
var event_seq: int = 0

## 175：正在结算的反应层数（[ReactionResolver]）。> 0 时伤害不盖印、施加状态不再引发反应 —— 反应不连锁
var reacting: int = 0
## 301：正在结算的那种反应（[member reacting] > 0 时）—— 反应效果打出的伤害事件带上它（`reaction`），战记 / 分账认得出
var reaction: StringName = &""

## 事件名 → 订阅它的规则列表。
##
## 既是派发索引，也顺带回答「有没有人听」—— 原先的 `_listened` 掩码是它的退化版本，
## 已合并进来，不再需要两个结构。
var _by_event: Dictionary = {}

## 自发型规则的时间轮。每条规则在堆里至多一个条目，只排下一次。
var schedule: ScheduleHeap = ScheduleHeap.new()

## 单次排空最多派发多少条。防「A 触发 B、B 又触发 A」变成死循环。
## 超限则丢弃剩余队列并记一条 DISPATCH_OVERFLOW，便于内容配错时定位而不是直接崩。
var max_chain: int = 256

var _queue: Array[BattleEvent] = []
var _draining: bool = false

## 292：连带出手串里已经出过手的件（根事件的 seq → {[method RuleEngine.chain_key]: true}），见 [method RuleEngine._claim]；
## 一轮排空结束就清，一串连带出手总在同一轮里走完
var cascade: Dictionary = {}
## P04-4（Q108）：触发链。在某次出手的因果里发出的事件记 seq → {parent, root, name}；出手（item_fired）另记 kind、uid。
## 不在任何出手因果里发出的事件（回复、到期…）不记，自己就是根。[method parent_chain] 由它逐事件重建父链
var event_meta: Dictionary = {}
## 正在结算的出手栈：每层 [seq, root]（效果里发出的事件都挂在栈顶下面）
var _cause: Array = []
## P04-4（Q66/67）：每次调用的记录（成功和拒绝都记）：{at, side, driver, callee, parent, root, ok, reason, costs, stamina_before, stamina_after, fire}
var calls: Array[Dictionary] = []
## P04-4（Q108）：被 292 连带出手串拦下的回环：{at, side, uid, root, chain, seed}。只用于诊断，不截断合法次数
var loops: Array[Dictionary] = []

## 正在结算中的伤害包，栈顶是当前这一包。
##
## 是栈而不是单个字段：受伤前效果自己也可能造成伤害（荆棘反弹），
## 那一下会在本次结算内部再开一层。
var _damage_stack: Array[DamagePacket] = []

## 伤害结算的最大嵌套层数。**兜底，不是防线。**
##
## 真正阻止反伤对轰的是伤害类型：反伤打出的是 [constant DamageTypes.REFLECT]，
## 而它 provokes 为 false，因此第一层就终止了。这个上限只在内容把某种
## 会招致反应的类型配进反弹效果时兜住，并记一条 dispatch_overflow 供定位。
const MAX_DAMAGE_DEPTH := 4


static func create(a: CombatantRuntime, b: CombatantRuntime, p_rng: RandomNumberGenerator) -> BattleContext:
	var ctx := BattleContext.new()
	ctx.sides = [a, b]
	ctx.rng = p_rng
	# 资源池自己不认识事件总线，由战斗单位把变动转成 resource_changed。
	# 生命、耐力、法力共用这一条，新增资源不需要接线。
	for rt in ctx.sides:
		(rt as CombatantRuntime).bind_context(ctx)
	ctx.refresh_event_index()
	# 拾光：对持有 glimmer_pct 的一方，按其原定时最早自主武器缩短首次等待
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		if owner.glimmer_pct <= 0:
			continue
		var best_t := 9223372036854775807
		var best_rt: RuleRuntime = null
		for rule_rt in owner.rules:
			var rrt := rule_rt as RuleRuntime
			if rrt.source_uid == 0 or rrt.rule == null or not rrt.rule.is_valid() or owner.stopped_uids.has(rrt.source_uid) or not rrt.rule.trigger.is_self_driven():
				continue
			if not owner.tags_of(rrt.source_uid).has(&"weapon"):
				continue
			if not rrt.rule.cadence is CooldownCadence:
				continue
			var t := rrt.rule.cadence.next_time(RuleContext.create(ctx, owner, rrt), 0)
			if t == Cadence.NEVER:
				continue
			if t < best_t or (t == best_t and best_rt != null and rrt.order < best_rt.order):
				best_t = t
				best_rt = rrt
		if best_rt != null:
			var pct := clampi(int(owner.glimmer_pct), 0, 100)
			if pct > 0:
				var reduced := maxi(0, roundi(float(best_t) * (100.0 - float(pct)) / 100.0))
				best_rt.state[CooldownCadence.READY_AT] = reduced

	for side in ctx.sides:
		preload("res://core/battle/guide_battle.gd").haste(ctx, side)
		if not (side as CombatantRuntime).exhibit.is_empty():
			preload("res://core/battle/exhibit_battle.gd").quickdraw(ctx, side)     # COLLECTOR-02 快拔套
		if (side as CombatantRuntime).garden.has("prune"):
			preload("res://core/battle/garden_battle.gd").prune(ctx, side)     # GARDENER-03 疏枝

	for side in ctx.sides:
		if not (side as CombatantRuntime).shuttle.is_empty():
			ShuttleCase.prime(ctx, side)     # BAG-PACK-03
	# 开局把所有自发型规则排进时间轮
	for rt in ctx.sides:
		var owner := rt as CombatantRuntime
		ctx._schedule_opening(owner)
	return ctx


func _opening_team(owner: CombatantRuntime) -> Array:
	var directions := owner.marcus_opening_directions
	var by_weapon := {}
	if directions.size() > 1:
		for rule_rt: RuleRuntime in owner.rules:
			var uid := rule_rt.source_uid
			if not directions.has(uid) or owner.stopped_uids.has(uid) or rule_rt.buff != null:
				continue
			if rule_rt.rule == null or not rule_rt.rule.is_valid() or not rule_rt.rule.trigger.is_self_driven():
				continue
			var cadence := rule_rt.rule.cadence as CooldownCadence
			if cadence == null:
				continue
			var at := cadence.next_time(RuleContext.create(self, owner, rule_rt), now)
			if at == Cadence.NEVER:
				continue
			if not by_weapon.has(uid) or at < int(by_weapon[uid].at):
				by_weapon[uid] = {"at": at, "rule": rule_rt}

	var team: Array = by_weapon.values()
	team.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var da := int(directions[a.rule.source_uid])
		var db := int(directions[b.rule.source_uid])
		return da < db or (da == db and a.rule.order < b.rule.order)
	)
	return team


## 只从新建战斗单位读取首拍候选，不开战、不模拟支付。
static func marcus_opening_preview(spec: CombatantSpec) -> Array[int]:
	var result: Array[int] = []
	if spec == null or spec.marcus_opening_directions.size() < 2:
		return result
	var ctx := BattleContext.new()
	var owner := CombatantRuntime.from_spec(spec, 0)
	var team := ctx._opening_team(owner)
	if team.size() > 1:
		for pick: Dictionary in team:
			result.append(int(pick.rule.source_uid))
	return result


func _schedule_opening(owner: CombatantRuntime) -> void:
	var team := _opening_team(owner)
	var opening_orders := {}
	if team.size() > 1:
		var earliest := int(team[0].at)
		var orders: Array[int] = []
		for pick: Dictionary in team:
			earliest = mini(earliest, int(pick.at))
			orders.append(pick.rule.order)
		orders.sort()
		for i in team.size():
			var rule_rt: RuleRuntime = team[i].rule
			rule_rt.state[CooldownCadence.READY_AT] = earliest
			opening_orders[rule_rt] = orders[i]

	for rule_rt: RuleRuntime in owner.rules:
		var original_order := rule_rt.order
		rule_rt.order = int(opening_orders.get(rule_rt, original_order))
		schedule_rule(owner, rule_rt)
		rule_rt.order = original_order


func opponent_of(rt: CombatantRuntime) -> CombatantRuntime:
	return sides[1] if rt == sides[0] else sides[0]


#region 事件掩码
## 重建事件索引。
##
## [b]必须取双方并集[/b]：A 方发出的事件可能被 B 方的物品监听
## （「敌人回血时我获得强化」），按单侧算会漏。
##
## [b]规则集变化后必须重建[/b]：施加带 rules 的 buff 会引入新订阅，不重建则那条规则
## 静默失效；移除 buff 后不重建则已删除的规则继续被派发。后者更糟。
## 因此改由 [CombatantRuntime] 在规则集变动时自动调用，不靠各处记得。
##
## 遍历顺序固定为 side 0 → side 1、各方内部按规则登记顺序，派发顺序由此确定。
func refresh_event_index() -> void:
	_by_event.clear()
	for rt in sides:
		for rule_rt in rt.rules:
			var trigger := (rule_rt as RuleRuntime).rule.trigger
			if trigger == null:
				continue
			for n in trigger.subscribed_events():
				(_by_event.get_or_add(n, [] as Array[RuleRuntime]) as Array[RuleRuntime]).append(rule_rt)


func is_listening(n: StringName) -> bool:
	return true if not mask_enabled else _by_event.has(n)


## 订阅该事件的规则。返回内部数组，**调用方遍历前须自行复制** ——
## 效果可能施加 buff 从而触发索引重建。
func subscribers_of(n: StringName) -> Array[RuleRuntime]:
	return _by_event.get(n, [] as Array[RuleRuntime])


## 把一条自发型规则排进时间轮。非自发型直接忽略。
func schedule_rule(owner: CombatantRuntime, rt: RuleRuntime) -> void:
	var rule := rt.rule
	if rule == null or not rule.is_valid() or not rule.trigger.is_self_driven():
		return
	if rt.source_uid != 0 and owner.stopped_uids.has(rt.source_uid):
		return     # P04-4（Q66）：被调用的那件停掉自主，只在被调用时出手
	var t := rule.cadence.next_time(RuleContext.create(self, owner, rt), now)
	if t == Cadence.NEVER:
		return
	schedule.push(maxi(t, now), rt)
#endregion


#region 触发链（P04-4，Q108）
## 进入一次出手的因果：之后发出的事件都以 [param seq] 为父、[param root] 为根，直到 [method pop_cause]
func push_cause(seq: int, root: int) -> void:
	_cause.append([seq, root])


func pop_cause() -> void:
	if not _cause.is_empty():
		_cause.pop_back()


## 当前因果的 [seq, root]；不在任何出手里返回空
func current_cause() -> Array:
	return _cause.back() if not _cause.is_empty() else []


## 一条不在任何出手因果里的事件（回复、到期、对面打过来的伤害…）被规则听到时补记一笔：它自己是根。父链和「反击」认得出它是什么
func note_root(e: BattleEvent) -> void:
	if e != null and e.seq >= 0 and not event_meta.has(e.seq):
		event_meta[e.seq] = {"parent": -1, "root": e.seq, "name": String(e.name), "side": e.side}


## 这条事件的根（没记 = 它自己就是根）
func root_of(seq: int) -> int:
	return int((event_meta.get(seq, {}) as Dictionary).get("root", seq))


## 从 [param seq] 沿父链往上到根：[{seq, name, kind, uid}…]，第一项是它自己。防环最多走 4096 步
func parent_chain(seq: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var at := seq
	var guard := 0
	while at >= 0 and guard < 4096:
		var m: Dictionary = event_meta.get(at, {})
		var row := {"seq": at, "name": String(m.get("name", ""))}
		if m.has("kind"):
			row["kind"] = String(m["kind"])
		if m.has("uid"):
			row["uid"] = int(m["uid"])
		out.append(row)
		var parent := int(m.get("parent", -1))
		if parent == at:
			break
		at = parent
		guard += 1
	return out


## 这一场的随机种子（诊断用：回环、调用记录带上它，好复现）
func seed_value() -> int:
	return int(rng.seed) if rng != null else 0
#endregion


#region 事件
## UNIQUE-01：正在做【空心环】的第二次结算（> 0）
var echoing: int = 0
## UNIQUE-02：正在把一次减益照给对手（> 0）；这一次不再被对面的【反面镜】照回来
var turning: int = 0
## ELITE-03 听冰人：同一下冰裂两边都倒，算哪一方赢（-1 = 照旧比）
var tie_to: int = -1
## WEAPON-01：扔出去还没飞回来的（[method WeaponHabits.send_back]）
var flying_back: Array[Dictionary] = []


## 广播一条事件。没人听且回放也用不上时，连对象都不构造。
func emit(name: StringName, side: int, payload: Dictionary = {}) -> void:
	var seq := event_seq
	event_seq += 1
	if not _cause.is_empty() and not event_meta.has(seq):
		var top: Array = _cause.back()
		event_meta[seq] = {"parent": int(top[0]), "root": int(top[1]), "name": String(name), "side": side}
	if trace != null:     # 117：每一条都记，不看回放要不要、有没有人听
		trace.record(now, side, BattleTrace.EVENT, {"name": String(name), "payload": payload.duplicate(true)})
	var for_view := BattleEvent.is_view_event(name)
	var for_rules := is_listening(name) and (echoing == 0 or name == BattleEvent.DIED)     # UNIQUE-01：空心环的第二次结算不引连锁
	if not for_view and not for_rules:
		return
	var e := BattleEvent.make(name, now, side, payload)
	e.seq = seq
	if for_view:
		log.append(e)
	if for_rules:
		_queue.append(e)


## 逐条派发队列。**不递归立即派发** —— 否则连锁触发会变成栈溢出而不是可控的链。
func drain() -> void:
	if _draining:
		return  # 已在排空中，新事件排到队尾由外层循环处理
	_draining = true
	var processed := 0
	while not _queue.is_empty():
		if processed >= max_chain:
			_queue.clear()
			log.append(BattleEvent.make(
				BattleEvent.DISPATCH_OVERFLOW, now, -1, {"limit": max_chain}
			))
			push_warning("BattleContext: 单帧连锁派发超过 %d 条，已截断" % max_chain)
			break
		var e: BattleEvent = _queue.pop_front()
		RuleEngine.dispatch(self, e)
		processed += 1
	_draining = false
	cascade.clear()


func pending() -> int:
	return _queue.size()


## 正在结算的伤害包，不在结算中时为 null
func current_damage() -> DamagePacket:
	return _damage_stack.back() if not _damage_stack.is_empty() else null


## 同步派发「受伤前」。**只有伤害管线该调它。**
##
## 普通事件一律入队，靠 [method drain] 逐条处理，连锁才不会变成栈溢出。
## 这一条是例外：受伤前效果必须在伤害算出来之前改到包，排队就晚了。
## 代价是允许有限重入，因此有 [constant MAX_DAMAGE_DEPTH] 兜底。
func dispatch_before_damage(packet: DamagePacket) -> void:
	if packet == null:
		return
	var seq := event_seq
	event_seq += 1
	if trace != null:     # 117：同步派发的这一条不进回放日志，内部日志照记（有没有人听都记）
		trace.record(now, packet.victim_side(), BattleTrace.EVENT, {"name": String(BattleEvent.BEFORE_DAMAGE), "payload": {
			"type": String(packet.type), "amount": packet.pending(), "source_side": packet.source_side, "uid": packet.source_uid,
			"listened": is_listening(BattleEvent.BEFORE_DAMAGE)}})
	if not is_listening(BattleEvent.BEFORE_DAMAGE):
		return
	if _damage_stack.size() >= MAX_DAMAGE_DEPTH:
		log.append(BattleEvent.make(
			BattleEvent.DISPATCH_OVERFLOW, now, -1,
			{"limit": MAX_DAMAGE_DEPTH, "where": "before_damage"}
		))
		push_warning("BattleContext: 伤害结算嵌套超过 %d 层，本层不再派发受伤前效果"
			% MAX_DAMAGE_DEPTH)
		return
	_damage_stack.append(packet)
	var e := BattleEvent.make(
		BattleEvent.BEFORE_DAMAGE, now, packet.victim_side(), {
			"type": String(packet.type),
			"amount": packet.pending(),
			"provokes": packet.def().provokes,
			"source_side": packet.source_side,
			"uid": packet.source_uid,
			"route": packet.route,     # 411
		}
	)
	if packet.pure or packet.def().pure:
		e.payload["pure"] = true     # 作者 11-26：真实伤害只让【免疫伤害】那类效果碰（[OnBeforeDamage]）
	e.seq = seq
	RuleEngine.dispatch(self, e)
	_damage_stack.pop_back()
#endregion


## 117：取一个随机数（[lo, hi]），开着内部日志时记下用途与值。取数本身和直接 `rng.randi_range` 一模一样 ——
## 随机序列不因记不记而变。[param need] ≥ 0 时顺带记「≤ need 算中」的结果（暴击、概率条件）
func roll(purpose: String, lo: int, hi: int, need: int = -1) -> int:
	var v := rng.randi_range(lo, hi)
	if trace != null:
		var d := {"purpose": purpose, "value": v, "lo": lo, "hi": hi}
		if need >= 0:
			d["need"] = need
			d["hit"] = v <= need
		trace.record(now, -1, BattleTrace.RNG, d)
	return v


func snapshot() -> Dictionary:
	return {"time": now, "sides": [sides[0].snapshot(), sides[1].snapshot()]}


## 103 第 7 条：每件道具的首个就绪时刻（定点），开局排进时间轮时已算好。
## 一件道具多条冷却规则取最长的那条。回放的冷却遮罩从这里起第一轮
func initial_cooldowns(side: int) -> Dictionary:
	var out := {}
	var owner := sides[side]
	for r in owner.rules:
		var rt := r as RuleRuntime
		if rt.source_uid == 0:
			continue
		var ready := RuleEngine.ready_at_of(rt, RuleContext.create(self, owner, rt))
		if ready > int(out.get(rt.source_uid, -1)):
			out[rt.source_uid] = ready
	return out

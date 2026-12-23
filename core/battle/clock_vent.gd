class_name ClockVent
extends RefCounted

## Q115 大钟蒸汽阀：每场只追首组三次原规则灼伤施加。前两次暂存（合计最多 4 层），第三次合并送入；
## 排汽后完全不拦截，逐次按原流程生效。
const EFFECT: String = "clock_vent"
const CONTENT_VENTED_KEY: String = "clock_vent_vented"
const HOLD_CAP: int = 4
const RELEASE_REQUEST: int = 3

var sources: Dictionary = {}
var vented: bool = false
var requests: int = 0
var held: int = 0
var released: bool = false


static func from_spec(spec: CombatantSpec) -> ClockVent:
	if spec == null or spec.clock_vent_valves.is_empty():
		return null
	var out: ClockVent = ClockVent.new()
	for it: CompiledItem in spec.items:
		if it.source_uid not in spec.clock_vent_valves or it.def_id != &"steam_vent":
			continue
		for entry in it.attached:
			var i := int(entry.get("rule_index", -1))
			if entry.get("origin") == ElementApply.ORIGIN and i >= 0 and i < it.rules.size():
				out.sources[it.source_uid] = it.rules[i]
	out.vented = spec.clock_vent_vented
	return out


static func valid_valve_uids(spec: CombatantSpec) -> Array[int]:
	var out: Array[int] = []
	if spec == null:
		return out
	for raw_item in spec.items:
		var it: CompiledItem = raw_item as CompiledItem
		if it == null or it.def_id != &"steam_vent":
			continue
		for entry in it.attached:
			var i := int(entry.get("rule_index", -1))
			if entry.get("origin") != ElementApply.ORIGIN or i < 0 or i >= it.rules.size():
				continue
			var rule: AbilityRule = it.rules[i]
			if rule == null or not (rule.cadence is Always):
				continue
			var trig: OnDamage = rule.trigger as OnDamage
			if trig == null or trig.direction != DamageTrigger.Direction.DEALT or not trig.own_only or not trig.landed_only:
				continue
			var matched: bool = false
			for raw_effect in rule.effects:
				var status: ApplyStatus = raw_effect as ApplyStatus
				if status != null and status.buff != null and status.buff.id == &"scorch" and status.target == CombatEffect.Target.OPPONENT:
					matched = true
					break
			if matched and not out.has(it.source_uid):
				out.append(it.source_uid)
	return out


static func vented_in_content(content: Dictionary) -> bool:
	var raw: Variant = content.get(CONTENT_VENTED_KEY, false)
	return raw is bool and bool(raw)


static func intercepts(ctx: RuleContext, who: CombatantRuntime, def: BuffDef) -> bool:
	if ctx == null or who == null or def == null or def.id != &"scorch":
		return false
	if ctx.runtime == null or ctx.runtime.rule == null or ctx.owner == null:
		return false
	var owner: CombatantRuntime = ctx.owner
	var cv: ClockVent = owner.clock_vent
	if cv == null or cv.vented or cv.released or cv.requests >= RELEASE_REQUEST:
		return false
	if cv.sources.get(ctx.source_uid()) != ctx.runtime.rule:
		return false
	if who != ctx.opponent() or who.side == owner.side:
		return false
	var rule: AbilityRule = ctx.runtime.rule
	var trig: OnDamage = rule.trigger as OnDamage
	if trig == null or trig.direction != DamageTrigger.Direction.DEALT or not trig.own_only or not trig.landed_only:
		return false
	var event: BattleEvent = ctx.event
	if event == null or event.name != BattleEvent.DAMAGE or event.side != who.side:
		return false
	if event.get_bool(&"cancelled", false):
		return false
	if event.get_int(&"source_side", -1) != owner.side or event.get_int(&"uid", 0) != ctx.source_uid():
		return false
	return true


static func apply_request(ctx: RuleContext, who: CombatantRuntime, def: BuffDef, amount: int) -> int:
	var owner: CombatantRuntime = ctx.owner if ctx != null else null
	var cv: ClockVent = owner.clock_vent if owner != null else null
	if cv == null:
		return ApplyStatus.give_now(ctx, who, def, amount)
	var n: int = maxi(1, amount)
	cv.requests += 1
	var idx: int = cv.requests
	var total: int = 0
	if idx <= 2:
		var room: int = maxi(0, HOLD_CAP - cv.held)
		var keep: int = mini(n, room)
		cv.held += keep
		var over: int = n - keep
		_emit(ctx, who, def, {
			"phase": "hold", "request": idx, "requested": n, "stored": keep, "held": cv.held, "overflow": over,
		})
		if over > 0:
			var added: int = ApplyStatus.give_now(ctx, who, def, over)
			total += added
			_emit(ctx, who, def, {
				"phase": "overflow", "request": idx, "requested": over, "added": added, "held": cv.held,
			})
		return total
	var room3: int = maxi(0, HOLD_CAP - cv.held)
	var keep3: int = mini(n, room3)
	cv.held += keep3
	var extra: int = n - keep3
	var release_amount: int = cv.held
	cv.held = 0
	cv.released = true
	if release_amount > 0:
		var added_release: int = ApplyStatus.give_now(ctx, who, def, release_amount)
		total += added_release
		_emit(ctx, who, def, {
			"phase": "release", "request": idx, "requested": release_amount, "added": added_release, "held": 0, "overflow": extra,
		})
	if extra > 0:
		var added_extra: int = ApplyStatus.give_now(ctx, who, def, extra)
		total += added_extra
		_emit(ctx, who, def, {
			"phase": "release_extra", "request": idx, "requested": extra, "added": added_extra, "held": 0,
		})
	return total


static func _emit(ctx: RuleContext, who: CombatantRuntime, def: BuffDef, payload: Dictionary) -> void:
	var data: Dictionary = payload.duplicate()
	data["effect"] = EFFECT
	data["source_side"] = ctx.owner.side
	data["uid"] = ctx.source_uid()
	data["buff"] = String(def.id)
	data["total"] = who.stacks_of(def.id)
	ctx.battle.emit(BattleEvent.EFFECT_RESOLVED, who.side, data)

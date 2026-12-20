## MOD-658 事件时序追踪：把真实后果塞进一个注入的普通选项里跑，同时用参考实现对照 buff 时限。
## 只连自己的回调，detach 时只断自己的；不改宿主，不用随机数。
extends RefCounted

const BuffOrder = preload("res://core/run/mod_658/buff_order.gd")
const MISSING: StringName = &"mod658_missing_buff"
const TRACE_ID: StringName = &"mod658_trace"
const NEXT_ID: StringName = &"mod658_next"


## 探针：插在每个真实后果之后，只回调，不改状态
class Probe extends EventOutcome:
	var cb: Callable = Callable()
	var op: String = ""

	func _init(c: Callable = Callable(), o: String = "") -> void:
		cb = c
		op = o

	func apply(ctx: EventContext) -> void:
		if cb.is_valid():
			cb.call(ctx, op)


var _run: RunState = null
var _buff: BuffModule = null
var _bid: StringName = &""
## 持久参考实现：同一实例跨多次 play 复用，attach 时按宿主 entries 重置
var reference: BuffOrder = null
var _trace: Array = []
var _counts: Dictionary = {"wait": 0, "step": 0, "chosen": 0}
var _seen_granted: int = 0
var _seen_removed: int = 0


func attach(run: RunState, bid: StringName) -> bool:
	if run == null or bid == &"":
		return false
	if _run == run and _bid == bid:
		return true
	detach()
	var m: BuffModule = BuffModule.of(run)
	if m == null:
		return false
	_run = run
	_buff = m
	_bid = bid
	if reference == null:
		reference = BuffOrder.new()
	reference.reset(m.entries)
	for pair: Array in _pairs():
		_link(pair[0] as Signal, pair[1] as Callable, true)
	return true


func detach() -> void:
	for pair: Array in _pairs():
		_link(pair[0] as Signal, pair[1] as Callable, false)
	_run = null
	_buff = null
	_bid = &""


func play(ops: Array, locked: bool = false) -> Dictionary:
	if _run == null or _run.events == null or reference == null:
		return {"accepted": false, "error": "not_attached"}
	var ev: NodeEvents = _run.events
	var node: MapNode = _run.current_node()
	if node == null:
		return {"accepted": false, "error": "no_node"}
	_trace = []
	_counts = {"wait": 0, "step": 0, "chosen": 0}
	_seen_granted = 0
	_seen_removed = 0
	var before: Dictionary = _state()
	var total0: int = _clock_total()
	var opt := EventOption.new()
	if locked:
		var cond := HasMapBuff.new()
		cond.buff = MISSING
		opt.requires.append(cond)
	for raw: Variant in ops:
		var o: EventOutcome = null
		var tag: String = ""
		if raw is String or raw is StringName:
			tag = String(raw)
			if tag == "grant":
				var g := GrantMapBuff.new()
				g.buff = _bid
				o = g
			elif tag == "remove":
				var r := RemoveMapBuff.new()
				r.buff = _bid
				o = r
		elif raw is int and int(raw) > 0:
			var p := PassTime.new()
			p.actions = int(raw)
			o = p
			tag = "pass"
		if o == null:
			continue
		opt.outcomes.append(o)
		opt.outcomes.append(Probe.new(_on_probe, tag))
	var def := EventDef.new()
	def.id = TRACE_ID
	def.options.append(opt)
	var prior: Dictionary = ev.pending.duplicate(true)
	ev.extra_defs[TRACE_ID] = def
	ev.set_pending(node, def, &"mod658")
	_snap("pending")
	var pending_before := ev.pending.duplicate(true)
	var accepted: bool = ev.choose(0)
	var pending_unchanged := ev.pending == pending_before
	_snap("after_choose")
	var spent: int = _clock_total() - total0
	# 再挂一个真实的待选事件，只读选项状态（看宿主是否仍认为有这个 buff）
	var next_ok: bool = false
	var opt2 := EventOption.new()
	var need := HasMapBuff.new()
	need.buff = _bid
	opt2.requires.append(need)
	var def2 := EventDef.new()
	def2.id = NEXT_ID
	def2.options.append(opt2)
	ev.extra_defs[NEXT_ID] = def2
	var node2: MapNode = _run.current_node()
	if node2 != null:
		ev.set_pending(node2, def2, &"mod658")
		var st: Dictionary = ev.option_state(0)
		next_ok = bool(st.get("ok", false))
	_snap("next_option", {"ok": next_ok})
	# 清理：恢复原待选、删掉注入定义、拆掉探针
	ev.pending = prior
	ev.extra_defs.erase(TRACE_ID)
	ev.extra_defs.erase(NEXT_ID)
	opt.outcomes.clear()
	return {
		"accepted": accepted, "pending_unchanged": pending_unchanged,
		"spent": spent,
		"wait_count": int(_counts["wait"]),
		"step_count": int(_counts["step"]),
		"chosen_count": int(_counts["chosen"]),
		"next_ok": next_ok,
		"comparison": reference.compare(BuffModule.entries_of(_run), String(_bid)),
		"trace": _trace.duplicate(true),
		"before": before,
		"after": _state(),
	}


func _pairs() -> Array:
	var out: Array = []
	if _run == null:
		return out
	out.append([_run.stepped, _on_stepped])
	if _buff != null:
		out.append([_buff.buffs_changed, _on_buffs])
	if _run.events != null:
		out.append([_run.events.option_chosen, _on_chosen])
		out.append([_run.events.waited, _on_ev_waited])
	if _run.travel != null:
		out.append([_run.travel.waited, _on_tr_waited])
		if _run.travel.clock != null:
			out.append([_run.travel.clock.advanced, _on_clock])
	return out


func _link(sig: Signal, c: Callable, on: bool) -> void:
	if on and not sig.is_connected(c):
		sig.connect(c)
	elif not on and sig.is_connected(c):
		sig.disconnect(c)


func _clock_total() -> int:
	if _run != null and _run.travel != null and _run.travel.clock != null:
		return int(_run.travel.clock.total)
	return 0


func _state() -> Dictionary:
	var host: Array = BuffModule.entries_of(_run).duplicate(true) if _run != null else []
	var ref: Dictionary = reference.entries.duplicate(true) if reference != null else {}
	return {"host": host, "ref": ref}


func _snap(tag: String, extra: Dictionary = {}) -> void:
	var row: Dictionary = _state()
	row["tag"] = tag
	row.merge(extra)
	_trace.append(row)


## 探针回调：记录累计的原地耗时；本次 grant/remove 真的成功了才同步参考（暂停时什么都不做）
func _on_probe(ctx: EventContext, op: String) -> void:
	var synced: bool = false
	if _buff != null and not _buff.paused and reference != null:
		if op == "grant" and ctx.buffs_granted.size() > _seen_granted:
			var bdef: RunBuffDef = _run.buff_defs.get(_bid, null)
			reference.grant(String(_bid), bdef.duration_steps if bdef != null else 0)
			synced = true
		elif op == "remove" and ctx.buffs_removed.size() > _seen_removed:
			reference.remove(String(_bid))
			synced = true
	_seen_granted = ctx.buffs_granted.size()
	_seen_removed = ctx.buffs_removed.size()
	_snap("probe", {"op": op, "wait_actions": int(ctx.wait_actions), "synced": synced})


func _on_chosen(node: MapNode, option: EventOption) -> void:
	_counts["chosen"] = int(_counts["chosen"]) + 1
	_snap("option_chosen", {"node": node.id if node != null else -1, "label": option.label if option != null else ""})


func _on_stepped(node_id: int, reason: StringName) -> void:
	_counts["step"] = int(_counts["step"]) + 1
	_snap("stepped", {"node": node_id, "reason": String(reason)})


func _on_buffs() -> void:
	_snap("buffs_changed")


func _on_tr_waited(actions: int) -> void:
	_snap("travel_waited", {"actions": actions})


## wait_count 按事件层的 waited 计
func _on_ev_waited(node: MapNode, actions: int) -> void:
	_counts["wait"] = int(_counts["wait"]) + 1
	_snap("events_waited", {"node": node.id if node != null else -1, "actions": actions})


## 只有挂着且模块没暂停时才按实际花掉的行动点扣参考
func _on_clock(total: int, delta: int) -> void:
	if _run != null and reference != null and _buff != null and not _buff.paused:
		reference.spend(delta)
	_snap("clock_advanced", {"total": total, "delta": delta})

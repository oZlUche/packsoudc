## MOD-559：一局里 RunState.leaving 上实际接着的监听，与一次单步在「入口前 / 离点那一刻（全部原监听跑完）/ 走完」三处的状态。
## 离点那一刻靠在 leaving 末尾追加一个只读快照（不移除、不挪原监听）；走完即断开。
## 「二次拒绝」= 入口已放行、离点已发生（原监听都跑了），旅程却拒绝了这一步。只读，除调用方显式传入的注入（工具阳性对照）外不改局面。
class_name Mod559Leave
extends RefCounted


## leaving 上的监听（按连接顺序）：来源脚本名 + 方法名
static func listeners(run: RunState) -> Array:
	var out: Array = []
	for cn in run.leaving.get_connections():
		var cb: Callable = cn.callable
		var obj := cb.get_object()
		var src := "lambda"
		if obj != null and obj.get_script() != null and String((obj.get_script() as Script).get_global_name()) != "":
			src = String((obj.get_script() as Script).get_global_name())
		elif obj != null:
			src = obj.get_class()
		out.append({"src": src, "method": String(cb.get_method())})
	return out


## 局面快照：道路与费用（边列表摘要）、挂起与待战、目标这一步是否合法、会话、地上与按点暂存、保险箱、神坛
static func snap(run: RunState, to_id: int) -> Dictionary:
	var edges: Array = []
	for e in run.map.edges:
		edges.append("%d-%d:%d%s" % [e.from_id, e.to_id, e.action_cost, ">" if e.directed else ""])
	edges.sort()
	var intent := MapNavigator.resolve_step(run.map, run.travel.current_id, to_id)
	var safe := SafeModule.of(run)
	var altar := AltarModule.of(run)
	return {
		"at": run.travel.current_id, "phase": int(run.phase), "clock": run.travel.clock.total,
		"holding": run.travel.is_holding(), "battle": not run.events.pending_battle.is_empty(),
		"ransom": not run.events.pending_ransom.is_empty(),
		"roads": edges.size(), "roads_md5": "|".join(edges).md5_text().substr(0, 8),
		"target_ok": intent != null and run.travel.accepts(intent), "cost": run.travel.cost_of(intent) if intent != null else -1,
		"shop": run.events.current_shop != null, "search": run.events.current_search != null,
		"ground": _uids(run.storage.items() if run.storage != null else []),
		"kept": kept(run), "safe_locked": str(safe.locked) if safe != null else "none",
		"altar_node": altar.node if altar != null else -2,
	}


static func _uids(items: Array) -> Array:
	var out: Array = []
	for inst in items:
		out.append((inst as ItemInstance).uid)
	out.sort()
	return out


## 按点暂存（或按原整理流程留下）的东西：点 → uid 列表
static func kept(run: RunState) -> Dictionary:
	var mod := NodeStorageModule.of(run)
	var out := {}
	for m in [mod, run.ground_kept]:
		if m == null:
			continue
		for node in (m as NodeStorageModule).nodes:
			var list: Array = out.get(int(node), [])
			list.append_array(_uids((m as NodeStorageModule).nodes[node]))
			list.sort()
			out[int(node)] = list
	return out


## 物品唯一归属：每个 uid 出现在哪些地方（背包 / 地上 / 留在点 N / 商人棋盘）
static func owners(run: RunState, uids: Array) -> Dictionary:
	var out := {}
	var k := kept(run)
	for uid in uids:
		var u := int(uid)
		var places: Array = []
		if run.board != null and run.board.get_item(u) != null:
			places.append("bag")
		if run.storage != null and run.storage.has_item(u):
			places.append("ground")
		for node in k:
			if (k[node] as Array).has(u):
				places.append("kept@%d" % int(node))
		var shop := run.events.current_shop
		if shop != null and shop.board.has_item(u):
			places.append("shop")
		out[u] = places
	return out


## 两份快照之间变了的键
static func diff(a: Dictionary, b: Dictionary) -> Array:
	var out: Array = []
	for k in a:
		if var_to_str(a[k]) != var_to_str(b.get(k)):
			out.append(k)
	return out


## 原入口单步 [method RunState.step_to]：记入口前、离点那一刻、走完三份快照与拒绝。
## [param inject]（可空）：工具阳性对照用，接在原监听之后、快照之前，模拟一个会改路的监听；实局不传
static func step(run: RunState, to_id: int, raw: Variant = {}, inject: Callable = Callable()) -> Dictionary:
	var cfg := Mod559Keys.resolve(raw)
	if not cfg.on:
		return {"own": "off", "why": cfg.why, "ok": run.step_to(to_id)}
	var box := {"mid": {}, "refused": []}
	var before := snap(run, to_id)
	var spy := func(_node_id: int) -> void:
		box.mid = snap(run, to_id)
	var on_refused := func(_intent: MoveIntent, _why: String, code: StringName) -> void:
		(box.refused as Array).append(String(code))
	if inject.is_valid():
		run.leaving.connect(inject)
	run.leaving.connect(spy)
	run.travel.refused.connect(on_refused)
	var ok := run.step_to(to_id)
	run.leaving.disconnect(spy)
	if inject.is_valid():
		run.leaving.disconnect(inject)
	run.travel.refused.disconnect(on_refused)
	var after := snap(run, to_id)
	var left := not (box.mid as Dictionary).is_empty()
	return {"own": "on", "to": to_id, "ok": ok, "left": left, "second_refusal": left and not ok, "refused": box.refused,
		"before": before, "mid": box.mid, "after": after,
		"leave_diff": diff(before, box.mid) if left else [], "move_diff": diff(box.mid if left else before, after)}

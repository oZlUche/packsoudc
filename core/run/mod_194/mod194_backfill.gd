## MOD-194：难度解锁的旧档补记与可选列表（候选）。原版 GameFlow.backfill_difficulty_unlocks / available_difficulties / unlocked、
## MetaState.grant_unlock / has_unlock 只读调用或照抄规则。
##
## - [method evidence]：只读，历史撤离凭据：哪一档在「最近几局」或「最佳一局」里撤离过（原规则：战败不算），各自出自哪里；记录里有、难度表里没有的列为 unknown。
## - [method preview]：只读，按凭据该补哪些解锁键（每档只补它许诺的下一档，已有的不补，两档同一个键只补一次）。
## - [method commit]：永久授予。只读档不授予；存盘回调失败把这次新加的键撤回并报 save_failed；再提交不再授予。提示清单受开关管，补记不受。
## - [method lists]：可选难度分「永久」与「临时全解锁多出来的」两份；临时那份不写进局外。
## 不碰首胜地图（main:）、历史删除和难度数值。
class_name Mod194Backfill
extends RefCounted


static func evidence(meta: MetaState, difficulties: Array) -> Dictionary:
	var won := {}
	var unknown: Array = []
	if meta == null:
		return {"won": won, "unknown": unknown}
	var known := {}
	for d in difficulties:
		if d != null:
			known[String((d as DifficultyDef).id)] = true
	var sources := [["history", meta.history], ["best_run", [meta.best_run]]]
	for src in sources:
		for row in src[1]:
			if not (row is Dictionary) or String((row as Dictionary).get("outcome", "")) != "extracted":
				continue
			var id := String((row as Dictionary).get("difficulty", ""))
			if not known.has(id):
				if not unknown.has(id):
					unknown.append(id)
				continue
			if not won.has(id):
				won[id] = []
			if not (won[id] as Array).has(src[0]):
				(won[id] as Array).append(src[0])
	return {"won": won, "unknown": unknown}


static func preview(meta: MetaState, difficulties: Array) -> Array:
	var ev := evidence(meta, difficulties)
	var out: Array = []
	var keys := {}
	for d in difficulties:
		var dd := d as DifficultyDef
		if dd == null or dd.grants_unlock == &"" or not (ev["won"] as Dictionary).has(String(dd.id)):
			continue
		if meta.has_unlock(dd.grants_unlock) or keys.has(dd.grants_unlock):
			continue
		keys[dd.grants_unlock] = true
		out.append({"key": dd.grants_unlock, "from": dd.id, "source": (ev["won"] as Dictionary)[String(dd.id)]})
	return out


## [param saver]：() -> bool；没给不存。{ok, why, granted, notice, switch}
static func commit(flow: GameFlow, cfg: Variant = {}, saver: Callable = Callable()) -> Dictionary:
	var sw := Mod194Keys.resolve(cfg)
	var empty: Array = []
	if flow == null or flow.meta == null:
		return {"ok": false, "why": "no_meta", "granted": empty, "notice": empty, "switch": sw}
	var plan := preview(flow.meta, flow.difficulties)
	if not flow.writable():
		return {"ok": false, "why": "readonly", "granted": empty, "notice": empty, "plan": plan, "switch": sw}
	var granted: Array = []
	for p in plan:
		if flow.meta.grant_unlock(StringName(p["key"])):
			granted.append(StringName(p["key"]))
	if not granted.is_empty() and saver.is_valid() and not bool(saver.call()):
		for k in granted:
			flow.meta.unlocks.erase(k)     # 写失败：这次新加的撤回，下次照规则再补
		return {"ok": false, "why": "save_failed", "granted": empty, "notice": empty, "switch": sw}
	var notice: Array = granted.duplicate() if bool(sw["on"]) else []
	return {"ok": true, "why": "" if bool(sw["on"]) else ("off" if String(sw["why"]) == "set" else "bad_value"), "granted": granted, "notice": notice, "switch": sw}


## 可选难度（按难度表原序）：{permanent: [id…], temporary: [临时全解锁多出来的 id…]}
static func lists(flow: GameFlow) -> Dictionary:
	var perm: Array = []
	var temp: Array = []
	for d in flow.difficulties:
		var dd := d as DifficultyDef
		if dd == null:
			continue
		if dd.requires_unlock == &"" or (flow.meta != null and flow.meta.has_unlock(dd.requires_unlock)):
			perm.append(String(dd.id))
		elif flow.unlocked(dd.requires_unlock):
			temp.append(String(dd.id))
	return {"permanent": perm, "temporary": temp}

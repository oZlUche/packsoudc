## MOD-446：开战快照与首轮效果次序。
## 独立模型：按入场值与开战规则次序（我方 → 对方，各方按登记顺序）逐条复算资源变化（夹在 0 与上限之间，条件按当时现值判）。
## 实际：入场快照、result.initial、开战探针（各位置）、首个定时动作读值、回放日志与终局。定位首次改变发生在哪一段。
class_name Mod446Opening
extends RefCounted

const K := preload("res://core/run/mod_446/mod446_keys.gd")


## 一条开战步骤：{side, key, amount（定点）, max_pct（-1 = 无条件；≥0 = 当时现值 ≤ 上限 × p% 才放行）}
## [param entry]：[{key: [cur, max]}, {..}]。返回 {after, changes: [[side, key, before, after]], refused: [下标]}
static func model(entry: Array, steps: Array) -> Dictionary:
	var cur: Array = [(entry[0] as Dictionary).duplicate(true), (entry[1] as Dictionary).duplicate(true)]
	var changes: Array = []
	var refused: Array = []
	for i in steps.size():
		var s: Dictionary = steps[i]
		var side := int(s["side"])
		var pair: Array = cur[side][s["key"]]
		var have := int(pair[0])
		var mx := int(pair[1])
		if int(s.get("max_pct", -1)) >= 0 and have * 100 > mx * int(s["max_pct"]):
			refused.append(i)
			continue
		var now := clampi(have + int(s["amount"]), 0, mx)
		if now != have:
			changes.append([side, String(s["key"]), have, now])
		cur[side][s["key"]] = [now, mx]
	return {"after": cur, "changes": changes, "refused": refused}


## 一方的资源原值（定点）：{key: [cur, max]}
static func raw(rt: CombatantRuntime) -> Dictionary:
	var out := {}
	for k in rt.resources.keys():
		out[String(k)] = [rt.resources.current(k), rt.resources.maximum(k)]
	return out


## 只留 [param keys]
static func pick(res: Dictionary, keys: Array) -> Dictionary:
	var out := {}
	for k in keys:
		out[k] = res.get(k, [0, 0])
	return out


static func pick_both(both: Array, keys: Array) -> Array:
	return [pick(both[0], keys), pick(both[1], keys)]


## 回放日志里开战那一刻（时间 0）的资源变化：[[side, key, current]]
static func start_changes(events: Array) -> Array:
	var out: Array = []
	for e in events:
		var be := e as BattleEvent
		if be.name == BattleEvent.RESOURCE_CHANGED and be.time == 0:
			out.append([be.side, String(be.payload.get("key", "")), int(be.payload.get("current", 0))])
	return out


## 用回放日志从开战前快照重放资源（只看 current），返回 [{key: cur}, {..}]
static func replay(initial: Array, events: Array, keys: Array) -> Array:
	var out: Array = []
	for side in 2:
		var d := {}
		for k in keys:
			d[k] = int((initial[side] as Dictionary)[k][0])
		out.append(d)
	for e in events:
		var be := e as BattleEvent
		if be.name == BattleEvent.RESOURCE_CHANGED and (be.side == 0 or be.side == 1):
			var k := String(be.payload.get("key", ""))
			if out[be.side].has(k):
				out[be.side][k] = int(be.payload.get("current", 0))
	return out


## 首次改变：按阶段次序比较，返回第一个与入场值不同的阶段名（都没变 = ""）
static func first_change(entry: Array, phases: Array) -> String:
	for p in phases:
		if p[1] != entry:
			return String(p[0])
	return ""


## 明细：开关关了只给开关结果
static func detail(entry: Array, steps: Array, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return k
	var out := model(entry, steps)
	out.merge(k)
	return out

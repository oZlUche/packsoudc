## MOD-244：资源上限变化与分段回复的只读明细。按原战斗时点读 resource_changed，每种资源（每方每个 key）独立归集：
## 上限带来的当前值变化（max_changed）、自然回复（regen）、主动补给（heal）、真实消耗（cost / damage / absorbed）分开记。
## 另给资源池当下的只读快照和分段结算的定点取整差。不调结算、不碰回复时钟，零速时段不补。
class_name Mod244Ledger
extends RefCounted

const K := preload("res://core/run/mod_244/mod244_keys.gd")


## 原因 → 来路：limit / regen / supply / spend / other
static func classify(reason: String) -> String:
	match reason:
		String(BattleEvent.REASON_MAX_CHANGED):
			return "limit"
		String(BattleEvent.REASON_REGEN):
			return "regen"
		String(BattleEvent.REASON_HEAL):
			return "supply"
		String(BattleEvent.REASON_COST), String(BattleEvent.REASON_DAMAGE), String(BattleEvent.REASON_ABSORBED):
			return "spend"
	return "other"


## 一方的明细：{on, why, keys: {key: {rows, totals, last_max}}}；关了只给开关结果
static func ledger(p_log: Array, side: int, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var keys := {}
	for i in p_log.size():
		var e := p_log[i] as BattleEvent
		if e == null or e.name != BattleEvent.RESOURCE_CHANGED or e.side != side:
			continue
		var key := String(e.payload.get("key", ""))
		if not keys.has(key):
			keys[key] = {"rows": [], "totals": {"limit": 0, "regen": 0, "supply": 0, "spend": 0, "other": 0}, "last_max": 0}
		var kd: Dictionary = keys[key]
		var kind := classify(String(e.payload.get("reason", "")))
		var delta := e.get_int(&"delta")
		(kd["rows"] as Array).append({"at": e.time, "event": i, "delta": delta, "kind": kind,
			"current": e.get_int(&"current"), "max": e.get_int(&"max")})
		kd["totals"][kind] = int(kd["totals"][kind]) + delta
		kd["last_max"] = e.get_int(&"max")
	out["keys"] = keys
	return out


## 资源池当下的只读快照：{key: {current, max, overflow}}（定点，不取整）
static func pool_view(pool: ResourcePool) -> Dictionary:
	var out := {}
	for key in pool.keys():
		out[String(key)] = {"current": pool.current(key), "max": pool.maximum(key), "overflow": int(pool.overflow.get(key, 0))}
	return out


## 按原版 settle_regen 的公式（每段 StatMath.mul(时长, 速率)，四舍五入到定点）算：一次结到底 vs 在 [param cuts] 各点分段结。
## 速率为 0 的段不补（原版也是：时钟照走，量为 0）。[param segs] = [[到哪一刻, 这一段的速率], …]，从 [param start] 起
static func split_gain(start: int, segs: Array) -> Dictionary:
	var since := start
	var split := 0
	var parts: Array = []
	for s in segs:
		var now := int(s[0])
		var rate := int(s[1])
		var g := StatMath.mul(now - since, rate) if rate > 0 and now > since else 0
		parts.append(g)
		split += g
		since = maxi(since, now)
	return {"parts": parts, "split": split}

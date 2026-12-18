## MOD-250：限时状态的生效区间、续期、倒数与到期，按原战斗时刻只读列出。
## 到期分三种：绝对到期（不可叠层、有时长，expire_buffs 在时刻到点时摘掉并跑到期效果）、按层倒数（seconds_per_stack，
## StatusDecay 每秒减一、到 0 摘掉，不跑到期效果）、主动移除（removed 等）。续期看 delta 0 的 refresh 行。
## 只读日志与 result.buffs 里的定义；不重放效果、不改状态表与系统时钟。
class_name Mod250Spans
extends RefCounted

const K := preload("res://core/run/mod_250/mod250_keys.gd")


static func _def(r: BattleResult, id: String) -> BuffDef:
	var d: Variant = r.buffs.get(StringName(id), r.buffs.get(id, null))
	return d as BuffDef


## 一方的区间：[{buff, start, end, end_event, end_kind, applies, refreshes, stacks_max, last_expires_at, expiry_effects}]
## end_kind：absolute / countdown / removed / <原因> / battle_end（打完还在）
static func spans(r: BattleResult, side: int, cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	var out := {"on": k["on"], "why": k["why"]}
	if not bool(k["on"]):
		return out
	var open := {}
	var done: Array = []
	for i in r.log.size():
		var e := r.log[i]
		if e.side != side:
			continue
		var id := String(e.payload.get("buff", ""))
		if id == "":
			continue
		if e.name == BattleEvent.STATUS_STACKED:
			if not open.has(id):
				open[id] = {"buff": id, "start": e.time, "start_event": i, "applies": 0, "refreshes": 0, "stacks_max": 0,
					"last_expires_at": -1, "seconds_left": 0}
			var s: Dictionary = open[id]
			if e.get_int(&"delta") > 0:
				s["applies"] = int(s["applies"]) + 1
			elif String(e.payload.get("reason", "")) == "refresh":
				s["refreshes"] = int(s["refreshes"]) + 1
			s["stacks_max"] = maxi(int(s["stacks_max"]), e.get_int(&"stacks"))
			if e.payload.has("expires_at"):
				s["last_expires_at"] = e.get_int(&"expires_at", -1)
			if e.payload.has("seconds_left"):
				s["seconds_left"] = e.get_int(&"seconds_left")
		elif e.name == BattleEvent.STATUS_UNSTACKED and open.has(id) and e.get_int(&"stacks") <= 0:
			var s2: Dictionary = open[id]
			open.erase(id)
			var why := String(e.payload.get("reason", ""))
			var d := _def(r, id)
			var kind := why
			if why == "expired":
				kind = "countdown" if d != null and d.seconds_per_stack > 0 and d.is_stackable() else "absolute"
			s2["end"] = e.time
			s2["end_event"] = i
			s2["end_kind"] = kind
			s2["on_time"] = kind != "absolute" or int(s2["last_expires_at"]) == e.time
			s2["expiry_effects"] = d.on_expire.size() if kind == "absolute" and d != null else 0
			done.append(s2)
	for id in open:
		var s3: Dictionary = open[id]
		s3["end"] = r.duration
		s3["end_event"] = -1
		s3["end_kind"] = "battle_end"
		s3["on_time"] = true
		s3["expiry_effects"] = 0
		done.append(s3)
	done.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["start_event"]) < int(b["start_event"]))
	out["spans"] = done
	return out


## [param at] 那一刻 [param id] 在不在身上（区间左闭右开：到期那一刻已经不在，与「先到期再出手」一致）
static func active_at(view: Dictionary, id: String, at: int) -> bool:
	for s in view.get("spans", []):
		if s["buff"] == id and int(s["start"]) <= at and at < int(s["end"]):
			return true
	return false

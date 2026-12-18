## MOD-245：法杖每一下的旁听 —— 挂在 ctx.trace（原 trace 已挂着时不挂），只收事件，不改战斗。
## 每一下（被看着的杖的 ITEM_FIRED）开一行：轮次、读第几颗（payload step / steps / next）、ready_at → 这一下走的冷却与种类；
## 随后这把杖的 DAMAGE 记成这一下的伤害（cancelled = 没打中），同一刻对手身上这颗晶石的元素 status_applied 记成施印；
## 来的印先过了反应（原 trace 上的 reaction 条）也记下，余量为 0 时就没有 status_applied。
class_name Mod245Tap
extends BattleTrace

var ctx: BattleContext
var watch: Dictionary = {}       # "side:uid" → plan（[method Mod245Cycle.plan]）
var rows: Array = []
var _rounds: Dictionary = {}     # "side:uid" → 已开到第几轮（从 1 起）
var _last: Dictionary = {}       # "side:uid" → 最近一行


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if kind != BattleTrace.EVENT:
		return
	var name := String(data.get("name", ""))
	var p: Dictionary = data.get("payload", {})
	if name == String(BattleEvent.ITEM_FIRED):
		var key := "%d:%d" % [side, int(p.get("uid", 0))]
		if watch.has(key):
			_fired(t, side, key, p)
	elif name == String(BattleEvent.DAMAGE):
		var key := "%d:%d" % [int(p.get("source_side", -1)), int(p.get("uid", 0))]
		var r: Variant = _last.get(key)
		if r != null and (r as Dictionary)["damage"] == null and int((r as Dictionary)["at"]) == t:
			(r as Dictionary)["damage"] = {"type": String(p.get("type", "")), "raw": int(p.get("raw", 0)), "amount": int(p.get("amount", 0)),
				"cancelled": bool(p.get("cancelled", false))}
	elif name == "reaction":
		# 原 ReactionResolver 在 trace 上记的这一条：来的印先和旧印反应了 —— 记到同一刻刚打中、还没施印的那一下
		for key in _last:
			var r := _last[key] as Dictionary
			if int(r["side"]) != side and int(r["at"]) == t and r["reaction"] == null and r["mark"] == null and Mod245Cycle.landed(r) and String(r["mark_want"]) != "":
				r["reaction"] = {"reaction": String(p.get("reaction", "")), "present": String(p.get("present", "")), "incoming": String(p.get("incoming", "")), "stacks": int(p.get("stacks", 0))}
				break
	elif name == String(BattleEvent.STATUS_APPLIED):
		var src := int(p.get("source_side", -1))
		for key in _last:
			var r := _last[key] as Dictionary
			if int(r["side"]) != src or int(r["at"]) != t or r["mark"] != null or String(r["mark_want"]) == "":
				continue
			if String(p.get("buff", "")) == String(r["mark_want"]) and side != src:
				r["mark"] = {"buff": String(p.get("buff", "")), "delta": int(p.get("delta", 0)), "stacks": int(p.get("stacks", 0))}
				break


func _fired(t: int, side: int, key: String, p: Dictionary) -> void:
	var plan: Dictionary = watch[key]
	var steps := int(p.get("steps", 1))
	var step := int(p.get("step", 0))
	if step == 0:
		_rounds[key] = int(_rounds.get(key, 0)) + 1
	var loaded: Array = plan["loaded"]
	var entry: Dictionary = loaded[clampi(step, 0, loaded.size() - 1)] if not loaded.is_empty() else {}
	var ready := int(p.get("ready_at", -1))
	var row := {"side": side, "uid": int(p.get("uid", 0)), "round": int(_rounds.get(key, 1)), "step": step, "steps": steps,
		"next": int(p.get("next", 0)), "at": t, "ready_at": ready, "cd": ready - t if ready >= 0 else -1,
		"cd_kind": "step" if step < steps - 1 else "total", "crystal": int(entry.get("uid", 0)), "crystal_id": String(entry.get("id", "")),
		"type_want": String(entry.get("type", "")), "mark_want": String(entry.get("mark", "")), "fire_seq": ctx.event_seq - 1 if ctx != null else -1,
		"damage": null, "mark": null, "reaction": null}
	rows.append(row)
	_last[key] = row

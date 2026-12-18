## MOD-243：转化那一下的事件旁听 —— 原 ctx.trace 临时换成它，把这次 apply 发出的每条事件按顺序收下（不只回放事件：
## status_applied 不进 ctx.log），同时原样转给原来的 trace（有的话）。只记不改，用完换回。
class_name Mod243Tap
extends BattleTrace

var prev: BattleTrace = null
var events: Array = []     # [{name, side, payload}]


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if prev != null:
		prev.record(t, side, kind, data)
	if kind == BattleTrace.EVENT:
		events.append({"name": String(data.get("name", "")), "side": side, "payload": (data.get("payload", {}) as Dictionary).duplicate(true)})

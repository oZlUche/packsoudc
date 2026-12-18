## MOD-255：一场里的旁听 —— 原 ctx.trace 临时换成它，按顺序收下事件（带事件序号）与规则出手 / 跳过两类记录，
## 原样转给原来的 trace（有的话）。只记不改；收下的 heard 是纯数据，可以存下来以后回看（[method Mod255Echo.read]）。
class_name Mod255Tap
extends BattleTrace

const NAMES := ["status_applied", "status_stacked", "status_unstacked", "reaction", "died", "battle_start"]

var prev: BattleTrace = null
var ctx: BattleContext = null
var heard: Array = []     # [{at, side, kind: event|fire|skip, seq?, name?, payload?, data?}]


func record(t: int, side: int, kind: String, data: Dictionary = {}) -> void:
	if prev != null:
		prev.record(t, side, kind, data)
	if kind == BattleTrace.EVENT:
		var n := String(data.get("name", ""))
		if not NAMES.has(n):
			return
		# reaction 是直接记的（不经 emit，不占序号）；其余在 emit 里先加了序号再记
		var seq := ctx.event_seq - 1 if ctx != null and n != "reaction" else -1
		heard.append({"at": t, "side": side, "kind": "event", "seq": seq, "name": n, "payload": (data.get("payload", {}) as Dictionary).duplicate(true)})
	elif kind == BattleTrace.RULE_FIRE or kind == BattleTrace.RULE_SKIP:
		heard.append({"at": t, "side": side, "kind": "fire" if kind == BattleTrace.RULE_FIRE else "skip", "data": data.duplicate(true)})

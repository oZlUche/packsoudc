## MOD-233：伤害来源与回放逐步累计，对照 [method DamageMeter.feed] / [method DamageMeter.reset] / [method DamageMeter.of_result]。
## 一份会话管几场的结果；[method at] 给「第几场、哪一方、看到日志第几条为止」的明细：往前走就接着喂，往回跳或换场就 reset 重喂，
## 同一位置怎么到达都一样。分类与口径全用原版（同名道具按 uid 各算各的、反应与它专属状态的持续伤害算反应、技能效果按出处、
## 护甲吸收算打出去的、阻疗记成阻止治疗、反转成治疗的不算）。原版对没写出处的伤害归到 `fx:`，这里另记「来源不明」的量，不替它起名。
## 不写文件（MOD-152 管）；开关只去逐来源的行，不动回放与结算。
class_name Mod233Replay
extends RefCounted

var results: Array = []
var _meter: DamageMeter
var _battle := -1
var _side := -1
var _index := -1     # 已喂到的日志下标（含）
var _unknown := 0
var rebuilds := 0


static func open(p_results: Array) -> Mod233Replay:
	var r := Mod233Replay.new()
	r.results = p_results.duplicate()
	return r


func _reset(battle: int, side: int) -> void:
	_meter = DamageMeter.create(side)
	_battle = battle
	_side = side
	_index = -1
	_unknown = 0
	rebuilds += 1


func _feed_to(lines: Array, upto: int) -> void:
	for i in range(_index + 1, upto + 1):
		var e := lines[i] as BattleEvent
		if e != null and e.name == BattleEvent.DAMAGE:
			var key := DamageMeter.classify(e, _side)
			if not key.is_empty() and key[0] == DamageMeter.EFFECT and String(key[1]) == "fx:":
				_unknown += maxi(0, e.get_int(&"amount")) + maxi(0, e.get_int(&"absorbed"))
		_meter.feed(e)
	_index = upto


## {ok, why, battle, side, index, total, unknown, by_type, kinds: {kind: {amount, percent, rows}}, reactions, silent, seconds}
func at(battle: int, side: int, index: int, cfg: Variant = null) -> Dictionary:
	var key := Mod233Keys.resolve(cfg)
	var out := {"ok": false, "why": "", "battle": battle, "side": side, "index": index,
		"assist": bool(key["on"]), "assist_why": String(key["why"])}
	if battle < 0 or battle >= results.size() or results[battle] == null:
		out["why"] = "no_battle"
		return out
	var lines: Array = (results[battle] as BattleResult).log
	if lines.is_empty():
		_reset(battle, side)
		out["why"] = "empty_log"
		out["index"] = -1
	else:
		var upto := clampi(index, 0, lines.size() - 1)
		if upto != index:
			out["why"] = "clamped"
		out["index"] = upto
		if battle != _battle or side != _side or upto < _index:
			_reset(battle, side)
		_feed_to(lines, upto)
	out["ok"] = true
	out["total"] = _meter.total
	out["unknown"] = _unknown
	out["by_type"] = _meter.by_type.duplicate()
	out["seconds"] = _meter.last_time
	out["reactions"] = _meter.reaction_counts.duplicate()
	out["kinds"] = {}
	if bool(key["on"]):
		for kind in DamageMeter.KINDS:
			var rows: Array = []
			for r in _meter.rows(kind):
				rows.append({"key": r["key"], "amount": int(r["amount"]), "percent": _meter.percent(int(r["amount"])), "types": r["types"]})
			out["kinds"][String(kind)] = {"amount": _meter.kind_total(kind), "percent": _meter.percent(_meter.kind_total(kind)), "rows": rows}
		out["silent"] = _meter.silent_reactions()
	return out


## 整场读完（同原版 of_result，时长取结果的）
func full(battle: int, side: int, cfg: Variant = null) -> Dictionary:
	if battle < 0 or battle >= results.size():
		return at(battle, side, 0, cfg)
	var out := at(battle, side, (results[battle] as BattleResult).log.size() - 1, cfg)
	if bool(out["ok"]):
		out["seconds"] = maxi(int(out["seconds"]), StatMath.from_float((results[battle] as BattleResult).duration_sec()))
	return out

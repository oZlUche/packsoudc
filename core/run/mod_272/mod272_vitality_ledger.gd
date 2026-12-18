## MOD-272：跨场体力上限与实际增减。对照 [method Vitality.change] / [method Vitality.spend] / [method Vitality.restore] /
## [method Vitality.set_max] 和 [signal Vitality.changed]：
## 信号只带变化后的当前值、上限、**实际**差额和原因，不带请求了多少、变化前上限是几；只剩一点时扣 3 只看得到 −1；
## 上限为 0 或截断后差额为 0 时不发信号，看不出「请求过但没动」；上限变动时差额混着「补满」和「截断」，
## 「只添空格」（当前不变）发的是差额 0。
## 这里：一份只看不改的跨场变动账。经本账发起的变动（[method spend] 等，原样转给原对象）先记请求值和前值，
## 原对象发信号时补上实际值；别的调用方直接动原对象时，只凭信号记一行（请求值未知）。上限变动分列补满增量、
## 只添的空格、下调截掉的量。不碰扣费规则和战斗内生命；战败照旧由原调用方查 [method Vitality.is_depleted]。
## 换局时 [method rebind] 解开旧的、绑上新的；读档出来的体力不发信号，账也不重放历史。
class_name Mod272VitalityLedger
extends RefCounted

const OP_SPEND := "spend"
const OP_RESTORE := "restore"
const OP_CHANGE := "change"
const OP_SET_MAX := "set_max"
## 别的调用方直接动了原对象：只有信号
const OP_SIGNAL := "signal"

var vitality: Vitality = null
var rows: Array[Dictionary] = []
## 原对象一共发了几次信号（不论谁发起）
var signals: int = 0
## 绑上以后最近一次看到的上限（别的调用方改上限时用它算前值）
var _seen_max: int = 0
## 正在经本账发起的那一行
var _open: Dictionary = {}


static func attach(v: Vitality) -> Mod272VitalityLedger:
	var l := Mod272VitalityLedger.new()
	l.rebind(v)
	return l


## 换局：解开旧的、绑上新的（账留着，不重放）
func rebind(v: Vitality) -> void:
	detach()
	vitality = v
	if v != null:
		_seen_max = v.maximum
		v.changed.connect(_on_changed)


func detach() -> void:
	if vitality != null and vitality.changed.is_connected(_on_changed):
		vitality.changed.disconnect(_on_changed)
	vitality = null


func spend(amount: int, reason: StringName = &"") -> int:
	var row := _begin(OP_SPEND, -absi(amount), reason)
	var got := vitality.spend(amount, reason) if vitality != null else 0
	return _end(row, -got)


func restore(amount: int, reason: StringName = &"") -> int:
	var row := _begin(OP_RESTORE, absi(amount), reason)
	return _end(row, vitality.restore(amount, reason) if vitality != null else 0)


func change(delta: int, reason: StringName = &"") -> int:
	var row := _begin(OP_CHANGE, delta, reason)
	return _end(row, vitality.change(delta, reason) if vitality != null else 0)


func set_max(new_max: int, reason: StringName = &"max_changed", fill: bool = true) -> void:
	var row := _begin(OP_SET_MAX, maxi(0, new_max), reason)
	row["fill"] = fill
	if vitality != null:
		vitality.set_max(new_max, reason, fill)
	_end(row, (vitality.current - int(row["before"])) if vitality != null else 0)


func _begin(op: String, requested: int, reason: StringName) -> Dictionary:
	var row := {"i": rows.size(), "op": op, "reason": String(reason), "requested": requested, "actual": 0,
		"before": vitality.current if vitality != null else 0, "after": vitality.current if vitality != null else 0,
		"max_before": vitality.maximum if vitality != null else 0, "max_after": vitality.maximum if vitality != null else 0,
		"signal": false, "signal_delta": 0, "fill": false, "filled": 0, "empty_added": 0, "truncated": 0,
		"depleted": vitality.is_depleted() if vitality != null else true, "bound": vitality != null}
	rows.append(row)
	_open = row
	return row


func _end(row: Dictionary, actual: int) -> int:
	_open = {}
	row["actual"] = actual
	if vitality != null:
		row["after"] = vitality.current
		row["max_after"] = vitality.maximum
		row["depleted"] = vitality.is_depleted()
		_seen_max = vitality.maximum
	if row["op"] == OP_SET_MAX:
		_split_max(row)
	return absi(actual) if row["op"] == OP_SPEND else actual


## 上限变动拆三份：补满增量（当前跟着涨的）、只添的空格（涨了上限没涨当前）、下调截掉的当前
static func _split_max(row: Dictionary) -> void:
	var grew := int(row["max_after"]) - int(row["max_before"])
	var moved := int(row["after"]) - int(row["before"])
	row["filled"] = maxi(0, moved) if grew > 0 else 0
	row["empty_added"] = maxi(0, grew - maxi(0, moved)) if grew > 0 else 0
	row["truncated"] = maxi(0, -moved) if grew < 0 else 0


func _on_changed(cur: int, top: int, delta: int, reason: StringName) -> void:
	signals += 1
	if not _open.is_empty():
		_open["signal"] = true
		_open["signal_delta"] = delta
		return
	var row := {"i": rows.size(), "op": OP_SIGNAL, "reason": String(reason), "requested": null, "actual": delta,
		"before": cur - delta, "after": cur, "max_before": _seen_max, "max_after": top, "signal": true, "signal_delta": delta,
		"fill": false, "filled": 0, "empty_added": 0, "truncated": 0, "depleted": cur <= 0, "bound": true}
	if top != _seen_max:
		_split_max(row)
	_seen_max = top
	rows.append(row)


## 存下来的账（读回时只读，不重放）
func to_dict() -> Dictionary:
	return {"rows": rows.duplicate(true), "signals": signals}


static func from_dict(d: Dictionary, v: Vitality = null) -> Mod272VitalityLedger:
	var l := Mod272VitalityLedger.new()
	for r in d.get("rows", []):
		var row := (r as Dictionary).duplicate(true)
		row["restored"] = true
		l.rows.append(row)
	l.signals = int(d.get("signals", 0))
	if v != null:
		l.rebind(v)
	return l

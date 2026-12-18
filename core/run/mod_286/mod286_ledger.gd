## MOD-286：装备属性乘算、加算与显示取整的计算明细。
##
## 每份账本包着一个真 [StatValue]：输入按到达次序记下（来源、种类、原始数、换成的定点数），同时原样调用
## StatValue.add_percent / add_percent_fixed / add_flat，所以终值永远是原版算的那个。[method detail] 用同一套定点运算
## 把乘区合计、下限钳制、乘完的部分、后加固定值与显示整数逐项写出来，并和真终值对账；不从终值反推来源，不接管伤害结算。
class_name Mod286Ledger
extends RefCounted

const K := preload("res://core/run/mod_286/mod286_keys.gd")

var value: StatValue
var rows: Array[Dictionary] = []


func _init(p_value: StatValue = null) -> void:
	value = p_value if p_value != null else StatValue.new()


## 接一个已有的 StatValue：它此前已有的乘算 / 加算记成一行「已有」（来源不明，不猜）
static func adopt(v: StatValue) -> Mod286Ledger:
	var l := Mod286Ledger.new(v)
	if v.percent != 0:
		l.rows.append({"kind": "percent_fixed", "src": "prior", "input": v.percent, "fixed": v.percent})
	if v.flat != 0:
		l.rows.append({"kind": "flat", "src": "prior", "input": v.flat, "fixed": v.flat})
	return l


func add_percent(p: float, src: String = "") -> void:
	var before := value.percent
	value.add_percent(p)
	rows.append({"kind": "percent", "src": src, "input": p, "fixed": value.percent - before})


func add_percent_fixed(amount: int, src: String = "") -> void:
	value.add_percent_fixed(amount)
	rows.append({"kind": "percent_fixed", "src": src, "input": amount, "fixed": amount})


func add_flat(amount: int, src: String = "") -> void:
	value.add_flat(amount)
	rows.append({"kind": "flat", "src": src, "input": amount, "fixed": amount})


## 一条真 StatModifier（包体、套装、一局 buff 用的那个类）照原 apply_to 施加，并记一行
func add_mod(mod: StatModifier, times: int = 1, src: String = "") -> void:
	if times <= 0 or mod.amount == 0.0:
		rows.append({"kind": "skip", "src": src, "input": mod.amount, "fixed": 0})
		return
	var p0 := value.percent
	var f0 := value.flat
	var proxy := StatSet.new()
	proxy._values[mod.stat] = value
	mod.apply_to(proxy, times)
	var kind := "percent_fixed" if mod.is_mult() else "flat"
	rows.append({"kind": kind, "src": src if src != "" else String(mod.stat), "input": mod.amount, "times": times,
		"fixed": (value.percent - p0) if mod.is_mult() else (value.flat - f0)})


func clone() -> Mod286Ledger:
	var l := Mod286Ledger.new(value.clone())
	for r in rows:
		l.rows.append(r.duplicate())
	return l


## 明细：{on, why, base, percent_sum, factor_raw, factor, floored, scaled, flat_sum, total, shown, matches}
func detail(cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	var p_sum := 0
	var f_sum := 0
	for r in rows:
		if r["kind"] == "flat":
			f_sum += int(r["fixed"])
		elif r["kind"] != "skip":
			p_sum += int(r["fixed"])
	var raw := StatMath.ONE + p_sum
	var factor := maxi(0, raw)
	var scaled := StatMath.mul(value.base, factor)
	var total := scaled + f_sum
	var real := value.total()
	return {"on": true, "why": k["why"], "base": value.base, "percent_sum": p_sum, "factor_raw": raw, "factor": factor,
		"floored": raw < 0, "scaled": scaled, "flat_sum": f_sum, "total": total, "shown": StatMath.to_int(real),
		"real": real, "matches": total == real and p_sum == value.percent and f_sum == value.flat, "rows": rows.duplicate(true)}

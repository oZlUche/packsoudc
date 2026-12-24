## 星轨试摆专用的战斗快照。只读线路结果，不修改出征或存档。
extends RefCounted

const Matcher := preload("res://core/inventory/star_match.gd")
const Numbers := preload("res://core/inventory/star_numbers.gd")
## 细流、蓄燃、顺风在这张试摆桌上还是「每场第一次」的头一版（STAR-LINES-01 以前），正式战斗的在 [code]star_lines.gd[/code]
const FIRST := {"BB": [3, 2], "CC": [20, 10], "DD": [1, 1]}
const NAMES := {"AA": "石座", "BB": "细流", "CC": "蓄燃", "DD": "顺风", "ABA": "负重前行", "BAB": "硬撑"}
var disabled := {}
var armor := 0.0
var heal_bonus := 0
var hit_percent := 0
var refund := 0


func resolve(lines: Array, only: String = "") -> Array:
	var recipes := []
	for pattern in NAMES:
		if only != "" and pattern != only:
			continue
		recipes.append({"id": pattern, "pattern": pattern, "boost": pattern,
			"learned": true, "available": true, "enabled": not disabled.has(pattern)})
	return Matcher.resolve(lines, recipes)


func start(hits: Array, weight: float, limit: float) -> void:
	armor = 0.0
	heal_bonus = 0
	hit_percent = 0
	refund = 0
	for hit in hits:
		if hit.is_empty():
			continue
		var extra: Dictionary = hit.extra
		match hit.id:
			"AA": armor += Numbers.main("AA", extra)
			"BB": heal_bonus += _first("BB", extra)
			"CC": hit_percent += _first("CC", extra)
			"DD": refund += _first("DD", extra)
			"ABA":
				armor += maxf(0.0, minf(weight, limit)) * Numbers.main("ABA", extra) / 100.0


static func _first(id: String, extra: Dictionary) -> int:
	return FIRST[id][0] + FIRST[id][1] * int(extra.get(id[0], 0))


func heal(amount: int, missing: int) -> int:
	if amount <= 0 or missing <= 0:
		return 0
	var actual := mini(missing, amount + heal_bonus)
	heal_bonus = 0
	return actual


func weapon_hit(damage: float) -> float:
	if damage <= 0.0:
		return 0.0
	var result := damage * (100 + hit_percent) / 100.0
	hit_percent = 0
	return result


func paid_weapon(cost: int) -> int:
	if cost <= 0:
		return 0
	var gain := refund
	refund = 0
	return gain

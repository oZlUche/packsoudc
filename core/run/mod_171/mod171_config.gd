## MOD-171：敌人难度加成的四个单项开关（缺省全开）。关 = 这一项回中性值 1；非布尔值 = 只停这一项并标原因。
class_name Mod171Config
extends RefCounted

const HP := "enemy.hp"            # 普通敌人生命
const STAMINA := "enemy.stamina"  # 敌人耐力（上限与回复）
const BOSS_HP := "boss.hp"        # 首领额外生命（乘在普通生命上）
const BOSS_SPEED := "boss.speed"  # 首领速度
const KEYS := [HP, STAMINA, BOSS_HP, BOSS_SPEED]

var on: Dictionary = {}
var invalid: Array = []


static func parse(raw: Variant) -> Mod171Config:
	var c := Mod171Config.new()
	var d: Dictionary = raw if raw is Dictionary else {}
	for k in KEYS:
		c.on[k] = true
		if d.has(k):
			if d[k] is bool:
				c.on[k] = bool(d[k])
			else:
				c.on[k] = false
				c.invalid.append(k)
	return c


func to_dict() -> Dictionary:
	return {"on": on.duplicate(), "invalid": invalid.duplicate()}

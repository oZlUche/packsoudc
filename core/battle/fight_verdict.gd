## 战报上面那句简短评价（作者 2026-12-25）：只照这一场的数说，好话在前，最多两句；没什么可说就是空的
class_name FightVerdict
extends RefCounted

const MAX := 2
## 剩下的生命不到这么多算险胜；对手剩下不到这么多算差一口气、超过这么多算差距不小
const NARROW := 0.1
const CLOSE := 0.2
const OUTMATCHED := 0.5
## 几秒之内打完算干净利落
const SWIFT := 5.0
## 一样东西打出一半以上算挑大梁；等耐力满一秒才说
const CARRY := 50.0
const WAITED := 1.0


## [param names] = 我方道具 uid → 名字
static func of(recap: FightRecap, names: Dictionary = {}) -> String:
	var out: Array[String] = []
	if recap.result == null:
		return ""
	var won := recap.result.winner == 0
	var lost := recap.result.winner == 1
	var foe := recap.pool_at(1, BattleStats.RES_HP, recap.duration)
	var foe_left := foe.x / maxf(1.0, foe.y)
	if won and recap.has_pool(BattleStats.RES_HP):
		var mine := recap.pool_at(0, BattleStats.RES_HP, recap.duration)
		if recap.curve(0, BattleStats.RES_HP).all(func(row: Array) -> bool: return row[1] >= row[2]):
			out.append(UiText.t("verdict.untouched"))
		elif mine.x <= mine.y * NARROW:
			out.append(UiText.t("verdict.narrow"))
		elif StatMath.to_float(recap.duration) <= SWIFT:
			out.append(UiText.t("verdict.swift"))
	elif lost and recap.has_pool(BattleStats.RES_HP) and foe_left <= CLOSE:
		out.append(UiText.t("verdict.close"))
	var top := recap.rows(0, names)
	if not top.is_empty() and float(top[0]["percent"]) >= CARRY:
		out.append(UiText.t("verdict.carry") % top[0]["name"])
	var slowest := {}
	for row in top:
		if float(row["wait"]) > float(slowest.get("wait", 0.0)):
			slowest = row
	if float(slowest.get("wait", 0.0)) >= WAITED:
		out.append(UiText.t("verdict.waiting") % slowest["name"])
	if lost and recap.has_pool(BattleStats.RES_HP) and foe_left > OUTMATCHED:
		out.append(UiText.t("verdict.outmatched"))
	return ("" if UiText.lang == "zh" else " ").join(out.slice(0, MAX))

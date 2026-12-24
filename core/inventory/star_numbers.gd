## 十一条星轨各给多少（STAR-LINES-01，docs/plans/2026-12-24-star-lines.md）。说明和正式战斗都来这里取，公式只写一份（STAR-TUNE-01 调过一轮）。
## [param extra] = 命中段外还多几枚：字母 → 几枚（[code]star_match.gd[/code] 算好的）
extends RefCounted

## 次序（A 地、B 水、C 火、D 风），两枚、三枚、四枚、五枚
const IDS: Array[String] = ["AA", "BB", "CC", "DD", "ABA", "BAB", "CDC", "DCD", "ADBD", "ABCDA", "ADCBA"]
## 游走：隔几次付费出手恢复一次闪避
const RAT_EVERY := 4
## 蓄燃：第几次武器命中
const KINDLE_EVERY := 4
## 引火、热流：隔几秒才有下一次
const FLAME_WAIT := 2.5
const DRAFT_WAIT := 3.0
## 细流：隔几秒回一次
const TRICKLE_WAIT := 5


## 主要的那个数：点数、百分数，游走是隔几次
static func main(id: String, extra: Dictionary = {}) -> int:
	match id:
		"AA": return 8 + 4 * _n(extra, "A")
		"BB": return 5 + 2 * _n(extra, "B")
		"CC": return 40 + 10 * _n(extra, "C")
		"DD": return 16 + 3 * _n(extra, "D")
		"ABA": return 30 + 10 * _n(extra, "A") + 5 * _n(extra, "B")
		"BAB": return 15 + 5 * _n(extra, "B")
		"CDC": return 55 + 10 * _n(extra, "C")
		"DCD": return mini(100, 35 + 10 * _n(extra, "D"))
		"ADBD": return maxi(1, RAT_EVERY - _n(extra, "D"))
		"ABCDA": return mini(100, 25 + 5 * _n(extra, "D"))
		"ADCBA": return 140 + 20 * _n(extra, "C")
	return 0


## 第二样好处：顺风的出手加快百分之几、整队那一下多打百分之几；另一种元素给的：硬撑的护甲（实回的百分之几）、引火管几件武器、热流那件下一次多打百分之几、游走一次几层；没有 = 0
static func side(id: String, extra: Dictionary = {}) -> int:
	match id:
		"DD": return 7 + _n(extra, "D")
		"ABCDA": return 15
		"BAB": return 10 * _n(extra, "A")
		"CDC": return 1 + _n(extra, "D")
		"DCD": return 15 * _n(extra, "C")
		"ADBD": return 1 + maxi(0, _n(extra, "D") - (RAT_EVERY - 1))
	return 0


static func _n(extra: Dictionary, letter: String) -> int:
	return maxi(0, int(extra.get(letter, 0)))

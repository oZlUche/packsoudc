## MAP04-C：秤砣巨像开战称包 —— 玩家每超重一档（负重档 1、2），它多 45 护甲，最多两档；没超重就没有。
## 档数由局里在开战那一刻给（[member CombatantSpec.colossus_load]），战前敌情用同一个函数算，所以显示的数和实际一致
class_name ColossusWeigh
extends RefCounted

const EFFECT := &"colossus_weigh"
const PER_LEVEL := 45
const MAX_LEVELS := 2


static func levels(load_level: int) -> int:
	return clampi(load_level, 0, MAX_LEVELS)


static func bonus(load_level: int) -> int:
	return levels(load_level) * PER_LEVEL


## 编译好的巨像称一次：护甲上限加上去（定点），记下档数（战记、回放用）
static func weigh(spec: CombatantSpec, load_level: int) -> void:
	if spec == null or not spec.colossus:
		return
	spec.colossus_load = levels(load_level)
	var extra := bonus(load_level)
	if extra > 0 and spec.baseline != null:
		spec.baseline.ensure(BattleStats.MAX_ARMOR).add_flat(StatMath.from_float(float(extra)))


static func message(e: BattleEvent) -> String:
	var n := e.get_int(&"levels")
	if n <= 0:
		return UiText.pick({"zh": "称了你的包：没超重，不加护甲", "en": "Weighed your pack: not overloaded, no extra armor"})
	return UiText.pick({"zh": "称了你的包：超重 %d 档，护甲 +%d", "en": "Weighed your pack: %d overload step(s), armor +%d"}) % [n, e.get_int(&"armor")]


## 战前敌情一句（[param base_armor] = 不算称包的开战护甲，整点）
static func intel(base_armor: int, load_level: int) -> String:
	var n := levels(load_level)
	if n <= 0:
		return UiText.pick({"zh": "开战称你的包：现在没超重，不加护甲（护甲 %d）", "en": "Weighs your pack at the start: not overloaded now, no extra armor (armor %d)"}) % base_armor
	return UiText.pick({"zh": "开战称你的包：现在超重 %d 档，它多 %d 护甲（护甲 %d → %d）；放下东西再打就少", "en": "Weighs your pack at the start: %d overload step(s) now, +%d armor (armor %d → %d); drop things first to lower it"}) % [n, bonus(load_level), base_armor, base_armor + bonus(load_level)]

## 效果的统一写法（作者 12-24）：对象 + 动作 + 名字，数写在最后 ——「自身获得【回春】×1」「对手失去流血×2」。
## 所有生成句都从这里取；数在句尾，[EffectRows] 就能把它拆到右列。
class_name EffectSays
extends RefCounted

const WHO := {CombatEffect.Target.SELF: "self", CombatEffect.Target.OPPONENT: "opp", CombatEffect.Target.BOTH: "both"}


static func gain(target: int, what: String) -> String:
	return UiText.t("says.gain_" + String(WHO[target])) % what


static func lose(target: int, what: String) -> String:
	return UiText.t("says.lose_" + String(WHO[target])) % what


static func restore(target: int, what: String) -> String:
	return UiText.t("says.restore_" + String(WHO[target])) % what


## 「【加速】×3」：状态和轴都写层数；元素状态靠颜色认，不加书名号（175 补 5.4）
static func stacks(name: String, n: int, bare: bool = false) -> String:
	return "%s%s×%d" % [named(name, bare), "" if UiText.lang == "zh" else " ", n]


static func named(name: String, bare: bool = false) -> String:
	return name if bare or UiText.lang != "zh" else "【%s】" % name


static func axis(axis_key: StringName, n: int) -> String:
	return stacks(StatAxes.name_of(axis_key, n), absi(n))


static func status(buff: BuffDef, n: int, name: String = "") -> String:
	return stacks(name if name != "" else Names.of(buff), maxi(1, n), is_bare(buff))


static func is_bare(buff: BuffDef) -> bool:
	return buff != null and Glossary.ELEMENT_STYLES.has(buff.element)


## 「护甲 5」
static func amount(name: String, v: float) -> String:
	return "%s %s" % [name, TextTemplate.num(v)]

## 赐福效果（作者 2026-11-30）：信仰道具上**必须奉着这位神才有**的那一层（属性修饰与规则），和道具本身的战斗定义同一套词汇。
## 道具的基础层（自己的属性、规则、邻接、套装、生长）不信这位神也照常生效，见 [method FaithState.keeps_base_layer]。
## 以前按信力阶（Lv.n）/ 按信力份数生效的写法随信仰改版删掉了：现在只看这件道具的神是不是此刻的有效信仰（[BattleCompiler.compile] 第 4b 步）。
class_name FaithBonus
extends Resource

## 施加给这件道具的属性修饰
@export var mods: Array[StatModifier] = []
## 多出来的规则
@export var rules: Array[AbilityRule] = []
## 给界面的补充一句，接在按字段拼的主句后面（104 第十节：不再和主句各写一遍数）；是 [TextTemplate] 模板
@export var note: String = ""
## 221 F5：别的语言的补充一句（{"en": …}）
@export var notes: Dictionary = {}


## 生效条件的一句：「信奉时」
func gate_text() -> String:
	return UiText.t("bonus.gate_active")


## 给界面的一整句（104 第十节）：生效条件 + 属性修饰 + 规则 + 作者补充。数只来自字段
func describe() -> String:
	return gate_text() + UiText.t("tip.colon") + effect_text()


## 193：只要效果那半句（属性修饰 + 规则 + 作者补充），不带生效条件 —— 信仰窗列赐福道具时用
func effect_text() -> String:
	var bits: Array[String] = []
	if not mods.is_empty():
		bits.append(Glossary.mods_text(mods))
	for r in rules:
		if r is AbilityRule:
			bits.append(Glossary.rule_text(r))
	if note != "":
		bits.append(TextTemplate.render(Names.pick(notes, note), TextParams.of(self)))
	return UiText.t("repair.sep").join(bits) if not bits.is_empty() else UiText.t("tip.none_paren")

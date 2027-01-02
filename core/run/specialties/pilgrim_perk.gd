## FACTION-02 巡礼在神坛上多出来的那一次赐福（[code]core/run/specialties/pantheon.gd[/code]）。
## 不写在信仰数据里，由专精塞进 [method AltarModule.actions]
class_name PilgrimPerk
extends FaithPerk

const Rules := "res://core/run/specialties/pantheon.gd"

## 能给哪几件：编号（字符串）→ 名字
var _options: Dictionary = {}


func offer(items: Array[ItemInstance]) -> void:
	_options.clear()
	for it in items:
		_options[StringName(str(it.uid))] = Names.of(it.def)


func altar_label() -> String:
	return UiText.t("spec.pilgrim")


func altar_options() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_options.keys())
	return out


func altar_option_label(option: StringName) -> String:
	return String(_options.get(option, ""))


func altar_available(_run: RunState, _node: MapNode) -> String:
	return UiText.t("perk.bless_none") if _options.is_empty() else ""


func altar_apply(run: RunState, _node: MapNode, option: StringName = &"") -> String:
	return (load(Rules) as GDScript).bless(SpecialtyModule.slot_of(run, &"pantheon"), int(String(option)))


## 不占这座神坛的机会
func altar_spends() -> bool:
	return false


func _summary() -> String:
	return UiText.t("spec.pilgrim_tip")

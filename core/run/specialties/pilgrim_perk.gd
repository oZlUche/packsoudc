## FACTION-02 巡礼在神坛上的两个操作（[code]core/run/specialties/pantheon.gd[/code]）：把这次赐福留到后面 / 领下留着的那一次。
## 不写在信仰数据里，由专精塞进 [method AltarModule.actions]
class_name PilgrimPerk
extends FaithPerk

const Rules := "res://core/run/specialties/pantheon.gd"
const KEEP := &"keep"
const CLAIM := &"claim"

var mode: StringName = KEEP
## 能留给哪几件：编号（字符串）→ 名字
var _options: Dictionary = {}


func _init(p_mode: StringName = KEEP) -> void:
	mode = p_mode


func offer(_run: RunState, items: Array[ItemInstance]) -> void:
	_options.clear()
	for it in items:
		_options[StringName(str(it.uid))] = Names.of(it.def)


func altar_label() -> String:
	return UiText.t("spec.pilgrim_keep" if mode == KEEP else "spec.pilgrim_claim")


func altar_options() -> Array[StringName]:
	var out: Array[StringName] = []
	if mode == KEEP:
		out.assign(_options.keys())
	return out


func altar_option_label(option: StringName) -> String:
	return String(_options.get(option, ""))


func altar_available(run: RunState, _node: MapNode) -> String:
	var rules: GDScript = load(Rules)
	if mode == CLAIM:
		return rules.claim_why(SpecialtyModule.of(run))
	if AltarModule.of(run).aided_by_other(rules.BOOK):
		return UiText.t("altar.aided")
	if _options.is_empty():
		return UiText.t("perk.bless_none")
	return "" if rules.has_next(run, run.travel.current_id) else UiText.t("spec.pilgrim_last")


func altar_apply(run: RunState, _node: MapNode, option: StringName = &"") -> String:
	var rules: GDScript = load(Rules)
	var m := SpecialtyModule.of(run)
	return rules.claim(m) if mode == CLAIM else rules.keep(m, int(String(option)))


## 领的时候不占这座神坛的机会
func altar_spends() -> bool:
	return mode == KEEP


func _summary() -> String:
	return UiText.t("spec.pilgrim_keep_tip" if mode == KEEP else "spec.pilgrim_claim_tip")

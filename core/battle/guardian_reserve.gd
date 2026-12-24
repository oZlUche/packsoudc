class_name GuardianReserve
extends RefCounted

## Q115：核心守卫预留护甲的参数、显示与编译接线。
## 内容只记录已按最终装备核实的整点护甲、预留整点与到期秒数；战斗内再由固定点资源兑现。
const CONTENT_KEY := "guardian_reserve"
const ARMOR_KEY := "armor"
const RESERVED_KEY := "reserved"
const DUE_KEY := "due"
const RESERVE_PERCENT := 25
const DEFAULT_DUE_SEC := 6
const DELAYED_DUE_SEC := 10
const OPEN_REASON := &"guardian_reserve_open"
const SETTLE_REASON := &"guardian_reserve"


static func _plan(content: Dictionary) -> Dictionary:
	var raw: Variant = content.get(CONTENT_KEY, null)
	if raw is Dictionary:
		return raw as Dictionary
	return {}


static func _int_value(value: Variant, fallback: int) -> int:
	if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
		return fallback
	var number: float = float(value)
	if not is_finite(number) or number != floorf(number):
		return fallback
	return int(number)


static func has_plan(content: Dictionary) -> bool:
	var plan: Dictionary = _plan(content)
	if plan.is_empty():
		return false
	return plan.has(ARMOR_KEY) or plan.has(RESERVED_KEY)


static func armor_points(content: Dictionary) -> int:
	return maxi(0, _int_value(_plan(content).get(ARMOR_KEY, 0), 0))


static func reserved_points(content: Dictionary) -> int:
	return maxi(0, _int_value(_plan(content).get(RESERVED_KEY, 0), 0))


static func due_sec(content: Dictionary) -> int:
	var raw: int = _int_value(_plan(content).get(DUE_KEY, DEFAULT_DUE_SEC), DEFAULT_DUE_SEC)
	return DELAYED_DUE_SEC if raw == DELAYED_DUE_SEC else DEFAULT_DUE_SEC


@warning_ignore("integer_division")
static func _whole_points(fixed: int) -> int:
	if fixed <= 0:
		return 0
	@warning_ignore("integer_division")
	return fixed / StatMath.ONE


static func opening_armor_points(spec: CombatantSpec) -> int:
	if spec == null:
		return 0
	var runtime: CombatantRuntime = CombatantRuntime.from_spec(spec, 1)
	var resource_key: StringName = BattleStats.resource_of_max(BattleStats.MAX_ARMOR)
	if resource_key == &"" or not runtime.resources.has(resource_key):
		return 0
	return _whole_points(runtime.resources.maximum(resource_key))


@warning_ignore("integer_division")
static func reserve_points_for(armor_points_: int) -> int:
	if armor_points_ <= 0:
		return 0
	@warning_ignore("integer_division")
	return armor_points_ * RESERVE_PERCENT / 100


static func attach_plan(content: Dictionary, armor_points_: int, due_sec_: int = DEFAULT_DUE_SEC) -> Dictionary:
	var reserved: int = reserve_points_for(armor_points_)
	if armor_points_ <= 0 or reserved <= 0:
		return content
	var due: int = DELAYED_DUE_SEC if due_sec_ == DELAYED_DUE_SEC else DEFAULT_DUE_SEC
	var plan: Dictionary = {
		ARMOR_KEY: armor_points_,
		RESERVED_KEY: reserved,
		DUE_KEY: due,
	}
	content[CONTENT_KEY] = plan
	return content


static func configure_spec(spec: CombatantSpec, content: Dictionary) -> void:
	if String(content.get("enemy", "")) != "core_guardian":
		return
	if spec == null or not has_plan(content):
		return
	var armor: int = opening_armor_points(spec)
	var reserved: int = reserve_points_for(armor)
	if reserved <= 0:
		return
	var exact: bool = armor_points(content) == armor and reserved_points(content) == reserved
	spec.guardian_reserve = reserved * StatMath.ONE
	spec.guardian_reserve_due = (due_sec(content) if exact else DEFAULT_DUE_SEC) * StatMath.ONE


static func matches_spec(content: Dictionary, spec: CombatantSpec) -> bool:
	if spec == null or not has_plan(content):
		return false
	var armor: int = opening_armor_points(spec)
	var reserved: int = reserve_points_for(armor)
	return reserved > 0 and armor_points(content) == armor and reserved_points(content) == reserved


static func restore_plan(content: Dictionary, spec: CombatantSpec, due_sec_: int) -> bool:
	if spec == null or not has_plan(content):
		return false
	var armor: int = opening_armor_points(spec)
	var reserved: int = reserve_points_for(armor)
	if reserved <= 0:
		return false
	attach_plan(content, armor, due_sec_)
	return true


static func display_text(spec: CombatantSpec, content: Dictionary) -> String:
	if spec == null or not has_plan(content):
		return ""
	var armor: int = opening_armor_points(spec)
	var reserved: int = reserve_points_for(armor)
	if armor <= 0 or reserved <= 0:
		return ""
	var opening: int = armor - reserved
	var due: int = due_sec(content)
	return UiText.pick({
		"zh": "护甲 %d：开场 %d，预留 %d 于第 %d 秒补回（不超过当时上限）",
		"en": "Armor %d: opens at %d; %d reserved returns at second %d (capped by then-current maximum)",
	}) % [armor, opening, reserved, due]


static func marker_text(content: Dictionary, used: bool) -> String:
	if not has_plan(content):
		return ""
	var armor: int = armor_points(content)
	var reserved: int = reserved_points(content)
	var due: int = due_sec(content)
	if used:
		return UiText.pick({
			"zh": "已卸扣：护甲 %d，预留 %d，第 %d 秒补回",
			"en": "Unlatched: armor %d, %d reserved, returns at second %d",
		}) % [armor, reserved, due]
	return UiText.pick({
		"zh": "卸扣点：护甲 %d，预留 %d，第 %d 秒补回；可推迟到第 10 秒",
		"en": "Rack: armor %d, %d reserved, returns at second %d; may delay to second 10",
	}) % [armor, reserved, due]

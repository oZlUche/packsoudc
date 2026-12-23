## 隐藏区里那张五格小图：入口、岔口、上下两边、出口。停摆夹层和老班房共用，规则由调用方给
class_name HideoutMap
extends Control

const SIZE := Vector2(780, 220)
const KEY_SIZE := Vector2(120, 48)
const SPOTS: Array[Vector2] = [Vector2(80, 110), Vector2(246, 110), Vector2(462, 48), Vector2(462, 172), Vector2(690, 110)]

var _links: Dictionary = {}     # 格 → 相邻的几格
var _locked: Callable     # func(slot) -> bool


## [param names] 每格的 {"zh", "en"}；[param at] 人在哪一格；[param locked] / [param can_walk]：func(slot) -> bool；[param walk]：func(slot)
static func make(names: Array, links: Dictionary, at: int, locked: Callable, can_walk: Callable, walk: Callable) -> HideoutMap:
	var m := HideoutMap.new()
	m.name = "Hideout"
	m._links = links
	m._locked = locked
	m.custom_minimum_size = SIZE
	m.size_flags_horizontal = Control.SIZE_SHRINK_CENTER     # 下面的东西更宽时小图留在正中
	for slot in SPOTS.size():
		var text := UiText.pick(names[slot])
		if locked.call(slot):
			text += UiText.pick({"zh": " · 锁", "en": " · Locked"})
		m.add_child(_spot(slot, text, slot == at, can_walk.call(slot), walk))
	return m


static func _spot(slot: int, text: String, here: bool, open: bool, walk: Callable) -> Button:
	var b := UiTheme.make_button(text, func() -> void: walk.call(slot), UiPalette.Tier.SECONDARY, 15)
	b.name = "Spot%d" % slot
	b.custom_minimum_size = KEY_SIZE
	b.size = b.get_combined_minimum_size()
	b.resized.connect(func() -> void: b.position = SPOTS[slot] - b.size * 0.5)     # 字号跟着界面缩放：按实际大小居中
	b.position = SPOTS[slot] - b.size * 0.5
	b.disabled = not here and not open
	if here:
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE     # 人就站在这儿：外面一圈，点了没事
		b.focus_mode = Control.FOCUS_NONE
		b.draw.connect(func() -> void: b.draw_rect(Rect2(Vector2.ZERO, b.size).grow(5.0), UiPalette.STAMINA, false, 4.0))
	return b


func _draw() -> void:
	for a: int in _links:
		for b: int in _links[a]:
			if a < b:
				var shut: bool = _locked.call(a) or _locked.call(b)
				draw_line(SPOTS[a], SPOTS[b], Color(UiPalette.DIM.darkened(0.4), 0.3 if shut else 0.9), 4.0, true)

## QA-Faithless-Scout（acceptance.md#star-window-pick 方案 A）：战前屏「狩猎 · 分标」主目标与副目标的签（只核已有的选择位）。
## 已选深底浅字；悬停只换边线；键盘焦点是独立外框，聚焦另一枚不改选、不作废确认；重建后焦点回到原签；定了以后副目标签灰着、已选仍实心
extends RefCounted

const H := preload("res://tests/run/test_p07_hunt_run.gd")


static func _ons(w: Control, pattern: String) -> Array:
	var out := []
	for b in w.find_children(pattern, "Button", true, false):
		if PickKey.is_on(b):
			out.append(String(b.name))
	return out


static func _key(w: Control, key_name: String) -> Button:
	return w.find_child(key_name, true, false) as Button


## 一枚签的样子：[已选底色, 字色, 悬停底色, 悬停线色, 禁用底色（已选才看）, 焦点框不填底, 焦点框外扩]
static func _look(k: Button) -> Array:
	var n := k.get_theme_stylebox("normal") as StyleBoxFlat
	var h := k.get_theme_stylebox("hover") as StyleBoxFlat
	var f := k.get_theme_stylebox("focus") as StyleBoxFlat
	var d := k.get_theme_stylebox("disabled") as StyleBoxFlat
	return [n.bg_color if n != null else Color.BLACK, k.get_theme_color("font_color"),
		h.bg_color if h != null else Color.BLACK, h.border_color if h != null else Color.BLACK,
		d.bg_color if d != null and PickKey.is_on(k) else Color.TRANSPARENT,
		f != null and not f.draw_center, f.expand_margin_left if f != null else -1.0]


static func frame_hunt_pick_style(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout · 狩猎分标：主、副目标已选深底浅字，悬停只换线，焦点外框，聚焦不改选，定了仍实心，取消规则不变")
	var was := UiText.lang
	UiText.lang = "zh"
	var w := P07HuntRunPick.new(null, CombatantRuntime.from_spec(H._foe(100.0, 20.0, true), 1))
	root.add_child(w)
	var sent := [0]
	var gone := [0]
	w.submitted.connect(func(_x: String) -> void: sent[0] += 1)
	w.cancelled.connect(func() -> void: gone[0] += 1)
	var solid := [LevelPickPanel.KEY_HOVER, UiTheme.PAPER, LevelPickPanel.KEY_HOVER, UiTheme.INK, LevelPickPanel.KEY_HOVER, true, PickKey.RING_GAP]
	var plain := [UiTheme.PAPER, UiTheme.INK_SOFT, UiTheme.PAPER, LevelPickPanel.KEY_HOVER, Color.TRANSPARENT, true, PickKey.RING_GAP]
	var second0 := String(w.current["second"])
	t.eq([_ons(w, "HuntMain_*"), _ons(w, "HuntSecond_*")], [["HuntMain_armor"], ["HuntSecond_" + second0]], "开窗：主目标护甲、副目标默认那枚各自唯一实心")
	t.eq(_look(_key(w, "HuntMain_armor")), solid, "已选：深底浅字，悬停仍实心只换线，焦点框另画在外")
	t.eq(_look(_key(w, "HuntMain_regen")), plain, "没选：纸底浅墨，悬停只把线换深、不填底")
	_key(w, "HuntMain_regen").grab_focus()
	t.eq([w.current["main"], _ons(w, "HuntMain_*"), gone[0], root.gui_get_focus_owner() == _key(w, "HuntMain_regen")], ["armor", ["HuntMain_armor"], 0, true],
		"聚焦另一枚主目标：已选不变、只有护甲实心、没作废什么")
	var others: Array = (w.current["options"] as Array).filter(func(m) -> bool: return String(m) != second0)
	var other := String(others[0])
	_key(w, "HuntSecond_" + other).grab_focus()
	_key(w, "HuntSecond_" + other).pressed.emit()
	t.eq([String(w.current["second"]), _ons(w, "HuntSecond_*"), sent[0]], [other, ["HuntSecond_" + other], 0], "按下另一枚副目标：它成已选、原来那枚回纸底，没提交")
	var owner := root.gui_get_focus_owner()
	t.eq(owner.name if owner != null else &"", StringName("HuntSecond_" + other), "重建后焦点回到那枚新签")
	w.confirm()
	t.eq([sent[0], w.chosen, _ons(w, "HuntSecond_*"), _key(w, "HuntSecond_" + other).disabled], [1, other, ["HuntSecond_" + other], true], "确认：只发一次，副目标签灰着，定下的那枚仍唯一实心")
	t.eq(_look(_key(w, "HuntSecond_" + other)), solid, "定下后那枚的禁用样子也是深底浅字")
	(w.find_child("HuntCancel", true, false) as Button).pressed.emit()
	t.eq([gone[0], w.chosen, _ons(w, "HuntSecond_*"), _key(w, "HuntSecond_" + other).disabled], [1, "", ["HuntSecond_" + other], false], "取消：撤一次，签恢复可按，仍是那枚")
	w.free()
	UiText.lang = was

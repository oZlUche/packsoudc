## QA-Faithless-Scout（acceptance.md#star-window-pick 方案 A）：战前屏「日神 · 借明」选武器的签。
## 已选深底浅字；悬停只换边线；键盘焦点是独立外框，聚焦另一件不改已选、不提交；重建后焦点回到原签；
## 定了以后签都灰着，已选那枚仍实心；取消后再换的规则不变；同名的仍带所在格；失效项不实心
extends RefCounted


static func _data() -> Dictionary:
	return {"why": "", "basic": 1.5, "rows": [
		{"uid": 21, "name": "Shortsword", "label": "Shortsword (row 1, col 1)", "why": ""},
		{"uid": 22, "name": "Shortsword", "label": "Shortsword (row 1, col 3)", "why": ""},
		{"uid": 23, "name": "Buckler", "label": "Buckler", "why": "receiver_gone"}]}


static func _key(w: Control, uid: int) -> Button:
	return w.find_child("SunWeapon_%d" % uid, true, false) as Button


static func _ons(w: Control) -> Array:
	var out := []
	for uid in [21, 22, 23]:
		if PickKey.is_on(_key(w, uid)):
			out.append(uid)
	return out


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


static func frame_sun_pick_style(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout · 借明选武器：已选深底浅字，悬停只换线，焦点外框，聚焦不改选，定了仍实心，取消规则不变，失效项不实心")
	var w := P07SunRunPick.new(_data())
	root.add_child(w)
	var sent := [0]
	var undone := [0]
	w.submitted.connect(func(_u: int) -> void: sent[0] += 1)
	w.cancelled.connect(func() -> void: undone[0] += 1)
	var solid := [LevelPickPanel.KEY_HOVER, UiTheme.PAPER, LevelPickPanel.KEY_HOVER, UiTheme.INK, LevelPickPanel.KEY_HOVER, true, PickKey.RING_GAP]
	var plain := [UiTheme.PAPER, UiTheme.INK_SOFT, UiTheme.PAPER, LevelPickPanel.KEY_HOVER, Color.TRANSPARENT, true, PickKey.RING_GAP]
	t.eq([w.current, _ons(w)], [21, [21]], "开窗：第一件能选的是已选，只有它实心")
	t.eq(_look(_key(w, 21)), solid, "已选：深底浅字，悬停仍实心只换线，锁定（禁用）也实心，焦点框另画在外")
	t.eq(_look(_key(w, 22)), plain, "没选：纸底浅墨，悬停只把线换深、不填底")
	t.eq([_key(w, 21).text, _key(w, 22).text], ["Shortsword (row 1, col 1)", "Shortsword (row 1, col 3)"], "同名两把仍带所在格")
	t.eq([_key(w, 23).disabled, PickKey.is_on(_key(w, 23))], [true, false], "不能选的那件：灰着，不实心")
	_key(w, 22).grab_focus()
	t.eq([w.current, _ons(w), sent[0], root.gui_get_focus_owner() == _key(w, 22)], [21, [21], 0, true], "聚焦另一把：已选不变、只有甲实心、没提交")
	_key(w, 22).pressed.emit()
	t.eq([w.current, _ons(w), sent[0]], [22, [22], 0], "按下乙：乙成已选、甲回纸底，仍没提交")
	var owner := root.gui_get_focus_owner()
	t.eq(owner.name if owner != null else &"", &"SunWeapon_22", "重建后焦点回到乙那枚新签")
	w.confirm()
	t.eq([sent[0], w.chosen, _ons(w), _key(w, 21).disabled, _key(w, 22).disabled], [1, 22, [22], true, true], "确认：只发一次，签都灰着，定下的乙仍唯一实心")
	t.eq(_look(_key(w, 22)), solid, "定下后乙的禁用样子也是深底浅字")
	(w.find_child("SunCancel", true, false) as Button).pressed.emit()
	t.eq([undone[0], w.chosen, _ons(w), _key(w, 21).disabled], [1, 0, [22], false], "取消：撤一次，签恢复可按，乙仍是正在看的那件")
	w.select(23)
	t.eq([_ons(w), (w.find_child("SunConfirm", true, false) as Button).disabled], [[], true], "看的是失效项：没有签实心，确认灰着")
	w.free()

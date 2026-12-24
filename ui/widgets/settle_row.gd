## SETTLE-01 结算页账单旁边那一排小图标：这一趟有什么，才有哪一颗。点一颗在下面展开，再点收起，同时只开一样。
## 不另弹窗；图标是墨线画的（[SettleMark]），停上去写名字
class_name SettleRow
extends VBoxContainer

const KEY := 44.0

var keys: Dictionary = {}
## 图标 → 展开的那块（只做一件事、不展开的没有）
var panels: Dictionary = {}
var opened: StringName = &""
var _flow: HFlowContainer = null
var _on_open: Dictionary = {}


func _init() -> void:
	name = "Side"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 12)
	_flow = HFlowContainer.new()
	_flow.name = "SettleKeys"
	_flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_flow)


## 加一颗，点开是 [param panel]；[param first] 在头一次点开时叫一次（要读盘的放在这里）
func add(id: StringName, tip: String, panel: Control, first: Callable = Callable()) -> Button:
	var b := _key(id, tip)
	b.toggle_mode = true
	b.pressed.connect(func() -> void: show_panel(&"" if opened == id else id))
	panels[id] = panel
	panel.visible = false
	if first.is_valid():
		_on_open[id] = first
	add_child(panel)
	return b


## 加一颗，点了只做 [param act]
func add_act(id: StringName, tip: String, act: Callable) -> Button:
	var b := _key(id, tip)
	b.pressed.connect(act)
	return b


func _key(id: StringName, tip: String) -> Button:
	var b := UiTheme.make_stone_button("", func() -> void: pass, false, Vector2.ONE * KEY)
	b.name = "Key_" + String(id)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_ALL
	var mark := SettleMark.new()
	mark.id = id
	b.add_child(mark)
	mark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	keys[id] = b
	_flow.add_child(b)
	return b


## 展开这一样，别的收起；空 = 全收起
func show_panel(id: StringName) -> void:
	opened = id if panels.has(id) else &""
	for k: StringName in panels:
		(panels[k] as Control).visible = k == opened
		(keys[k] as Button).set_pressed_no_signal(k == opened)
		(keys[k].get_child(0) as SettleMark).lit = k == opened
	if _on_open.has(opened):
		var first: Callable = _on_open[opened]
		_on_open.erase(opened)
		first.call()


## 按先后，头一颗有的自动展开；都没有就不展开
func open_first(ids: Array[StringName]) -> void:
	for id in ids:
		if panels.has(id):
			show_panel(id)
			return


class SettleMark extends Control:
	const DARK := Color("2e2219")
	const LIT := Color("ffd34d")     # 点开的那颗键是深底
	const W := 2.4
	var _ink := DARK

	var id: StringName = &""
	var lit := false:
		set(v):
			lit = v
			queue_redraw()

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## 画在 24 × 24 的格子里，再放大到键心
	func _draw() -> void:
		_ink = LIT if lit else DARK
		var k := minf(size.x, size.y) * 0.6 / 24.0
		draw_set_transform(size * 0.5 - Vector2.ONE * 12.0 * k, 0.0, Vector2.ONE * k)
		match id:
			&"insight":     # 眼睛
				_arc(Vector2(12, 19), 12.0, -PI * 0.85, -PI * 0.15)
				_arc(Vector2(12, 5), 12.0, PI * 0.15, PI * 0.85)
				draw_circle(Vector2(12, 12), 3.2, _ink)
			&"feats":     # 奖章
				_line([8, 2, 12, 10, 16, 2])
				_arc(Vector2(12, 16), 6.0, 0.0, TAU)
				draw_circle(Vector2(12, 16), 2.2, _ink)
			&"later":     # 沙漏
				_line([5, 2, 19, 2])
				_line([5, 22, 19, 22])
				_line([7, 2, 7, 6, 17, 18, 17, 22])
				_line([17, 2, 17, 6, 7, 18, 7, 22])
			&"loss":     # 断剑
				_line([4, 20, 13, 11, 11, 8, 14, 7])
				_line([5, 14, 10, 19])
				_line([16, 9, 21, 3])
			&"items":     # 清单
				for y: float in [5.0, 12.0, 19.0]:
					draw_circle(Vector2(4, y), 1.8, _ink)
					_line([9, y, 22, y])
			&"trophy":     # 一对角
				_line([12, 21, 12, 15, 6, 11, 3, 3])
				_line([12, 15, 18, 11, 21, 3])
				_line([6, 11, 9, 4])
				_line([18, 11, 15, 4])
			&"mark":     # 盾上一道勾
				_line([12, 2, 20, 5, 20, 12, 12, 22, 4, 12, 4, 5, 12, 2])
				_line([8, 11, 11, 14, 16, 8])
			&"closing":     # 画框
				draw_rect(Rect2(3, 5, 18, 15), _ink, false, W)
				_line([6, 17, 11, 11, 14, 14, 16, 12, 18, 17])
			&"statue":     # 底座上的胸像
				_arc(Vector2(12, 6), 3.6, 0.0, TAU)
				_line([5, 17, 7, 12, 17, 12, 19, 17])
				draw_rect(Rect2(4, 18, 16, 4), _ink)
			&"reward":     # 礼包
				draw_rect(Rect2(3, 9, 18, 12), _ink, false, W)
				_line([12, 9, 12, 21])
				_line([12, 9, 7, 3, 5, 6, 12, 9, 17, 3, 19, 6, 12, 9])
			&"copy":     # 两张纸
				draw_rect(Rect2(3, 7, 12, 14), _ink, false, W)
				_line([8, 4, 8, 3, 21, 3, 21, 17, 18, 17])

	func _line(xy: Array) -> void:
		var pts := PackedVector2Array()
		for i in range(0, xy.size(), 2):
			pts.append(Vector2(xy[i], xy[i + 1]))
		draw_polyline(pts, _ink, W, true)

	func _arc(c: Vector2, r: float, from: float, to: float) -> void:
		draw_arc(c, r, from, to, 32, _ink, W, true)

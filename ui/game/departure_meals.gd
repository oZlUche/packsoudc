## 出征时浏览食堂菜单或从食材仓库自由搭配。盘面只读出征计划。
extends Control

const GOLD := "f3ce89"
const LIGHT := "fff5df"
const CENTER := Vector2(626, 317)
const RED := "873a26"
var picker
var host
var cn: Canteen
var browsing := false
var editing := false
var message := ""
var scroll := ScrollContainer.new()
var rows := VBoxContainer.new()
var action: Button
var stock := {}
var cells: Array = []
var missing: Array = []
var icons := {}

const TriggerBadge := preload("res://ui/widgets/trigger_badge.gd")
var start_badge: RichTextLabel
const EFFECT_HEIGHT := 82
const VISIBLE_EFFECTS := 3
var effects := ScrollContainer.new()
var effect_list := Control.new()
var effect_lines: Array[String] = []


func bind_picker(parent):
	picker = parent
	host = picker.screen
	size = Vector2(1534, 565)
	clip_contents = true
	scroll.position = Vector2(2, 85)
	scroll.size = Vector2(336, 477)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	effects.name = "MealEffects"
	effects.position = Vector2(909, 185)
	effects.size = Vector2(578, EFFECT_HEIGHT * VISIBLE_EFFECTS)
	effects.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(effects)
	effect_list.mouse_filter = MOUSE_FILTER_IGNORE
	effect_list.size_flags_horizontal = SIZE_EXPAND_FILL
	effect_list.draw.connect(_draw_effects)
	effect_list.resized.connect(effect_list.queue_redraw)
	effects.add_child(effect_list)
	rows.add_theme_constant_override("separation", 0)
	rows.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(rows)
	action = picker._button(self, "", _action)
	action.position = Vector2(12, 12)
	action.size = Vector2(313, 65)
	action.draw.connect(_draw_action)


func tr_pair(zh, en):
	return picker.tr_text(zh, en)


func refresh():
	cn = host.flow.meta.canteen
	message = ""
	var state = host.meal_state()
	var locked = state == Canteen.PLAN_EATEN
	if locked:
		browsing = false
	if state not in [Canteen.PLAN_FREE, Canteen.PLAN_EMPTY]:
		editing = false
	cells = host._meal.get("cells", [])
	if state in [Canteen.PLAN_EATEN, Canteen.PLAN_UNCONFIRMED, &"confirmed"]:
		cells = Canteen.layout_of(cn.pot)
	missing = []
	UiTheme.clear_children(rows)
	stock.clear()
	for it in cn.store.items():
		if Canteen.is_ingredient(it.def) and not it.is_locked_by_player():
			stock[it.def.id] = stock.get(it.def.id, 0) + 1
	if editing:
		for c in cells:
			var id := StringName(c.id)
			stock[id] = maxi(0, stock.get(id, 0) - 1)
	action.visible = not locked
	action.accessibility_name = _action_name()
	action.queue_redraw()
	var next_lines: Array[String] = []
	var prefix := "[%s] " % UiText.t("trig.battle_start")
	for line in Canteen.final_lines(host.character(), host.meal_effect()):
		if line.begins_with(prefix):
			for gain in line.trim_prefix(prefix).split(UiText.t("tip.list_sep"), false):
				next_lines.append(prefix + gain)
		else:
			next_lines.append(line)
	if next_lines != effect_lines:
		effect_lines = next_lines
		UiTheme.clear_children(effect_list)
		start_badge = null
		for i in effect_lines.size():
			if effect_lines[i].begins_with(prefix):
				start_badge = TriggerBadge.new(UiText.t("trig.battle_start"), picker.BOLD, 21)
				start_badge.position = Vector2(18, EFFECT_HEIGHT * i + (EFFECT_HEIGHT - 5 - start_badge.size.y) / 2)
				effect_list.add_child(start_badge)
		effect_list.custom_minimum_size.y = EFFECT_HEIGHT * effect_lines.size()
		effects.scroll_vertical = 0
		effect_list.queue_redraw()
	effects.visible = not effect_lines.is_empty()
	if browsing:
		for id in stock:
			var def = host.flow.items.get_def(id)
			var b = _row(Names.of(def), id, "× %d" % stock[id], false, _add.bind(id))
			b.disabled = stock[id] == 0
			b.name = "Add_" + str(id)
	elif not locked:
		for i in cn.menus.size():
			var menu = cn.menus[i]
			var cov = cn.coverage(menu.cells)
			var active = state in [Canteen.PLAN_MENU, Canteen.PLAN_MENU_SHORT] and host.meal_title() == menu.name
			var note = ""
			if not cov.gaps.is_empty():
				note = UiText.t("canteen.gaps") % cov.gaps.size() if cov.foods else tr_pair("无可用食材", "No ingredients")
				if active:
					missing = cov.gaps
			var id = menu.cells[0].id if not menu.cells.is_empty() else ""
			_row(menu.name, id, note, active, _choose.bind(i)).name = "Recipe%d" % i
	for child in picker.get_children():
		child.queue_redraw()
	queue_redraw()


func _row(title, id, note, active, callback):
	var b = picker._button(rows, title, callback)
	b.custom_minimum_size.y = 79
	b.draw.connect(func():
		if active or b.is_hovered() or b.has_focus():
			b.draw_rect(Rect2(Vector2.ZERO, b.size), Color(RED if active else "46533d"))
		if active:
			b.draw_rect(Rect2(0, 0, 5, 79), Color(GOLD))
		b.draw_rect(Rect2(14, 78, b.size.x-28, 1), Color("cda76d44"))
		_icon(b, id, Vector2(46, 39), Vector2(59, 64), 0, b.disabled)
		var below = not browsing and note != ""
		picker._text(b, title, 91, 25 if below else 39, 24, GOLD if active else LIGHT, b.size.x-(161 if browsing else 102))
		if below:
			picker._text(b, note, 91, 57, 18, "f0b489", 215)
		elif browsing:
			picker._text(b, note, b.size.x-67, 39, 21, GOLD, 60, true)
	)
	return b


func _action_name():
	return tr_pair("返回配方", "Recipes") if browsing else tr_pair("自由搭配", "Choose ingredients")


func _draw_action():
	action.draw_rect(Rect2(Vector2.ZERO, action.size), Color(RED if browsing or editing else "394937"))
	action.draw_rect(Rect2(Vector2.ONE, action.size-Vector2.ONE*2), Color(GOLD if action.is_hovered() else "aa8755"), false, 1.5)
	picker._text(action, ("‹  " if browsing else "＋  ") + _action_name(), 0, 32, 25, GOLD, 313, true)


func _action():
	browsing = not browsing
	scroll.scroll_vertical = 0
	refresh()


func _choose(i):
	editing = false
	host.choose_menu(i)


func _add(id):
	if not browsing or stock.get(id, 0) <= 0:
		return
	var draft := GridInventory.new(cn.pot.size)
	if editing:
		for i in cells.size():
			var c = cells[i]
			var item := ItemInstance.create_preview(host.flow.items.get_def(c.id), c.rot, i + 1)
			if not draft.place(item, Vector2i(c.x, c.y), c.rot):
				return
	var fit := draft.find_first_fit(host.flow.items.get_def(id))
	if not fit.found:
		message = tr_pair("锅里放不下了", "No room in the pot")
		queue_redraw()
		return
	var next: Array = cells.duplicate(true) if editing else []
	next.append({"id": str(id), "x": fit.origin.x, "y": fit.origin.y, "rot": fit.rotation})
	_apply(next)


func _apply(next):
	var previous := editing
	editing = true
	if not host.plan_ingredients(next):
		editing = previous
		message = tr_pair("食材无法放入，请检查食堂的锅和仓库", "Check the pot and pantry")
		queue_redraw()


func _pitch() -> float:
	return 348.0 / maxi(cn.pot.size.x, cn.pot.size.y)


func _corner() -> Vector2:
	return CENTER - Vector2(cn.pot.size)*_pitch()*0.5


func _gui_input(event):
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		return
	if host.meal_unconfirmed() and Rect2(1260, 16, 230, 60).has_point(event.position):
		host.confirm_meal()
		accept_event()
		return
	if not editing or not browsing:
		return
	var at := Vector2i(((event.position - _corner()) / _pitch()).floor())
	for i in cells.size():
		var c = cells[i]
		var def = host.flow.items.get_def(c.id)
		if at - Vector2i(c.x, c.y) in def.cells_rotated(c.rot):
			var next = cells.duplicate(true)
			next.remove_at(i)
			_apply(next)
			accept_event()
			return


func _icon(node, id, center, bounds, rot = 0, faded = false):
	if not icons.has(id):
		icons[id] = ItemPainter.icon_by_id(id, 120)
	var tex = icons[id]
	if not tex:
		return
	var dims = tex.get_size()
	if rot % 2:
		bounds = Vector2(bounds.y, bounds.x)
	var extent = dims * minf(bounds.x/dims.x, bounds.y/dims.y)
	node.draw_set_transform(center, rot*PI/2)
	node.draw_texture_rect(tex, Rect2(-extent/2, extent), false, Color("ffffff44") if faded else Color.WHITE)
	node.draw_set_transform(Vector2.ZERO)


# 切角只占外翻的铜沿，内缘与格子共用同一个矩形。
func _rim(rect: Rect2, cut: float, color: Color):
	var a := rect.position
	var b := rect.end
	var points := PackedVector2Array([
		Vector2(a.x+cut, a.y), Vector2(b.x-cut, a.y),
		Vector2(b.x, a.y+cut), Vector2(b.x, b.y-cut),
		Vector2(b.x-cut, b.y), Vector2(a.x+cut, b.y),
		Vector2(a.x, b.y-cut), Vector2(a.x, a.y+cut)])
	draw_colored_polygon(points, color)
	points.append(points[0])
	draw_polyline(points, color, 1, true)


func _handle(edge: Vector2, side: float):
	var path := PackedVector2Array()
	for point in [Vector2(12,-52), Vector2(48,-52), Vector2(64,-36),
			Vector2(64,36), Vector2(48,52), Vector2(12,52)]:
		path.append(edge + Vector2(point.x*side, point.y))
	for layer in [[21,"40241c"], [16,"915032"], [11,"ce814b"], [6,"eca96a"]]:
		draw_polyline(path, Color(layer[1]), layer[0], true)


func _pot():
	var floor_rect := Rect2(_corner(), Vector2(cn.pot.size)*_pitch())
	for side in [-1, 1]:
		_handle(CENTER + Vector2(side*floor_rect.size.x/2, 0), side)
	var body := floor_rect.grow(29)
	_rim(Rect2(body.position+Vector2(2,8), body.size), 34, Color("10141475"))
	_rim(Rect2(body.position+Vector2(0,5), body.size), 34, Color("572e22"))
	for band in [[29,"39241e"], [26,"a65c35"], [24,"f4bd7b"], [21,"c87a46"],
			[13,"874728"], [11,"edaa68"], [8,"8e492c"], [5,"502c20"], [2,"27231b"]]:
		_rim(floor_rect.grow(band[0]), band[0]*1.18, Color(band[1]))
	for side in [-1, 1]:
		for offset in [-52, 52]:
			var bolt := CENTER + Vector2(side*(floor_rect.size.x/2+17), offset)
			draw_circle(bolt, 7, Color("65341f"))
			draw_circle(bolt-Vector2.ONE, 5, Color("f4b875"))
			draw_circle(bolt-Vector2(2,2), 2, Color("ffdfa3"))
		var mid := CENTER + Vector2(0, side*(floor_rect.size.y/2+17))
		for direction in [-1, 1]:
			draw_line(mid+Vector2(direction*12,0), mid+Vector2(direction*45,0), Color("8c4929"), 2, true)
		draw_colored_polygon(PackedVector2Array([mid+Vector2(-8,0), mid+Vector2(0,-5),
			mid+Vector2(8,0), mid+Vector2(0,5)]), Color("ffe0a2"))
	var pitch := _pitch()
	for x in cn.pot.size.x:
		for y in cn.pot.size.y:
			var rect := Rect2(_corner()+Vector2(x,y)*pitch, Vector2.ONE*pitch).grow(-1)
			draw_rect(rect, Color("453d30"))
			draw_rect(rect, Color("c3915e73"), false, 1)
	for c in cells + missing:
		var def = host.flow.items.get_def(c.id)
		var dims := Vector2(def.shape.size_rotated(c.rot))*pitch
		_icon(self, c.id, _corner()+Vector2(c.x,c.y)*pitch+dims/2, dims-Vector2.ONE*4, c.rot, c in missing)


func _draw():
	if not cn:
		return
	draw_rect(Rect2(0, 0, 1534, 564), Color("344636"))
	for x in range(330, 1600, 89):
		for y in range(-43, 560, 89):
			var p := Vector2(x,y)
			for side in [-1,1]:
				draw_polyline(PackedVector2Array([p, p+Vector2(side*44,44),p+Vector2(0,89)]), Color("e1cd8a10"), 1.6, true)
	draw_rect(Rect2(0, 0, 339, 564), Color("202822"))
	draw_rect(Rect2(338, 0, 2, 564), Color("aa8047"))
	draw_rect(Rect2(1, 1, 1532, 562), Color("aa8047"), false, 2)
	if rows.get_child_count() == 0:
		var empty = tr_pair("食材仓库为空", "Pantry empty") if browsing else tr_pair("暂无收藏配方", "No recipes")
		if host.meal_state() == Canteen.PLAN_EATEN:
			empty = UiText.t("canteen.eaten_mark")
		picker._text(self, empty, 10, 178, 23, GOLD, 314, true)
	var title = UiText.t("canteen.empty_chip") if host.meal_state() == Canteen.PLAN_EMPTY else host.meal_title()
	picker._text(self, title, 393, 48, 40, GOLD, 780, false, picker.HEAVY)
	var status = tr_pair("食材仓库", "Pantry") if browsing else tr_pair("已选用", "Selected")
	if host.meal_state() == Canteen.PLAN_EMPTY:
		status = ""
	if host.meal_unconfirmed():
		draw_rect(Rect2(1260,16,230,60), Color(RED))
		status = UiText.t("canteen.confirm")
	elif host.meal_state() == Canteen.PLAN_EATEN:
		status = UiText.t("canteen.eaten_mark")
	elif host._meal.get("gaps",0) > 0:
		status = UiText.t("canteen.gaps") % host._meal.gaps
	picker._text(self, status, 1260, 46, 24, GOLD, 230, true)
	draw_rect(Rect2(393, 91, 1096, 1), Color("ae9157"))
	_pot()
	var note = message if message else Cookware.missing_text(host._meal.get("wares", []))
	if note == "" and browsing:
		note = tr_pair("点击锅中食材取回", "Click food to remove") if editing else tr_pair("选择食材，另起一锅", "Pick food to start a new pot")
	picker._text(self, note, 361, 542, 18, GOLD, 530, true)
	var meal = host.meal_effect()
	picker._text(self, Names.of(host.character()), 909, 143, 28, GOLD, 566)
	if effect_lines.is_empty():
		picker._text(self, tr_pair("暂无加成", "No bonuses"), 931, 279, 25, "ccc8ad", 520)
	draw_rect(Rect2(909, 462, 578, 1), Color("ae9157"))
	picker._text(self, tr_pair("饱腹", "Satiety"), 931, 506, 26, GOLD, 340)
	picker._text(self, str(meal.get("satiety",0)), 1360, 506, 31, LIGHT, 118, true)


func _draw_effects():
	var width := effect_list.size.x
	for j in effect_lines.size():
		var y := j * EFFECT_HEIGHT
		var mid := y + EFFECT_HEIGHT / 2.0
		effect_list.draw_rect(Rect2(0, y, width, EFFECT_HEIGHT - 5), Color("14211d6f" if j%2 else "e5d4a917"))
		var prefix := "[%s] " % UiText.t("trig.battle_start")
		if start_badge and effect_lines[j].begins_with(prefix):
			var x := start_badge.position.x + start_badge.size.x + 9
			var parts := effect_lines[j].trim_prefix(prefix).rsplit("×", true, 1)
			picker._text(effect_list, parts[0].strip_edges(), x, mid, 24, LIGHT, width-x-88)
			if parts.size() == 2:
				picker._text(effect_list, "×" + parts[1], width-87, mid, 27, "cae699", 78, true)
			continue
		var pair := effect_lines[j].split(" → ", true, 1)
		var label_width := width - (200 if pair.size() > 1 else 44)
		picker._text(effect_list, pair[0], 22, mid, 26, LIGHT, label_width)
		if pair.size() > 1:
			picker._text(effect_list, "→", width-169, mid, 26, GOLD, 45)
			picker._text(effect_list, pair[1], width-127, mid, 30, "cae699", 118, true)

## MAP07-A：背包棋盘上的切换「左倾 / 放平 / 右倾」。歪着的两种盖一层只读的棋盘，画的就是那时开战用的摆法（[method RunState.battle_board]）；
## 真背包一格不动。在这一层上照样能拿起东西：拿起时露出真背包，放下后再盖回去
class_name HullView
extends HBoxContainer

const LOWS: Array[int] = [BoardSlide.LEFT, BoardSlide.FLAT, BoardSlide.RIGHT]
const ICON := 24.0
const KEY := Vector2(48, 34)
const LIT := Color("efe2c4")     # 选中的那块是深石板，船画成浅的

## 正在看哪一种
var low := BoardSlide.FLAT
var _run: RunState
var _panel: Control
var _real: InventoryView
var _over: InventoryView
var _keys: Array[Button] = []


static func attach(panel: Control, run: RunState, p_low: int) -> HullView:
	var v := HullView.new()
	v._panel = panel
	v._run = run
	v._real = panel.get("board_view")
	v._build()
	v.show_low(p_low)
	return v


func _build() -> void:
	name = "HullView"
	alignment = BoxContainer.ALIGNMENT_CENTER
	UiTheme.spacing(self, 6)
	for at in LOWS:
		var b := StoneChip.make("", show_low.bind(at)) as StoneChip
		b.restone(UiTheme.ART_STONE_TAB, UiTheme.ART_STONE_TAB_ON)
		b.tooltip_text = HullModule.name_of(at) + "\n" + UiText.t("hull.view")
		b.custom_minimum_size = KEY
		var icon := HullIcon.make(ICON, at)
		icon.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_KEEP_SIZE)
		b.add_child(icon)
		add_child(b)
		_keys.append(b)
	var win: BagWindow = _panel.call("_bag_window")
	if win != null:
		win.hold_hull(self)
	else:
		var holder: Node = _real
		while not holder.get_parent() is VBoxContainer:
			holder = holder.get_parent()
		holder.add_sibling(self)
		holder.get_parent().move_child(self, holder.get_index())     # 放在棋盘上面一行
	_over = InventoryView.make(_run.board, _real.label_font, true)
	_over.name = "SlidBoard"
	_over.cell_px = _real.cell_px
	_over.mirrors_focus = true
	_over.visible = false
	_real.add_child(_over)
	_real.cell_px_changed.connect(func() -> void: _over.cell_px = _real.cell_px)
	_over.actions_for = _real.actions_for
	_over.grab_requested.connect(_on_grab)
	_over.item_double_clicked.connect(func(_v: ContainerView, uid: int) -> void: _real.item_double_clicked.emit(_real, uid))
	_run.board.changed.connect(refresh)
	var drag: DragLayer = _panel.call("drag_layer")
	if drag != null:
		drag.drag_started.connect(func(_uid: int) -> void: _cover(false))
		drag.drag_finished.connect(func(_uid: int, _ok: bool) -> void: refresh())
		drag.grab_refused.connect(func(_uid: int) -> void: refresh())
	var tip: HoverTip = _panel.get("tip")
	if tip != null:
		tip.watch(_over)


## 切到这一种
func show_low(p_low: int) -> void:
	low = p_low
	for i in _keys.size():
		_keys[i].set_pressed_no_signal(LOWS[i] == low)
		(_keys[i].get_child(-1) as HullIcon).ink = LIT if LOWS[i] == low else HullIcon.INK
	refresh()


## 棋盘或船身变了：重算滑过以后的那一层
func refresh() -> void:
	var drag: DragLayer = _panel.call("drag_layer")
	if low == BoardSlide.FLAT or (drag != null and drag.is_dragging()):
		_cover(false)
		return
	_over.view_mode = _real.view_mode
	_over.set_inventory(_run.battle_board(low))
	_over.seams = _real.seams
	_over.ground = _real.ground
	_over.snare_key = _real.snare_key
	_over.snare_uid = _real.snare_uid
	_over.foe_swing = _real.foe_swing
	_over.foe_zone = _real.foe_zone     # MAP07-D：标在歪过去以后的那块上
	_over.foe_low = low
	_over.terrain = _real.terrain
	_over.doom_uid = _real.doom_uid
	_over.meal_uid = _real.meal_uid
	_cover(true)


## 盖上 / 露出：盖着时真背包那层不画（东西有半透明的底，会透出来）
func _cover(on: bool) -> void:
	_over.visible = on
	_real.self_modulate.a = 0.0 if on else 1.0


## 正盖着的那一层（放平时 null）
func shown_board() -> GridInventory:
	return _over.inventory if _over.visible else null


## 在这一层上按住一件：换成从真背包的原位拿起
func _on_grab(_view: ContainerView, uid: int, local_pos: Vector2) -> void:
	var here := _over.inventory.get_item(uid)
	var home := _run.board.get_item(uid)
	if here == null or home == null:
		return
	_cover(false)
	_real.grab_requested.emit(_real, uid, local_pos + Vector2(home.origin - here.origin) * _real.cell_px)

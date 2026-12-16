class_name P07EnemyWealthPin
extends Node
## P07-L1-14 A2：地图浮窗钉住以后展开那个点的只读敌盘（[P07EnemyWealthBoard]）。没钉住照旧只有文字（作者 11-30：悬停不画缩略图）。
## 每帧对一次签名（[method P07EnemyWealth.signature]：收益行、敌人内容、点的状态、敌情）：换装、加成、重选路线、敌人离开、只剩地面物、
## 敌情失效都会重画 —— 收益行没了就连棋盘一起收掉，浮窗只留那个点现在的文字。
## 格子不到 24、或者浮窗挡住了那个点：棋盘挪到地图右侧的侧栏（`EnemyWealthSide`），浮窗里不画。候选开关关着什么都不做。

## 侧栏宽（设计像素，含边）、离右上角多远
const SIDE_W := 420.0
const SIDE_MARGIN := Vector2(24.0, 96.0)

## 地图屏（ui/game/map_screen.gd）
var map = null
var side: PanelContainer = null
var _id := -1
var _sig := ""
var _in_side := false
var _board: GridInventory = null


func _process(_delta: float) -> void:
	if map == null or map._run == null:
		return
	var tip: HoverTip = map.hover_tip()
	if not map.wealth_on() or tip == null or not tip.is_pinned():
		if _id >= 0:
			reset()
		return
	var id: int = map.tip_id()
	var sig := P07EnemyWealth.signature(map._run, id, map.preview_path(id))
	var lost := not _in_side and _board != null and tip.extra_node() == null     # 浮窗的字被别处整段换过（挂件跟着掉了）
	if id != _id or sig != _sig or lost:
		_id = id
		_sig = sig
		_in_side = false
		rebuild()
	elif not _in_side and tip.extra_node() is P07EnemyWealthBoard and covers(tip, id):
		_in_side = true
		tip.refresh_text(_text(id), null)
		show_side(_board, id)


## 浮窗文字里的敌人信息会现建一份敌盘，编号计数原样放回，展开不动物品编号
func _text(id: int) -> String:
	var saved := ItemInstance._next_uid
	var text: String = map.node_tip_text(id)
	ItemInstance._next_uid = saved
	return text


## 没钉住了：侧栏收起，记的点清掉
func reset() -> void:
	_id = -1
	_sig = ""
	_in_side = false
	_board = null
	hide_side()


## 按那个点现在的样子重画钉住的浮窗：有敌盘就挂上（或进侧栏），没有就只换文字
func rebuild() -> void:
	var tip: HoverTip = map.hover_tip()
	var text := _text(_id)
	_board = P07EnemyWealth.board_of(map._run, _id)
	if _board == null:
		hide_side()
		if text != "":
			tip.refresh_text(text, null)
		return
	var fit := P07EnemyWealth.board_fit(_board.size, P07EnemyWealthBoard.pad())
	if bool(fit["side"]):
		_in_side = true
		tip.refresh_text(text, null)
		show_side(_board, _id)
	else:
		hide_side()
		tip.refresh_text(text, P07EnemyWealthBoard.make(_board, fit, map.font))


## 浮窗挡住了那个点（节点在屏幕上的位置落在主窗里），或挂上敌盘后底边出了屏（钉住的窗不挪，下半截会看不见）
func covers(tip: HoverTip, id: int) -> bool:
	var rect := tip.main_rect()
	if rect.end.y > map.get_viewport_rect().size.y + 0.5:
		return true
	var at: Variant = node_screen(id)
	return at != null and rect.has_point(at)


func node_screen(id: int) -> Variant:
	var view: Control = map._view
	var pos: Dictionary = view.positions()
	return view.global_position + view.to_screen(pos[id]) if pos.has(id) else null


## 侧栏：敌人名字一行 + 棋盘（放不下就横向滚动）
func show_side(board: GridInventory, id: int) -> void:
	hide_side()
	side = PanelContainer.new()
	side.name = "EnemyWealthSide"
	side.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.stone(side, UiTheme.ART_STONE_SLATE)
	var col := UiTheme.vbox(8)
	side.add_child(col)
	var content: Dictionary = map._run.map.get_node(id).content
	var def: EnemyDef = map._run.enemies.enemy(StringName(String(content.get("enemy", "")))) if map._run.enemies != null else null
	var title := UiTheme.fixed_color(UiTheme.make_label(EnemyKit.title_of(content, def) if def != null else "", 20, UiTheme.STONE_GOLD), UiTheme.STONE_GOLD)
	title.name = "Name"
	col.add_child(title)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var inner := SIDE_W - 32.0
	var pad := P07EnemyWealthBoard.pad()
	var cell := P07EnemyWealth.side_cell(board.size, inner - pad * 2.0)
	scroll.custom_minimum_size = Vector2(inner, cell * board.size.y + pad * 2.0 + 12.0)
	col.add_child(scroll)
	var view := InventoryView.make(board, map.font)
	view.name = "View"
	view.cell_px = cell
	view.auto_tooltip = false
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scroll.add_child(view)
	BoardFrame.wrap(view, P07EnemyWealthBoard.FRAME, true)     # 227：侧栏的棋盘也有外框
	map.add_child(side)
	side.reset_size()
	var vp: Vector2 = map.get_viewport_rect().size
	side.position = Vector2(vp.x - SIDE_W - SIDE_MARGIN.x, SIDE_MARGIN.y)
	side.size.x = SIDE_W


func hide_side() -> void:
	if side != null and is_instance_valid(side):
		side.get_parent().remove_child(side)
		side.queue_free()
	side = null


func in_side() -> bool:
	return _in_side and side != null

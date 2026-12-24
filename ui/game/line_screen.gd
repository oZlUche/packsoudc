## LINE-01 流水线屏：叠在地图上的一层。左边上面是传送带板子（[LineView]），下面是手里的带子、转角和进料口；右边是背包。
## 铺好路，把东西放进进料口，拉一下杆，看它走完。规则都在 [LineTable] / [LineBoard]。没拉就收起的退回背包，铺好的路留着
class_name LineScreen
extends CartScreen

const T := {
	"belt": {"zh": "带子 %d", "en": "Belts %d"},
	"turn": {"zh": "转角 %d", "en": "Corners %d"},
	"tools": {"zh": "点空格铺上，按住能一路铺过去。点转角换方向，点带子或者按右键收回", "en": "Click an empty cell to place, or drag to lay a run. Click a corner to turn it. Click a belt or right-click to take it back"},
	"feed": {"zh": "进料口", "en": "Feed"},
	"pull": {"zh": "拉下拉杆", "en": "Pull the Lever"},
	"left": {"zh": "还能用 %d 次，每次：倒计时 −%d", "en": "%d left. Each use: Countdown −%d"},
	"over": {"zh": "用满三次，它停了", "en": "That was the third use. The line has stopped"},
	"empty": {"zh": "往进料口放一件东西", "en": "Put an item in the feed"},
	"pair": {"zh": "一次一件。两件一样的材料要经过打包机才能一起进", "en": "One item at a time. Two of the same material can go in together if they pass the Baler"},
	"gap": {"zh": "路还没接到右边", "en": "The path doesn't reach the right side yet"},
	"side": {"zh": "有一段接不上，东西会停在那儿", "en": "Part of the path doesn't connect. The item will stop there"},
	"makes": {"zh": "出来：%s", "en": "Comes out: %s"},
	"clue": {"zh": "词条线索 %s", "en": "Affix clue: %s"},
	"stuck": {"zh": "停在半路了，东西还给你，这次不算", "en": "It stopped partway. You get it back, and it doesn't count as a use"},
	"done": {"zh": "出来了：%s", "en": "Out it came: %s"},
}
const MACHINES := {
	LineBoard.PRESS: [{"zh": "压机", "en": "Press"}, {"zh": "矿石变锭，木头变板，草变绳", "en": "Ore becomes ingots, wood becomes planks, herbs become rope"}],
	LineBoard.SORT: [{"zh": "分拣", "en": "Sorter"}, {"zh": "一叠分两半，一半往上，一半往下。单独一件走上面。只能从左边进", "en": "Splits a stack: half goes up, half goes down. A single item goes up. Enter from the left only"}],
	LineBoard.DYE: [{"zh": "染缸", "en": "Dye Vat"}, {"zh": "装备换一个颜色，重量 −1，最低 1", "en": "Gear changes color and gets Weight −1 (minimum 1)"}],
	LineBoard.PUNCH: [{"zh": "冲孔", "en": "Punch"}, {"zh": "武器伤害 −5%，攻击速度 +8%。一件只能冲一次", "en": "Weapons get −5% damage and +8% attack speed. Once per item"}],
	LineBoard.MELT: [{"zh": "回炉", "en": "Smelter"}, {"zh": "装备变成一份同材质的料，再得一条它身上词条的线索", "en": "Gear becomes one material of the same kind, plus a clue to one of its affixes"}],
	LineBoard.PACK: [{"zh": "打包", "en": "Baler"}, {"zh": "两件一样的材料合成一捆，占一格，轻三成", "en": "Two of the same material become one bale: 1 cell, 30% lighter"}],
}
const WHY_LINE := {
	LineTable.WHY_PILE: {"zh": "「%s」折着或捆着，先拆开", "en": "\"%s\" is folded or bundled. Take it apart first"},
	MineCart.WHY_BAG: {"zh": "「%s」不能上传送带", "en": "\"%s\" can't go on the belt"},
	MineCart.WHY_RUN_ONLY: {"zh": "「%s」不能上传送带", "en": "\"%s\" can't go on the belt"},
	MineCart.WHY_COMMISSION: {"zh": "「%s」是委托要的东西，不能上传送带", "en": "\"%s\" is needed for a commission. It can't go on the belt"},
	MineCart.WHY_BORROWED: {"zh": "「%s」是借来的，不能上传送带", "en": "\"%s\" is borrowed. It can't go on the belt"},
	MineCart.WHY_KEPT: {"zh": "「%s」锁着或拿不下来", "en": "\"%s\" is locked or can't be removed"},
	MineCart.WHY_SIZE: {"zh": "「%s」太大，带子上只走得下一排三格以内的", "en": "\"%s\" is too big. The belt takes items up to 1×3"},
	"full": {"zh": "进料口放不下「%s」了", "en": "No room left in the feed for \"%s\""},
}
const NOTE_W := 432.0
const STEP_SEC := 0.13

var _table: LineTable = null
var line: LineView = null
var _state: Label = null
var _tools := {}
var _run_tween: Tween = null


func open(payload: Dictionary) -> void:
	_table = flow.run.cart as LineTable
	super.open(payload)
	if payload.get("what", &"") == &"ran":
		say(UiText.pick(T["done"]) % flow.last_line_out)


func _title() -> String:
	return SpotScreen.title_of(PuzzleSpot.LINE)


func _push_text() -> String:
	return UiText.pick(T["pull"])


func over() -> bool:
	return LineTable.uses_left(_table.node) <= 0


func first_things() -> Array:
	return [] if over() else [[CodexMet.LINE, FirstMetNote.rect_of.bind(line)]]


func _add_notes(left: Container) -> void:
	line = LineView.new()
	line.name = "Line"
	line.board = _table.board
	line.font = font
	line.clicked.connect(_on_cell)
	line.dragged.connect(_on_drag)
	line.lifted.connect(func(at: Vector2i) -> void: _changed(_table.lift(at)))
	line.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(line)
	left.move_child(line, 0)
	BoardFrame.wrap(line)
	var hint := _wrapped(UiText.pick(T["tools"]), 16, UiPalette.FG, NOTE_W)
	hint.name = "Hint"
	left.add_child(hint)
	left.move_child(hint, 1)
	# 第三排：手里的部件，和进料口并排
	var feed: Control = _view
	while feed.get_parent() != left:
		feed = feed.get_parent()
	var row := _hbox(24)
	left.add_child(row)
	left.move_child(row, 2)
	var tray := _vbox(8)
	tray.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for kind in [LineBoard.BELT, LineBoard.TURN]:
		var b := ScrollKey.make("", hold.bind(kind))
		b.name = "Tool_" + kind
		b.toggle_mode = true
		tray.add_child(b)
		_tools[kind] = b
	row.add_child(tray)
	var side := _vbox(4)
	side.add_child(_label(UiText.pick(T["feed"]), 16, UiPalette.FG))
	row.add_child(side)
	feed.reparent(side, false)
	_state = _wrapped("", 18, UiPalette.FG, NOTE_W)
	_state.name = "State"
	left.add_child(_state)


#region 公开动作
## 手里换成带子 / 转角
func hold(kind: String) -> void:
	line.tool = kind
	_refresh()


## 点一格：空着铺手里那种（用完了换另一种）；转角换方向；带子收回
func _on_cell(at: Vector2i) -> void:
	if running() or over():
		return
	if _table.board.laid.has(at):
		_changed(_table.turn(at) if _table.board.laid[at][0] == LineBoard.TURN else _table.lift(at))
		return
	if _table.board.left(line.tool) <= 0:
		line.tool = LineBoard.TURN if line.tool == LineBoard.BELT else LineBoard.BELT
	_changed(_table.lay(at, line.tool))


func _on_drag(at: Vector2i) -> void:
	if not running() and not over() and line.tool == LineBoard.BELT and not _table.board.laid.has(at):
		_changed(_table.lay(at, LineBoard.BELT))


func _changed(did: bool) -> void:
	if did:
		_refresh()


## 拉杆：先看着它走完，走到头才真的变样
func push() -> bool:
	if running() or over():
		return false
	var got := _table.judge()
	if got["why"] in [LineTable.WHY_EMPTY, LineTable.WHY_PAIR]:
		say(UiText.pick(T[got["why"]]))
		return false
	_push.disabled = true
	line.start(got["roll"], _table.bed.items())
	_run_tween = create_tween()
	_run_tween.tween_method(line.show_at, 0.0, line.length(), line.length() * STEP_SEC)
	_run_tween.tween_interval(0.25)
	_run_tween.tween_callback(land)
	return true


func running() -> bool:
	return _run_tween != null and _run_tween.is_valid()


## 走完了
func land() -> bool:
	if _run_tween != null:
		_run_tween.kill()
		_run_tween = null
	line.stop()
	var why := flow.pull_line()
	if why == LineTable.WHY_STOPPED:
		say(UiText.pick(T["stuck"]))
		_refresh()
	elif FAILED.has(why):
		warn(UiText.pick(HandsScreen.FAILED_HANDS[why]))
	return why == ""


func to_map() -> bool:
	if _run_tween != null:
		_run_tween.kill()
	return super.to_map()
#endregion


func _why(key: String, inst: ItemInstance) -> String:
	if WHY_LINE.has(key):
		return UiText.pick(WHY_LINE[key]) % Names.of(inst.def)
	return super._why(key, inst)


func _refresh() -> void:
	var got := _table.judge()
	line.set_preview(got["roll"] if got["why"] in ["", LineTable.WHY_STOPPED] else {})
	_push.disabled = over() or running() or _table.bed.item_count() == 0
	for kind: String in _tools:
		_tools[kind].text = UiText.pick(T[kind]) % _table.board.left(kind)
		_tools[kind].set_pressed_no_signal(line.tool == kind)
	var said := ""
	match String(got["why"]):
		"":
			said = UiText.pick(T["makes"]) % _names(got["roll"]["out"])
		LineTable.WHY_STOPPED:
			said = UiText.pick(T["gap" if got["roll"]["tracks"].all(func(t: Dictionary) -> bool: return t["why"] != LineBoard.STOP_SIDE) else "side"])
		_:
			said = UiText.pick(T[got["why"]])
	_state.text = UiText.pick(T["over"]) if over() else said + "\n" + UiText.pick(T["left"]) % [LineTable.uses_left(_table.node), LineTable.ACTIONS]


## 出来的几份叫什么，带上线索
static func _names(loads: Array) -> String:
	var words: Array[String] = []
	for load_: LineBoard.Load in loads:
		var word := Names.of_item(load_.units[0])
		words.append(word + (" ×2" if load_.units.size() > 1 else ""))
		for id in load_.clues:
			words.append(UiText.pick(T["clue"]) % clue_word(id))
	return (UiText.pick({"zh": "、", "en": ", "})).join(words)


static func clue_word(id: String) -> String:
	var plain: Dictionary = {ItemAffixes.FLAT: {"zh": "固定加成", "en": "Flat Bonus"}, ItemAffixes.PCT: {"zh": "百分比加成", "en": "Percent Bonus"},
		ItemAffixes.EDGE: {"zh": "贴边", "en": "Edge"}, ItemAffixes.ROOM: {"zh": "留白", "en": "Open Space"}}
	if plain.has(StringName(id)):
		return UiText.pick(plain[StringName(id)])
	return UiText.t("affix." + id).split("：" if UiText.lang == "zh" else ":")[0]


## 6×4 的传送带：机器、铺好的路、经过机器以后的样子，和跑着的东西
class LineView extends Control:
	signal clicked(at: Vector2i)
	signal dragged(at: Vector2i)
	signal lifted(at: Vector2i)

	const PX := 72.0
	const FLOOR := Color("3b2f27")
	const GRID := Color("241b15")
	const BELT := Color("6d6258")
	const RIB := Color("4a4139")
	const EDGE := Color("c9a86a")
	const PLATE := Color("8a6a45")
	const PLATE_EDGE := Color("2b1d11")
	const HOT := Color(1.0, 0.85, 0.45, 0.18)

	var board: LineBoard = null
	var font: Font = null
	var tool := LineBoard.BELT
	var _hot := Vector2i(-1, -1)
	var _shown := {}     # 机器的格子 → 经过以后的几份
	var _roll := {}
	var _start: Array = []
	var _at := -1.0

	func _init() -> void:
		custom_minimum_size = Vector2(LineBoard.SIZE) * PX
		mouse_exited.connect(func() -> void:
			_hot = Vector2i(-1, -1)
			queue_redraw())

	func cell_at(p: Vector2) -> Vector2i:
		return Vector2i((p / PX).floor())

	func set_preview(roll: Dictionary) -> void:
		_shown.clear()
		for p: Dictionary in roll.get("passed", []):
			_shown[p["at"]] = p["loads"]
		queue_redraw()

	## KEYS-01：按格走；看详细（右键）= 收回来
	func key_spots() -> Array[Rect2]:
		var out: Array[Rect2] = []
		for y in LineBoard.SIZE.y:
			for x in LineBoard.SIZE.x:
				out.append(Rect2(Vector2(x, y) * PX, Vector2.ONE * PX))
		return out

	func _gui_input(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and LineBoard.inside(cell_at(mb.position)):
			if mb.button_index == MOUSE_BUTTON_LEFT:
				accept_event()
				clicked.emit(cell_at(mb.position))
			elif mb.button_index == MOUSE_BUTTON_RIGHT:
				accept_event()
				lifted.emit(cell_at(mb.position))
		var mm := event as InputEventMouseMotion
		if mm != null and cell_at(mm.position) != _hot:
			_hot = cell_at(mm.position)
			queue_redraw()
			if mm.button_mask & MOUSE_BUTTON_MASK_LEFT and LineBoard.inside(_hot) and not board.machines.has(_hot):
				dragged.emit(_hot)

	func _get_tooltip(at: Vector2) -> String:
		var kind: String = board.machines.get(cell_at(at), "")
		if kind == "":
			return ""
		var out := UiText.pick(MACHINES[kind][0]) + "\n" + UiText.pick(MACHINES[kind][1])
		if _shown.has(cell_at(at)):
			out += "\n" + UiText.pick(T["makes"]) % LineScreen._names(_shown[cell_at(at)])
		return out

	#region 跑一遍
	func start(roll: Dictionary, items: Array) -> void:
		_roll = roll
		_start = items
		_at = 0.0

	func stop() -> void:
		_at = -1.0
		queue_redraw()

	## 最长的那一路走几格
	func length() -> float:
		var most := 1.0
		for i in _roll["tracks"].size():
			most = maxf(most, _begin(i) + _roll["tracks"][i]["cells"].size() + 1.0)
		return most

	func _begin(i: int) -> float:
		var after := int(_roll["tracks"][i]["after"])
		return 0.0 if after < 0 else _begin(after) + float(_roll["tracks"][after]["cells"].size())

	func show_at(t: float) -> void:
		_at = t
		queue_redraw()

	## 走在第 [param i] 段上的东西现在是什么样：最后经过的那台机器出来的样子
	func _look(i: int, step: int) -> ItemInstance:
		var track: Dictionary = _roll["tracks"][i]
		for k in range(mini(step, track["cells"].size() - 1), -1, -1):
			for p: Dictionary in _roll["passed"]:
				if p["at"] == track["cells"][k] and p["kind"] != LineBoard.SORT:
					return p["loads"][0].units[0]
		var after := int(track["after"])
		if after < 0:
			return _start[0]
		var split: Vector2i = _roll["tracks"][after]["cells"].back()
		var first: bool = _roll["tracks"].find_custom(func(t: Dictionary) -> bool: return t["after"] == after) == i
		for p: Dictionary in _roll["passed"]:
			if p["at"] == split:
				return p["loads"][0 if first else 1].units[0]
		return _start[0]
	#endregion

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), FLOOR)
		for y in LineBoard.SIZE.y:
			for x in LineBoard.SIZE.x:
				var c := Vector2i(x, y)
				var r := Rect2(Vector2(c) * PX, Vector2.ONE * PX)
				if board.laid.has(c):
					_draw_belt(r, board.laid[c])
				elif board.machines.has(c):
					_draw_machine(r, c)
				if c == _hot and _at < 0.0 and not board.machines.has(c):
					draw_rect(r, HOT)
				draw_rect(r, GRID, false, 1.0)
		var y0 := (board.entry + 0.5) * PX
		draw_colored_polygon(PackedVector2Array([Vector2(0, y0 - 11), Vector2(13, y0), Vector2(0, y0 + 11)]), EDGE)
		if _at >= 0.0:
			_draw_goods()

	## 带子的两头：直的照左右画，竖着走的照上下
	func _draw_belt(r: Rect2, part: Array) -> void:
		var c := r.get_center()
		if part[0] == LineBoard.BELT:
			var flat := not _upright(cell_at(c))
			var along := Vector2.RIGHT if flat else Vector2.DOWN
			var across := Vector2(along.y, along.x)
			draw_rect(Rect2(c - along * PX * 0.5 - across * 17.0, along * PX + across * 34.0), BELT)
			for i in 4:
				var p := c + along * (i - 1.5) * PX * 0.25
				draw_line(p - across * 17.0, p + across * 17.0, RIB, 2.0)
			return
		var a := Vector2(LineBoard.DIRS[int(part[1])])
		var b := Vector2(LineBoard.DIRS[(int(part[1]) + 1) % 4])
		for d: Vector2 in [a, b]:
			var side := Vector2(absf(d.y), absf(d.x)) * 17.0
			var far := c + d * PX * 0.5
			draw_rect(Rect2(c - side, Vector2.ZERO).expand(c + side).expand(far - side).expand(far + side), BELT)
		draw_circle(c, 17.0, BELT)
		draw_arc(c + (a + b) * PX * 0.5, PX * 0.5, (-a).angle_to(Vector2.RIGHT) * 0.0 + (-b).angle(), (-b).angle() + (-b).angle_to(-a), 14, EDGE, 3.0, true)

	## 这块带子现在是不是竖着走的
	func _upright(at: Vector2i) -> bool:
		for d in [Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = at + d
			if board.laid.has(n) and board.laid[n][0] == LineBoard.TURN and LineBoard.through(int(board.laid[n][1]), d) != Vector2i.ZERO:
				return true
			if board.machines.get(n, "") == LineBoard.SORT:
				return true
			if board.laid.has(n) and board.laid[n][0] == LineBoard.BELT and not board.laid.has(at + Vector2i.LEFT) and not board.laid.has(at + Vector2i.RIGHT):
				return true
		return false

	func _draw_machine(r: Rect2, c: Vector2i) -> void:
		var kind: String = board.machines[c]
		var box := r.grow(-4.0)
		draw_rect(box, PLATE)
		draw_rect(box, PLATE_EDGE, false, 3.0)
		var word := UiText.pick(MACHINES[kind][0])
		draw_string(font, box.position + Vector2(0, 17), word, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 14, UiPalette.FG)
		var loads: Array = _shown.get(c, [])
		var room := Rect2(box.position + Vector2(5, 23), Vector2(box.size.x - 10, box.size.y - 28))
		draw_rect(room, FLOOR)
		for i in loads.size():
			var part := Rect2(room.position + Vector2(room.size.x / loads.size() * i, 0), Vector2(room.size.x / loads.size(), room.size.y))
			_draw_item(loads[i].units[0], part.grow(-2.0))

	func _draw_goods() -> void:
		for i in _roll["tracks"].size():
			var track: Dictionary = _roll["tracks"][i]
			var cells: Array = track["cells"]
			var t := _at - _begin(i)
			if t < 0.0 or cells.is_empty() or (t >= cells.size() and _roll["tracks"].any(func(o: Dictionary) -> bool: return o["after"] == i)):
				continue
			var k := mini(int(t), cells.size() - 1)
			var here := Vector2(cells[k])
			var next := here
			if k + 1 < cells.size():
				next = Vector2(cells[k + 1])
			elif track["why"] == "":
				next = here + Vector2.RIGHT * 0.9
			var p := (here.lerp(next, clampf(t - k, 0.0, 1.0)) + Vector2.ONE * 0.5) * PX
			_draw_item(_look(i, k if t - k > 0.5 else k - 1), Rect2(p - Vector2.ONE * 24.0, Vector2.ONE * 48.0))

	func _draw_item(inst: ItemInstance, room: Rect2) -> void:
		var n := Vector2(inst.def.shape.size_rotated(0))
		var rot := 1 if n.y > n.x and room.size.x >= room.size.y else 0
		var s := Vector2(inst.def.shape.size_rotated(rot))
		var px := minf(room.size.x / s.x, room.size.y / s.y)
		var at := room.get_center() - s * px * 0.5
		if not ItemPainter.draw_art(self, inst.def, rot, at, px, ItemPainter.runs_tint(inst), Transform2D.IDENTITY, ItemPainter.variant_of(inst)):
			ItemPainter.draw_item(self, inst.def.cells_rotated(rot), at, px, ItemPainter.body_color(inst.def), ItemPainter.rarity_color(inst.def))

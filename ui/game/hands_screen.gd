## HANDS-01 事件里动手摆的小板子（[HandsTable]），叠在地图上的一层。左边是板子和它四周的人、岸，下面写现在算什么；右边是背包。
## 拖进去、双击都行，放不进去的说原因。会没的那几件当场写在东西上；没摆成就收起的全退回背包
class_name HandsScreen
extends CartScreen

const TITLES := {
	HandsTable.BRIDGE: {"zh": "断了一截的桥", "en": "A Broken Bridge"},
	HandsTable.SCALE: {"zh": "两边一样重", "en": "An Even Balance"},
	HandsTable.WINDOW: {"zh": "漏风的窗", "en": "A Drafty Window"},
	HandsTable.PICNIC: {"zh": "摆一桌", "en": "A Shared Meal"},
}
const HINTS := {
	HandsTable.BRIDGE: {"zh": "从左岸连到右岸，每件至少 2 重。过去以后，最轻的那件会掉下去。\n对岸有个箱子，里面的东西挑一件。掉的越值钱，箱子里的越好。", "en": "Link the left bank to the right. Every piece must weigh at least 2. The lightest one falls once you're across.\nPick one item from the chest on the far side. The more valuable the piece that falls, the better the choices."},
	HandsTable.SCALE: {"zh": "东西都还你。正好：60 金和一件稀有；差 1：60 金。", "en": "You get everything back. Exact: 60 gold and a Rare item. Off by 1: 60 gold."},
	HandsTable.WINDOW: {"zh": "一个洞用一件形状刚好的堵。堵上去的拿不回来。", "en": "Plug each hole with one item of exactly that shape. You won't get them back."},
	HandsTable.PICNIC: {"zh": "每个人面前那一排要有吃的。只占一格的够一个人，长的够两个人。摆上去的都会吃掉。\n几个人有吃的，就回几份材料，两个人以上再多一份；四个人都有，下一次升级多一张牌。", "en": "Each guest needs food in the row in front of them. A one-cell item feeds one, a longer one feeds two. Everything you set out gets eaten.\nEach guest you feed gives back one material, plus one more if you feed at least two. Feed all four and your next level-up offers one more card."},
}
const GO := {
	HandsTable.BRIDGE: {"zh": "走过去", "en": "Cross"},
	HandsTable.SCALE: {"zh": "就这样", "en": "Let it settle"},
	HandsTable.WINDOW: {"zh": "堵上", "en": "Plug it up"},
	HandsTable.PICNIC: {"zh": "开饭", "en": "Eat"},
}
const T := {
	"apart": {"zh": "还没连到对岸", "en": "It doesn't reach the far bank yet"},
	"light": {"zh": "有一件太轻，踩上去会翻", "en": "One piece is too light and would tip over"},
	"joined": {"zh": "连上了", "en": "It holds"},
	"weigh": {"zh": "右边 %d，左边 %d", "en": "Right %d, left %d"},
	"even": {"zh": "正好", "en": "Even"},
	"near": {"zh": "差 1", "en": "Off by 1"},
	"filled": {"zh": "堵上了 %d / 3", "en": "Plugged %d / 3"},
	"fed": {"zh": "%d / 4 个人有吃的", "en": "%d / 4 guests fed"},
	"heart": {"zh": "体力 +1", "en": "Vitality +1"},
	"coin": {"zh": "45 金", "en": "45 gold"},
	"hole": {"zh": "第 %d 个洞", "en": "Hole %d"},
	"swap": {"zh": "点一下换另一种", "en": "Click to switch"},
	"full": {"zh": "体力是满的", "en": "Vitality is full"},
	"bank": {"zh": "岸", "en": "Bank"},
	"gold": {"zh": "%d 金", "en": "%d gold"},
}
const DOOMED := {
	HandsTable.BRIDGE: {"zh": "会掉", "en": "Falls"},
	HandsTable.WINDOW: {"zh": "留下", "en": "Stays"},
	HandsTable.PICNIC: {"zh": "吃掉", "en": "Eaten"},
}
const WHY_HANDS := {
	MineCart.WHY_BAG: {"zh": "「%s」是包，不能摆上去", "en": "\"%s\" is a bag. It can't go here."},
	MineCart.WHY_RUN_ONLY: {"zh": "「%s」只在本趟有用，不能用在这里", "en": "\"%s\" is only useful during this run. You can't spend it here."},
	MineCart.WHY_COMMISSION: {"zh": "「%s」是委托要的东西，不能用在这里", "en": "\"%s\" is needed for a commission. You can't spend it here."},
	MineCart.WHY_BORROWED: {"zh": "「%s」是借来的，不能用在这里", "en": "\"%s\" is borrowed. You can't spend it here."},
	MineCart.WHY_KEPT: {"zh": "「%s」锁着或拿不下来", "en": "\"%s\" is locked or can't be removed"},
	MineCart.WHY_SIZE: {"zh": "「%s」放不下", "en": "\"%s\" doesn't fit"},
	HandsTable.WHY_FOOD: {"zh": "「%s」不能吃", "en": "\"%s\" isn't food"},
	"full": {"zh": "放不下「%s」了", "en": "No room left for \"%s\""},
}
const FAILED_HANDS := {
	"busy": {"zh": "现在做不了", "en": "You can't do that now"},
	"readonly": {"zh": "这份存档只能看", "en": "This save is read-only"},
	"save_failed": {"zh": "保存失败，本次操作未生效。请重试。", "en": "Save failed. The action didn't take effect. Please try again."},
}
const NOTE_W := 340.0

var _table: HandsTable = null
var _state: Label = null
## 一桌四边的人：上、右、下、左
var _guests: Array[Label] = []
## 窗上每个洞要什么：哪几个要体力，别的要钱
var hearts: Array[int] = []
var _hole_keys: Array[Button] = []
## 桥对岸的箱子里挑第几件
var prize := 0
var _tiles: Array[Prize] = []


func open(payload: Dictionary) -> void:
	_table = flow.run.cart as HandsTable
	if flow.run.vitality != null:
		for i in mini(HandsTable.HOLES, flow.run.vitality.maximum - flow.run.vitality.current):
			hearts.append(i)     # 缺几点先给几点，剩下的换钱
	super.open(payload)
	_dress_board()


func _title() -> String:
	return UiText.pick(TITLES[_table.kind])


func _push_text() -> String:
	return UiText.pick(GO[_table.kind])


func _add_notes(left: Container) -> void:
	_state = _label("", 20, UiPalette.FG)
	_state.name = "State"
	_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(_state)
	if _table.kind == HandsTable.WINDOW:
		var row := _hbox(8)
		row.name = "Holes"
		left.add_child(row)
		for i in HandsTable.HOLES:
			var b := ScrollKey.make("", toggle.bind(i))
			b.name = "Hole%d" % i
			row.add_child(b)
			_hole_keys.append(b)
	if _table.kind == HandsTable.BRIDGE:
		var row := _hbox(8)
		row.name = "Prizes"
		left.add_child(row)
		for i in HandsTable.PRIZES:
			var tile := Prize.new()
			tile.name = "Prize%d" % i
			tile.pressed.connect(choose.bind(i))
			tile.mouse_entered.connect(_show_prize.bind(tile))
			tile.mouse_exited.connect(func() -> void: _tip.hide_tip())
			row.add_child(tile)
			_tiles.append(tile)
	var hint := _wrapped(UiText.pick(HINTS[_table.kind]), 16, UiPalette.FG, NOTE_W)
	hint.name = "Hint"
	left.add_child(hint)


## 板子四周：桥的两岸、围坐的四个人
func _dress_board() -> void:
	if _table.kind == HandsTable.WINDOW:
		var wall := Wall.new()
		wall.name = "Wall"
		wall.view = _view
		_view.add_child(wall)
	if not _table.kind in [HandsTable.BRIDGE, HandsTable.PICNIC]:
		return
	var framed: Control = _view
	while framed.get_parent() != null and not framed.get_parent() is VBoxContainer:
		framed = framed.get_parent()
	var col := framed.get_parent()
	var ring := GridContainer.new()
	ring.name = "Ring"
	ring.columns = 3
	UiTheme.gaps(ring, 8, 4)
	col.add_child(ring)
	col.move_child(ring, framed.get_index())
	var around := {}
	if _table.kind == HandsTable.PICNIC:
		for at in [1, 5, 7, 3]:
			var who := _label("", 22, UiPalette.FG)
			who.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			around[at] = who
			_guests.append(who)
	else:
		for at in [3, 5]:
			var bank := _label(UiText.pick(T["bank"]), 20, UiPalette.FG)
			bank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			around[at] = bank
	for i in 9:
		if i == 4:
			framed.reparent(ring, false)
		else:
			ring.add_child(around.get(i, Control.new()) if around.has(i) else Control.new())
	_refresh()


#region 公开动作
## 收工。成了由结果页说得了什么；不成说原因
func push() -> bool:
	var why := flow.finish_hands([prize] if _table.kind == HandsTable.BRIDGE else hearts)
	if FAILED_HANDS.has(why):
		warn(UiText.pick(FAILED_HANDS[why]))
	return why == ""


## 第 [param i] 个洞换另一种报酬
func toggle(i: int) -> void:
	if hearts.has(i):
		hearts.erase(i)
	elif _hearts_wanted() < flow.run.vitality.maximum - flow.run.vitality.current:
		hearts.append(i)
	else:
		say(UiText.pick(T["full"]))
	_refresh()


## 箱子里换挑第 [param i] 件
func choose(i: int) -> void:
	if _tiles[i].def == null:
		return
	prize = i
	_refresh()
#endregion


func _show_prize(tile: Prize) -> void:
	if tile.def == null:
		return
	var rect := tile.get_global_rect()
	_tip.show_kind(tile.def, rect.end, rect, true)


## 堵上了的洞里有几个要体力
func _hearts_wanted() -> int:
	var filled: Array = _table.judge()["filled"]
	return hearts.filter(func(i: int) -> bool: return filled[i]).size()


func _why(key: String, inst: ItemInstance) -> String:
	if WHY_HANDS.has(key):
		return UiText.pick(WHY_HANDS[key]) % Names.of(inst.def)
	return super._why(key, inst)


func _refresh() -> void:
	var got := _table.judge()
	_push.disabled = not bool(got["ok"])
	var marks := {}
	if DOOMED.has(_table.kind):
		for inst: ItemInstance in got["doomed"]:
			marks[inst.uid] = UiText.pick(DOOMED[_table.kind])
	_view.first_marks = marks
	match _table.kind:
		HandsTable.BRIDGE:
			_state.text = UiText.pick(T["apart"] if not got["joined"] else T["light"] if got["light"] else T["joined"])
			_fill_box(bool(got["ok"]))
		HandsTable.SCALE:
			var tail := "" if int(got["off"]) > HandsTable.SCALE_SLACK else UiText.pick({"zh": "，", "en": ": "}) + UiText.pick(T["even"] if int(got["off"]) == 0 else T["near"])
			_state.text = UiText.pick(T["weigh"]) % [got["weight"], got["want"]] + tail
		HandsTable.WINDOW:
			var filled: Array = got["filled"]
			_state.text = UiText.pick(T["filled"]) % filled.count(true)
			for i in _hole_keys.size():
				_hole_keys[i].text = UiText.pick(T["heart"] if hearts.has(i) else T["coin"])
				_hole_keys[i].tooltip_text = UiText.pick(T["hole"]) % (i + 1) + "\n" + UiText.pick(T["swap"])
				_hole_keys[i].disabled = not filled[i]
		HandsTable.PICNIC:
			var fed: Array = got["fed"]
			_state.text = UiText.pick(T["fed"]) % fed.count(true)
			for i in _guests.size():
				_guests[i].text = "●" if fed[i] else "○"


## 箱子里画现在这样摆能挑的那几件；还没连上是空箱子
func _fill_box(ok: bool) -> void:
	var box := _table.box_now()
	var some: Array = box.get("items", [])
	prize = clampi(prize, 0, maxi(0, some.size() - 1))
	for i in _tiles.size():
		var tile := _tiles[i]
		tile.def = flow.run.items.get_def(some[i]) if i < some.size() else null
		tile.text = UiText.pick(T["gold"]) % box["coins"] if i == 0 and int(box.get("coins", 0)) > 0 else ""
		tile.visible = box.is_empty() or tile.def != null or tile.text != ""
		tile.picked = i == prize
		tile.lit = ok


## 窗上不是洞的地方画成墙，洞留空、描一圈边
class Wall extends Control:
	const FILL := Color("6b4a30")
	const EDGE := Color("2f2014")

	var view: InventoryView = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var grid := view.inventory
		var one := Vector2.ONE * view.cell_px
		for y in grid.size.y:
			for x in grid.size.x:
				if grid.is_blocked(Vector2i(x, y)):
					draw_rect(Rect2(view.cell_origin_px(Vector2i(x, y)), one).grow(0.5), FILL)
		for y in grid.size.y:
			for x in grid.size.x:
				var c := Vector2i(x, y)
				if grid.is_blocked(c):
					continue
				var a := view.cell_origin_px(c)
				for side: Array in [[Vector2i.UP, a, a + Vector2(one.x, 0)], [Vector2i.DOWN, a + Vector2(0, one.y), a + one], [Vector2i.LEFT, a, a + Vector2(0, one.y)], [Vector2i.RIGHT, a + Vector2(one.x, 0), a + one]]:
					if not grid.in_bounds(c + side[0]) or grid.is_blocked(c + side[0]):
						draw_line(side[1], side[2], EDGE, 3.0)


## 箱子里的一样东西：现在拿得到的亮着，挑中的描金边
class Prize extends BaseButton:
	const SIDE := 64.0
	const PAPER := Color("e6d8b8")
	const EDGE := Color("7a6244")
	const GOLD := Color("c8881c")
	const INK := Color("2b2118")

	var def: ItemDef = null:
		set(v):
			def = v
			queue_redraw()
	var text := "":
		set(v):
			text = v
			queue_redraw()
	var picked := false:
		set(v):
			picked = v
			queue_redraw()
	var lit := false:
		set(v):
			lit = v
			modulate.a = 1.0 if v else 0.45

	func _init() -> void:
		custom_minimum_size = Vector2(SIDE, SIDE)
		focus_mode = Control.FOCUS_NONE
		modulate.a = 0.45

	func _draw() -> void:
		var all := Rect2(Vector2.ZERO, size)
		draw_rect(all, PAPER)
		var on := picked and lit
		draw_rect(all.grow(-1.5 if on else -0.5), GOLD if on else EDGE, false, 3.0 if on else 1.0)
		if def != null:
			var art := ItemPainter.art_of(def, SIDE)
			if art != null:
				var full := art.get_size()
				var shown := full * minf((SIDE - 12.0) / full.x, (SIDE - 12.0) / full.y)
				draw_texture_rect(art, Rect2((size - shown) / 2.0, shown), false)
				return
		var words := Names.of(def) if def != null else text     # 还没有图的写名字
		if words != "":
			var font := get_theme_default_font()
			var px := UiTheme.sz(16 if def == null else 13)
			var lines := TextParagraph.new()
			lines.width = size.x - 6.0
			lines.max_lines_visible = 3
			lines.alignment = HORIZONTAL_ALIGNMENT_CENTER
			lines.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
			lines.add_string(words, font, px)
			lines.draw(get_canvas_item(), Vector2(3.0, (size.y - lines.get_size().y) / 2.0), INK)

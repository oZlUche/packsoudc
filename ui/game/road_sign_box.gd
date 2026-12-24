## SIGN-01 牌子的两个窗：站在清掉的点上立一块（[method plant]），走到牌子跟前看一眼（[method read]）。规则都在 [RoadSigns]
class_name RoadSignBox
extends VBoxContainer

const Board := preload("res://ui/widgets/sign_board.gd")
const KEY := Vector2(180, 50)

signal planted(tiles: Array, swap: int)
signal gathered
signal closed

var board: Control = null
var swap := -1
var _uses: VBoxContainer
var _ok: Button


static func make() -> RoadSignBox:
	var me := RoadSignBox.new()
	UiTheme.spacing(me, 14)
	return me


## [param old] = 这张图上已经立着的（满了才要挑一块换掉）
func plant(run: RunState, old: Array) -> void:
	board = Board.make([], [], true)
	board.changed.connect(_sync)
	KeyWalk.home(board, 1)     # 还没拼时【立起来】是灰的
	add_child(board)
	_uses = UiTheme.vbox(4)
	_uses.name = "Uses"
	_uses.custom_minimum_size.y = 112     # 拼上拿下，窗不跳
	add_child(_uses)
	if old.size() >= RoadSigns.KEEP:
		add_child(_line(UiText.t("sign.swap")))
		var row := UiTheme.vbox(6)
		row.name = "Swap"
		add_child(row)
		var group := ButtonGroup.new()
		for i in old.size():
			var b := UiTheme.make_stone_button(RoadSignText.sentence(old[i]), _pick.bind(i), false, Vector2(420, 44), 17)
			b.name = "Old%d" % i
			b.toggle_mode = true
			b.button_group = group
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			row.add_child(b)
	var wood := RoadSigns.wood(run)
	if wood != null:
		add_child(_line(UiText.t("sign.cost") % Names.of(wood.def)))
	_ok = _keys([[UiText.t("sign.plant"), func() -> void: planted.emit(board.tiles, maxi(swap, 0)), "Plant"], [UiText.t("sign.cancel"), closed.emit, "Cancel"]])[0]
	_need_swap = old.size() >= RoadSigns.KEEP
	_sync()


var _need_swap := false


func _pick(i: int) -> void:
	swap = i
	_sync()


func _sync() -> void:
	UiTheme.clear_children(_uses)
	for t: Array in RoadSigns.in_order(board.tiles):
		_uses.add_child(_line("%s　%s" % [RoadSignText.tile(t[0]), RoadSignText.use(t[0])], 16))
	_ok.disabled = board.tiles.is_empty() or (_need_swap and swap < 0)


## 走到了：板、旁边的字；还没用过的「歇一会儿」给一个键
func read(run: RunState, row: Dictionary) -> void:
	board = Board.make(row["tiles"], row["used"], false)
	add_child(board)
	for text in RoadSignText.notes(row):
		add_child(_line(text))
	var keys: Array = [[UiText.t("sign.ok"), closed.emit, "Ok"]]
	if RoadSigns.can_gather(run):
		add_child(_line(RoadSignText.use(RoadSigns.REST)))
		keys.push_front([gather_text(run), gathered.emit, "Gather"])
	_keys(keys)


static func gather_text(run: RunState) -> String:
	return UiText.t("sign.gather") % RoadSigns.left_count(run)


func _keys(rows: Array) -> Array[Button]:
	var out: Array[Button] = []
	var line := UiTheme.hbox(12)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(line)
	for r: Array in rows:
		var b := UiTheme.make_stone_button(r[0], r[1], out.is_empty(), KEY, 19)
		b.name = r[2]
		line.add_child(b)
		out.append(b)
	return out


func _line(text: String, size_px: int = 18) -> Label:
	var l := UiTheme.make_wrapped(text, size_px, StoneKit.TEXT, 560.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

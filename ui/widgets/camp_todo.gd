## 导航稿（作者 12-21）：基地总览右下那张「回营事项」—— 带回来还没入库的、熟了没收的、能完成的委托、没领的赠礼，一项一颗键直达那页；
## 下面深石板列手上的委托做到哪了（最多 [constant SHOWN] 份）。右上小签写几项待办，一项都没有不挂
class_name CampTodo
extends StonePanel

signal picked(key: String)

const WIDTH := ExpeditionBoard.WIDTH
const SHOWN := 3
const KEY_H := 44.0

var flow: GameFlow = null
var _count: StonePanel = null
var _items: VBoxContainer = null
var _slate: StonePanel = null
var _rows: VBoxContainer = null


func setup(p_flow: GameFlow) -> CampTodo:
	flow = p_flow
	name = "CampTodo"
	UiTheme.stone(self, UiTheme.ART_STONE_FRAME, 18)
	custom_minimum_size.x = WIDTH
	var col := UiTheme.vbox(8)
	add_child(col)
	var head := UiTheme.hbox(12)
	col.add_child(head)
	head.add_child(StoneKit.tag(UiText.t("meta.todo")))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	_count = StoneKit.tag("")
	head.add_child(_count)
	_items = UiTheme.vbox(6)
	col.add_child(_items)
	_slate = StoneKit.slate(14)
	col.add_child(_slate)
	_rows = UiTheme.vbox(4)
	_slate.add_child(_rows)
	refresh()
	return self


## 现在的待办：[[字, 右边的数, 去哪页], ...]
func todo() -> Array:
	var out: Array = []
	var m := flow.meta
	if m.has_pending_board():
		out.append([UiText.t("meta.todo_loot"), UiText.count(m.board.item_count(), "unit.item"), "warehouse"])
	if not flow.commissions_visible():
		return out
	if flow.nursery_ripe():
		out.append([UiText.t("nursery.title"), UiText.t("nursery.ripe"), "nursery"])
	var done := Commissions.finishable_count(m.commissions)
	if done > 0:
		out.append([UiText.t("commission.done_mark"), str(done), "commissions"])
	var gifts := Commissions.gifts_due_total(m)
	if gifts > 0:
		out.append([UiText.t("meta.todo_gift"), str(gifts), "commission_reputation"])
	return out


func refresh() -> void:
	UiTheme.clear_children(_items)
	UiTheme.clear_children(_rows)
	var list := todo()
	_count.visible = not list.is_empty()
	(_count.get_node("Text") as Label).text = UiText.t("meta.todo_count") % list.size()
	for i in list.size():
		var row: Array = list[i]
		var key := String(row[2])
		var b := UiTheme.make_stone_button(String(row[0]), func(): picked.emit(key), i == 0, Vector2(0, KEY_H), 18)
		b.name = "Todo_" + key
		b.size_flags_horizontal = Control.SIZE_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var n := UiTheme.make_label(String(row[1]), 18, StoneKit.GOLD if i == 0 else UiTheme.STONE_INK)
		UiTheme.fixed_color(n, StoneKit.GOLD if i == 0 else UiTheme.STONE_INK)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		n.offset_right = -16.0
		b.add_child(n)
		_items.add_child(b)
	for line in task_lines().slice(0, SHOWN if list.size() <= 3 else 1):     # 四样待办都来时，委托让位，整列不出屏
		_rows.add_child(StoneKit.row(line[0], line[1]))
	_slate.visible = _rows.get_child_count() > 0 or list.is_empty()
	if _rows.get_child_count() == 0:
		_rows.add_child(UiTheme.make_label(UiText.t("meta.none_yet"), StoneKit.ROW_FONT, StoneKit.DIM))


## 手上的委托：[[名字, 做了几 / 要几], ...]
func task_lines() -> Array:
	var out: Array = []
	if not flow.commissions_visible():
		return out
	var book := flow.meta.commissions
	for id in book.taken():
		var d := Commissions.def(id)
		var at := Commissions.current_stage(book, id)
		if d == null or at < 0 or at >= d.stages.size():
			continue
		out.append([Names.of(d), "%d / %d" % [int(book.entry(id).get("progress", 0)), d.stages[at].count]])
		if out.size() >= SHOWN:
			break
	return out

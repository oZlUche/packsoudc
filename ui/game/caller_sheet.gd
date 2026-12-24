## GATE-01：和门口那位说话的那一页 —— 他说一句，下面两三个选项；要给东西的先挑一件；两个孩子的赌当场猜。
## 结清了发 [signal done]（给了哪几件、得了多少金币），由营地屏合上、弹「获得」
extends VBoxContainer

signal done(got: Array[ItemDef], funds: int)

const Figure := preload("res://ui/widgets/caller_figure.gd")
const WIDTH := 620.0
const TILE := 84.0
const INK := Color("3a2a1c")
const DIM_INK := Color("5f4a35")

var flow: GameFlow = null
var _body: VBoxContainer = null


func setup(p_flow: GameFlow) -> void:
	flow = p_flow
	name = "CallerBody"
	custom_minimum_size.x = WIDTH
	var id := flow.caller()
	var paper := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_PARCHMENT, 34, 26, 34, 30)
	UiTheme.set_tone(paper, UiTheme.tone_of(UiTheme.PANEL_PARCHMENT))
	add_child(paper)
	var col := UiTheme.vbox(16)
	paper.add_child(col)
	var head := UiTheme.hbox(20)
	col.add_child(head)
	head.add_child(Portrait.new(id))
	var says := UiTheme.make_wrapped(GateCallers.says(id), 21, INK, WIDTH - 150.0)
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(says)
	_body = UiTheme.vbox(8)
	col.add_child(_body)
	if GateCallers.bet(flow.meta).is_empty():
		show_choices()
	else:
		show_bet("")


func show_choices() -> void:
	UiTheme.clear_children(_body)
	for c in GateCallers.choices(flow.meta, flow.items):
		var key := UiTheme.make_stone_button(String(c["text"]), choose.bind(String(c["key"]), c["want"]), false, Vector2(WIDTH, 50), 19)
		key.name = "Pick_" + String(c["key"])
		key.disabled = c["why"] != ""
		_body.add_child(key)
		var small := String(c["note"]) if c["why"] == "" else ("%s　%s" % [c["note"], c["why"]]).strip_edges()
		if small != "":
			_body.add_child(_small(small))


func _small(text: String) -> Label:
	var l := UiTheme.make_wrapped(text, 16, DIM_INK, WIDTH)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func choose(key: String, want: StringName = &"") -> void:
	if want != &"":
		_pick_item(key, want)
	else:
		_settle(flow.answer_caller(key))


## 挑哪一件给他
func _pick_item(key: String, want: StringName) -> void:
	UiTheme.clear_children(_body)
	_body.add_child(_small(UiText.t("gate.pick_" + String(want))))
	var scroll := UiTheme.vscroll()
	scroll.custom_minimum_size = Vector2(WIDTH, 260)
	_body.add_child(scroll)
	var grid := UiTheme.hflow(10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(grid)
	for inst in GateCallers.givable(flow.meta, want, flow.items):
		var b := UiTheme.make_stone_button(Names.of(inst.def), give.bind(key, inst.uid), false, Vector2(TILE * 2.2, TILE), 16)
		b.name = "Give_%d" % inst.uid
		b.icon = ItemPainter.art_of(inst.def, 48.0, ItemPainter.variant_of(inst))
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 48)
		grid.add_child(b)
	_body.add_child(UiTheme.make_stone_button(UiText.t("gate.back"), show_choices))


func give(key: String, uid: int) -> void:
	_settle(flow.answer_caller(key, uid))


func _settle(out: Dictionary) -> void:
	if not out["ok"]:
		show_choices()
	elif out["bet"]:
		show_bet("")
	elif out["say"] != "":
		_say(String(out["say"]))
	else:
		done.emit(out["got"], int(out["funds"]))


## 念给玩家的一句，看完再合上
func _say(text: String) -> void:
	UiTheme.clear_children(_body)
	var l := UiTheme.make_wrapped(text, 21, INK, WIDTH)
	l.name = "Said"
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_body.add_child(l)
	var ok := UiTheme.make_stone_button(UiText.t("arrive.ok"), func(): done.emit([] as Array[ItemDef], 0), false, Vector2(160, 46), 18)
	ok.name = "Ok"
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_body.add_child(ok)


#region 两个一样的孩子
func show_bet(said: String) -> void:
	UiTheme.clear_children(_body)
	var b := GateCallers.bet(flow.meta)
	var tally := UiText.t("gate.tally") % [int(b["hits"]), int(b["tries"]) - int(b["hits"])]
	_body.add_child(_small(tally if said == "" else "%s　%s" % [said, tally]))
	_body.add_child(_small(UiText.t("gate.twin_ask")))
	var row := UiTheme.hbox(20)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_body.add_child(row)
	for side in 2:
		var key := UiTheme.make_stone_button(UiText.t("gate.left" if side == 0 else "gate.right"), guess.bind(side), false, Vector2(240, 50), 19)
		key.name = "Guess_%d" % side
		row.add_child(key)


func guess(side: int) -> void:
	var out := flow.guess_twin(side)
	if out.is_empty():
		return
	if out["over"]:
		_say(UiText.t("gate.won") % (GateCallers.BET * 2) if out["won"] else UiText.t("gate.lost"))
	else:
		show_bet(UiText.t("gate.hit" if out["hit"] else "gate.miss"))
#endregion


class Portrait extends Control:
	var who: StringName

	func _init(id: StringName) -> void:
		who = id
		custom_minimum_size = Vector2(120, 132)

	func _draw() -> void:
		Figure.paint(self, who, Rect2(Vector2.ZERO, size))

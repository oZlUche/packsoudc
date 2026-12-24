## 食堂【烤肉】（食堂稿第二轮）：食材仓库里的生肉一种一行，各烤几件；底下写烤出来什么。打开就全选着，点一下照旧全烤
class_name RoastSheet
extends RefCounted

const ICON := 42.0
const ROW := Vector2(520, 52)
const LIST_H := 360.0


## 点了【烤】调 [param go]（`{生肉 id: 件数}`）；没有生肉 = 不开，返回 null
static func open(anchor: Control, flow: GameFlow, go: Callable) -> NoticeModal:
	var have := Roast.raw_in_pantry(flow.meta)
	if have.is_empty():
		return null
	var want := have.duplicate()
	var m := NoticeModal.open(anchor, UiText.t("canteen.roast"), "", [[UiText.t("hand_in.cancel"), Callable(), false],
		[UiText.t("canteen.roast"), func(): go.call(want), true]])
	m.name = "RoastSheet"
	var col := m.frame.content.get_child(0) as VBoxContainer
	(col.get_child(0) as Control).visible = false     # 没有正文，换成下面两块石板
	var list := StoneKit.slate(14)
	list.name = "Raw"
	col.add_child(list)
	col.move_child(list, 1)
	var scroll := UiTheme.vscroll()
	scroll.custom_minimum_size.y = minf(LIST_H, have.size() * (ROW.y + 4.0))
	list.add_child(scroll)
	var rows := UiTheme.vbox(4)
	scroll.add_child(rows)
	var made := StoneKit.slate(14)
	made.name = "Made"
	col.add_child(made)
	col.move_child(made, 2)
	var out := UiTheme.make_label("", 18, StoneKit.TEXT)
	out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.add_child(out)
	var steppers := {}
	var show_all := func() -> void:
		var got := {}
		var total := 0
		for id: StringName in have:
			(steppers[id] as CountStepper).show_count(int(want[id]), int(want[id]) < int(have[id]))
			total += int(want[id])
			var cooked := Roast.roast_id(flow.items.get_def(id))
			if int(want[id]) > 0:
				got[cooked] = int(got.get(cooked, 0)) + int(want[id])
		var parts: Array[String] = []
		for id: StringName in got:
			parts.append("%s ×%d" % [Names.of(flow.items.get_def(id)), int(got[id])])
		out.text = "→ " + UiText.t("tip.list_sep").join(parts) if not parts.is_empty() else ""
		m.keys[1].disabled = total == 0
	for id: StringName in have:
		var def := flow.items.get_def(id)
		var row := UiTheme.hbox(12)
		row.custom_minimum_size = ROW
		rows.add_child(row)
		var icon := ForgeDrawer.MatIcon.new()
		icon.def = def
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(icon)
		var name_ := UiTheme.fixed_color(UiTheme.make_label(Names.of(def), 18, StoneKit.TEXT), StoneKit.TEXT)
		name_.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(name_)
		row.add_child(UiTheme.fixed_color(UiTheme.make_label(str(have[id]), 18, StoneKit.DIM), StoneKit.DIM))
		var s := CountStepper.new()
		s.name = "Roast_" + String(id)
		s.wanted.connect(func(n: int):
			want[id] = mini(n, int(have[id]))
			show_all.call())
		steppers[id] = s
		row.add_child(s)
	show_all.call()
	return m

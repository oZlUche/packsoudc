## 神牌图鉴（万神院稿第七轮定稿）：万神院里一位神的牌，六张一行。有升级版的和原牌算一张，点一下翻面；停上去写完整的效果和出现条件。
## 顶上按选没选过、哪一类筛，【战绩】把效果换成选择次数、胜率、通关率，开着时才有排序。战绩见 [CardTally]
class_name GodCardsWindow
extends ColorRect

const COLUMNS := 6
const GAP := 14
const SHELF_H := 626.0
const FILTERS := ["all", "used", "unused"]
const KINDS := ["all", "basic", "qual", "upgrade"]
const SORTS := ["none", "picks", "wins", "clears"]
const KEY := Vector2(0, 38)

var flow: GameFlow = null
var god: StringName = &""
var filter := "all"
var kind := "all"
var sort_by := "none"
var stats := false
var grid: GridContainer = null
var tip: HoverTip = null
var _keys := {}
var _sort_row: HBoxContainer = null
var _title: OverlayFrame = null


## 盖在 [param host]（基地那一屏）上
static func open(host: Control, p_flow: GameFlow, p_god: StringName) -> GodCardsWindow:
	var w := GodCardsWindow.new()
	w.name = "GodCardsWindow"
	w.flow = p_flow
	w.god = p_god
	w.color = NoticeModal.SHADE
	w.z_index = 10
	w.set_anchors_preset(Control.PRESET_FULL_RECT)
	w._build()
	host.add_child(w)
	ModalFocus.open(w)
	return w


func close() -> void:
	if is_queued_for_deletion():
		return
	ModalFocus.close(self)
	if get_parent() != null:
		get_parent().remove_child(self)
	queue_free()


## 图鉴里的牌，原牌和升级版一组；[code]hidden[/code] 的（初种后几阶、临时位）不列
static func groups(p_god: StringName) -> Array[Array]:
	var rules := LevelRules.load_rules()
	var out: Array[Array] = []
	var at := {}
	for id: String in rules.cards:
		var row := rules.card(StringName(id))
		if rules.god_of(StringName(id)) != p_god or bool(row.get("hidden", false)):
			continue
		var base := String(row.get("upgrade_of", ""))
		if base != "" and at.has(base):
			out[at[base]].append(StringName(id))
		else:
			at[id] = out.size()
			out.append([StringName(id)])
	return out


func _build() -> void:
	gui_input.connect(func(e: InputEvent):     # 点窗外 = 关
		if e is InputEventMouseButton and e.pressed:
			close())
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_title = OverlayFrame.new(16)
	center.add_child(_title)
	_title.add_slot(KeyWalk.aside(UiTheme.make_stone_button(UiText.t("meta.close"), close)))
	var col := UiTheme.vbox(12)
	_title.content.add_child(col)
	var bar := UiTheme.hbox(8)
	col.add_child(bar)
	_chips(bar, "filter", FILTERS, func(k: String): filter = k)
	bar.add_child(_space())
	_chips(bar, "kind", KINDS, func(k: String): kind = k)
	bar.add_child(_space())
	_sort_row = UiTheme.hbox(8)
	bar.add_child(_sort_row)
	_chips(_sort_row, "sort", SORTS, func(k: String): sort_by = k)
	var st := StoneChip.make(UiText.t("gods.stats"), toggle_stats)
	st.name = "Stats"
	st.custom_minimum_size = KEY
	bar.add_child(st)
	_keys["stats"] = st
	var scroll := UiTheme.vscroll()
	scroll.name = "Cards"
	scroll.custom_minimum_size = Vector2(COLUMNS * (GodCardTile.SIZE.x + GAP) + 12.0, SHELF_H)
	col.add_child(scroll)
	grid = UiTheme.grid(COLUMNS, GAP)
	scroll.add_child(grid)
	tip = HoverTip.new()
	add_child(tip)
	refresh()


func _space() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _chips(row: Control, set_name_: String, keys: Array, pick: Callable) -> void:
	for k: String in keys:
		var b := StoneChip.make(UiText.t("gods.%s_%s" % [set_name_, k]), func():
			pick.call(k)
			refresh())
		b.name = "%s_%s" % [set_name_.capitalize(), k]
		b.custom_minimum_size = KEY
		row.add_child(b)
		_keys[set_name_ + "/" + k] = b


func toggle_stats() -> void:
	stats = not stats
	if not stats:
		sort_by = "none"
	refresh()


func _fits(id: StringName) -> bool:
	var rules := LevelRules.load_rules()
	var up := String(rules.card(id).get("upgrade_of", "")) != ""
	var own := "upgrade" if up else ("qual" if rules.is_qual(id) else "basic")
	var used := CardTally.of(flow.meta.card_tally, id)[CardTally.PICKS] > 0
	return (kind == "all" or kind == own) and (filter == "all" or used == (filter == "used"))


## 现在列着的，一组写成 [各版本, 先翻到第几张]
func listed() -> Array[Array]:
	var out: Array[Array] = []
	for g in groups(god):
		for i in g.size():
			if _fits(g[i]):
				out.append([g, i])
				break
	if sort_by != "none":
		var worth := func(e: Array) -> float:
			var row := CardTally.of(flow.meta.card_tally, e[0][e[1]])
			if sort_by == "picks":
				return row[CardTally.PICKS]
			return float(row[CardTally.WINS if sort_by == "wins" else CardTally.CLEARS]) / row[CardTally.RUNS] if row[CardTally.RUNS] > 0 else -1.0
		var order := {}
		for i in out.size():
			order[out[i][0][0]] = i     # 一样的照牌表的先后
		out.sort_custom(func(a: Array, b: Array) -> bool:
			var x: float = worth.call(a)
			var y: float = worth.call(b)
			return x > y if x != y else int(order[a[0][0]]) < int(order[b[0][0]]))
	return out


func refresh() -> void:
	tip.hide_tip()
	var def := flow.faith_defs.get(god, null) as FaithDef
	var list := listed()
	_title.set_title("%s · %s　%d" % [Names.of(def) if def != null else String(god), UiText.t("gods.title"), list.size()])
	for k: String in _keys:
		var parts := k.split("/")
		var on := stats
		if parts.size() > 1:
			on = parts[1] == {"filter": filter, "kind": kind, "sort": sort_by}[parts[0]]
		(_keys[k] as Button).set_pressed_no_signal(on)
	_sort_row.visible = stats
	UiTheme.clear_children(grid)
	for e in list:
		var versions: Array[StringName] = []
		versions.assign(e[0])
		var t := GodCardTile.make(flow, versions, e[1])
		if stats:
			t.show_stats = true
			t.redraw()
		t.mouse_entered.connect(_show_tip.bind(t))
		t.mouse_exited.connect(tip.release)
		t.pressed.connect(_show_tip.bind(t))
		grid.add_child(t)


## 停上去：牌名、哪一类、完整的效果、什么时候会出
func _show_tip(t: GodCardTile) -> void:
	var id := t.card()
	tip.show_status({"head": "%s　%s" % [GodCardTile.name_of(flow, id), GodCardTile.kind_text(id)],
		"body": GodCardTile.text_of(flow, id) + "\n" + when_text(id)}, t.global_position + Vector2(t.size.x, 0))


## 这张牌什么时候会出
func when_text(id: StringName) -> String:
	var rules := LevelRules.load_rules()
	var row := rules.card(id)
	var need := String(row.get("upgrade_of", row.get("after", "")))
	var lines := PackedStringArray()
	if need != "":
		lines.append(UiText.t("gods.needs") % GodCardTile.name_of(flow, StringName(need)))
	else:
		lines.append(UiText.t("gods.at_qual" if rules.is_qual(id) else "gods.at_basic"))
	var out: Array = row.get("excludes", [])
	if not out.is_empty():
		lines.append(UiText.t("gods.excludes") % UiText.t("tip.list_sep").join(out.map(func(k) -> String: return GodCardTile.name_of(flow, StringName(String(k))))))
	return "\n".join(lines)

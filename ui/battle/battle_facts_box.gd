## P04-4（A9）：战后事实那一小块（最多两行，[PostBattleFacts]）。深底、和战记同一块底；
## 一行一颗平键，点了发 [signal fact_pressed]，宿主把战记跳到那一刻。没有事实就整块藏着（不报空话）
class_name BattleFactsBox
extends PanelContainer

signal fact_pressed(fact: Dictionary)

const FONT := 15

var _rows: VBoxContainer
## P07-1D：大地守护那一行最宽能有多宽（宿主按左半边留出来的地方给；0 = 不限）。超了就折行，不钻到「继续」底下
var wrap_width := 0.0:
	set(v):
		if is_equal_approx(v, wrap_width):
			return
		wrap_width = v
		_rewrap()
var _facts: Array[Dictionary] = []


func _init() -> void:
	UiTheme.panel_margins(self, UiTheme.PANEL_TOOLTIP, UiTheme.TOOLTIP_MARGIN, 4, UiTheme.TOOLTIP_MARGIN, 4)
	UiTheme.set_tone(self, UiTheme.TONE_DARK)
	name = "BattleFacts"
	_rows = UiTheme.vbox(0)
	add_child(_rows)
	visible = false


## 换成这一场的事实；[param names]：uid → 显示名（点名用，查不到只报原因）
func show_facts(list: Array[Dictionary], names: Dictionary = {}) -> void:
	_facts = list.duplicate(true)
	UiTheme.clear_children(_rows)
	for f in _facts:
		var fact := f
		if StringName(String(fact.get("kind", ""))) == PostBattleFacts.EARTH:     # P07-1D：没有战记证据可跳，只是一行字
			var l := UiTheme.make_label(PostBattleFacts.text(fact, names), FONT)
			l.name = "EarthFound" if bool((fact.get("earth", {}) as Dictionary).get("found", false)) else "EarthFact"     # P07-1E：首次那一行另起名
			l.set_meta(&"fact", fact)
			_rows.add_child(l)
			_wrap(l)
			_earth_detail(fact, names)     # P07-L1-02
			continue
		var b := UiTheme.make_button(PostBattleFacts.text(fact, names), func() -> void: fact_pressed.emit(fact), UiTheme.TIER_PLAIN, FONT)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = UiText.t("fact.tip")
		b.set_meta(&"fact", fact)
		_rows.add_child(b)
		_wrap(b)     # QA-Earth-Facts：原有的反馈超宽也折行（大字号英文），不越过「继续」
	visible = not _facts.is_empty()


## P07-L1-02：大地守护那一行下面一颗【明细】，点开每面盾两行（格挡层的变化、这一层本场实际挡下多少 / 未触发）；只读这一场的记录
func _earth_detail(fact: Dictionary, names: Dictionary) -> void:
	var rows: Array = fact.get("block", [])
	if rows.is_empty():
		return
	var ev: Dictionary = fact.get("earth", {})
	var box := UiTheme.vbox(0)
	box.name = "BlockDetail"
	box.visible = false
	for r in rows:
		var row := r as Dictionary
		var who := PostBattleFacts._name_of(ev, String(row["side"]), names)
		if PostBattleFacts._name_of(ev, "from", names) == PostBattleFacts._name_of(ev, "to", names):
			var cell: Array = ev.get(String(row["side"]) + "_cell", [0, 0])
			who = UiText.t("fact.earth_at") % [who, int(cell[0]), int(cell[1])]
		for s in P07EarthBlock.detail_lines(row, who):
			var dl := UiTheme.make_label(s, FONT - 1)
			dl.name = "BlockDetailLine"
			box.add_child(dl)
			_wrap(dl)
	var key := UiTheme.make_button(P07EarthBlock.tx("detail_key"), func() -> void: _toggle_detail(box), UiTheme.TIER_PLAIN, FONT - 1)
	key.name = "BlockDetailKey"
	key.flat = true
	key.focus_mode = Control.FOCUS_NONE
	key.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.set_meta(&"key", key)
	_rows.add_child(key)
	_rows.add_child(box)


func _toggle_detail(box: Control) -> void:
	box.visible = not box.visible
	var key := box.get_meta(&"key") as Button
	if key != null:
		key.text = P07EarthBlock.tx("why_hide" if box.visible else "detail_key")


func _rewrap() -> void:
	if _rows == null:
		return
	for c in _rows.get_children():
		if c is Label or c is Button:
			_wrap(c)


## 先按一行量；比 [member wrap_width] 宽才折行（按那个宽）。字行（Label）和反馈键（Button）一样处理
func _wrap(l: Control) -> void:
	l.set(&"autowrap_mode", TextServer.AUTOWRAP_OFF)
	l.custom_minimum_size.x = 0.0
	var natural := l.get_combined_minimum_size().x
	if wrap_width > 0.0 and natural > wrap_width:
		l.set(&"autowrap_mode", TextServer.AUTOWRAP_WORD_SMART)
		l.custom_minimum_size.x = wrap_width


func clear() -> void:
	show_facts([] as Array[Dictionary])


## 现在挂着的事实（测试看）
func facts() -> Array[Dictionary]:
	return _facts


## 每行的键（测试点它）
func buttons() -> Array[Button]:
	var out: Array[Button] = []
	for c in _rows.get_children():
		if c is Button and not c.is_queued_for_deletion():
			out.append(c)
	return out

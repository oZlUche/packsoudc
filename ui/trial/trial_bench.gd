## 477：试用台 —— 挑一个环节（事件、战斗、商店……），直接进正式游戏里那一个点，不用从开局走过去。
##
## 只负责填 [NodeTrial] 的那份字典、切到游戏；开局、走过去都在 [method NodeTrial.enter]。F1 回来，挑的都还在。
extends Control

const SIDE_WIDTH := 300
const LABELS := {"event": "事件", "battle": "战斗", "elite": "精英战斗", "search": "搜索点", "shop": "商店",
	"chest": "宝箱", "rest": "休息区", "extract": "撤离结算", "core": "首领", "wagon": "货车", "walk": "走图"}
## 这两类有名单可挑；其余环节直接按章节规则来
const LISTED := {"event": "events", "battle": "enemies", "elite": "enemies", "core": "enemies"}

var spec: Dictionary = NodeTrial.DEFAULTS.duplicate()
var _flow: GameFlow = null
var _group := ButtonGroup.new()
var _filter: LineEdit
var _list: ItemList
var _ids: Array[String] = []
var _hint: Label
var _status: Label
var _items: LineEdit
var _finds_row: Control
var _temper_row: Control
var _shop_row: Control
var _rarity_row: Control
var _spot_row: Control
var _strength_row: Control
var _origin_row: Control
var _origin_btn: OptionButton
var _terrain_row: Control


func _ready() -> void:
	_flow = NodeTrial.new_flow("user://node_trial")
	if not MapPlaytest.spec.is_empty():
		spec = NodeTrial.full(MapPlaytest.spec)
	else:
		spec["seed"] = randi_range(1, 999999)
	MapPlaytest.spec = {}
	MapPlaytest.playing = false
	MapPlaytest.back = MapPlaytest.EDITOR
	_build()
	_pick_kind(String(spec["kind"]), String(spec["id"]))
	StandaloneEditor.setup(self, "试用台")


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		get_tree().quit()


func _exit_tree() -> void:
	get_tree().auto_accept_quit = true     # 单独打开时关窗口由这里接；换到游戏之后还给引擎


## 进游戏试这一个环节。写错了返回 false，原因写在按键下面
func start() -> bool:
	var why := NodeTrial.refusal(_flow, spec)
	if why != "":
		_status.text = why
		return false
	MapPlaytest.request(spec)
	return get_tree().change_scene_to_file(MapPlaytest.GAME) == OK


#region 搭界面
func _build() -> void:
	UiTheme.prepare_root(self)
	var row := UiTheme.hbox(0)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(row)
	row.add_child(_build_kinds())
	row.add_child(_build_list())
	row.add_child(_build_settings())


func _build_kinds() -> Control:
	var panel := ToolStyle.panel(SIDE_WIDTH)
	var col: VBoxContainer = panel.get_child(0)
	col.add_child(UiTheme.make_label("试用台", 18, UiPalette.FG))
	col.add_child(HSeparator.new())
	for kind: String in NodeTrial.KINDS:
		var type: StringName = NodeTrial.KINDS[kind]
		var b := UiTheme.make_button(LABELS[kind], _pick_kind.bind(kind, ""), UiTheme.TIER_PLAIN, 15)
		b.toggle_mode = true
		b.button_group = _group
		b.icon = MapNodeStyle.icon(type)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.set_meta(&"kind", kind)
		col.add_child(b)
	return panel


func _build_list() -> Control:
	var margin := PanelContainer.new()
	margin.theme = ToolStyle.theme()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var col := UiTheme.vbox(8)
	margin.add_child(col)
	_filter = LineEdit.new()
	_filter.placeholder_text = "按名字或 id 找"
	_filter.text_changed.connect(func(_t: String) -> void: _fill_list())
	col.add_child(_filter)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_selected.connect(func(i: int) -> void: spec["id"] = _ids[i])
	_list.item_activated.connect(func(i: int) -> void:
		spec["id"] = _ids[i]
		start())
	col.add_child(_list)
	_hint = UiTheme.make_label("按这一章的规则来，直接进去就行", 15, UiPalette.DIM)
	col.add_child(_hint)
	return margin


func _build_settings() -> Control:
	var panel := ToolStyle.panel(SIDE_WIDTH + 60)
	var col: VBoxContainer = panel.get_child(0)
	col.add_child(Control.new())
	col.get_child(0).custom_minimum_size.y = 24     # 让开右上角的返回键
	col.add_child(_choice("章节", "chapter", _flow.chapters, ""))
	col.add_child(_choice("角色", "character", _flow.characters, "这一章的第一个"))
	col.add_child(_choice("难度", "difficulty", _flow.difficulties, "不加"))
	col.add_child(_choice("信仰", "faith", _flow.faith_defs.values(), "没有"))
	col.add_child(_weather_choice())
	_items = _line("items", "标准行装")
	_items.tooltip_text = "道具名字或 id，几件用 , 隔开"
	col.add_child(_pair("带什么", _items))
	col.add_child(_number("金币", "coins", "按开局"))
	col.add_child(_number("体力", "vitality", "满"))
	_strength_row = _number("敌人强度", "strength", "按章节")
	col.add_child(_strength_row)
	_origin_row = _pair("来头", _origin_pick())
	col.add_child(_origin_row)
	_terrain_row = _pair("地形", _terrain_pick())
	col.add_child(_terrain_row)
	_finds_row = _pair("搜出", _line("finds", "一次一段用 / 隔开"))
	col.add_child(_finds_row)
	_temper_row = _pair("箱子", _temper_pick())
	col.add_child(_temper_row)
	_shop_row = _pair("商店", _shop_pick())
	col.add_child(_shop_row)
	_rarity_row = _number("稀有度", "rarity", "按规则")
	col.add_child(_rarity_row)
	_spot_row = _pair("哪一种", _spots())
	col.add_child(_spot_row)
	var hunters := CheckBox.new()
	hunters.text = "猎手会来"
	hunters.button_pressed = bool(spec["hunters"])
	hunters.toggled.connect(func(on: bool) -> void: spec["hunters"] = on)
	col.add_child(hunters)
	var dark := CheckBox.new()     # NIGHT-01
	dark.text = "夜里"
	dark.button_pressed = bool(spec["night"])
	dark.toggled.connect(func(on: bool) -> void: spec["night"] = on)
	col.add_child(dark)
	col.add_child(_number("种子", "seed", "1"))
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.make_button("进去试", start, UiTheme.TIER_PLAIN, 18))
	_status = UiTheme.make_wrapped("", 13, UiPalette.HP, SIDE_WIDTH + 30)
	col.add_child(_status)
	return panel


func _weather_choice() -> Control:
	var pick := OptionButton.new()
	pick.add_item("晴天")
	var kinds := Weather.current()
	for kind in kinds:
		pick.add_item(Weather.title(kind))
	pick.select(kinds.find(StringName(String(spec["weather"]))) + 1)
	pick.item_selected.connect(func(i: int) -> void: spec["weather"] = String(kinds[i - 1]) if i > 0 else "")
	return _pair("天候", pick)


func _pair(text: String, control: Control) -> Control:
	var row := UiTheme.hbox(8)
	var l := UiTheme.make_label(text, 14, UiPalette.DIM)
	l.custom_minimum_size.x = 80
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


## 一个下拉：[param none] = 不挑时的说法（空串 = 必须挑一个）
func _choice(text: String, key: String, defs: Array, none: String) -> Control:
	var pick := OptionButton.new()
	pick.fit_to_longest_item = false
	pick.clip_text = true
	var ids: Array[String] = []
	if none != "":
		pick.add_item(none)
		ids.append("")
	for def in defs:
		pick.add_item(Names.of(def))
		ids.append(String(def.id))
	pick.select(maxi(0, ids.find(String(spec[key]))))
	pick.item_selected.connect(func(i: int) -> void: spec[key] = ids[i])
	return _pair(text, pick)


## CHEST-01：宝箱点是哪种箱子
func _temper_pick() -> OptionButton:
	var pick := OptionButton.new()
	pick.add_item("普通箱子")
	for t in ChestTemper.ALL:
		pick.add_item(UiText.t("chest." + String(t)))
	pick.item_selected.connect(func(i: int) -> void: spec["temper"] = "" if i == 0 else String(ChestTemper.ALL[i - 1]))
	return pick


func _origin_pick() -> OptionButton:
	_origin_btn = OptionButton.new()
	_origin_btn.add_item("没有来头")
	for id in EliteOrigin.ALL:
		_origin_btn.add_item(EliteOrigin.short_name(id))
	_origin_btn.select(EliteOrigin.ALL.find(StringName(String(spec["origin"]))) + 1)
	_origin_btn.item_selected.connect(func(i: int) -> void: spec["origin"] = "" if i == 0 else String(EliteOrigin.ALL[i - 1]))
	return _origin_btn


## TERRAIN-01：普通和精英战斗脚下是什么
func _terrain_pick() -> OptionButton:
	var pick := OptionButton.new()
	pick.add_item("平地")
	for id in Terrain.ALL:
		pick.add_item(Terrain.title(id))
	pick.select(Terrain.ALL.find(StringName(String(spec["terrain"]))) + 1)
	pick.item_selected.connect(func(i: int) -> void: spec["terrain"] = "" if i == 0 else String(Terrain.ALL[i - 1]))
	return pick


## SHOP-KIND-01：普通商店还是哪种怪店
func _shop_pick() -> OptionButton:
	var pick := OptionButton.new()
	pick.add_item("普通商店")
	for t in OddShop.ALL:
		pick.add_item(OddShop.name_of(t))
	pick.item_selected.connect(func(i: int) -> void: spec["shop"] = "" if i == 0 else String(OddShop.ALL[i - 1]))
	return pick


## 普通搜索点，还是架子、枯井、兽窝
func _spots() -> Control:
	var pick := OptionButton.new()
	pick.add_item("普通搜索")
	for kind in PuzzleSpot.ALL:
		pick.add_item(SpotScreen.title_of(kind))
	pick.select(PuzzleSpot.ALL.find(String(spec["spot"])) + 1)
	pick.item_selected.connect(func(i: int) -> void: spec["spot"] = PuzzleSpot.ALL[i - 1] if i > 0 else "")
	return pick


func _line(key: String, tip: String) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = tip
	edit.text = String(spec[key])
	edit.text_changed.connect(func(t: String) -> void: spec[key] = t.strip_edges())
	return edit


## 填数字；空着 = [param unset] 说的那样（种子空着算 1）
func _number(text: String, key: String, unset: String) -> Control:
	var edit := LineEdit.new()
	edit.placeholder_text = unset
	edit.text = str(spec[key]) if int(spec[key]) >= 0 else ""
	edit.text_changed.connect(func(t: String) -> void: spec[key] = int(t) if t.is_valid_int() else int(NodeTrial.DEFAULTS[key]))
	return _pair(text, edit)
#endregion


func _pick_kind(kind: String, id: String) -> void:
	spec["kind"] = kind
	spec["id"] = id
	for b in _group.get_buttons():
		b.set_pressed_no_signal(b.get_meta(&"kind") == kind)
	var listed := LISTED.has(kind)
	_filter.visible = listed
	_list.visible = listed
	_hint.visible = not listed
	_finds_row.visible = kind == "search"
	_temper_row.visible = kind == "chest"
	_shop_row.visible = kind == "shop"
	_rarity_row.visible = kind == "chest"
	_spot_row.visible = kind == "search"
	_strength_row.visible = kind in ["battle", "elite"]
	_origin_row.visible = kind == "elite"
	_terrain_row.visible = _strength_row.visible
	if not _terrain_row.visible:
		spec["terrain"] = ""
	if kind != "elite":
		spec["origin"] = ""     # 来头只给精英
		_origin_btn.select(0)
	_status.text = ""
	_filter.text = ""
	_fill_list()


## 名单第一行是「随机」：不点名，按章节规则抽
func _fill_list() -> void:
	_list.clear()
	_ids.clear()
	if not LISTED.has(String(spec["kind"])):
		return
	_list.add_item("随机")
	_ids.append("")
	for row in _rows(String(LISTED[String(spec["kind"])])):
		var word := _filter.text.strip_edges()
		if word != "" and not (row[0] as String).contains(word) and not (row[1] as String).contains(word):
			continue
		_list.add_item("%s　%s" % [row[1], row[0]])
		_ids.append(row[0])
	var at := _ids.find(String(spec["id"]))
	if at >= 0:
		_list.select(at)
		_list.ensure_current_is_visible()


func _rows(what: String) -> Array:
	var out := []
	if what == "events":
		for id in _flow.event_defs:
			out.append([String(id), String((_flow.event_defs[id] as EventDef).title)])
	else:
		for id in _flow.enemies.enemy_ids():
			out.append([String(id), Names.of(_flow.enemies.enemy(id))])
	return out

## 472（作者 12-12）：本局回放簿 —— 这一局打过的每一场都能重看，全部战记能筛。
## 两个入口：战斗结束后回放条上的「回放」键（选中刚打的那场）、局内顶端栏右槽的图标（原放大镜的位置，放大镜作者 12-12 删了）（选中最近一场）。
## 不是自动弹的窗：玩家按了才开，一层盖在最上面（同百科，导演的 [method GameDirector.open_replays]），右上角叉 / Esc 关。
##
## 左上：本局战斗列表（新的在上），左下：全部战记；右：[BattleView] 照打的时候重演（双方棋盘、时间轴、倍速、跳过）。
## 全部战记（[BattleNarrator]，和战斗屏同一套字），顶上一排筛选 —— 哪一方 / 哪几类 / 哪件道具（点棋盘上的一件 = 只看它）；
## 点任意一行，回放跳到那一刻停住。数据从 [RunReplays] 读
class_name ReplayBookScreen
extends GameScreen

## 导演接上的「打开回放簿」：参数是要选中的那场的文件路径（空 = 最近一场）。没有导演时无效
static var opener: Callable = Callable()
## 开着的那一本（没开 null；战斗屏要知道它什么时候关）
static var current: ReplayBookScreen = null

## 关掉（导演给；没有就自己 free）
var back: Callable = Callable()
var view: BattleView
var _list: VBoxContainer
var _log: RichTextLabel
var _count: Label
var _filters: HFlowContainer
## P04-4（A9）：这一场的战后事实（和战斗屏同一份，从同一份记录算）
var _facts: BattleFactsBox
var _entries: Array[Dictionary] = []
var _current := ""
## 看哪个目录的回放（空 = 这一局的回放簿；陈列室看另存的那一场）
var _dir := ""
var _lines: Array[Dictionary] = []
## 筛选：哪一方（-1 = 两方都看）、关掉的类型组、只看的道具（side, uid；uid 0 = 不筛）
var side_filter := -1
var hidden_groups: Dictionary = {}
var item_filter := Vector2i(-1, 0)
## 筛完显示在栏里的那几行（下标对 [member _lines]）
var _shown: Array[int] = []
var _buff_defs: Dictionary = {}
var _names: Array = ["", ""]

## 类型组：按钮上的字 → 这一组含的行类型（[constant BattleNarrator.KINDS]；末行战报总显示）
const GROUPS := [
	["replays.kind_damage", ["damage"]], ["replays.kind_status", ["status"]], ["replays.kind_dot", ["dot"]],
	["replays.kind_fade", ["fade"]], ["replays.kind_reaction", ["reaction"]], ["replays.kind_heal", ["heal"]],
	["replays.kind_other", ["down", "mech"]],
]
const LEFT_WIDTH := 460.0
const LIST_HEIGHT := 130.0
const VIEW_WIDTH := 1000.0
const LOG_FONT := 15


func open(payload: Dictionary) -> void:
	var body := _centered_panel(Vector2.ZERO, 16)
	_frame_title(UiText.t("replays.title"))
	_close_corner(UiText.t("replays.close"), close)
	var cols := _hbox(14)
	body.add_child(cols)

	# 左：场次列表（上）+ 筛选 + 全部战记（下，撑满）；右：回放（同战斗屏的铜面板样子，战记小栏收起）
	var left := _vbox(6)
	left.custom_minimum_size = Vector2(LEFT_WIDTH, 0)
	cols.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, LIST_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = _vbox(4)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_facts = BattleFactsBox.new()
	_facts.fact_pressed.connect(focus_fact)
	left.add_child(_facts)
	_filters = HFlowContainer.new()
	left.add_child(_filters)
	var box := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_TOOLTIP, UiTheme.TOOLTIP_MARGIN + 4, 6, UiTheme.TOOLTIP_MARGIN, 6)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(box)
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.selection_enabled = false
	_log.theme_type_variation = UiTheme.RICH_SMALL
	UiTheme.rich_size(_log, LOG_FONT)
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	UiTheme.set_tone(_log, UiTheme.TONE_DARK)
	_log.meta_clicked.connect(_on_line_clicked)
	_log.meta_underlined = false
	box.add_child(_log)
	_count = _wrapped("", 13, UiPalette.DIM, LEFT_WIDTH)
	left.add_child(_count)

	view = BattleView.new()
	view.bronze = true
	view.facts_enabled = false     # P04-4（A9）：事实摆在左栏（[member _facts]），回放里那块不出
	view.log_open = false     # 全部战记在左边，回放里那一小栏不要
	view.label_font = font
	view.custom_minimum_size = Vector2(VIEW_WIDTH, 0)
	cols.add_child(view)
	view.set_header_visible(false)
	if view.log_button() != null:
		view.log_button().visible = false
	for side in 2:
		var bv := view.board_view(side)
		if bv != null:
			bv.select_mode = true     # 点一件 = 只看它的行（不抓、不拖）
			bv.item_picked.connect(_on_item_picked.bind(side))

	current = self
	tree_exiting.connect(func() -> void:
		if current == self:
			current = null)
	_dir = String(payload.get("dir", ""))
	refresh(String(payload.get("path", "")))


#region 公开动作（测试也走这里）
## 重新列这一局的场次，选中 [param path]（空 = 最近一场）
func refresh(path: String = "") -> void:
	if _dir == "" and flow != null:
		_dir = flow.replays_dir()
	_entries = RunReplays.list(_dir) if _dir != "" else [] as Array[Dictionary]
	UiTheme.clear_children(_list)
	if _entries.is_empty():
		_list.add_child(_label(UiText.t("replays.none"), 14, UiPalette.DIM))
		_rebuild_filters()
		_render()
		return
	for e in _entries:
		var p := String(e["path"])
		var b := UiTheme.make_button(row_text(e), select.bind(p), UiTheme.TIER_PLAIN, 15)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.set_meta(&"path", p)
		_list.add_child(b)
	select(path if path != "" else String(_entries[0]["path"]))


func entries() -> Array[Dictionary]:
	return _entries


func current_path() -> String:
	return _current


## 选中一场：读档、交给回放从头放，战记换成这一场的、筛选复原
func select(path: String) -> bool:
	var doc := RunReplays.read(path)
	if doc.is_empty():
		return false
	if _buff_defs.is_empty():
		_buff_defs = _known_buffs()
	var result := RunReplays.result_of(path, doc, _buff_defs)
	if result == null:
		return false
	_current = path
	for b in _list.get_children():
		if b is Button:
			(b as Button).set_pressed_no_signal(String(b.get_meta(&"path", "")) == path)
	var content: Dictionary = doc.get("enemy_content", {})
	_names = [_side_name(doc), _enemy_name(content)]
	view.play(result, _names)
	view.set_nameplate(0, _player_plate())
	view.set_nameplate(1, _enemy_plate(content))
	var names: Array = doc.get("item_names", [])
	var loads: Array = doc.get("loads", [])
	var boards: Array = doc.get("boards", [])
	for side in 2:
		view.set_item_names(side, names[side] if side < names.size() and names[side] is Dictionary else {})
		view.set_loads(side, loads[side] if side < loads.size() and loads[side] is Dictionary else {})
		var bd = boards[side] if side < boards.size() else null
		if bd is Dictionary and not (bd as Dictionary).is_empty():
			view.set_board(side, GridInventory.from_dict(bd, flow.items))
	_lines = view.log_lines()
	_facts.show_facts(PostBattleFacts.of(result, 0), names[0] if not names.is_empty() and names[0] is Dictionary else {})
	side_filter = -1
	hidden_groups.clear()
	item_filter = Vector2i(-1, 0)
	_rebuild_filters()
	_render()
	return true


## 筛：哪一方（-1 两方）
func set_side(side: int) -> void:
	side_filter = side
	_rebuild_filters()
	_render()


## 开 / 关一个类型组（[constant GROUPS] 的下标）
func toggle_group(i: int) -> void:
	if hidden_groups.has(i):
		hidden_groups.erase(i)
	else:
		hidden_groups[i] = true
	_rebuild_filters()
	_render()


## 只看一件道具的行（再点同一件 = 取消）；uid 0 = 不筛
func set_item(side: int, uid: int) -> void:
	item_filter = Vector2i(-1, 0) if uid == 0 or item_filter == Vector2i(side, uid) else Vector2i(side, uid)
	for s in 2:
		var bv := view.board_view(s)
		if bv != null:
			bv.selected = {item_filter.y: true} if item_filter.x == s else {}
			bv.queue_redraw()
	_rebuild_filters()
	_render()


## 筛完显示的行（纯文字，测试看）
func shown_lines() -> Array[String]:
	var out: Array[String] = []
	for i in _shown:
		out.append(BattleNarrator.plain(_lines[i]))
	return out


## P04-4（A9）：一条战后事实 → 战记里它的证据。错过出手、反击按那件筛（证据行就是它的）；格挡、护甲的证据行是对面打过来的那一下，
## 不筛道具、只两方都看。然后跳到第一条证据（不早于它的第一行），战记滚过去。返回跳到的是第几条显示的行（没有 −1）
func focus_fact(fact: Dictionary) -> int:
	var uid := int(fact.get("uid", 0))
	var kind := StringName(String(fact.get("kind", "")))
	side_filter = -1
	hidden_groups.clear()
	var by_item: bool = uid > 0 and (kind == PostBattleFacts.STAMINA_MISS or kind == PostBattleFacts.COUNTER)
	item_filter = Vector2i(int(fact.get("side", 0)), uid) if by_item else Vector2i(-1, 0)
	for s in 2:
		var bv := view.board_view(s)
		if bv != null:
			bv.selected = {item_filter.y: true} if item_filter.x == s else {}
			bv.queue_redraw()
	_rebuild_filters()
	_render()
	# 证据那条事件写成的那一行（行的 at = 事件下标）；那条没成行（旧记录）就退到不早于它的第一行
	var ev := int(fact.get("event", -1))
	var at := int(fact.get("at", 0))
	var hit := -1
	for k in _shown.size():
		var line := _lines[_shown[k]]
		if String(line.get("kind", "")) == "report":
			continue
		if ev >= 0 and int(line.get("at", -1)) == ev:
			hit = k
			break
		if hit < 0 and int(line["time"]) >= at and (ev < 0 or int(line.get("at", -1)) > ev):
			hit = k
			if ev < 0:
				break
	if hit >= 0:
		jump_to_shown(hit)
		_log.scroll_to_paragraph.call_deferred(hit)
	return hit


## 这一场的战后事实（测试看）
func facts_box() -> BattleFactsBox:
	return _facts


## 点第 [param k] 条显示的行：回放跳到那一刻（停住）
func jump_to_shown(k: int) -> void:
	if k < 0 or k >= _shown.size():
		return
	view.seek(StatMath.to_float(int(_lines[_shown[k]]["time"])))


func close() -> void:
	if back.is_valid():
		back.call()
	else:
		queue_free()


func escape() -> bool:
	close()
	return true


## 列表里一行：第几步 · 对手 · 胜负 · 几秒
func row_text(e: Dictionary) -> String:
	var verdict := UiText.t("replays.won") if bool(e.get("won", false)) else UiText.t("replays.lost")
	if int(e.get("step", 0)) <= 0:
		return UiText.t("replays.row_free") % [_enemy_name(e.get("enemy_content", {})), verdict, StatMath.to_float(int(e.get("duration", 0)))]
	return UiText.t("replays.row") % [int(e.get("step", 0)), _enemy_name(e.get("enemy_content", {})), verdict,
		StatMath.to_float(int(e.get("duration", 0)))]
#endregion


## 这一行留不留
func passes(line: Dictionary) -> bool:
	var kind := String(line.get("kind", "mech"))
	if kind == "report":
		return true
	if side_filter >= 0 and int(line.get("side", -1)) != side_filter:
		return false
	if item_filter.y != 0 and (int(line.get("side", -1)) != item_filter.x or int(line.get("uid", 0)) != item_filter.y):
		return false
	for i in hidden_groups:
		if (GROUPS[i][1] as Array).has(kind):
			return false
	return true


func _render() -> void:
	_shown.clear()
	var tone := UiTheme.tone_at(_log) if _log.is_inside_tree() else UiTheme.TONE_DARK
	var parts: PackedStringArray = []
	for i in _lines.size():
		if not passes(_lines[i]):
			continue
		parts.append("[url=%d]%s[/url]" % [_shown.size(), UiTheme.ink_bbcode(String(_lines[i]["text"]), tone)])
		_shown.append(i)
	_log.text = "\n".join(parts)
	_count.text = UiText.t("replays.count") % [_shown.size(), _lines.size()] if not _lines.is_empty() else ""


func _on_line_clicked(meta: Variant) -> void:
	jump_to_shown(int(str(meta)))


func _on_item_picked(_v: InventoryView, uid: int, side: int) -> void:
	set_item(side, uid)


## 筛选那一排：两方 / 各类 / 道具（有才出）
func _rebuild_filters() -> void:
	UiTheme.clear_children(_filters)
	if _lines.is_empty():
		return
	var all := [UiText.t("replays.both"), _names[0], _names[1]]
	for k in 3:
		_filters.add_child(_chip(String(all[k]), side_filter == k - 1, set_side.bind(k - 1)))
	_filters.add_child(_gap())
	for i in GROUPS.size():
		_filters.add_child(_chip(UiText.t(String(GROUPS[i][0])), not hidden_groups.has(i), toggle_group.bind(i)))
	if item_filter.y != 0:
		_filters.add_child(_gap())
		var table := view.panel(item_filter.x).item_names if view.panel(item_filter.x) != null else {}
		var label := UiText.t("replays.item") % String(table.get(item_filter.y, "?"))
		_filters.add_child(_chip(label, true, set_item.bind(item_filter.x, 0)))


func _chip(text: String, on: bool, cb: Callable) -> Button:
	var b := UiTheme.make_button(text, cb, UiTheme.TIER_PLAIN, 14)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(12, 0)
	return c


## 我方名字：存的那一局的角色（没有角色写「我」）
func _side_name(doc: Dictionary) -> String:
	var ch := flow.character_of(StringName(String(doc.get("character", "")))) if flow != null else null
	return Names.of(ch) if ch != null else UiText.t("battle.me")


## 读档回来的场次只存了 buff id：定义从道具能施加的 + 数据目录里的 buff 查回来（查不到的不画图标）
func _known_buffs() -> Dictionary:
	var out := {}
	if flow != null:
		out.merge(flow.buff_defs)
	if flow != null and flow.items != null:
		for id in flow.items.ids():
			var found := Glossary.buffs_in_item(flow.items.get_def(id))
			for bid in found:
				out[StringName(String(bid))] = found[bid]
	for f in DirAccess.get_files_at("res://data/buffs"):
		var name_ := String(f).trim_suffix(".remap")
		if not name_.ends_with(".tres"):
			continue
		var def := load("res://data/buffs/" + name_) as BuffDef
		if def != null:
			out[def.id] = def
	var decay := OvertimeRules.or_default(null).decay_buff()
	if decay != null:
		out[decay.id] = decay
	return out

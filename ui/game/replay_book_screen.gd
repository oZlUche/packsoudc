## 472（作者 12-12）：本局回放簿 —— 这一局打过的每一场都能重看，全部战记能筛。
## 两个入口：战斗结束后回放条上的「回放」键（选中刚打的那场）、局内顶端栏右槽的图标（原放大镜的位置，放大镜作者 12-12 删了）（选中最近一场）。
## 不是自动弹的窗：玩家按了才开，一层盖在最上面（同百科，导演的 [method GameDirector.open_replays]），右上角叉 / Esc 关。
##
## 三栏（作者 2026-12-25 的草图）：左边选场次（新的在上），中间看场面，右边战记。
## 中间一排签换着看三样：回放、出力、等耐力 —— 都标在同一副棋盘上，拖到哪一刻就算到哪一刻（[FightRecap]，LOSS-01 的「看看这一场」并进来了）。
## 出力那一样，左边棋盘是我打的，右边棋盘是我挨的，两边最重的一下各描一圈。
## 战记（[BattleNarrator]，和战斗屏同一套字）顶上筛哪一方 / 哪几类 / 哪件道具（点棋盘上的一件 = 只看它）；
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
var _filters: HFlowContainer
var recent_key: Button = null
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
## 中间那一栏看哪一样（出力、等耐力用 [FightRecap] 的名字）
const PLAY := &"play"
const VIEWS: Array[StringName] = [PLAY, FightRecap.POWER, FightRecap.WAIT]
const LIST_W := 236.0
const LOG_W := 372.0
const GAP := 14
const PAD := 16
## 中间一栏最宽；离屏边、离顶端栏各让多少
const VIEW_MAX := 1060.0
const MARGIN := Vector2(20, 24)
const LOG_FONT := 15
const STRIP_H := 26.0
## 棋盘最高占多少（画布高 1000 时）；画布更高就全给棋盘
const BOARD_H := 314.0
const PLATE_FACE := 44.0
const ASIDE_MAX := 3
const FACE := 44
const WON := Color("2f6b45")

var recap: FightRecap = null
var shown_view := PLAY
var tabs: Dictionary = {}
var curves: RecapCurves = null
## 两边画在棋盘上的记号；棋盘下面那一条写不在哪一格上的（流血、反应……）
var marks: Array[RecapMarks] = [null, null]
var _strips: Array[Label] = [null, null]
var _item_names: Array = [{}, {}]
## 战记里「现在这一行」的底色和后面还没到的那一片
var _here: ColorRect
var _later: ColorRect
var _here_at := -2
var _last_now := -1.0


func open(payload: Dictionary) -> void:
	var room := get_viewport_rect().size
	var high := room.y - (HudHost.bar_height_in(get_tree()) if is_inside_tree() else 0.0) - MARGIN.y
	var wide := minf(room.x - MARGIN.x * 2.0, LIST_W + LOG_W + VIEW_MAX + GAP * 2.0 + PAD * 2.0)
	var body := _centered_panel(Vector2(wide, high), PAD)
	_frame_title(UiText.t("replays.title"))
	_close_corner(UiText.t("replays.close"), close)
	var cols := _hbox(GAP)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(cols)
	_build_list(cols, payload)
	_build_scene(cols, wide - PAD * 2.0 - LIST_W - LOG_W - GAP * 2.0)
	_build_story(cols)
	current = self
	tree_exiting.connect(func() -> void:
		if current == self:
			current = null)
	_dir = String(payload.get("dir", ""))
	refresh(String(payload.get("path", "")))


func _build_list(cols: Container, payload: Dictionary) -> void:
	var left := _vbox(8)
	left.custom_minimum_size.x = LIST_W
	cols.add_child(left)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)
	_list = _vbox(8)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	recent_key = UiTheme.make_stone_button(UiText.t("map.recent_title"), show_recent, false, Vector2(0, 40), 16)     # NOTICE-01：错过的话在战记旁边翻
	recent_key.name = "RecentKey"
	recent_key.visible = String(payload.get("dir", "")) == "" and not NoticeLayer.history().is_empty()
	left.add_child(recent_key)


func _build_scene(cols: Container, wide: float) -> void:
	var mid := _vbox(8)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(mid)
	var row := _hbox(8)
	mid.add_child(row)
	for id in VIEWS:
		var b := UiTheme.make_stone_button(UiText.t("replays.view_" + id), show_view.bind(id), false, Vector2(110, 40), 17)
		b.name = "View_" + String(id)
		b.toggle_mode = true
		tabs[id] = b
		row.add_child(b)
	view = BattleView.new()
	view.impact_motion = flow != null and UiMotion.enabled(flow.settings)
	view.bronze = true
	view.facts_enabled = false     # P04-4（A9）：事实摆在右栏（[member _facts]），回放里那块不出
	view.log_open = false     # 全部战记在右边，回放里那一小栏不要
	view.label_font = font
	view.board_box = Vector2(wide * 0.5 - 60.0, BOARD_H + maxf(0.0, get_viewport_rect().size.y - 1000.0))     # 让出外框和两边的空隙
	view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_child(view)
	view.set_header_visible(false)
	if view.log_button() != null:
		view.log_button().visible = false
	for side in 2:
		var bv := view.board_view(side)
		bv.select_mode = true     # 点一件 = 只看它的行（不抓、不拖）
		bv.item_picked.connect(_on_item_picked.bind(side))
		marks[side] = RecapMarks.new()
		marks[side].view = bv
		bv.add_child(marks[side])
		var strip := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_TOOLTIP, 10, 1, 10, 1)
		strip.custom_minimum_size.y = STRIP_H
		strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_strips[side] = UiTheme.make_label("", LOG_FONT, DamageMeterWindow.INK_LIGHT)
		UiTheme.fixed_color(_strips[side], DamageMeterWindow.INK_LIGHT)
		strip.add_child(_strips[side])
		view.add_under_board(side, strip)
	curves = RecapCurves.new()
	curves.pools = [BattleStats.RES_HP]
	curves.moved.connect(func(at: int) -> void: view.seek(StatMath.to_float(at)))
	mid.add_child(curves)


func _build_story(cols: Container) -> void:
	var right := _vbox(8)
	right.custom_minimum_size.x = LOG_W
	cols.add_child(right)
	_facts = BattleFactsBox.new()
	_facts.wrap_width = LOG_W - 2.0 * UiTheme.TOOLTIP_MARGIN
	_facts.fact_pressed.connect(focus_fact)
	right.add_child(_facts)
	_filters = UiTheme.hflow(5)
	right.add_child(_filters)
	var box := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_TOOLTIP, UiTheme.TOOLTIP_MARGIN + 4, 6, UiTheme.TOOLTIP_MARGIN, 6)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(box)
	var well := Control.new()
	well.clip_contents = true
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(well)
	_here = _band(well, Color(1, 1, 1, 0.13))
	_log = RichTextLabel.new()
	_log.bbcode_enabled = true
	_log.selection_enabled = false
	_log.theme_type_variation = UiTheme.RICH_SMALL
	UiTheme.rich_size(_log, LOG_FONT)
	UiTheme.set_tone(_log, UiTheme.TONE_DARK)
	_log.meta_clicked.connect(_on_line_clicked)
	_log.meta_underlined = false
	well.add_child(_log)
	_log.set_anchors_preset(Control.PRESET_FULL_RECT)
	_later = _band(well, Color(0.16, 0.14, 0.12, 0.5))     # 还没到的那几行压暗


func _band(well: Control, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.visible = false
	well.add_child(r)
	return r


## 时间走了：曲线、记号、战记里那一行跟着走
func _process(_delta: float) -> void:
	if recap == null:
		return
	if not is_equal_approx(view.now(), _last_now):
		_last_now = view.now()
		_sync_time()
	_place_bands()


func _sync_time() -> void:
	if recap == null:
		return     # 清单 175：一场都没打过，换页签时没有东西可摆
	var at := now_at()
	curves.at = at
	_draw_marks()
	var here := -1
	for k in _shown.size():
		if int(_lines[_shown[k]]["time"]) > at:
			break
		here = k
	if here != _here_at:
		_here_at = here
		_follow(here)


## 现在这一行不在眼前就翻过去
func _follow(here: int) -> void:
	var bar := _log.get_v_scroll_bar()
	var y := _log.get_paragraph_offset(maxi(0, here))
	if y < bar.value or y > bar.value + _log.size.y - 2.0 * LOG_FONT:
		_log.scroll_to_paragraph(maxi(0, here - 6))


## 回放停在哪一刻（定点秒）
func now_at() -> int:
	return clampi(StatMath.from_float(view.now()), 0, recap.duration)


func _place_bands() -> void:
	_here.visible = _here_at >= 0 and _here_at < _shown.size()
	_later.visible = _here_at >= -1 and _here_at + 1 < _shown.size()
	var top := _log.get_v_scroll_bar().value
	var from := _log.get_paragraph_offset(maxi(0, _here_at)) - top
	var to := _log.get_paragraph_offset(_here_at + 1) - top if _later.visible else float(_log.get_content_height()) - top
	_here.position = Vector2(0, from)
	_here.size = Vector2(_log.size.x, maxf(0.0, to - from))
	_later.position = Vector2(0, maxf(0.0, to))
	_later.size = Vector2(_log.size.x, maxf(0.0, _log.size.y - _later.position.y))


#region 公开动作（测试也走这里）
## 重新列这一局的场次，选中 [param path]（空 = 最近一场）
func refresh(path: String = "") -> void:
	if _dir == "" and flow != null:
		_dir = flow.replays_dir()
	if _dir.is_empty():
		_entries = []
	else:
		_entries = RunReplays.list(_dir)
	UiTheme.clear_children(_list)
	if _entries.is_empty():
		_list.add_child(_label(UiText.t("replays.none"), 14, UiPalette.DIM))
		_rebuild_filters()
		_render()
		return
	for e in _entries:
		var p := String(e["path"])
		var b := _fight_row(e, select.bind(p))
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
			(b as Button).button_pressed = String(b.get_meta(&"path", "")) == path
		_ink_row((b as Button).button_pressed, b)
	show_fight(doc, result)
	return true


## 摆上一场：回放从头放，战记换成这一场的，筛选复原
func show_fight(doc: Dictionary, result: BattleResult) -> void:
	recap = FightRecap.of(result)
	curves.recap = recap
	curves.update_minimum_size()
	(tabs[FightRecap.WAIT] as Button).visible = recap.has(FightRecap.WAIT)     # 早先的日志说不清缺什么，就不摆
	if not (tabs[shown_view] as Button).visible:
		shown_view = PLAY
	var content: Dictionary = doc.get("enemy_content", {})
	_names = [_side_name(doc), _enemy_name(content)]
	view.play(result, _names)
	var mine := _player_plate().centred()
	mine.sub_label.visible = false
	var foe := _enemy_plate(content).centred()
	for plate: Nameplate in [mine, foe]:
		plate.portrait_slot.custom_minimum_size = Vector2(PLATE_FACE, PLATE_FACE)
	view.set_nameplate(0, mine)
	view.set_nameplate(1, foe)
	_item_names = [RunReplays.names_in(doc, 0), RunReplays.names_in(doc, 1)]
	var loads: Array = doc.get("loads", [])
	var boards: Array = doc.get("boards", [])
	for side in 2:
		view.set_item_names(side, _item_names[side])
		view.set_loads(side, loads[side] if side < loads.size() and loads[side] is Dictionary else {})
		var bd = boards[side] if side < boards.size() else null
		if bd is Dictionary and not (bd as Dictionary).is_empty():
			view.set_board(side, GridInventory.from_dict(bd, flow.items))
	_lines = view.log_lines()
	_facts.show_facts(PostBattleFacts.of(result, 0), _item_names[0])
	side_filter = -1
	hidden_groups.clear()
	item_filter = Vector2i(-1, 0)
	_rebuild_filters()
	_render()
	show_view(shown_view)


## 换着看哪一样；正放着就先跳到末尾，看整场的数
func show_view(id: StringName) -> void:
	shown_view = id
	for key in tabs:
		(tabs[key] as Button).set_pressed_no_signal(key == id)
	if id != PLAY and view.is_playing():
		view.skip_to_end()
	for side in 2:
		view.overlay(side).visible = id == PLAY
	_sync_time()


func _draw_marks() -> void:
	for side in 2:
		marks[side].set_marks(marks_of(side) if view.board_view(side).inventory != null else {})
		var said := aside(side)
		_strips[side].text = said
		(_strips[side].get_parent() as CanvasItem).modulate.a = 1.0 if said != "" else 0.0     # 不说话也占着地方，棋盘不跳


## 这一样在 [param side] 那张棋盘上画什么：uid → {bar 0～1, text, veil 颜色, ring 描一圈}
func marks_of(side: int) -> Dictionary:
	var out := {}
	if shown_view == PLAY or recap == null:
		return out
	var at := now_at()
	if shown_view == FightRecap.WAIT:
		var waits := recap.waited(at, side)
		for uid in waits:
			var part := float(waits[uid]) / float(maxi(1, at))
			out[uid] = {"veil": Color(RecapMarks.RED, lerpf(0.2, 0.75, clampf(part, 0.0, 1.0))), "text": UiText.t("recap.seconds") % StatMath.to_float(int(waits[uid]))}
		return out
	var meter := recap.meter(side, at)
	for row in meter.rows(DamageMeter.ITEM):
		var amount := int(row["amount"])
		out[int(row["key"])] = {"bar": meter.percent(amount) / 100.0, "text": str(StatMath.to_int(amount))}
	var board := view.board_view(side).inventory
	if side == 0 and board != null:
		for item in board.items():
			if item.def.has_tag(&"weapon") and not recap.fired(item.uid, at) and not out.has(item.uid):
				out[item.uid] = {"veil": RecapMarks.GREY}
	var top := recap.heaviest(at, side)
	if not top.is_empty() and out.has(int(top[1])):
		out[int(top[1])]["ring"] = true
	return out


## 出力那一样：不在哪一格上的（流血、反应……；没有棋盘的那一边连道具也写），多的在前，最多三样，其余并成一样
func aside(side: int) -> String:
	if shown_view != FightRecap.POWER or recap == null:
		return ""
	var board := view.board_view(side).inventory
	var all: Array[Array] = []
	var meter := recap.meter(side, now_at())
	for kind in DamageMeter.KINDS:
		for row in meter.rows(kind):
			if kind != DamageMeter.ITEM or board == null or not board.has_item(int(row["key"])):
				all.append([DamageMeter.label(kind, row["key"], _item_names[side], recap.result.buffs), int(row["amount"])])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	if all.size() > ASIDE_MAX:
		var rest := 0
		for row in all.slice(ASIDE_MAX - 1):
			rest += int(row[1])
		all = all.slice(0, ASIDE_MAX - 1)
		all.append([UiText.t("recap.rest"), rest])
	return "　".join(all.map(func(row: Array) -> String: return "%s %d" % [row[0], StatMath.to_int(row[1])]))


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
	if recent_open():
		close_recent()
		return true
	close()
	return true


## 列表里一行：对手的头像和名字，下面第几步、胜负、几秒
func _fight_row(e: Dictionary, pick: Callable) -> Button:
	var b := UiTheme.make_stone_button("", pick, false, Vector2(0, 74), 16)
	b.toggle_mode = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := UiTheme.hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(row)
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	var content: Dictionary = e.get("enemy_content", {})
	var art := Nameplate.enemy_layers(StringName(String(content.get("enemy", ""))), _enemy_metal(content))
	var face := PortraitSlot.new(FACE, art["face"], true, art["frame"], art["overlay"])
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(face)
	var words := UiTheme.vbox(0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	var foe := _row_label(_enemy_name(content), 17, LedgerRows.INK_LABEL)
	foe.clip_text = true
	foe.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(foe)
	var line := UiTheme.hbox(6)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(line)
	if int(e.get("step", 0)) > 0:     # 不在一局里打的（试阵台）没有步数
		line.add_child(_row_label(UiText.t("replays.step") % int(e["step"]), 14, LedgerRows.INK_LABEL))
	var won := bool(e.get("won", false))
	line.add_child(_row_label(UiText.t("replays.won" if won else "replays.lost"), 14, WON if won else RecapMarks.RED))
	line.add_child(_row_label(UiText.t("recap.seconds") % StatMath.to_float(int(e.get("duration", 0))), 14, LedgerRows.INK_LABEL))
	return b


## 选中的那一行底是深的，字换成浅的
static func _ink_row(on: bool, b: Button) -> void:
	for l: Label in b.find_children("*", "Label", true, false):
		if l.has_meta(&"ink"):
			UiTheme.fixed_color(l, DamageMeterWindow.INK_LIGHT if on else l.get_meta(&"ink"))


static func _row_label(text: String, font_size: int, ink: Color) -> Label:
	var l := UiTheme.make_label(text, font_size, ink)
	UiTheme.fixed_color(l, ink)
	l.set_meta(&"ink", ink)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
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
	_here_at = -2
	_last_now = -1.0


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
	var kinds := {}
	for line in _lines:
		kinds[String(line.get("kind", ""))] = true
	for i in GROUPS.size():
		if (GROUPS[i][1] as Array).any(func(k: String) -> bool: return kinds.has(k)):     # 这一场有的才摆
			_filters.add_child(_chip(UiText.t(String(GROUPS[i][0])), not hidden_groups.has(i), toggle_group.bind(i)))
	if item_filter.y != 0:
		_filters.add_child(_gap())
		var table := view.panel(item_filter.x).item_names if view.panel(item_filter.x) != null else {}
		var label := UiText.t("replays.item") % String(table.get(item_filter.y, "?"))
		_filters.add_child(_chip(label, true, set_item.bind(item_filter.x, 0)))


func _chip(text: String, on: bool, cb: Callable) -> Button:
	var b := UiTheme.make_stone_button(text, cb, false, Vector2(0, 32), 14)
	b.toggle_mode = true
	b.set_pressed_no_signal(on)
	return b


func _gap() -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(12, 0)
	return c

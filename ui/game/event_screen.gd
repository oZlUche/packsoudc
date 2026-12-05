## 事件屏（063）：每个配了事件的点踩上去先到这里 —— 标题、图像、正文、几个选项；条件没过的灰掉并写原因。
## 选了之后如果后果做了什么（给东西、回体力、给 buff、说了话），再显示一页结果，「继续」往下走。
##
## 两种模式由 payload 决定：带 `def` 是选项页，带 `detail` 是结果页。
extends GameScreen

## 整块框的大小（视口 1600×1000）：占大半个屏幕，左栏是图
const PANEL_SIZE := Vector2(1320, 760)
## 纸卷选项的字离左头卷轴
const OPTION_INDENT := 40.0
## 433：插图和文字顺着书页弯（CanvasGroup 上的着色器，弧度量自书页图）
const CURL_SHADER := preload("res://ui/game/book_curl.gdshader")
## 433：左页插图外那圈版画双线（原来压在书页图里，不会弯；挪出来画在弯曲组里，跟插图一起弯）—— 面板坐标、线宽 2
const PAGE_FRAME_LINES := [[Rect2(5, 35, 658, 690), Color8(113, 100, 84)], [Rect2(10, 40, 648, 680), Color8(175, 163, 141)]]

var _def: EventDef = null
var _node: MapNode = null
var _option_btns: Array[Button] = []
## 303 复测：右页字区宽（选项字按它缩，不撑宽右页）
var _page_w := 0.0
## 113：藏起来的选项要说的那几句（[member EventOption.hint_when_hidden]），排在选项下面
var _hints: Array[String] = []


var _payload: Dictionary = {}
## 157：结果页的「收获」行（这次给的、还在地上的那几件，能直接拖进棋盘）与它用的那层拖拽
var _harvest: HarvestRow = null
## 157：结果页有收获时自动开过一次背包（关了背包重画这一页时不再自动开）
var _bag_auto_opened := false


func open(payload: Dictionary) -> void:
	_payload = payload
	_node = payload.get("node", null)
	var def = payload.get("def", null)
	if def is EventDef:
		_def = def
		_open_options()
	else:
		_open_result(payload)


func _open_options() -> void:
	# 084：文字里的 {char_name} 这类占位符与 {c:hp}…{/c} 样式码在这里替换（docs/text-placeholders.md）
	var ctx := TextTemplate.context_for(flow.run, _node, _payload.get("extra", {}))
	_hints.clear()
	var title := TextTemplate.plain(_def.title_for() if _def.title_for() != "" else String(_def.id), ctx)
	# 101 第 5 刀：文本层只产出带颜色名的样式码；169：颜色名由富文本块按所在的底换（浅石板暗字）
	var body := CoinLabel.inline_bbcode(TextTemplate.render(_def.text_for(), ctx), UiTheme.sz(UiTheme.RICH_BODY_SIZE))     # 336 修：正文里的钱画金币（撤离费）
	var col := _frame(EventArt.path_for(_def), title, body)     # 433：画面键的图 → 事件自己配的图 → 占位
	for i in _def.options.size():
		var opt := _def.options[i] as EventOption
		var state := {"ok": true, "why": ""} if is_briefing() else flow.run.events.option_state(i)
		var ok := bool(state["ok"])
		var hint := TextTemplate.plain(opt.hint_for(), ctx) if opt.hint_when_hidden != "" else ""
		if not ok and opt.hide_when_locked:
			if hint != "":
				_hints.append(hint)     # 113：藏起来的选项说一句为什么（排在选项之后）
			continue
		var idx := i
		# 104：选项文字里的数写成 {change_money_amount|abs} 这类，取这个选项自己的结果 / 条件的字段（TextParams）；193 加 {rest_total}
		var octx := TextTemplate.option_context(ctx, opt, _node)
		if not is_briefing():
			octx.merge(flow.run.events.option_params(i), true)     # 303：{lose_name}
		var b := _option_button(TextTemplate.plain(opt.label_for(), octx), func(): choose(idx))
		b.disabled = not ok
		EventCostIcons.attach(b, opt)     # 157：选项前一排代价图标（只画会花掉什么）
		_fit_option(b)
		_option_btns.append(b)
		col.add_child(b)
		if not ok:
			col.add_child(_label("　" + (hint if hint != "" else String(state["why"])), 13, UiPalette.DIM))
	for line in _hints:
		col.add_child(_wrapped(line, 13, UiPalette.DIM, 420))
	# 083：事件屏上也能整理背包（教程的「先整理再开打」要在这里做；15 节第 7 项的尾巴）
	if flow.run != null and not is_briefing():     # 218 补充一：交代时局还没开
		var sort := ScrollKey.short(UiText.t("event.sort_pack"), toggle_bag)     # 乙 石刻：矮纸卷
		sort.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		col.add_child(sort)


func _open_result(payload: Dictionary) -> void:
	var detail: Dictionary = payload.get("detail", {})
	var lines: Array[String] = []
	# 事件方案 2026-11-11：结果里的 `{item:…}`（祭坛「{item:knife}断了」、池奖励的名字）按稀有度上色，以前原样露出记号
	var tctx := TextTemplate.context_for(flow.run, _node) if flow.run != null else {"_items": flow.items}
	for text in detail.get("log", []):
		lines.append(CoinLabel.inline_bbcode(TextTemplate.render(String(text), tctx), UiTheme.sz(UiTheme.RICH_BODY_SIZE)))     # 钱画金币（撤离费付不起那句）
	# 157：给的东西画成下面的「收获」行（还在地上的那几件，能直接拖进棋盘）；认不出是哪几件（老存档）才写成一行字
	var harvest := _harvest_uids(detail)
	var names: Array[String] = []
	for id in detail.get("items", []):
		var d := flow.items.get_def(StringName(String(id)))
		names.append(Names.of(d) if d != null else String(id))
	if not names.is_empty() and harvest.is_empty():
		lines.append(UiText.t("event.got_items") % UiText.t("setup.list_sep").join(names))
	if int(detail.get("restored", 0)) != 0:
		lines.append(UiText.t("event.vitality_up") % int(detail["restored"]))
	if int(detail.get("spent", 0)) != 0:
		lines.append(UiText.t("event.vitality_down") % int(detail["spent"]))
	if int(detail.get("xp", 0)) > 0:
		lines.append(UiText.t("event.xp_up") % int(detail["xp"]))     # 372：神坛祷告
	if int(detail.get("money", 0)) != 0:
		lines.append(UiText.t("event.money") % int(detail["money"]))
	for id in detail.get("buffs", []):
		var bd: RunBuffDef = flow.buff_defs.get(StringName(String(id)), null)
		lines.append(UiText.t("event.buff_gained") % (Names.of(bd) if bd != null else String(id)))
	for id in detail.get("buffs_removed", []):
		var bd2: RunBuffDef = flow.buff_defs.get(StringName(String(id)), null)
		lines.append(UiText.t("event.buff_lost") % (Names.of(bd2) if bd2 != null else String(id)))
	for got in detail.get("belt", []):
		lines.append(UiText.t("event.belt_got") % String(got))     # 160 补一
	var lost: Array[String] = []
	for name_ in detail.get("items_lost", []):
		lost.append(String(name_))
	if not lost.is_empty():
		lines.append(UiText.t("event.items_lost") % UiText.t("setup.list_sep").join(lost))
	if int(detail.get("waited", 0)) > 0:
		lines.append(UiText.t("event.waited") % int(detail["waited"]))
	if String(detail.get("type_changed", "")) != "":
		lines.append(UiText.t("event.type_changed") % MapNodeStyle.of(StringName(String(detail["type_changed"])))["label"])
	if int(detail.get("teleported", -1)) >= 0:
		lines.append(UiText.t("event.teleported"))
	if lines.is_empty() and harvest.is_empty():     # 有收获行（护符落在地上）就不写「什么也没发生」
		lines.append(UiText.t("event.nothing"))
	# 结果页配图沿用这个点的事件（结果只是同一件事的下一页）；老路的事件点没有定义，画占位
	var image := ""
	if _node != null and flow.event_defs != null:
		var def: EventDef = flow.event_defs.get(StringName(String(_node.content.get("event", ""))), null)
		image = EventArt.path_for(def)
	var col := _frame(image, String(payload.get("outcome", UiText.t("event.default_title"))), "\n".join(lines))
	_harvest = null
	if not harvest.is_empty():
		# 226 批二：「收获　拖进背包，或双击……」那行删了（格上的悬浮窗说双击进包）
		_harvest = HarvestRow.new()
		_harvest.label_font = font
		_harvest.setup(flow.run.storage, harvest)
		_harvest.item_double_clicked.connect(func(_v: ContainerView, uid: int): _ground_to_bag(uid))     # 双击 = 进包（背包开着也进）
		_tip_double(_harvest, "act.take")     # 230
		col.add_child(_harvest)
		_drag = DragLayer.new()
		_drag.label_font = font
		_drag.stash = flow.run.storage
		_drag.drop_outside_to_stash = true
		_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_drag)
		_drag.register_view(_harvest)
	col.add_child(_option_button(UiText.t("menu.continue"), proceed))
	if _harvest != null and not _bag_auto_opened:
		_bag_auto_opened = true
		toggle_bag()     # 157：有收获就把背包打开，拖过去就进棋盘


## 157：这次给的东西里还在地上的那几件（[RunState] 收到地上时把 uid 记进了 detail）
func _harvest_uids(detail: Dictionary) -> Array[int]:
	var out: Array[int] = []
	if flow.run == null or flow.run.storage == null:
		return out
	for uid in detail.get("item_uids", []):
		if flow.run.storage.get_item(int(uid)) != null:
			out.append(int(uid))
	return out


## 157：结果页的收获行（测试看；没有 null）
func harvest_row() -> HarvestRow:
	return _harvest if _harvest != null and is_instance_valid(_harvest) else null


## 书页的框（占掉大半个屏幕，底下的地图压暗）：返回右页底部放选项的容器，调用方往里加按钮；正文在可滚的区域里，选项贴在底部
func _frame(image_path: String, title: String, body: String) -> VBoxContainer:
	return _book_page(_centered_panel(PANEL_SIZE, 0, OverlayFrame.SKIN_BOOK), image_path, title, body)


## 232（作者 19:23 选 1）：书皮 —— 插图摆在左页 `image_rect`，右页 `text_rect` 里一列：标题（`title_h` 高，墨色居中）→ 章节名 → 正文 → 选项。
## 433（作者 12-05）：所有事件都是这一种版式 —— 文字全在右页，左页只放插图；还没画的画一块淡墨占位（取代 §9.3 的「没图就把文字挪到左页」）。
## 图按 `image_rect` 的比例画（1280×1344 = 640×672 的两倍），铺满不拉伸
func _book_page(panel: Container, image_path: String, title: String, body: String) -> VBoxContainer:
	var meta := OverlayFrame.book_meta()
	var page := Control.new()
	page.name = "Book"
	page.custom_minimum_size = PANEL_SIZE
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(page)
	var ir := _rect(meta.get("image_rect", [14, 44, 640, 672]))
	var tr_ := _rect(meta.get("text_rect", [704, 44, 560, 672]))
	var has_art := EventImage.load_texture(image_path) != null
	var curl := _curl_group(meta)
	page.add_child(curl)
	curl.add_child(_page_frame())
	var image := EventImage.area(image_path if has_art else "", "", ir.size, 22, 12, "", 6, true)     # 226 批二：缺图不写占位标题
	image.name = "Image"
	image.set_meta(&"placeholder", not has_art)
	image.position = ir.position
	image.size = ir.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	curl.add_child(image)
	_page_w = tr_.size.x
	var col := _vbox(14)
	col.name = "Page"
	col.position = tr_.position
	col.size = tr_.size
	col.custom_minimum_size = tr_.size
	curl.add_child(col)
	for c in curl.get_children():
		UiTheme.set_tone(c as Control, UiTheme.tone_at(page))     # 主题隔着 CanvasGroup（Node2D）传不下来：浅底墨字的主题直接挂上
	var head := _frame_title(title)
	head.custom_minimum_size.y = float(meta.get("title_h", 52))
	col.add_child(head)
	var under := Control.new()     # 花饰线在图里：正文从 title_h + 22 起
	under.custom_minimum_size.y = 22.0 - 14.0
	col.add_child(under)
	var heading := intro_heading()
	if heading != "":
		col.add_child(_heading_label(heading, tr_.size.x))
	var scroll := UiTheme.vscroll()
	col.add_child(scroll)
	if body != "":
		var text := UiTheme.rich_block(tr_.size.x, UiTheme.RICH_BODY_SIZE, body)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(text)
	var options := _vbox(8)
	options.name = "Options"
	col.add_child(options)
	return options


## 433（作者 12-05「图片和文字做成书页一样的略微弯曲」）：插图和右页一列装进一个 CanvasGroup，整组按书页弧度往页中线收；
## 书页底图不在组里、不动。点击区还是没弯的位置（最多差十几像素，只在书脊边上）
static func _curl_group(meta: Dictionary) -> CanvasGroup:
	var g := CanvasGroup.new()
	g.name = "Curl"
	g.fit_margin = 0.0
	g.clear_margin = 0.0
	var m := ShaderMaterial.new()
	m.shader = CURL_SHADER
	m.set_shader_parameter(&"spine_x", float(meta.get("spine_x", 680)))
	g.material = m
	return g


## 433：左页插图外的双线框（跟插图一起在弯曲组里）
static func _page_frame() -> Control:
	var c := Control.new()
	c.name = "PageFrame"
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.size = PANEL_SIZE
	c.draw.connect(func() -> void:
		for line in PAGE_FRAME_LINES:
			c.draw_rect(line[0], line[1], false, 2.0))
	return c


## 433：左页还没画插图（画的是占位）—— 测试读
func art_missing() -> bool:
	var image := overlay_frame().find_child("Image", true, false) if overlay_frame() != null else null
	return image == null or bool(image.get_meta(&"placeholder", true))


## 章节名一行：258 字号放大后英文（「Prologue: Edge of the Ruins」）比书页宽 —— 缩回小档为止，不撑宽右页
static func _heading_label(text: String, width: float) -> Label:
	var l := UiTheme.make_display(text)
	l.name = "Heading"
	TextFit.shrink_label(l, width, UiTheme.sz(UiTheme.DISPLAY_SIZE), UiTheme.DISPLAY_SIZE)
	return l


static func _rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


## 168：这一屏是这一章的开场事件 → 章节名；别的事件空
func intro_heading() -> String:
	var ch: ChapterDef = flow.run.chapter if flow.run != null else null
	if _def == null or ch == null or ch.intro_event == &"" or _def.id != ch.intro_event:
		return ""
	return Names.of(ch) if ch.display_name != "" else String(ch.id)


## 一个选项：整行宽、左对齐（乙 石刻：商店纸卷键拉满整行）
func _option_button(text: String, handler: Callable) -> Button:
	var b := ScrollKey.make(text, handler)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if b is ScrollKey:
		(b as ScrollKey).indent(OPTION_INDENT)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## 303 复测（英文大字号）：选项字太长时缩字号，缩到底还放不下就裁掉，不撑宽右页
func _fit_option(b: Button) -> void:
	if _page_w <= 0.0:
		return
	var box := b.get_theme_stylebox("normal")
	var room := _page_w - (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0)
	if b.icon != null:
		room -= float(b.icon.get_width()) + float(b.get_theme_constant("h_separation"))
	TextFit.shrink_button_to(b, room)
	b.clip_text = true


#region 公开动作
## 选第 i 项。选不了返回 false
func choose(i: int) -> bool:
	if is_briefing():
		flow.close_briefing()
		return true
	if flow.choose_event(i):
		return true
	# 作者 10-22：点了选项没反应 —— 这一屏的事件已经不是局里等着选的那个了（死页）：照局里的状态往下走，日志里记一笔
	var pend: EventDef = flow.run.events.pending_event() if flow.run != null else null
	push_warning("EventScreen: option %d of %s refused (pending %s)" % [i, _def.id if _def != null else &"-", pend.id if pend != null else &"-"])
	if pend != _def:
		flow.resume()
	return false


## 通用的「往下走」：选项页选第一个能选的，结果页继续
func proceed() -> void:
	if is_briefing():
		flow.close_briefing()
		return
	if _def != null and flow.run != null and flow.run.events.pending_event() == _def:
		for i in _def.options.size():
			if bool(flow.run.events.option_state(i)["ok"]):
				choose(i)
				return
		return
	flow.resume()


func is_options_page() -> bool:
	return _def != null


## 218 补充一：这一屏是开局屏「出发」之前的交代（[method GameFlow.show_briefing]）—— 局还没开，选项都是「知道了，出发」
func is_briefing() -> bool:
	return bool(_payload.get("briefing", false))


## 背包整理面板叠在事件上；收起时重画选项（条件可能因为整理过了而满足）
func toggle_bag() -> void:
	if _bag != null:
		_close_bag()
		_rebuild()
		return
	if flow.run == null:
		return
	# 157：结果页有收获行时和它共用一层拖拽（从收获行拖进棋盘）；拖拽层挪到最上面，残影画在背包浮窗之上
	var shared := _drag if _harvest != null and is_instance_valid(_drag) else null
	_open_bag(flow.run, shared)
	if shared != null:
		move_child(shared, -1)


## 134（作者定）：地上双击 —— 背包开着就交给背包面板；没开就进包并打开背包（放不下只开背包、面板里提示）
func ground_double_clicked(uid: int) -> bool:
	if _bag != null:
		return false
	return _ground_to_bag(uid)


## 090：Esc —— 开着背包就关背包；结果页就「继续」；等着选的事件不接（必须选）
func escape() -> bool:
	if _bag != null:
		toggle_bag()
		return true
	if not is_options_page():
		proceed()
		return true
	return false


func _rebuild() -> void:
	_option_btns.clear()
	_reopen(_payload)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if _bag == null and is_options_page() and key.keycode >= KEY_1 and key.keycode <= KEY_9:
		var i := int(key.keycode - KEY_1)     # 277 第 1 条：数字键按选项序（同营地）；灰着的不选
		if i < _option_btns.size() and is_instance_valid(_option_btns[i]) and not _option_btns[i].disabled:
			_option_btns[i].pressed.emit()
			get_viewport().set_input_as_handled()
		return
	if key.keycode != KEY_B or not is_options_page() or is_briefing():
		return
	toggle_bag()
	get_viewport().set_input_as_handled()


## 277 第 1 条：确认键只管结果页（= 继续）和开局交代（= 出发）；选项页要按数字选，免得一下按过头
func confirm_key(_space: bool) -> bool:
	if _bag != null:
		return false
	if not is_options_page() or is_briefing():
		proceed()
		return true
	return false
#endregion

## 事件屏（063）：每个配了事件的点踩上去先到这里 —— 标题、图像、正文、几个选项；条件没过的灰掉并写原因。
## 选了之后如果后果做了什么（给东西、回体力、给 buff、说了话），再显示一页结果，「继续」往下走。
##
## 两种模式由 payload 决定：带 `def` 是选项页，带 `detail` 是结果页。
extends GameScreen

## 整块框的大小（视口 1600×1000）：占大半个屏幕，左栏是图
const PANEL_SIZE := Vector2(1320, 760)
## 433（作者 12-05 选 C）：插图「印」在书页上 —— 正片叠底，纸纹和书脊阴影透进图里，四边淡进纸里
const PRINT_SHADER := preload("res://ui/game/book_print.gdshader")

const Gambler := preload("res://core/run/roles/gambler_table.gd")
## 赌徒的下注窗（接着搜之前）
var _bet: ColorRect = null

var _def: EventDef = null
var _node: MapNode = null
var _option_btns: Array[Button] = []
## 303 复测：右页字区宽（选项字按它缩，不撑宽右页）
var _page_w := 0.0
## 113：藏起来的选项要说的那几句（[member EventOption.hint_when_hidden]），排在选项下面
var _hints: Array[String] = []


## BELL-01：校钟按下了（花时间的选项都先欠着）
var _owe := false


var _payload: Dictionary = {}
## 157：结果页的「收获」行（这次给的、还在地上的那几件，能直接拖进棋盘）与它用的那层拖拽
var _harvest: HarvestRow = null


func open(payload: Dictionary) -> void:
	_payload = payload
	_node = payload.get("node", null)
	var def = payload.get("def", null)
	if def is EventDef:
		_def = def
		_open_options()
	else:
		_open_result(payload)


const LOCAL_NOTE_W := 760.0


func _open_options() -> void:
	# 084：文字里的 {char_name} 这类占位符与 {c:hp}…{/c} 样式码在这里替换（docs/text-placeholders.md）
	var ctx := TextTemplate.context_for(flow.run, _node, _payload.get("extra", {}))
	_hints.clear()
	var title := TextTemplate.plain(_def.title_for() if _def.title_for() != "" else String(_def.id), ctx)
	# 101 第 5 刀：文本层只产出带颜色名的样式码；169：颜色名由富文本块按所在的底换（浅石板暗字）
	var body := CoinLabel.inline_bbcode(TextTemplate.render(_def.text_for(), ctx), UiTheme.sz(UiTheme.RICH_BODY_SIZE))     # 336 修：正文里的钱画金币（撤离费）
	if _def.id == &"extract_default" and flow.run != null and flow.run.character_id == &"astrologer" and preload("res://core/run/role_rules.gd").rank(flow.run, "guide") > 0:
		if not preload("res://core/run/remote_haul.gd").options(flow.run, "star").is_empty():
			body += UiText.t("role.guide_exit")
	var local := _local_intel()
	if local != "":
		body += "\n\n" + local     # HUNTER-02：这张图自己的猎手，这一场的实际数
	var at_risk := GamblerPanel.at_risk(flow.run) if flow.run != null and not is_briefing() else 0
	var hearts := GamblerPanel.hearts_at_risk(flow.run) if flow.run != null and not is_briefing() else 0
	var staked := GamblerPanel.items_at_risk(flow.run) if flow.run != null and not is_briefing() else 0
	if at_risk + hearts + staked > 0 and _def.options.any(func(o: EventOption) -> bool: return o.outcomes.any(func(x: Variant) -> bool: return x is ExtractOutcome)):
		body += CoinLabel.inline_bbcode(TextTemplate.render(UiText.t("bet.extract_items") % staked if staked > 0 else (UiText.t("bet.extract_hearts") % hearts if hearts > 0 else UiText.t("bet.extract_line") % at_risk), ctx), UiTheme.sz(UiTheme.RICH_BODY_SIZE))
	var col := _frame(EventArt.path_for(_def), title, body)     # 433：画面键的图 → 事件自己配的图 → 占位
	for i in _def.options.size():
		var opt := _def.options[i] as EventOption
		var state := {"ok": true, "why": ""} if is_briefing() else BellKey.state(flow, i, flow.run.events.option_state(i), _owe)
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
		var label := TextTemplate.plain(opt.label_for(), octx)
		if flow.run != null and _searches(opt):
			label = GamblerPanel.search_label(flow.run, _node, label)
		var spends := opt.outcomes.any(func(o: Variant) -> bool: return o is ChangeMoney and (o as ChangeMoney).spends())
		var deal := EventDeal.read(label, spends, TextTemplate.plain(String(octx.get("lose_name", "")), octx))
		if not is_briefing() and not SeenEvents.knows(flow.meta, _def.id, i):     # 作者 12-28：没选过的不写奖励，付出和风险照写
			deal.hide_gains()
		var won := UiText.t("event.deal_sep").join(deal.won)
		if won != "" and won.length() <= WON_CHARS:     # 短的和别的奖励一起写在行尾
			deal.gain.append({"icon": "", "text": won})
			won = ""
		deal.title = BellKey.label(flow, i, deal.title, _owe)
		var b := _option_button(deal.title, func(): choose(idx), str(_option_btns.size() + 1))     # 433：圈里的数 = 按哪个数字键选它
		b.disabled = not ok
		if deal.pay.is_empty() and ok:
			EventCostIcons.attach(b, opt)     # 157：字里没写的代价照旧在前面画图标
		_foe_chest(b, opt)
		_option_btns.append(b)
		if not is_briefing():     # SEEN-01
			b.stepped = SeenEvents.last(flow.meta, _def.id) == i
			var was := _last_time(i)
			if was != "":
				b.tooltip_text = was if b.tooltip_text == "" else b.tooltip_text + "\n" + was
		col.add_child(b)     # 先挂进界面再量字号：挂进去之前读不到主题字号，只拿到默认 16 号并被锁死（首次进游戏「出发」看着像小标题）
		var why := "" if ok else (hint if hint != "" else String(state["why"]))
		var lack := why if why.length() <= LACK_CHARS else ""     # 短的缺什么写在行尾
		if not (deal.pay.is_empty() and deal.gain.is_empty() and lack == ""):
			b.set_deal(deal.pay, deal.gain, lack)
		_fit_option(b)
		if deal.note != "":
			col.add_child(_under(deal.note))
		if won != "":
			col.add_child(_under(won, true))
		if why != "" and lack == "":
			col.add_child(_under(why))
	for line in _hints:
		col.add_child(_wrapped(line, 13, UiPalette.DIM, 420))
	_loosen_options.call_deferred(LAYOUT_WAITS)     # 排完版才知道正文底下剩多少
	# 作者 12-25：不走流程的几件事（校钟、吹灯、整理背包、抛包）固定排在页底一行
	var tools := UiTheme.hflow(6)
	tools.name = "Tools"
	col.add_child(tools)
	if not is_briefing() and BellKey.offered(flow, _node):
		var bell := BellKey.dress(InkOption.make(BellKey.text(_owe), toggle_bell), flow)
		bell.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tools.add_child(bell)
		if bell.disabled:
			col.add_child(_label("　" + BellKey.why(flow), 13, UiPalette.DIM))
	if not is_briefing() and Night.can_snuff(flow.run):     # NIGHT-02：不用开背包也能吹灭
		var snuff := InkOption.make(UiText.t("night.snuff"), _snuff)
		snuff.name = "SnuffKey"
		snuff.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tools.add_child(snuff)
		col.add_child(_wrapped(Night.snuff_tip(flow.run), 13, UiPalette.DIM, 420))
	# 083：事件屏上也能整理背包（教程的「先整理再开打」要在这里做；15 节第 7 项的尾巴）
	if flow.run != null and not is_briefing():     # 218 补充一：交代时局还没开
		var sort := InkOption.make(UiText.t("event.sort_pack"), toggle_bag)     # 433：和选项同一种墨线条目（不编号，画小菱形）
		sort.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		tools.add_child(sort)
		if not _option_btns.is_empty() and (_option_btns[0] as Button).disabled:
			var open_ones := _option_btns.filter(func(b: Button) -> bool: return not b.disabled)
			KeyWalk.turn_to(sort if open_ones.is_empty() or _def.options[0].hint_when_hidden != "" else open_ones[0])     # 头一条灰着：别停在它上面
		if EscapeBag.offered(flow.run) and flow.run.events.pending_event() == _def:     # ESCAPE-BAG-01：猎手撞上来、被缠上时
			var toss := InkOption.make(EscapeBag.tx("key"), open_escape_bag)
			toss.name = "EscapeBagKey"
			toss.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			tools.add_child(toss)


## 缺的东西不超过这么多字就写在行尾
const LACK_CHARS := 8     # 「需要 100 币」也写得下


## 写成句子的奖励不超过这么多字就写在行尾
const WON_CHARS := 12


## 选项下面的一行小字，和选项的字对齐；[param gain] = 写的是奖励：绿字、靠右，和行尾的奖励对齐
func _under(text: String, gain: bool = false) -> Control:
	var right := 6 if gain else 0
	var pad := UiTheme.margins(MarginContainer.new(), UiTheme.INK_OPTION_INDENT, 0, right, 0)
	var line := _wrapped(text, 15, InkOption.GAIN_INK if gain else UiPalette.DIM, _page_w - UiTheme.INK_OPTION_INDENT - right)
	if gain:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pad.add_child(line)
	return pad


## 一次结果里的得失，每样一行（东西另写）
static func facts(p_flow: GameFlow, detail: Dictionary) -> Array[String]:
	var lines: Array[String] = []
	if int(detail.get("restored", 0)) != 0:
		lines.append(UiText.t("event.vitality_up") % int(detail["restored"]))
	if int(detail.get("spent", 0)) != 0:
		lines.append(UiText.t("event.vitality_down") % int(detail["spent"]))
	if int(detail.get("xp", 0)) > 0:
		lines.append(UiText.t("event.xp_up") % int(detail["xp"]))     # 372：神坛祷告
	if int(detail.get("money", 0)) != 0:
		lines.append(UiText.t("event.money") % int(detail["money"]))
	for fid in detail.get("rep", {}):     # EVENT-MORE-02
		var fac := Commissions.faction(StringName(String(fid)))
		lines.append(UiText.t("event.rep") % [Names.of(fac) if fac != null else String(fid), int(detail["rep"][fid])])
	for id in detail.get("buffs", []):
		var bd: RunBuffDef = p_flow.buff_defs.get(StringName(String(id)), null)
		lines.append(UiText.t("event.buff_gained") % (Names.of(bd) if bd != null else String(id)))
	for id in detail.get("buffs_removed", []):
		var bd2: RunBuffDef = p_flow.buff_defs.get(StringName(String(id)), null)
		lines.append(UiText.t("event.buff_lost") % (Names.of(bd2) if bd2 != null else String(id)))
	for got in detail.get("belt", []):
		lines.append(UiText.t("event.belt_got") % String(got))     # 160 补一
	var lost: Array[String] = []
	for name_ in detail.get("items_lost", []):
		lost.append(String(name_))
	if not lost.is_empty():
		lines.append(UiText.t("event.items_lost") % UiText.t("setup.list_sep").join(lost))
	var dropped: Array[String] = []
	for name_ in detail.get("items_dropped", []):
		dropped.append(String(name_))
	if not dropped.is_empty():
		lines.append(UiText.t("event.items_dropped") % UiText.t("setup.list_sep").join(dropped))
	return lines


## SEEN-01：第 [param i] 项上回得到了什么，一行；没选过、没有得失是空的
func _last_time(i: int) -> String:
	var got := SeenEvents.got(flow.meta, _def.id, i)
	var parts: Array[String] = []
	var names: Array[String] = []
	for id: Variant in got.get("items", []):
		var d := flow.items.get_def(StringName(String(id)))
		if d != null:
			names.append(Names.of(d))
	if not names.is_empty():
		parts.append(UiText.t("setup.list_sep").join(names))
	parts.append_array(facts(flow, got))
	return UiText.t("event.last_time") % UiText.t("setup.list_sep").join(parts) if not parts.is_empty() else ""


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
	lines.append_array(facts(flow, detail))
	if int(detail.get("waited", 0)) > 0:
		lines.append(UiText.t("event.waited") % int(detail["waited"]))
	if int(detail.get("owed", 0)) > 0:
		lines.append(UiText.t("bell.owed") % [int(detail["owed"]), BellModule.plan_text(BellModule.split(int(detail["owed"])))])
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
	var col := _frame(image, EventDeal.read(String(payload.get("outcome", UiText.t("event.default_title")))).title, "\n".join(lines))
	_harvest = null
	if not harvest.is_empty():
		# 226 批二：「收获　拖进背包，或双击……」那行删了（格上的悬浮窗说双击进包）
		_harvest = HarvestRow.new()
		_harvest.label_font = font
		_harvest.setup(flow.run.storage, harvest)
		_harvest.item_double_clicked.connect(func(_v: ContainerView, uid: int): _harvest_to_bag(uid))     # 双击 = 进包（背包开着也进；441：放得下不开背包）
		_tip_double(_harvest, "act.take")     # 230
		col.add_child(_harvest)
		_drag = DragLayer.new()
		_drag.label_font = font
		_drag.stash = flow.run.storage
		_drag.drop_outside_to_stash = true
		_drag.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(_drag)
		_drag.register_view(_harvest)
		col.add_child(_option_button(UiText.t("event.take_on"), take_on))     # CLICKS-01
	col.add_child(_option_button(UiText.t("menu.continue"), proceed))
	# 441（作者 12-05）：有收获不再自动打开背包 —— 东西在收获行（地上），双击进包、想摆位置再自己开背包


## 441：收获行双击 —— 放得下就直接进包、不开背包；放不下才开背包（在面板里提示没地方，好让玩家腾位置）
func _harvest_to_bag(uid: int) -> bool:
	if _bag != null:
		return _ground_to_bag(uid)
	var run := flow.run if flow != null else null
	if run == null or run.storage == null or run.board == null or run.storage.get_item(uid) == null:
		return false
	if InventoryService.transfer_auto(run.storage, uid, run.board):
		return true
	return _ground_to_bag(uid)


## CLICKS-01：收获都进包再继续；放不下的留在地上，说一句
func take_on() -> void:
	var run := flow.run
	var got := 0
	var left := 0
	for uid in _harvest_uids(_payload.get("detail", {})):
		if InventoryService.transfer_auto(run.storage, uid, run.board):
			got += 1
		else:
			left += 1
	if got > 0:
		AudioHub.play(&"loot.take_all")
	if left > 0:
		NoticeLayer.post(self, UiText.t("loot.took_partial") % [got, left])
	proceed()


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
	var ir := _rect(meta.get("image_rect", [10, 44, 640, 672]))
	var tr_ := _rect(meta.get("text_rect", [690, 44, 600, 672]))
	var has_art := EventImage.load_texture(image_path) != null
	var image := EventImage.area(image_path if has_art else "", "", ir.size, 22, 12, "", 6, true)     # 226 批二：缺图不写占位标题
	image.name = "Image"
	image.set_meta(&"placeholder", not has_art)
	image.position = ir.position
	image.size = ir.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if has_art:
		var m := ShaderMaterial.new()
		m.shader = PRINT_SHADER
		for c in image.get_children():
			if c is TextureRect:
				c.material = m
	page.add_child(image)
	_page_w = tr_.size.x
	var col := _vbox(14)
	col.name = "Page"
	col.position = tr_.position
	col.size = tr_.size
	col.custom_minimum_size = tr_.size
	page.add_child(col)
	var heading := intro_heading()
	if heading.contains(title):     # FIRST-HOUR-01：章节名里已经有这个名字（「序章二：岔路」），不上下写两遍，正文也多出一行
		title = heading
		heading = ""
	var head := _frame_title(title)
	_fit_title(head, tr_.size.x)
	head.custom_minimum_size.y = float(meta.get("title_h", 52))
	col.add_child(head)
	var under := Control.new()     # 花饰线在图里：正文从 title_h + 22 起
	under.custom_minimum_size.y = 22.0 - 14.0
	col.add_child(under)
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


## MAP06-F：标题比书页宽就先去掉末尾那段括号（结果页拿选项文字当标题，得失下面都逐行写了）；还宽就缩字号，不许伸出书外
const TITLE_MIN_SIZE := 16

func _fit_title(head: Label, width: float) -> void:
	var face := head.get_theme_font(&"font")
	var fs := head.get_theme_font_size(&"font_size")
	if face.get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= width:
		return
	var cut := maxi(head.text.rfind("（"), head.text.rfind(" ("))
	if cut > 0 and (head.text.ends_with("）") or head.text.ends_with(")")):
		head.text = head.text.left(cut)
	TextFit.shrink_label(head, width, fs, TITLE_MIN_SIZE)


## 433（作者 12-09）：翻页用 —— 书的纸面（`page_rect`）与书脊（`spine_x`）从面板坐标换到全局坐标（面板 = 框的左上角）；没有框返回空
func book_rect() -> Rect2:
	if overlay_frame() == null:
		return Rect2()
	var r := _rect(OverlayFrame.book_meta().get("page_rect", [0, 10, 1320, 762]))
	return Rect2(overlay_frame().global_position + r.position, r.size)


func book_spine() -> float:
	return overlay_frame().global_position.x + float(OverlayFrame.book_meta().get("spine_x", 660)) if overlay_frame() != null else 0.0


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


## 一个选项：整行宽、左对齐。433（作者 12-05 选 C1）：羊皮纸上的墨线条目（[InkOption]），[param mark] 是圈里的编号（空 = 小菱形）
func _option_button(text: String, handler: Callable, mark: String = "") -> InkOption:
	var b := InkOption.make(text, handler, mark)
	if mark == "1":
		KeyWalk.home(b, 1)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


## 303 复测（英文大字号）：选项字太长时缩字号，缩到底还放不下就裁掉，不撑宽右页
func _fit_option(b: Button) -> void:
	if _page_w <= 0.0:
		return
	var box := b.get_theme_stylebox("normal")
	var room := _page_w - (box.get_margin(SIDE_LEFT) + box.get_margin(SIDE_RIGHT) if box != null else 0.0)
	if b.icon != null:
		var most := b.get_theme_constant("icon_max_width")
		room -= float(mini(b.icon.get_width(), most) if most > 0 else b.icon.get_width()) + float(b.get_theme_constant("h_separation"))
	if (b as InkOption).stepped:
		room -= InkOption.STEP_W
	room -= (b as InkOption).deal_w
	b.set_meta(&"room", room)
	(b as InkOption).fit_name(room)


const LAYOUT_WAITS := 6


## CHK-1225-67：行尾那段把名字挤小了的，正文底下还有空就挪到下一行；没空的照旧缩字，不去挤正文
func _loosen_options(waits: int) -> void:
	if waits > 0:     # 一层套一层的容器分几轮才排完；都在这一帧里，看不到跳动
		_loosen_options.call_deferred(waits - 1)
		return
	if _option_btns.is_empty():
		return
	var page := _option_btns[0].get_parent().get_parent()     # 重画时旧的一页可能还没走，不按名字找
	var scroll := page.get_children().filter(func(c: Node) -> bool: return c is ScrollContainer)[0] as ScrollContainer
	var spare := scroll.size.y
	for c in scroll.get_children():
		if c is RichTextLabel:
			spare -= (c as RichTextLabel).get_content_height()
	for b: InkOption in _option_btns:
		var tall := b.cramped()
		if tall > 0.0 and tall <= spare:
			spare -= tall
			b.give_line(float(b.get_meta(&"room")))


#region 公开动作
## 选第 i 项。选不了返回 false
func choose(i: int) -> bool:
	if is_briefing():
		flow.close_briefing()
		return true
	if _bet != null:
		return false
	if _bet_first(i):
		_open_bet(i)     # 赌徒：上一手结了，接着搜之前先押下一手
		return true
	if flow.choose_event(i, BellKey.applies(flow, i, _owe)):
		return true
	if not flow.event_choice_error.is_empty():
		say(flow.event_choice_error)
		return false
	# 作者 10-22：点了选项没反应 —— 这一屏的事件已经不是局里等着选的那个了（死页）：照局里的状态往下走，日志里记一笔
	var pend: EventDef = flow.run.events.pending_event() if flow.run != null else null
	push_warning("EventScreen: option %d of %s refused (pending %s)" % [i, _def.id if _def != null else &"-", pend.id if pend != null else &"-"])
	if pend != _def:
		flow.resume()
	return false


## ESCAPE-BAG-01：「抛包脱身」的确认框
var _escape_shade: ColorRect = null


func open_escape_bag() -> bool:
	if _escape_shade != null or _bag != null or _bet != null or not EscapeBag.offered(flow.run):
		return false
	_escape_shade = escape_bag_modal(close_escape_bag)
	return true


func close_escape_bag() -> void:
	if _escape_shade != null:
		_escape_shade.queue_free()
		_escape_shade = null


static func _searches(opt: EventOption) -> bool:
	return opt.outcomes.any(func(x: Variant) -> bool: return x is OpenSearch)


## 第 [param i] 项是搜索、能选，而赌徒桌上没有押着的
func _bet_first(i: int) -> bool:
	if flow.run == null or _def == null or i < 0 or i >= _def.options.size() or not _searches(_def.options[i]):
		return false
	return flow.run.events.pending_event() == _def and bool(flow.run.events.option_state(i)["ok"]) and Gambler.due(flow.run)


## 押定就照选第 [param i] 项（搜索）；「先看看」回到这一页
func _open_bet(i: int) -> void:
	_bet = _shade(0.7, true)
	var frame := _modal_panel(UiText.t("bet.title"), 24)
	_bet.get_child(0).add_child(frame)
	var panel := GamblerPanel.new(flow)
	frame.content.add_child(panel)
	panel.closed.connect(close_bet)
	panel.placed.connect(func() -> void:
		close_bet()
		choose(i))


func close_bet() -> void:
	if _bet != null:
		_bet.queue_free()
		_bet = null


## BELL-01：按下 / 松开校钟，选项跟着改字
func toggle_bell() -> void:
	_owe = not _owe
	_rebuild()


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


## NIGHT-02：吹灭提灯；按过就灰着，这一屏的别的选项不动
func _snuff() -> void:
	if Night.snuff(flow.run):
		(find_child("SnuffKey", true, false) as InkOption).disabled = true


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
	_open_local_note()


const FOE_CHEST_W := 44
const ChestLook := preload("res://ui/game/chest_screen.gd")


## HUNTER-BAG-01：迎战那一项右头画出打赢他能得的那只箱子
func _foe_chest(b: Button, opt: EventOption) -> void:
	if flow.run == null or is_briefing() or flow.run.hunters == null or not opt.outcomes.any(func(o: EventOutcome) -> bool: return o is HunterFight):
		return
	var rarity := flow.run.hunters.chest_of(flow.run.hunters.by_uid(int(flow.run.events.pending.get("hunter", -1))))
	if rarity < 0:
		return
	b.icon = EventImage.load_texture(ChestLook.load_skin(flow.run.events.chest_skin).closed_for(rarity))
	b.icon_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.expand_icon = true
	UiTheme.icon_width(b, FOE_CHEST_W)


## HUNTER-02：追上来的是本地猎手时那一段敌情（不是 / 不是猎手这一屏 = 空）
func _local_intel() -> String:
	if flow.run == null or is_briefing() or _def == null:
		return ""
	return LocalHunter.intel(flow.run, int(flow.run.events.pending.get("hunter", -1)))


## 整理背包时敌情写在下沿一张便条上：挪动或放下东西立刻变
func _open_local_note() -> void:
	if _local_intel() == "" or _bag == null:
		return
	var note := UiTheme.panel_margins(PanelContainer.new(), UiTheme.PANEL_SUMMARY_NOTE, 18, 18, 18, 10)     # 上边给图钉留地方
	UiTheme.apply_tone(note, UiTheme.PANEL_SUMMARY_NOTE)
	note.name = "LocalHunterNote"
	var text := UiTheme.make_wrapped("", 13, UiTheme.INK, LOCAL_NOTE_W)
	note.add_child(text)
	_bag.add_child(note)
	note.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)     # 顶端栏盖得住上沿，放下沿
	note.grow_horizontal = Control.GROW_DIRECTION_BOTH
	note.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var view := _bag_panel.get("board_view") as InventoryView
	var rewrite := func() -> void:
		text.text = _local_intel()
		if view != null:     # HUNTER-03：会被套住的那把描出来
			view.snare_key = "trick.loop_mark"
			view.snare_uid = LocalHunter.snared(flow.run, int(flow.run.events.pending.get("hunter", -1)))
	rewrite.call()
	var board := flow.run.board
	board.changed.connect(rewrite)
	note.tree_exited.connect(func() -> void:
		if board.changed.is_connected(rewrite):     # 整屏一起拆时已经断了
			board.changed.disconnect(rewrite))


## 134（作者定）：地上双击 —— 背包开着就交给背包面板；没开就进包并打开背包（放不下只开背包、面板里提示）
func ground_double_clicked(uid: int) -> bool:
	if _bag != null:
		return false
	return _ground_to_bag(uid)


## 090：Esc —— 开着背包就关背包；结果页就「继续」；等着选的事件不接（必须选）
func escape() -> bool:
	if _close_book():
		return true
	if _escape_shade != null:
		close_escape_bag()
		return true
	if _bet != null:
		close_bet()
		return true
	if _bag != null:
		toggle_bag()
		return true
	if not is_options_page():
		proceed()
		return true
	return false


func _rebuild() -> void:
	_bet = null
	_escape_shade = null
	_option_btns.clear()
	_reopen(_payload)


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var modal := ModalFocus.top_in(get_viewport())
	if modal != null and modal != _bag:     # 弹着窗：数字键、B 都不动底下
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

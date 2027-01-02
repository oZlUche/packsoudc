## 悬浮窗（084）：跟着鼠标的一小块面板，写 BBCode。两处用：容器视图里停在一件道具上（[ItemTooltip]），地图上停在一个点上（[NodeTooltip]）。
##
## 170（作者定）：**十字军之王式的固定悬浮窗** —— 深底白字（[constant UiTheme.ART_TOOLTIP]），道具说明分块（头 / 分隔线 / 正文 / 虚线 / 脚注）。
## - 跟随：停在道具上出现、贴着道具；作者 10-27：没钉住时鼠标一离开道具 / 关键词就当场收（移进悬浮窗也收），不再有宽限。
## - 钉住：作者 2026-10-17 —— 悬浮窗出来后，鼠标还停在**叫出它的源**上（道具 / 关键词 / 地图点）或在窗里，先等 [constant PIN_DELAY_SEC] 秒（193），再满 [constant PIN_SEC] 秒就钉 ——
##   一道黄铜线从左上角沿外框**顺时针**走一圈，走完即钉；源和窗都离开了归零。钉住后右上角一颗钉子，窗不再动；源换了也不换窗。
## - 关键词：钉住的窗里带下划线的词（`[url=term:<id>]`，[method Glossary.mark]）停 [constant TERM_SEC] 秒预览，点击立即钉住**子窗**（同样可钉、可再开），深度封顶 [constant MAX_DEPTH]。
## - 收起：鼠标离开源与钉住的窗及它所有子窗 → 整串收掉；按 Esc、点窗外（开始拖拽也是先点下去）也收。
##   作者 2026-11-27：贴着物件摆的窗（道具 / 图鉴格 / 配方格）**当场收**，不再等 —— 窗紧贴物件外框（[constant ANCHOR_GAP] 0）、子窗紧贴父窗（[constant CHILD_GAP] 0），
##   物件的整个外框也算「在源上」（异形道具凹进去那块），所以鼠标从道具挪进窗路上不会落空；只有照鼠标摆的文字窗（地图点、HUD）离鼠标有缝，仍留 [constant AWAY_SEC] 秒。
## - 193：源每帧核对（[method tick]）—— 道具窗的视图藏了 / 释放了、道具不在了就整串收；鼠标在不在那一格每帧重算，不只信鼠标事件
## 087 的词条侧窗取消：词条只以下划线关键词存在，`terms` 是 `{id: {"name", "text"}}`（[method ItemTooltip.describe_full]）供子窗查。
##
## 加进一个铺满的宿主控件里（叠层 / 屏），自己不挡鼠标（窗本身挡）。登记容器视图后，鼠标在视图里动就查底下是哪件、显示说明；
## 别的来源（地图）直接调 [method show_text] / [method hide_tip]。计时都在 [method tick]（测试直接喂时间与鼠标位置）
class_name HoverTip
extends Control

## GARDENER-04：鼠标停到 / 离开窗里一个 meta 链接（`spore:<uid>` 等；空 = 离开）
signal meta_hovered(meta: String)

const MAX_WIDTH := 360.0     # 170 定稿：字大一号后 340 放不下武器那一行
## 185：只写文字的主窗按内容收窄，下限这么宽（道具窗固定 [constant MAX_WIDTH]）
const MIN_WIDTH := 220.0
const CHILD_WIDTH := 260.0
## 193 补充三：只写一个名字的子窗最窄多宽
const NAME_ONLY_MIN_WIDTH := 40.0
## 170 §3：钉住要停多久、关键词开子窗要停多久、离开钉住的窗多久收、子窗最多几层（含主窗）
const PIN_SEC := 0.6
## 193（作者「放在道具区域内 0.5 秒后再开始」）：钉住进度线先等这么久才起步；主窗子窗一样
const PIN_DELAY_SEC := 0.5
const TERM_SEC := 0.25
## 286 测试 11-07：带配方词的窗没钉住时，鼠标从道具挪进窗里要过一条缝（格子边到窗边几像素）—— 窗四周这么宽也算「在窗里」
const RECIPE_BRIDGE_PX := 16.0
const AWAY_SEC := 0.4
## 道具窗太长时中间那块最短收到多高
const SCROLL_MIN_HEIGHT := 32.0
const MAX_DEPTH := 3
## 钉住进度线（作者 12-05 选 A：2 px 黄铜线压在铜框、金框上看不出）：米白亮芯 + 外面一圈暗边 + 线头一个光点
const RING_WIDTH := 3.5
const RING_COLOR := Color("fff2c8")
const RING_HALO_WIDTH := 8.0
const RING_HALO_COLOR := Color(0.08, 0.05, 0.03, 0.8)
const RING_HEAD_RADIUS := 5.0
const RING_HEAD_COLOR := Color("fffbe8")
const RING_GLOW_RADIUS := 9.0
const RING_GLOW_COLOR := Color(1.0, 0.85, 0.45, 0.35)
## 464（作者 12-06）：外框那圈之外，窗里一角再画一个白底小环，同一份钉住进度。半径 / 环宽 / 圆心离窗边多远
const DIAL_R := 11.0
const DIAL_WIDTH := 3.5
const DIAL_INSET := 18.0
const DIAL_CORNER_INSET := 8.0
## 小环走过的弧（白）、没走的槽（暗半透明）、里外两侧的深色描边
const DIAL_ARC := Color("f4efe4")
const DIAL_TRACK := Color(0.1, 0.08, 0.06, 0.55)
const DIAL_EDGE := Color("2a1e12")
## 小环放哪个角：0 左上 / 1 右上 / 2 右下 / 3 左下。作者 12-06 选 A 左上；探针 `tools/probe_pin_dial.gd` 改它出样品
static var dial_corner := 0
## 收藏丝带以铭牌下缘为纵向原点，旗面与点击区共用边框挂点。
## 放下的长度：没收藏 15、停上去 19、收藏了 46（拉下时过头到 50 弹回）；金星 22，中心在丝带底往上 21；名字行右边让 48
const FAV_HIT_WIDTH := 44.0
const FAV_HIT_RIGHT := 68.0
const FAV_W := 30.0
const FAV_RIBBON_LEN := 50.0
const FAV_LEN_OFF := 15.0
const FAV_LEN_HOVER := 19.0
const FAV_LEN_ON := 46.0
const FAV_LEN_OVER := 50.0
const FAV_DIM := Color(0.62, 0.54, 0.5)
const FAV_STAR := 22.0
const FAV_STAR_UP := 21.0
const FAV_MARGIN := 48.0
const FAV_HIT_MIN_H := 24.0
## 220 E：词条子窗底部那一行（点了开百科的对应页）
const CODEX_LINK := "百科 >"     # zh text; shown via UiText "tip.codex_link"
const CODEX_META := "codex:"

## 220 E：导演挂上的两个钩子 —— 词条名 → 百科页 id（查不到给空），和「开这一页」。没挂（测试里单独造的悬浮窗）就不画那一行
static var codex_page: Callable = Callable()
static var open_codex: Callable = Callable()

## 一扇悬浮窗（主窗或子窗）：头 / 分隔线 / 正文 / 虚线 / 脚注（只写文字时只有正文），外框上画钉住进度与钉子
class TipWindow extends PanelContainer:
	var depth := 0
	var nameplate: RichTextLabel
	var title_inset: MarginContainer
	var head: RichTextLabel
	var sep: ColorRect
	var body: RichTextLabel
	## 名字行与脚注之间的各小节都在 main 里；窗比屏幕高时 scroll 收短、里面滚（[method limit_height]），平时不滚、照内容高。
	## scroll_box 只为滚动时往右多让出滚动条的宽，字的折行不变
	var scroll_box: MarginContainer
	var scroll: ScrollContainer
	var main: VBoxContainer
	## 417（作者 11-28 选 B）：武器的「战斗」小节（带字虚线 + 两列行），在分隔线下、正文前
	var fight_dash: HBoxContainer
	var fight_title: RichTextLabel
	var fight_body: RichTextLabel
	var honor_box: PanelContainer
	var honor_icon: RichTextLabel
	var honor_heading: RichTextLabel
	var honor_progress: ProgressBar
	var honor_remaining: RichTextLabel
	var honor_route := ""
	var plain_body := ""
	## 固定后换上的正文（格挡、护甲拆成「原值 +多出来的」）；空 = 和没固定时一样
	var pinned_body := ""
	var pinned_fight: Callable
	var header_tags: RichTextLabel
	var headline: RichTextLabel
	var source_dash: HBoxContainer
	var source_body: RichTextLabel
	## ITEM-STORY-01：三道刻痕 —— 脚注下面，固定悬浮窗后才展开
	var story_dash: HBoxContainer
	var story_body: RichTextLabel
	var head_row: HBoxContainer
	## 作者 11-27（71）：食材的「下锅」小节 —— 和赐福小节同样的带字虚线 + 两列行，在正文前面；没有就藏
	var pot_dash: HBoxContainer
	var pot_title: RichTextLabel
	var pot_body: RichTextLabel
	## 作者 12-11：食堂外的「下锅」小节先藏着，固定悬浮窗后才展开
	var pot_on_pin := false
	## P04：构筑三层的详情（固定后接在正文后面）
	var build_detail := ""
	## 作者 12-24：「词条」小节 —— 正文后面，和「战斗」同样的带字虚线；一条都没有就藏
	var affix_dash: HBoxContainer
	var affix_body: RichTextLabel
	## 257：道具窗的赐福小节 —— 居中神名的虚线（[method titled_dash]）+ 两列行；没有就藏
	var faith_dash: HBoxContainer
	var faith_title: RichTextLabel
	var faith_body: RichTextLabel
	var recipe_dash: HBoxContainer
	var recipe_title: RichTextLabel
	var recipe_body: RichTextLabel
	var foot_sep: Control
	var foot_row: HBoxContainer
	var foot: RichTextLabel
	var set_label: Label
	## 230：脚注下面的道具操作按钮（一行两颗 / 一颗占满，[method HoverTip.set_actions]）
	var actions_box: VBoxContainer
	## USE-01：营地里哪里用得到 —— 一行图标，固定后展开成一列
	var uses: UseRows
	var col: VBoxContainer
	## 词条 id → {"name", "text"}（停在关键词上开子窗时查）
	var terms: Dictionary = {}
	var pinned := false
	## 464 补充（作者 12-06）：钉住那一下小图钉的弹出比例（1 = 到位）
	var pin_pop := 1.0:
		set(v):
			pin_pop = v
			queue_redraw()
	var _pin_tween: Tween = null
	## 鼠标在窗里停了多久（钉住进度 = [method HoverTip.pin_progress]）
	var dwell := 0.0
	## 鼠标正停在哪个关键词上（`term:<id>`）、停了多久
	var hover_term := ""
	var hover_t := 0.0
	## 子窗：是父窗的哪个关键词开的
	var origin_term := ""
	var item_mode := false
	var frame_rarity := -1
	var painting := Node2D.new()
	var ground_material := ShaderMaterial.new()
	## 286：正文里有配方词 / 道具词（「可拼为」那一行）—— 没钉住时鼠标从源挪进窗里不收、接着走钉住进度
	var has_recipe := false
	## 265：右上角收藏丝带 —— -1 = 不画（不是道具窗 / 没有局外状态），0 = 没收藏，1 = 收藏了（[method set_fav]）
	var fav := -1
	## 丝带放下来多长（设计像素）、压暗几成（1 = 全暗）、金星几倍（0 = 不画）；切换时 Tween 改这三个
	var fav_len := HoverTip.FAV_LEN_OFF
	var fav_dim := 1.0
	var fav_star_k := 0.0
	var fav_hover := false
	var _fav_tween: Tween = null
	## 点了丝带（[HoverTip] 接：切收藏）
	signal fav_clicked()

	func _init(width: float) -> void:
		UiTheme.panel(self, -1, UiTheme.PANEL_TOOLTIP)
		# 185：皮革窗是深底，挂亮字 —— 嵌在浅石板（战斗屏）里也不继承墨字（名牌同款）
		theme = UiTheme.bright_text_theme()
		full_width = width
		ground_material.shader = preload("res://ui/inventory/inscription_ground.gdshader")
		ground_material.set_shader_parameter("interiors", preload("res://assets/ui/tip/inscriptions/interiors.png"))
		ground_material.set_shader_parameter("marks", preload("res://assets/ui/tip/category_marks.webp"))
		painting.material = ground_material
		painting.show_behind_parent = true
		add_child(painting)
		painting.draw.connect(_paint_frame)
		resized.connect(painting.queue_redraw)
		for art in ["tip/fav_ribbon", "tip/fav_star"]:
			UiTheme.art_cached(art)     # 先读好：兼容渲染器下第一次在 `_draw` 里才读的贴图会画成白块
		mouse_filter = Control.MOUSE_FILTER_STOP
		visible = false
		col = UiTheme.vbox(6)
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(col)
		title_inset = MarginContainer.new()
		title_inset.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_inset.theme_type_variation = UiTheme.MARGIN_TIP_TITLE
		title_inset.custom_minimum_size.y = frame.MIN_HEADER_HEIGHT
		col.add_child(title_inset)
		nameplate = _rich(0)
		title_inset.add_child(nameplate)
		title_inset.hide()
		nameplate.resized.connect(queue_redraw)
		head_row = UiTheme.hbox(10)
		head_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(head_row)
		var metadata := UiTheme.vbox(0)
		metadata.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head_row.add_child(metadata)
		head = _rich(width)
		head.size_flags_vertical = Control.SIZE_EXPAND_FILL
		metadata.add_child(head)
		header_tags = _rich(0)
		metadata.add_child(header_tags)
		headline = _rich(0)
		headline.autowrap_mode = TextServer.AUTOWRAP_OFF
		headline.size_flags_horizontal = Control.SIZE_SHRINK_END
		head_row.add_child(headline)
		sep = ColorRect.new()
		sep.color = UiPalette.LINE.lightened(0.3)     # 170：分隔线比底色提亮一档
		sep.custom_minimum_size = Vector2(width, 1)
		sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(sep)
		scroll_box = MarginContainer.new()
		scroll_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(scroll_box)
		scroll = ScrollContainer.new()
		scroll.mouse_filter = Control.MOUSE_FILTER_PASS
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll_box.add_child(scroll)
		main = UiTheme.vbox(6)
		main.mouse_filter = Control.MOUSE_FILTER_IGNORE
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(main)
		fight_dash = titled_dash(width)
		fight_title = fight_dash.get_child(1) as RichTextLabel
		main.add_child(fight_dash)
		fight_body = _rich(width)
		main.add_child(fight_body)
		pot_dash = titled_dash(width)
		pot_title = pot_dash.get_child(1) as RichTextLabel
		main.add_child(pot_dash)
		pot_body = _rich(width)
		main.add_child(pot_body)
		honor_box = PanelContainer.new()
		honor_box.theme_type_variation = UiTheme.PANEL_HONOR
		main.add_child(honor_box)
		var honor_row := UiTheme.hbox(6)
		honor_box.add_child(honor_row)
		honor_icon = _rich(HoverTip.scaled(66))
		honor_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		honor_row.add_child(honor_icon)
		var progress_column := UiTheme.vbox(3)
		progress_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		progress_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		honor_row.add_child(progress_column)
		honor_heading = _rich(0)
		progress_column.add_child(honor_heading)
		honor_progress = ProgressBar.new()
		honor_progress.show_percentage = false
		honor_progress.max_value = 1.0
		honor_progress.step = 0.001
		honor_progress.custom_minimum_size.y = 5
		honor_progress.mouse_filter = Control.MOUSE_FILTER_IGNORE
		honor_progress.theme_type_variation = UiTheme.BAR_HONOR
		progress_column.add_child(honor_progress)
		honor_remaining = _rich(0)
		progress_column.add_child(honor_remaining)
		body = _rich(width)
		main.add_child(body)
		affix_dash = titled_dash(width)
		main.add_child(affix_dash)
		affix_body = _rich(width)
		main.add_child(affix_body)
		faith_dash = titled_dash(width)
		faith_title = faith_dash.get_child(1) as RichTextLabel
		main.add_child(faith_dash)
		faith_body = _rich(width)
		main.add_child(faith_body)
		recipe_dash = titled_dash(width)
		recipe_title = recipe_dash.get_child(1) as RichTextLabel
		main.add_child(recipe_dash)
		recipe_body = _rich(width)
		main.add_child(recipe_body)
		source_dash = titled_dash(width)
		main.add_child(source_dash)
		source_body = _rich(width)
		main.add_child(source_body)
		for part in main.get_children():
			(part as Control).visibility_changed.connect(_sync_scroll_box)
		_hide_faith()
		foot_sep = dashed(width)
		col.add_child(foot_sep)
		foot_row = HBoxContainer.new()
		foot_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(foot_row)
		foot = _rich(0)
		foot.autowrap_mode = TextServer.AUTOWRAP_OFF
		foot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		foot_row.add_child(foot)
		set_label = UiTheme.make_label("", 12, UiPalette.DIM)
		set_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		set_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foot_row.add_child(set_label)
		story_dash = titled_dash(width)
		col.add_child(story_dash)
		story_body = _rich(width)
		col.add_child(story_body)
		story_dash.hide()
		story_body.hide()
		uses = UseRows.new()
		uses.custom_minimum_size.x = width
		col.add_child(uses)
		actions_box = UiTheme.vbox(int(TipButton.GAP))
		actions_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		actions_box.visible = false
		col.add_child(actions_box)

	## 一条虚线（脚注上面那条；188 信仰窗的分段也用）
	func dashed(width: float, thickness: float = 1.0) -> Control:
		var c := Control.new()
		c.custom_minimum_size = Vector2(width, 3)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.draw.connect(func():
			c.draw_dashed_line(Vector2(0, 1), Vector2(c.size.x, 1), UiPalette.LINE.lightened(0.3), thickness, 4.0))
		return c

	## 257：带字的虚线 —— 虚线 / 居中的字（富文本，小节名）/ 虚线；字用 [method set_rich] 填（这里只搭架子）
	func titled_dash(width: float) -> HBoxContainer:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(width, 0)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var left := dashed(0, 2.0)
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(left)
		var title := UiTheme.rich_block(0, UiTheme.RICH_SMALL_SIZE)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.fit_content = true
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(title)
		var right := dashed(0, 2.0)
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(right)
		return row

	## 一个小节都没有时整块藏起，不多占一道行距
	func _sync_scroll_box() -> void:
		scroll_box.visible = main.get_children().any(func(c: Node) -> bool: return (c as Control).visible)

	func restore_height() -> void:
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED     # 不滚时照内容撑高
		scroll.clip_contents = false
		scroll.custom_minimum_size.y = 0
		scroll.scroll_vertical = 0
		UiTheme.margins(scroll_box, 0, 0, 0, 0)

	func scrolls() -> bool:
		return scroll.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED

	## 道具窗比 [param max_height] 高：只收短中间那块、里面自己滚，名字、价格、重量和按钮都留着；放得下就照原样
	func limit_height(max_height: float) -> void:
		if not item_mode:
			return
		var room := floorf(max_height - (get_minimum_size().y - scroll_box.get_combined_minimum_size().y))
		if not scroll_box.visible or main.get_combined_minimum_size().y <= room:
			if scrolls():
				restore_height()
			return
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.clip_contents = true
		scroll.custom_minimum_size.y = maxf(HoverTip.SCROLL_MIN_HEIGHT, room)
		UiTheme.margins(scroll_box, 0, 0, -ceili(scroll.get_v_scroll_bar().get_combined_minimum_size().x), 0)

	func _hide_faith() -> void:
		restore_height()
		if uses != null:
			uses.show_for(null)
		header_tags.hide()
		headline.hide()
		source_dash.hide()
		source_body.hide()
		if story_dash != null:     # 搭架子时先走到这里
			story_dash.hide()
			story_body.hide()
		honor_box.hide()
		honor_route = ""
		affix_dash.hide()
		affix_body.hide()
		faith_dash.visible = false
		faith_body.visible = false
		pot_dash.visible = false
		pot_body.visible = false
		recipe_dash.visible = false
		recipe_body.visible = false
		fight_dash.visible = false
		fight_body.visible = false

	func _rich(width: float) -> RichTextLabel:
		var r := UiTheme.rich_block(width, UiTheme.RICH_SMALL_SIZE + 1)     # 悬浮窗整体比小字大一号（作者 10-21）
		r.mouse_filter = Control.MOUSE_FILTER_PASS     # 关键词要收得到鼠标（meta 悬停），点击照样往上传给窗
		r.meta_underlined = false     # 下划线由 BBCode 自己写（[u]），url 不再额外画
		r.meta_hover_started.connect(func(meta):
			hover(String(meta))
			_meta_hover(String(meta)))
		r.meta_hover_ended.connect(func(_meta):
			hover("")
			_meta_hover(""))
		r.meta_clicked.connect(_meta_clicked)
		return r

	## GARDENER-04：停在 / 离开一个 meta 链接，通知外面的悬浮窗（棋盘要亮 / 灭相关的那一件）
	func _meta_hover(meta: String) -> void:
		var tip := get_parent() as HoverTip
		if tip != null:
			tip.meta_hovered.emit(meta)

	func _meta_clicked(meta: Variant) -> void:
		var link := String(meta)
		if link.begins_with(HoverTip.CODEX_META):
			HoverTip.follow_codex(self, link)
		elif _is_keyword(link):
			var tip := get_parent() as HoverTip
			if tip != null:
				tip.pin_keyword(self, link)

	func _is_keyword(meta: String) -> bool:
		return meta.begins_with("term:") or meta.begins_with(ItemTooltip.RECIPE_META) or meta.begins_with(ItemTooltip.ITEM_META)

	## 鼠标停到 / 离开一个关键词（`term:<id>`；空 = 离开）
	func hover(meta: String) -> void:
		if meta != hover_term:
			hover_term = meta if _is_keyword(meta) else ""
			hover_t = 0.0

	## 185：排版宽（只写文字的主窗按内容收窄时改它）
	var full_width := 0.0

	func set_width(w: float) -> void:
		head.custom_minimum_size.x = 0.0 if headline.visible else w - (HoverTip.FAV_MARGIN if fav >= 0 else 0.0)     # 265：名字行右边给丝带让 48
		fight_dash.custom_minimum_size.x = w
		fight_body.custom_minimum_size.x = w
		body.custom_minimum_size.x = w
		faith_dash.custom_minimum_size.x = w
		pot_dash.custom_minimum_size.x = w
		pot_body.custom_minimum_size.x = w
		faith_body.custom_minimum_size.x = w
		sep.custom_minimum_size.x = w
		recipe_dash.custom_minimum_size.x = w
		recipe_body.custom_minimum_size.x = w
		source_body.custom_minimum_size.x = w
		source_dash.custom_minimum_size.x = w
		story_dash.custom_minimum_size.x = w
		story_body.custom_minimum_size.x = w
		uses.custom_minimum_size.x = w
		foot_sep.custom_minimum_size.x = w

	func content_width() -> float:
		var w := float(body.get_content_width())
		if head.visible:
			w = maxf(w, float(head.get_content_width()))
		if foot_row.visible:
			w = maxf(w, float(foot.get_content_width()))
		return w

	## 220 E：子窗底部的「百科 >」（[param page] 空 = 不画）
	func set_codex(page: String) -> void:
		foot_sep.visible = page != ""
		foot_row.visible = page != ""
		set_label.text = ""
		UiTheme.set_rich(foot, "" if page == "" else "[url=%s%s][u]%s[/u][/url]" % [HoverTip.CODEX_META, page, UiText.t("tip.codex_link")])

	## 220 E：这扇窗底部链到的百科页（没有给空；测试看）
	func codex() -> String:
		if not foot_row.visible:
			return ""
		var at := foot.text.find(HoverTip.CODEX_META)
		if at < 0:
			return ""
		var rest := foot.text.substr(at + HoverTip.CODEX_META.length())
		return rest.substr(0, rest.find("]"))

	## 185：状态说明 —— 名字行 / 分隔线 / 效果（[method Glossary.buff_tip_parts]）
	func set_status(head_bb: String, body_bb: String) -> void:
		item_mode = false
		painting.hide()
		theme_type_variation = UiTheme.PANEL_TOOLTIP
		title_inset.hide()
		set_fav(-1)
		clear_actions()
		set_width(full_width)
		head.visible = true
		sep.visible = true
		foot_sep.visible = false
		foot_row.visible = false
		_hide_faith()
		UiTheme.set_rich(head, head_bb)
		UiTheme.set_rich(body, body_bb)

	## 只写一段文字（地图上的点、子窗）
	func set_text(bbcode: String) -> void:
		item_mode = false
		painting.hide()
		theme_type_variation = UiTheme.PANEL_TOOLTIP
		title_inset.hide()
		has_recipe = false
		set_fav(-1)
		clear_actions()
		set_width(full_width)
		head.visible = false
		sep.visible = false
		foot_sep.visible = false
		foot_row.visible = false
		_hide_faith()
		UiTheme.set_rich(body, bbcode)

	## 170：道具说明分块
	func set_item(full: Dictionary) -> void:
		restore_height()
		item_mode = true
		frame_rarity = clampi(int(full.get("rarity", -1)), -1, ItemTooltip.RARITY_NAMES.size() - 1)
		painting.visible = frame_rarity >= 0
		if painting.visible:
			var category := int(full.get("ground", 7))
			ground_material.set_shader_parameter("paper", Color(preload("res://ui/inventory/tooltip_ground.gd").TONES[category]))
			ground_material.set_shader_parameter("tile", Vector2(category % 4, floori(category / 4.0)))
			painting.queue_redraw()
		if frame_rarity >= 0:
			theme_type_variation = UiTheme.PANEL_TIP_FRAMED_WIDE if frame_rarity == 0 else UiTheme.PANEL_TIP_FRAMED
			nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		else:
			theme_type_variation = UiTheme.PANEL_TOOLTIP
		queue_redraw()
		var body_bb := String(full.get("body", ""))
		plain_body = body_bb
		pinned_body = String(full.get("pinned_body", ""))
		var honor: Dictionary = full.get("honor", {})
		honor_box.visible = not honor.is_empty()
		honor_route = honor.get("route", "")
		if honor_box.visible:
			UiTheme.set_rich(honor_heading, honor.heading)
			UiTheme.set_rich(honor_icon, honor.badge.strip_edges())
			honor_progress.value = honor.progress
			honor_remaining.visible = not String(honor.remaining).is_empty()
			UiTheme.set_rich(honor_remaining, "[font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [ItemTooltip.SUB_SIZE, honor.remaining])
		var dps := String(full.get("headline", ""))
		headline.visible = not dps.is_empty()
		UiTheme.set_rich(headline, dps)
		var source := String(full.get("source", ""))
		source_dash.visible = not source.is_empty()
		if source_dash.visible:
			UiTheme.set_rich(source_dash.get_child(1), "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [ItemTooltip.SUB_SIZE, ItemTooltip.POT_TITLE, UiText.t("tip.recipe_source")])
		source_body.visible = source_dash.visible
		UiTheme.set_rich(source_body, source)
		UiTheme.set_rich(story_dash.get_child(1), String(full.get("story_title", "")))
		UiTheme.set_rich(story_body, String(full.get("story", "")))
		story_dash.hide()
		story_body.hide()
		var recipes := String(full.get("recipes", ""))
		has_recipe = not source.is_empty() or not recipes.is_empty() or body_bb.contains("[url=" + ItemTooltip.RECIPE_META) or body_bb.contains("[url=" + ItemTooltip.ITEM_META)     # 298：道具词也算
		set_width(full_width)
		head.visible = true
		sep.visible = true
		foot_sep.visible = true
		foot_row.visible = true
		var heading := String(full.get("head", ""))
		var title := String(full.get("nameplate", ""))
		title_inset.visible = frame_rarity >= 0 and not title.is_empty() and heading.begins_with(title + "\n")
		if title_inset.visible:
			UiTheme.set_rich(nameplate, "[center]" + title + "[/center]")
			heading = heading.substr(title.length() + 1)
		header_tags.visible = headline.visible and title_inset.visible and not String(full.get("tags_line", "")).is_empty() and not String(full.get("rank_line", "")).is_empty()
		if header_tags.visible:
			heading = String(full.rank_line)
			UiTheme.set_rich(header_tags, String(full.tags_line))
		UiTheme.set_rich(head, heading)
		UiTheme.set_rich(body, String(full.get("body", "")))
		UiTheme.set_rich(foot, String(full.get("foot", "")))
		# 193：没有正文（只有价值与重量）→ 分隔线与正文都藏，只剩 头 / 虚线 / 脚注
		var has_body := not Glossary.strip_bbcode(String(full.get("body", ""))).strip_edges().is_empty()
		var fight := String(full.get("fight", ""))     # 417：「战斗」小节
		fight_dash.visible = fight != ""
		fight_body.visible = fight != ""
		UiTheme.set_rich(fight_title, String(full.get("fight_title", "")))
		pinned_fight = full.get("pinned_fight", Callable())
		UiTheme.set_rich(fight_body, fight)
		var pot := String(full.get("pot", ""))     # 作者 11-27（71）：「下锅」小节在正文前面
		pot_on_pin = bool(full.get("pot_on_pin", false))
		build_detail = String(full.get("build_detail", ""))
		var pot_shown := pot != "" and not pot_on_pin
		pot_dash.visible = pot_shown
		pot_body.visible = pot_shown
		UiTheme.set_rich(pot_title, String(full.get("pot_title", "")))
		UiTheme.set_rich(pot_body, pot)
		sep.visible = (has_body or pot_shown) and fight == ""     # 417：有「战斗」小节时它的虚线就是分隔
		body.visible = has_body
		if pinned:
			show_pinned_details()
		var affix := String(full.get("affix", ""))
		affix_dash.visible = affix != ""
		affix_body.visible = affix != ""
		UiTheme.set_rich(affix_dash.get_child(1), String(full.get("affix_title", "")))
		UiTheme.set_rich(affix_body, affix)
		var faith := String(full.get("faith", ""))     # 257：赐福小节
		faith_dash.visible = faith != ""
		faith_body.visible = faith != ""
		UiTheme.set_rich(faith_title, String(full.get("faith_title", "")))
		UiTheme.set_rich(faith_body, faith)
		recipe_dash.visible = not recipes.is_empty()
		recipe_body.visible = recipe_dash.visible
		UiTheme.set_rich(recipe_title, String(full.get("recipe_title", "")))
		UiTheme.set_rich(recipe_body, recipes)
		set_label.text = String(full.get("set", ""))

	func show_pinned_details() -> void:
		if item_mode:
			uses.expand()     # USE-01
		if item_mode:     # 每次都从原文拼起，重复固定不重复接；P04：构筑加成的分列详情接在最后
			var parts := [pinned_body if pinned_body != "" else plain_body, honor_route, build_detail].filter(func(x: String) -> bool: return x != "")
			var full_body := "\n".join(parts)
			if full_body != plain_body:
				UiTheme.set_rich(body, full_body)
				body.visible = true
		if item_mode and pinned_fight.is_valid():
			var detail := String(pinned_fight.call())
			if not detail.is_empty():
				UiTheme.set_rich(fight_body, detail)
		if item_mode and not story_body.text.is_empty():     # ITEM-STORY-01
			story_dash.show()
			story_body.show()
		if item_mode and pot_on_pin and not pot_body.text.is_empty():     # 作者 12-11：固定后展开「下锅」
			pot_dash.visible = true
			pot_body.visible = true
			sep.visible = not fight_body.visible

	## 230：按钮行清空藏起
	func clear_actions() -> void:
		for c in actions_box.get_children():
			actions_box.remove_child(c)
			c.queue_free()
		actions_box.visible = false

	func text() -> String:
		if not item_mode:
			return (head.text + "\n" + body.text) if head.visible else body.text
		var parts: Array[String] = [head.text]
		if header_tags.visible:
			parts.append(header_tags.text)
		if title_inset.visible:
			parts.push_front(nameplate.text)
		if fight_body.visible:
			parts.append(fight_title.text)
			parts.append(fight_body.text)
		if pot_body.visible:
			parts.append(pot_title.text)
			parts.append(pot_body.text)
		if honor_box.visible:
			parts.append(honor_heading.text)
		if body.visible:
			parts.append(body.text)
		if faith_body.visible:
			parts.append(faith_title.text)
			parts.append(faith_body.text)
		if recipe_body.visible:
			parts.append(recipe_title.text)
			parts.append(recipe_body.text)
		if headline.visible:
			parts.insert(1, headline.text)
		if source_body.visible:
			parts.append(source_body.text)
		parts.append(foot.text + (UiText.t("tip.gap") + set_label.text if set_label.text != "" else ""))
		if story_body.visible:
			parts.append((story_dash.get_child(1) as RichTextLabel).text)
			parts.append(story_body.text)
		return "\n".join(parts)

	func reset_state() -> void:
		pinned = false
		dwell = 0.0
		hover_term = ""
		hover_t = 0.0
		queue_redraw()

	func global_rect() -> Rect2:
		return Rect2(global_position, size)

	## 265：设收藏丝带的状态。[param animate] 真 = 照 UI替换美术 定稿走一遍拉下 / 收回（0.2 秒，过头弹回，到底弹金星）；假 = 当场到位
	func set_fav(state: int, animate: bool = false) -> void:
		var was := fav
		fav = state
		if _fav_tween != null:
			_fav_tween.kill()
			_fav_tween = null
		set_width(full_width)
		if state < 0:
			fav_hover = false
			mouse_default_cursor_shape = Control.CURSOR_ARROW
		if not animate or was < 0 or state < 0 or was == state or not is_inside_tree():
			_fav_snap()
			return
		_fav_tween = create_tween()
		if state == 1:
			_fav_tween.tween_property(self, "fav_len", HoverTip.FAV_LEN_OVER, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			_fav_tween.parallel().tween_property(self, "fav_dim", 0.0, 0.2)
			_fav_tween.tween_property(self, "fav_len", HoverTip.FAV_LEN_ON, 0.06)
			fav_star_k = 0.0
			_fav_tween.tween_property(self, "fav_star_k", 1.25, 0.06).from(0.45)
			_fav_tween.tween_property(self, "fav_star_k", 1.0, 0.04)
		else:
			_fav_tween.tween_property(self, "fav_star_k", 0.0, 0.06)
			_fav_tween.tween_property(self, "fav_len", HoverTip.FAV_LEN_OFF, 0.14).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
			_fav_tween.parallel().tween_property(self, "fav_dim", 1.0, 0.14)
		_fav_tween.tween_callback(_fav_snap)

	## 丝带到位：收藏了 46 原色带星；没收藏 15 压暗（停在上面 19、暗一半）
	func _fav_snap() -> void:
		_fav_tween = null
		fav_len = HoverTip.FAV_LEN_ON if fav == 1 else (HoverTip.FAV_LEN_HOVER if fav_hover else HoverTip.FAV_LEN_OFF)
		fav_dim = 0.0 if fav == 1 else (0.5 if fav_hover else 1.0)
		fav_star_k = 1.0 if fav == 1 else 0.0
		queue_redraw()

	## 点得着丝带的地方（窗坐标）：旗面周围 44 宽、随丝带伸长，至少 24
	func fav_rect() -> Rect2:
		return Rect2(_favorite_hit_origin(), Vector2(HoverTip.FAV_HIT_WIDTH, maxf(fav_len + 9.0, HoverTip.FAV_HIT_MIN_H)))

	func _gui_input(event: InputEvent) -> void:
		if fav < 0:
			return
		var mm := event as InputEventMouseMotion
		if mm != null:
			_fav_hover_at(fav_rect().has_point(mm.position))
			return
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and fav_rect().has_point(mb.position):
			fav_clicked.emit()
			accept_event()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_MOUSE_EXIT and fav >= 0:
			_fav_hover_at(false)

	func _fav_hover_at(on: bool) -> void:
		if on == fav_hover:
			return
		fav_hover = on
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if on else Control.CURSOR_ARROW
		if _fav_tween == null:
			_fav_snap()

	## 钉住进度（顺时针沿外框）与收藏丝带（作者 17:18：钉住后的小钉不是按钮，不画了）
	func _draw() -> void:
		# UI 审查：石纹底的实测亮度使稀有蓝/绿正文不足 4.5:1。保留外框，正文用稳定深底。
		var r := Rect2(Vector2.ONE, size - Vector2.ONE * 2.0)
		var shaped := item_mode and frame_rarity >= 0
		if shaped:
			_update_frame()
			painting.queue_redraw()
		else:
			draw_rect(r.grow(-3), UiPalette.PANEL)
		if not pinned:
			var p := HoverTip.pin_progress(dwell)
			if p > 0.0:
				var points := HoverTip.path_progress(frame.outline, p) if shaped else HoverTip.ring_points(r, p)
				HoverTip.draw_pin_line(self, points)
				_draw_dial(p)
		else:
			_draw_pin_icon()
		if fav >= 0:
			_draw_fav()

	## 464：左上角的空心小环（作者 12-06：白色环形、中间空的，不要白底）—— 12 点起顺时针走 [param p]（与外框那圈同一份进度）；
	## 深色细描边垫在里外两侧，压在框角的纹样上也看得清
	func _draw_dial(p: float) -> void:
		var c := _dial_at()
		if HoverTip.dial_corner == 2 and actions_box.visible:     # 底下有按钮：右下的环上移到脚注行（价钱那行）右端，不压按钮
			c.y = col.position.y + foot_row.position.y + foot_row.size.y * 0.5
		var ar := HoverTip.DIAL_R - HoverTip.DIAL_WIDTH * 0.5
		draw_arc(c, ar, 0.0, TAU, 40, HoverTip.DIAL_EDGE, HoverTip.DIAL_WIDTH + 2.0, true)
		draw_arc(c, ar, 0.0, TAU, 40, HoverTip.DIAL_TRACK, HoverTip.DIAL_WIDTH, true)
		draw_arc(c, ar, -PI * 0.5, -PI * 0.5 + TAU * p, maxi(4, int(40 * p)), HoverTip.DIAL_ARC, HoverTip.DIAL_WIDTH, true)

	## 464 补充（作者 12-06「空心环走满后变成一个小图钉」）：钉住时在环的位置弹出一颗白色小图钉（0.18 秒，稍大一点再落回）
	func pop_pin() -> void:
		if _pin_tween != null:
			_pin_tween.kill()
			_pin_tween = null
		pin_pop = 1.0
		if not is_inside_tree():
			return
		_pin_tween = create_tween()
		_pin_tween.tween_property(self, "pin_pop", 1.3, 0.08).from(0.4).set_ease(Tween.EASE_OUT)
		_pin_tween.tween_property(self, "pin_pop", 1.0, 0.1).set_ease(Tween.EASE_IN_OUT)

	## 小环的圆心：铭牌框（形状框）的窗角是透明的，左上的环改压在框身左上角（左边那条竖边的顶端）上；别的情况照 [method HoverTip.dial_center]
	func _dial_at() -> Vector2:
		if HoverTip.dial_corner == 0 and item_mode and frame_rarity >= 0 and frame.outline.size() > 2:
			var minx := INF
			for pt in frame.outline:
				minx = minf(minx, pt.x)
			var top := INF
			for pt in frame.outline:
				if pt.x <= minx + 2.0:
					top = minf(top, pt.y)
			return Vector2(minx, top) + Vector2.ONE * HoverTip.DIAL_CORNER_INSET
		return HoverTip.dial_center(size, HoverTip.dial_corner, fav >= 0)

	## 小图钉：圆头、细颈、托盘、针尖，往右下斜着扎；白色，外面一圈深色描边（同小环）
	func _draw_pin_icon() -> void:
		var c := _dial_at()
		var k := HoverTip.DIAL_R / 9.0 * pin_pop
		draw_set_transform(c, deg_to_rad(-35.0), Vector2.ONE * k)
		var edge := HoverTip.DIAL_EDGE
		var white := HoverTip.DIAL_ARC
		var needle := [Vector2(0, 2), Vector2(0, 10)]
		draw_line(needle[0], needle[1], edge, 5.0, true)
		draw_line(needle[0], needle[1], white, 3.0, true)
		var plate := PackedVector2Array([Vector2(-6, 0), Vector2(6, 0), Vector2(5, 3), Vector2(-5, 3)])
		var neck := PackedVector2Array([Vector2(-2.5, -5), Vector2(2.5, -5), Vector2(2, 0), Vector2(-2, 0)])
		for poly in [plate, neck]:
			draw_polyline(poly + PackedVector2Array([poly[0]]), edge, 2.5, true)
		draw_circle(Vector2(0, -7), 5.5, edge)
		draw_colored_polygon(plate, white)
		draw_colored_polygon(neck, white)
		draw_circle(Vector2(0, -7), 4.3, white)
		draw_circle(Vector2(-1.4, -8.4), 1.3, Color(1, 1, 1, 0.9))
		draw_set_transform(Vector2.ZERO)

	var frame := preload("res://ui/inventory/inscription_frame.gd").new()
	var _frame_layout_key := Vector4(-1, -1, -1, -1)
	var _frame_title_bottom := -1.0

	func _paint_frame() -> void:
		if frame_rarity < 0: return
		_update_frame()
		ground_material.set_shader_parameter("panel_size", size)
		ground_material.set_shader_parameter("side_sampling", frame.side_sampling)
		ground_material.set_shader_parameter("repeat_length", frame.SIDE_REPEAT[frame_rarity].y)
		ground_material.set_shader_parameter("top_fold", frame.top_fold)
		ground_material.set_shader_parameter("foot_fold", frame.foot_fold)
		# The category watermark sits above the action buttons, never under them.
		var lift := 0.0
		if actions_box.visible and actions_box.get_child_count() > 0:
			var top := (get_global_transform().affine_inverse() * actions_box.global_position).y
			lift = maxf(0.0, size.y - top - 13.0 + 4.0)
		ground_material.set_shader_parameter("motif_lift", lift)
		ground_material.set_shader_parameter("mask_origin", Vector2(frame_rarity % 3 * 724, floori(frame_rarity / 3.0) * 486))
		frame.draw(painting)

	func _update_frame() -> void:
		var title_width := float(nameplate.get_content_width()) if title_inset.visible else 0.0
		var bottom := col.position.y + title_inset.position.y + title_inset.size.y
		var key := Vector4(size.x, size.y, title_width, frame_rarity)
		if key != _frame_layout_key or bottom != _frame_title_bottom:
			_frame_layout_key = key
			_frame_title_bottom = bottom
			frame.layout(frame_rarity, size, title_width, bottom)

	## Grow the window by less than one side-rail period so the rails end on a
	## whole period instead of being stretched to fit.
	## 凑整后会超过 [param max_height] 就不凑，边栏略微拉长
	func snap_frame_height(max_height: float) -> void:
		var h := 0.0
		if item_mode and frame_rarity >= 0:
			var base := get_minimum_size()
			var title_width := float(nameplate.get_content_width()) if title_inset.visible else 0.0
			var bottom := col.position.y + title_inset.position.y + title_inset.size.y
			frame.layout(frame_rarity, Vector2(maxf(size.x, base.x), base.y), title_width, bottom)
			_frame_layout_key = Vector4(-1, -1, -1, -1)
			h = minf(base.y + frame.height_slack, maxf(base.y, max_height))
		if absf(custom_minimum_size.y - h) > 0.01:
			custom_minimum_size.y = h
			reset_size()
		# The measuring layout above replaced the mesh: draw again at the real size.
		queue_redraw()

	func _has_point(point: Vector2) -> bool:
		if not Rect2(Vector2.ZERO, size).has_point(point):
			return false
		if not item_mode or frame_rarity < 0:
			return true
		_update_frame()
		return Geometry2D.is_point_in_polygon(point, frame.outline)

	func contains_global(point: Vector2) -> bool:
		return _has_point(get_global_transform().affine_inverse() * point)

	func _favorite_hit_origin() -> Vector2:
		if item_mode and frame_rarity >= 0:
			_update_frame()
			return frame.flag_seat - Vector2(HoverTip.FAV_HIT_WIDTH, 0)
		return Vector2(size.x - HoverTip.FAV_HIT_RIGHT, 0.0)

	## 旗面从框内沿向下展开。只显示底部带燕尾的一段，收藏后显示金星。
	func _draw_fav() -> void:
		var anchor := _favorite_hit_origin()
		var cx := anchor.x + HoverTip.FAV_HIT_WIDTH * 0.5
		var ribbon_top := anchor.y - 1.0
		var tint := Color.WHITE.lerp(HoverTip.FAV_DIM, fav_dim)
		var dest := Rect2(cx - HoverTip.FAV_W * 0.5, ribbon_top, HoverTip.FAV_W, fav_len)
		var ribbon := UiTheme.art_cached("tip/fav_ribbon")
		if ribbon != null:
			var k := float(ribbon.get_height()) / HoverTip.FAV_RIBBON_LEN
			draw_texture_rect_region(ribbon, dest, Rect2(0, ribbon.get_height() - fav_len * k, ribbon.get_width(), fav_len * k), tint)
		if fav_star_k > 0.0:
			var side := HoverTip.FAV_STAR * fav_star_k
			var at := Vector2(cx, ribbon_top + fav_len - HoverTip.FAV_STAR_UP)
			var star := UiTheme.art_cached("tip/fav_star")
			if star != null:
				draw_texture_rect(star, Rect2(at - Vector2.ONE * side * 0.5, Vector2.ONE * side), false)


var _windows: Array[TipWindow] = []
## 主窗（[member _windows] 的第一扇）与它的正文（老代码、测试按这两个名字找）
var _panel: TipWindow
var _text: RichTextLabel
var _extra: Control = null
## 188：信仰窗插进主窗里的件（名字行下的进度条、各段之间的虚线与段落）—— 换窗时一起摘
var _faith_parts: Array[Control] = []
var _views: Array[ContainerView] = []
## 可选：`func(view, uid) -> bool`，假就不显示（容器屏：没亮出来的不说）
var can_show: Callable = Callable()
## 停留时不弹的条件（右键钉窗 / 右键快捷动作不受影响）：登记者 id → `func(view, uid) -> bool`，任一条为真就不弹。
## 谁登记谁撤（[method quiet_on] / [method quiet_off]）：地上那块的窗跨面板常驻，面板没了还挂着它的条件会调到已释放的对象（v6.14 切片 B01）
var _quiet: Dictionary = {}
var _uid: int = -1
var _for_view: ContainerView = null
## 265：主窗现在说的是哪一种道具（丝带切的就是它的收藏）；不是道具窗 = null
var _fav_def: ItemDef = null
## 离开钉住的那一串窗多久了
var _away := 0.0
## 鼠标还在叫出主窗的源上（作者 2026-10-17：停在源上也走钉住进度；钉住后在源上也不算离开）。源离开时调 [method release]
var _on_source := false
## 最后一次摆放用的鼠标位置（全局）：排版完再量一次尺寸后照这个重摆
var _last_at := Vector2.ZERO
## 作者 10-26：道具窗贴着被指的那件的外框摆（全局坐标；空 = 没有物件可贴，照鼠标摆）
var _anchor := Rect2()
## 道具窗离被指那件的外框多远。作者 2026-11-27：0 = 紧贴，鼠标从道具挪进窗中间没有缝（原来 6 像素，要靠 [constant AWAY_SEC] 的等待接过去）
const ANCHOR_GAP := 0.0
## 子窗离父窗多远（同上，紧贴）
const CHILD_GAP := 0.0
## 跟着鼠标的窗：鼠标那一点往左上让多少、往右下让多少（让开箭头）
const CURSOR_BEHIND := 8.0
const CURSOR_AHEAD := 16.0
## 主窗这次往哪边出（子窗跟着同一边，[method _place]）
var _goes_right := true
var _goes_down := true
var _refit_queued := false
## [method show_term] 开的是哪个词、主窗当时写的字（换了别的内容就不算）
var _term_id := ""
var _term_bb := ""


## 258：窗宽随字号档放大（360 → 405 / 450；词条小窗同理）—— [constant MAX_WIDTH] / [constant MIN_WIDTH] / [constant CHILD_WIDTH] 是小档的宽
static func scaled(w: float) -> float:
	return float(UiTheme.sz(int(w)))


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 60     # 128：画在地上（盖在各屏上面的那一层）的东西之上；相对自己那一屏（作者 2026-10-13：导演给叠层整屏抬高，地图的悬浮窗不再盖住叠层）
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel = _new_window(0, scaled(MAX_WIDTH))
	_panel.fav_clicked.connect(_on_fav_clicked)
	_text = _panel.body
	# 富文本换了字要等排版完才知道真高：最小尺寸一变就下一帧缩回去重摆，不留旧文字的高度
	_panel.minimum_size_changed.connect(_queue_refit)
	_text.minimum_size_changed.connect(_queue_refit)


func _new_window(depth: int, width: float) -> TipWindow:
	var w := TipWindow.new(width)
	w.depth = depth
	add_child(w)
	_windows.append(w)
	if depth > 0:
		w.minimum_size_changed.connect(_queue_refit)     # 子窗一样：排版完再缩、再限高
	return w


## 087：给一个容器视图找它该用的悬浮窗并登记上去：沿祖先往上找，谁的直接子节点里有 HoverTip 就用它（屏 / 面板自己造的那个）；
## 一路没有就在最顶层的 Control 祖先下造一个。返回用的那个（视图不在树里返回 null）
static func ensure_for(view: ContainerView) -> HoverTip:
	var tip := host_for(view)
	if tip != null:
		tip.watch(view)
	return tip


## 265：给任意一个控件找它该用的悬浮窗（同 [method ensure_for] 的找法，不登记）—— 铁匠铺材料格这类不是容器视图的源用
static func host_for(c: Control) -> HoverTip:
	if c == null or not c.is_inside_tree():
		return null
	var node: Node = c.get_parent()
	var top: Control = null
	while node != null:
		for child in node.get_children():
			if child is HoverTip:
				return child
		if node is Control:
			top = node
		node = node.get_parent()
	if top == null:
		return null
	var tip := HoverTip.new()
	top.add_child(tip)
	return tip


## 登记一个容器视图：停在道具上就显示 [ItemTooltip]
func watch(view: ContainerView) -> void:
	if _views.has(view):
		return
	_views.append(view)
	view.gui_input.connect(func(event: InputEvent): _on_view_input(view, event))
	view.item_context.connect(pin_on)     # 230：右键 = 立刻钉住
	view.mouse_exited.connect(func():
		if _for_view != view:
			return
		_on_source = false
		if not _panel.pinned:
			_begin_leave(null, Vector2.ZERO))     # 出视图：没钉住当场收（作者 10-27）


## 直接显示一段文字（地图上的点）；[param extra] 是文字下面再放的一个控件（对手的棋盘），可为 null；
## [param terms] 是关键词的词条（`{id: {"name", "text"}}`），钉住后停在关键词上开子窗
func show_text(bbcode: String, at: Vector2, extra: Control = null, terms: Dictionary = {}, anchor: Rect2 = Rect2()) -> void:
	if _panel.visible and _panel.pinned:
		return     # 钉住的窗不被别的源换掉（离开它才收，[constant AWAY_SEC]）
	_close_from(1)
	_anchor = anchor     # 给了物件的外框就贴着它摆，不盖住它
	_panel.reset_state()
	_panel.set_text(bbcode)
	_panel.terms = terms
	_drop_extra()
	if extra != null:
		_extra = extra
		_extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.col.add_child(_extra)
	_open_main(at)


## P07-L1-14：主窗（文字窗）原地换字和下挂控件，钉住的也换、不挪位置（地图钉住的浮窗跟着敌情重算、展开只读敌盘）。没开着不管
func refresh_text(bbcode: String, extra: Control = null) -> void:
	if not _panel.visible or _panel.item_mode:
		if extra != null:
			extra.queue_free()
		return
	_panel.set_text(bbcode)
	_drop_extra()
	if extra != null:
		_extra = extra
		_extra.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.col.add_child(_extra)
	_queue_refit()


## 主窗下挂的控件（没有 = null）
func extra_node() -> Control:
	return _extra


## 主窗的全局外框（没开 = 空）
func main_rect() -> Rect2:
	return _panel.global_rect() if _panel.visible else Rect2()


## 效果牌关键词（作者 12-05）：牌面本身就是「主窗」，停在牌面一个关键词上时这扇窗写那个词条（字同子窗，[method term_parts]），
## 贴着 [param anchor]（整张牌的全局外框）摆；钉住、往下开子窗、点名字去百科都同道具窗。[param mouse] 定往哪半屏出。钉住的窗不换
func show_term(terms: Dictionary, id: String, anchor: Rect2, mouse: Vector2) -> void:
	if _panel.visible and _panel.pinned:
		return
	if not terms.has(id):
		return
	_close_from(1)
	_uid = -1
	_for_view = null
	_panel.reset_state()
	var parts := term_parts(terms, id)
	_panel.set_text(String(parts["bb"]))
	_panel.set_codex(codex_for(String(parts["name"])))
	_panel.terms = parts["terms"]
	_term_id = id
	_term_bb = String(parts["bb"])
	_drop_extra()
	_anchor = anchor
	_last_at = mouse
	_open_main(mouse)


## 主窗现在写的是哪个关键词（[method show_term] 开的；别的窗给空）
func showing_term() -> String:
	if not _panel.visible or _panel.item_mode or String(_panel.body.get_meta(&"raw", "")) != _term_bb:
		return ""
	return _term_id


## 185：显示一个状态的说明（名字行 / 分隔线 / 效果，[method Glossary.buff_tip_parts]）；钉住的窗不换
func show_status(parts: Dictionary, at: Vector2) -> void:
	if _panel.visible and _panel.pinned:
		return
	_close_from(1)
	_anchor = Rect2()
	_panel.reset_state()
	_drop_extra()
	_panel.set_status(String(parts.get("head", "")), String(parts.get("body", "")))
	_panel.terms = parts.get("terms", {})
	_open_main(at)


## 185 补充一：开着的状态窗只换字（还剩几秒在走）—— 不重摆、不动钉住
func update_status(parts: Dictionary) -> void:
	if not _panel.visible or _panel.item_mode:
		return
	UiTheme.set_rich(_panel.head, String(parts.get("head", "")))
	UiTheme.set_rich(_panel.body, String(parts.get("body", "")))


## 188：信仰窗（[method FaithTooltip.describe_full]）：名字行 + 信力行 / 分段进度条（补充一：一段一级，满阶也挂）/ 分隔线 / 第一段 / 虚线 / 下一段……
## 宽固定 [constant MAX_WIDTH]（和道具窗一样，不按内容收窄）；钉住的窗不换；空字典（没有信仰）不开
func show_faith(full: Dictionary, at: Vector2) -> void:
	if full.is_empty() or (_panel.visible and _panel.pinned):
		return
	_close_from(1)
	_anchor = Rect2()
	_fav_def = null
	_fill_faith(full)
	_panel.set_fav(-1)
	# 258：大档下满阶、带道具段的窗会比屏高 —— 整窗的字退一档重排（窗宽不变），最多退到小档
	var tier := UiTheme.text_size
	while _panel.get_combined_minimum_size().y > faith_max_height() and tier != GameSettings.TEXT_SIZES[0]:
		tier = GameSettings.TEXT_SIZES[GameSettings.TEXT_SIZES.find(tier) - 1]
		UiTheme.with_text_size(tier, _fill_faith.bind(full))
	_open_main(at)


## 信仰窗最高多高：屏高减顶端栏
static func faith_max_height() -> float:
	return float(ProjectSettings.get_setting("display/window/size/viewport_height", 1000)) - maxf(HudHost.BAR_HEIGHT, HudHost.HudBarScript.design_height())


func _fill_faith(full: Dictionary) -> void:
	_panel.reset_state()
	_drop_extra()
	var sections: Array = full.get("sections", [])
	_panel.set_status(String(full.get("head", "")), String(sections[0]) if not sections.is_empty() else "")
	_panel.body.visible = not sections.is_empty()
	_panel.terms = {}
	for i in range(1, sections.size()):
		_insert_part(_panel.dashed(_panel.full_width), _panel.foot_sep.get_index())
		var r := _panel._rich(_panel.full_width)
		_insert_part(r, _panel.foot_sep.get_index())
		UiTheme.set_rich(r, String(sections[i]))


func _insert_part(c: Control, at: int) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE if not (c is RichTextLabel) else c.mouse_filter
	_panel.col.add_child(c)
	_panel.col.move_child(c, at)
	_faith_parts.append(c)


## 170：显示一件道具的分块说明（[method ItemTooltip.describe_full] 的结果）
## [param anchor] = 被指的那件的外框（全局坐标）：窗贴着它的边摆（哪一边看鼠标落在哪半屏，作者 11-28）；空 = 照 [param at] 摆
## 265：[param def] = 这扇窗说的那一种道具 —— 给了且有局外状态（[ItemFavorites]）就在右上角画收藏丝带，点它切收藏
func show_item(full: Dictionary, at: Vector2, anchor: Rect2 = Rect2(), def: ItemDef = null) -> void:
	_close_from(1)
	_anchor = anchor
	_panel.reset_state()
	_drop_extra()
	_panel.set_item(full)
	_panel.terms = full.get("terms", {})
	_fav_def = def
	_panel.set_fav(fav_state_of(def))
	_panel.uses.show_for(def)
	set_actions([])     # 作者 12-05：没有别的按钮的窗也有【收藏】
	_open_main(at)


## 265：一种道具（不是哪一件）的窗 —— 图鉴格、铁匠铺材料格：按种类组说明（没有充能 / 磨损那几行），只有收藏丝带和【收藏】按钮
func show_kind(def: ItemDef, at: Vector2, anchor: Rect2 = Rect2(), read_only: bool = false) -> void:
	if def == null or (_panel.visible and _panel.pinned):
		return
	_for_view = null
	_uid = -1
	var full := ItemTooltip.describe_full(ItemInstance.create(def, 0))
	if read_only:
		full["head"] = String(full["head"]) + "\n" + UiText.t("tip.definition_only")
	show_item(full, at, anchor, def)
	if read_only:
		_fav_def = null
		_panel.set_fav(-1)
		_panel.clear_actions()


## 丝带该是什么样：-1 不画（不是道具 / 没有局外状态）、0 没收藏、1 收藏了
static func fav_state_of(def: ItemDef) -> int:
	if def == null or not ItemFavorites.available():
		return -1
	return 1 if ItemFavorites.has(def.id) else 0


## 点了丝带：切这一种的收藏，丝带走一遍拉下 / 收回；画着角标的都重画（[method ItemFavorites.toggle]）
func _on_fav_clicked() -> void:
	if _fav_def == null:
		return
	var on := ItemFavorites.toggle(_fav_def.id)
	_panel.set_fav(1 if on else 0, true)
	if _for_view != null and is_instance_valid(_for_view) and _shown_item(_for_view, _uid) != null:
		set_actions(_actions_of(_for_view, _uid))     # 「出售同类」跟着灰 / 亮
	else:
		set_actions([])     # 种类窗：【收藏】⇄【取消收藏】


## 作者 12-05：按钮区的【收藏】/【取消收藏】—— 画着丝带的窗都有，点它 = 点丝带（丝带保留，两种都能点）；
## 排在最后，不当右键 / 双击的快捷动作；随身之物也不灰（不过 [method ItemActions.pinned_guard]）
func fav_action() -> ItemActions.Action:
	if _fav_def == null or _panel.fav < 0:
		return null
	return ItemActions.make(&"favorite", UiText.t("act.unfavorite" if _panel.fav == 1 else "act.favorite"), _on_fav_clicked)


## 测试看 / 点：主窗丝带的状态、点一下丝带
func fav_state() -> int:
	return _panel.fav


func click_fav() -> void:
	_on_fav_clicked()


#region 230 道具操作按钮
## 主窗脚注下面的按钮（[ItemActions] 排行：两两并排、成对不拆、放不下半宽拆行）；空 = 不画
func set_actions(actions: Array) -> void:
	_panel.clear_actions()
	var fav := fav_action()
	if fav != null:
		actions = actions.duplicate()
		actions.append(fav)
	if actions.is_empty():
		return
	for row in ItemActions.rows(actions, TipButton.fits_half):
		var line := UiTheme.hbox(int(TipButton.GAP))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for a in row:
			var b := TipButton.make(a, TipButton.HALF if (row as Array).size() == 2 else TipButton.FULL)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL     # 窗比按钮宽时撑满这一行，右边不留空
			b.chosen.connect(_on_action)
			line.add_child(b)
		_panel.actions_box.add_child(line)
	_panel.actions_box.visible = true
	_queue_refit()


## 主窗现在的按钮（测试看；按行的顺序）
func action_buttons() -> Array[TipButton]:
	var out: Array[TipButton] = []
	for line in _panel.actions_box.get_children():
		if line.is_queued_for_deletion():
			continue
		for b in line.get_children():
			if b is TipButton:
				out.append(b)
	return out


## 按钮排成了几行、每行几颗（测试看）
func action_rows() -> Array:
	var out: Array = []
	for line in _panel.actions_box.get_children():
		if not line.is_queued_for_deletion():
			out.append(line.get_children().map(func(b): return String((b as TipButton).action.id)))
	return out


func _actions_of(view: ContainerView, uid: int) -> Array:
	var out: Array = view.actions_for.call(uid) if view != null and view.actions_for.is_valid() else []
	var c := view.container() if view != null else null
	var inst := c.get_item(uid) if c != null else null
	return ItemActions.pinned_guard(inst, out)


## 点了一颗：做完。钉住的窗留着、内容刷新（那件还在的话）；没钉住的收起（东西多半已经不在原处）
func _on_action(a: ItemActions.Action) -> void:
	if a.run.is_valid():
		a.run.call()
	if a.id == &"favorite":     # 收藏只改标记：窗留着，按钮已在 _on_fav_clicked 里换字
		return
	if not is_instance_valid(self) or not _panel.visible:
		return
	if _panel.pinned and _for_view != null and is_instance_valid(_for_view) and _shown_item(_for_view, _uid) != null:
		_refresh_item()
	else:
		hide_tip()


## 钉住的道具窗原地重写一遍（锁了 / 解了之后），不重新计钉
func _refresh_item() -> void:
	var inst := _for_view.container().get_item(_uid)
	var board := _board_of(_for_view)
	inst = _told_of(_for_view, _uid, inst)
	var full := ItemTooltip.describe_full(inst, board, role_of(_for_view, _uid), stone_of(_for_view, _uid))
	_panel.set_item(full)
	_panel.terms = full.get("terms", {})
	_panel.set_fav(fav_state_of(_fav_def))
	_panel.uses.show_for(_fav_def)
	if _panel.pinned:
		_panel.uses.expand()
	set_actions(_actions_of(_for_view, _uid))
	_queue_refit()


## 300 §2.5（作者 2026-11-11）：右键单击做的事 —— 悬浮窗按钮里排第一的那颗（各屏都让它 = 双击动作）。
## 灰着、要两步确认（放到地上、出售……）→ null，右键照旧钉窗：丢东西不该一下就发生。
## 这一屏没给按钮、只接了双击（练习的样品、试阵台……）→ 右键就做双击那件事；双击也没接才钉窗
static func quick_action(view: ContainerView, uid: int) -> ItemActions.Action:
	if view == null:
		return null
	if not view.actions_for.is_valid():
		if view.item_double_clicked.get_connections().is_empty():
			return null
		return ItemActions.make(&"quick", "", view.item_double_clicked.emit.bind(view, uid))
	var c := view.container()
	var inst := c.get_item(uid) if c != null else null
	var acts := ItemActions.pinned_guard(inst, view.actions_for.call(uid))
	if acts.is_empty():
		return null
	var a := acts[0] as ItemActions.Action
	# 锁不是双击动作：排第一只说明这件没有默认动作，照旧钉窗
	return a if a != null and a.enabled and not a.danger and a.pair != &"lock" and a.run.is_valid() else null


## 右键一件 = 立刻钉住它的窗（230 两者都要：省掉等一秒多，按钮展开）
func pin_on(view: ContainerView, uid: int) -> void:
	var inst := _shown_item(view, uid)
	if inst == null:
		return
	var quick := quick_action(view, uid)
	if quick != null:     # 300 §2.5：右键 = 这件的第一动作（就是双击做的那件事）
		hide_tip()
		quick.run.call()
		return
	pin_actions(view, uid)


## 钉住这件的窗、展开按钮，不替玩家做第一颗（包上的记号点开走这里）
func pin_actions(view: ContainerView, uid: int) -> void:
	var inst := _shown_item(view, uid)
	if inst == null:
		return
	if not (_panel.visible and _for_view == view and _uid == uid):
		_close_from(0)
		_show_for(view, uid, inst, view.get_local_mouse_position())
	pin(_panel)
	_on_source = true
#endregion


func _open_main(at: Vector2) -> void:
	_on_source = true
	_panel.visible = true
	_panel.reset_size()
	_place(at)
	_queue_refit()


## 旧的下挂控件先摘下来再 free：queue_free 到帧末才走，留在列里会把这一帧的 reset_size 撑高（悬浮窗下方大段空白）
func _drop_extra() -> void:
	for c in _faith_parts:
		if c.get_parent() != null:
			c.get_parent().remove_child(c)
		c.queue_free()
	_faith_parts.clear()
	_panel.body.visible = true
	if _extra == null:
		return
	if _extra.get_parent() != null:
		_extra.get_parent().remove_child(_extra)
	_extra.queue_free()
	_extra = null


func _queue_refit() -> void:
	if _refit_queued or not _panel.visible:
		return
	_refit_queued = true
	_refit.call_deferred()


## 排版完再按实际内容缩一次尺寸，照最后的鼠标位置重摆（钉住了就不挪）
func _refit() -> void:
	_refit_queued = false
	if not _panel.visible:
		return
	var at := _panel.position
	var height := get_viewport_rect().size.y
	_shrink_to_text()
	_panel.limit_height(height)
	_panel.reset_size()
	_panel.snap_frame_height(height)
	if _panel.pinned:
		_panel.position = at
		if _panel.item_mode:     # 钉住后展开的内容伸出屏幕：往回挪进来
			var top := -global_position.y
			_panel.position.y = clampf(at.y, top, maxf(top, top + height - _panel.size.y))
	else:
		_place(_last_at)
	var open := windows()
	for i in range(1, open.size()):
		var w := open[i]
		if w.item_mode:
			w.limit_height(height)
			w.reset_size()
			w.snap_frame_height(height)
		_place_child(w, open[i - 1])


## 185：只写文字的主窗按内容收窄（[constant MIN_WIDTH]～[constant MAX_WIDTH]）；道具窗、下面挂了控件的不收
func _shrink_to_text() -> void:
	if _panel.item_mode or _extra != null or not _faith_parts.is_empty():
		return
	var w := clampf(ceilf(_panel.content_width()) + 1.0, scaled(MIN_WIDTH), _panel.full_width)
	if absf(_panel.body.custom_minimum_size.x - w) > 0.5:
		_panel.set_width(w)


func tone() -> StringName:
	return UiTheme.tone_of(UiTheme.PANEL_TOOLTIP)


## 跟着鼠标走（地图上的浮窗：节点不变时也要跟）；钉住了不跟
func follow(global_at: Vector2) -> void:
	if _panel.visible and not _panel.pinned:
		_place(global_at)


## 整串收掉
func hide_tip() -> void:
	meta_hovered.emit("")     # GARDENER-04：收窗不一定收到 meta_hover_ended，这里也通知一声熄灭
	_close_from(1)
	_panel.visible = false
	_panel.reset_state()
	_uid = -1
	_for_view = null
	_fav_def = null
	_away = 0.0
	_on_source = false


## 作者 2026-10-17：叫出悬浮窗的源（按钮、图鉴格、地图点、buff 图标）鼠标离开时调这个 —— 没钉住就收；钉住了留着，离开窗 [constant AWAY_SEC] 秒才收
func release() -> void:
	_on_source = false
	if not is_inside_tree():     # 页面已经拆下（离开休息点时 mouse_exited 晚到）：直接收，不取鼠标位置
		hide_tip()
		return
	if not _panel.pinned and not _held_by_recipe(get_global_mouse_position()):
		hide_tip()


## 286（作者 11-07，钉住的例外）：主窗没钉住、正文里有配方词、鼠标在窗里 —— 这扇窗留着、接着走钉住进度；别的窗照作者 10-27 一离开源就收
func _held_by_recipe(mouse: Vector2) -> bool:
	return _panel.visible and not _panel.pinned and _panel.has_recipe and _panel.global_rect().grow(RECIPE_BRIDGE_PX).has_point(mouse)


func is_showing() -> bool:
	return _panel.visible


## 主窗的文字（道具：头 / 正文 / 脚注连起来）
func text() -> String:
	return _panel.text()


func is_pinned() -> bool:
	return _panel.visible and _panel.pinned


## 主窗开着、说的是哪个视图里的道具（没开 = null）
func showing_for() -> ContainerView:
	return _for_view if _panel.visible and _panel.item_mode else null


## 开着的窗（主窗 + 子窗），测试看
func windows() -> Array[TipWindow]:
	var out: Array[TipWindow] = []
	for w in _windows:
		if w.visible:
			out.append(w)
	return out


## BOARD-SAME-01：键盘、手柄停在 [param view] 的 [param local] 处，和鼠标停上去出同一个窗；鼠标一动就还给鼠标
var _pointed := Vector2.INF


func point_at(view: ContainerView, local: Vector2) -> void:
	if _panel.pinned:
		hide_tip()
	_pointed = view.get_global_transform() * local
	var motion := InputEventMouseMotion.new()
	motion.position = local
	_on_view_input(view, motion)


func unpoint() -> void:
	if _pointed.is_finite():
		_pointed = Vector2.INF
		hide_tip()


func _process(delta: float) -> void:
	hold_alt(InputKeys.held(InputKeys.HIDE_TIP))     # 284 §3.5：键走动作（默认 Alt）
	if _panel.visible:
		tick(delta, _pointed if _pointed.is_finite() else get_global_mouse_position())


## 作者 10-21：按住 Alt 时悬浮窗整串藏起来（松开回来，计时和钉住照旧）；藏着的窗也不挡鼠标
func hold_alt(down: bool) -> void:
	if visible == down:
		visible = not down


## 170 §3 的全部计时：钉住进度、关键词停留、子窗的去留、离开收起。[param mouse] 是全局坐标
func tick(delta: float, mouse: Vector2) -> void:
	if not _panel.visible:
		return
	if not _source_alive(mouse):
		hide_tip()
		return
	if not _panel.visible:
		return     # 源刚离开（[method _begin_leave]）：没钉住的当场收了
	if not _panel.pinned:     # 作者 10-27：没钉住时只有停在源上才走钉住进度；鼠标在窗里不算
		if _on_source or _held_by_recipe(mouse):     # 286：带配方词的窗，鼠标在窗里也走（不然点不到「可拼为」的词）
			_panel.dwell += delta
			if _panel.dwell >= PIN_DELAY_SEC + PIN_SEC:
				pin(_panel)
		elif _panel.has_recipe:
			hide_tip()     # 286：从窗里移出去了（没回源上）—— 照作者 10-27 收
			return
		else:
			_panel.dwell = 0.0
		_panel.queue_redraw()
		return
	var open := windows()
	var inside := _on_source or (_anchor.has_area() and _anchor.has_point(mouse))     # 外框也算：异形道具凹进去那块不落空
	for w in open:
		# Keep the short passage from the source item to its pinned window.
		if w.global_rect().has_point(mouse):
			inside = true
	if inside:
		_away = 0.0
	else:
		if _anchor.has_area():
			hide_tip()     # 作者 2026-11-27：贴着物件摆的窗，离开物件与窗当场收
			return
		_away += delta
		if _away >= AWAY_SEC:
			hide_tip()
			return
	for i in open.size():
		var w := open[i]
		if w.depth > 0 and not w.pinned:
			var on_word := open[i - 1].hover_term == w.origin_term     # 还停在开它的那个词上（作者 2026-10-17：也走钉住进度）
			if on_word:     # 作者 10-27：没钉住的子窗只认停在词上，移开（含移进子窗）当场收
				w.dwell += delta
				if w.dwell >= PIN_DELAY_SEC + PIN_SEC:
					pin(w)
					return
			else:
				_close_from(i)
				return
			w.queue_redraw()
		if w.pinned and w.hover_term != "":
			w.hover_t += delta
			var child: TipWindow = open[i + 1] if i + 1 < open.size() else null
			if w.hover_t >= TERM_SEC and (child == null or child.origin_term != w.hover_term):
				open_child(w, w.hover_term)
				return


## 193：停了 [param dwell] 秒时钉住进度线走了几成：先等 [constant PIN_DELAY_SEC] 不画，再按 [constant PIN_SEC] 走满
static func pin_progress(dwell: float) -> float:
	return clampf((dwell - PIN_DELAY_SEC) / PIN_SEC, 0.0, 1.0)


## 193 §3.2（作者：进新节点时鼠标正指着道具，窗就一直不收）：每帧核对叫出主窗的源，不只信鼠标事件翻的旗子。
## 道具窗：视图释放了 / 不在树里 / 藏了 / 停了，或那件道具不在了 → 假（整串收，钉住的也收）；否则按鼠标现在的位置重算在不在那一格上，
## 不在了就当场按离开办（和鼠标事件走的是同一条路）。文字窗：宿主自己藏了 → 假
func _source_alive(mouse: Vector2) -> bool:
	if _for_view == null:
		return is_visible_in_tree()
	if not is_instance_valid(_for_view) or not _for_view.is_inside_tree() or not _for_view.is_visible_in_tree() or not _for_view.can_process():
		return false
	if _shown_item(_for_view, _uid) == null:
		return false
	var local := _for_view.get_global_transform().affine_inverse() * mouse
	var on := _for_view.get_global_rect().has_point(mouse) and _uid_under(_for_view, local) == _uid
	if _panel.pinned:
		_on_source = on
	elif on:
		_on_source = true
	elif _on_source:
		_begin_leave(_for_view, local)
	return true


## 钉住一扇窗：进度走满，右上角画钉子；主窗不再跟鼠标
func pin(w: TipWindow) -> void:
	if not w.pinned:
		w.show_pinned_details()
	w.pinned = true
	_queue_refit()     # 中间那块已经收短时，换字不会改最小尺寸，这里自己重排
	w.dwell = PIN_DELAY_SEC + PIN_SEC
	_away = 0.0
	w.pop_pin()
	w.queue_redraw()


## 点击时复用当前预览，重复点击同一个词也保留它已经打开的下级窗。
func pin_keyword(parent: TipWindow, meta: String) -> void:
	var open := windows()
	var at := open.find(parent)
	if at < 0:
		return
	var child: TipWindow = open[at + 1] if at + 1 < open.size() else null
	if child == null or child.origin_term != meta:
		child = open_child(parent, meta, true)
	if child == null:
		return
	# 带配方的道具窗还没钉住时也能点到词，父窗要一起留下。
	if not parent.pinned:
		pin(parent)
	if not child.pinned:
		pin(child)


## 从钉住的 [param parent] 的关键词 [param meta]（`term:<id>`）开一扇子窗；深度到顶或查不到词条返回 null。
## 位置：父窗右边，放不下换下面，再夹回屏幕里
func open_child(parent: TipWindow, meta: String, from_click := false) -> TipWindow:
	var at := _windows.find(parent)
	if at < 0 or (not parent.pinned and not from_click) or parent.depth + 1 >= MAX_DEPTH:
		return null
	if meta.begins_with(ItemTooltip.RECIPE_META):
		return _open_recipe(parent, at, meta)
	if meta.begins_with(ItemTooltip.ITEM_META):
		return _open_item(parent, at, meta)
	var id := meta.trim_prefix("term:")
	if not parent.terms.has(id):
		return null
	var w := _child_slot(parent, at, meta)
	var parts := term_parts(parent.terms, id)
	w.terms = parts["terms"]
	var only_name := bool(parts["only_name"])
	w.set_text(String(parts["bb"]))
	w.set_codex(codex_for(String(parts["name"])))     # 220 E
	if only_name:     # 193 补充三：只有名字（标签图标的子窗）按名字宽收窄，不留大块空白
		w.set_width(clampf(ceilf(w.content_width()) + 1.0, NAME_ONLY_MIN_WIDTH, scaled(CHILD_WIDTH)))
	w.visible = true
	w.reset_size()
	_place_child(w, parent)
	return w


## 一个关键词窗的字（`bb`）和它认得的词条（`terms`：[param terms] 全部 + 说明里提到的固定词条，不含自己）；`only_name` = 只有名字
static func term_parts(terms: Dictionary, id: String) -> Dictionary:
	var entry: Dictionary = terms[id]
	var extra := {}
	for k in terms:
		if k != id and not String(k).begins_with("tag:"):     # 作者 12-06：标签只是副行的图标，不在别的窗的字里标成关键词（「毒属性」里的「毒」）
			extra[String(terms[k]["name"])] = {"id": k, "text": terms[k]["text"], "style": String((terms[k] as Dictionary).get("style", "term"))}
	var found := Glossary.terms_in(String(entry["text"]), extra).filter(func(f): return String(f["id"]) != id and String(f["name"]) != String(entry["name"]))
	var known := {}
	for k in terms:
		known[k] = terms[k]
	for f in found:
		known[String(f["id"])] = {"name": f["name"], "text": f["text"], "style": String(f.get("style", "term"))}
	var own := String(entry["name"])
	var page := codex_for(own)
	# 作者 12-05：子窗自己的名字不再被短词切出下划线；有百科页的点了直接去百科（不带下划线）
	var to_codex := func(w: String) -> String: return w if page == "" else "[url=%s%s]%s[/url]" % [CODEX_META, page, w]
	var title := UiTheme.outline("[b][color=@%s]%s[/color][/b]" % [String(entry.get("style", "term")), to_codex.call(own)])
	var only_name := String(entry["text"]) == ""
	return {
		"bb": title if only_name else "%s\n[color=@tip_fg]%s[/color]" % [title, Glossary.mark_rich(String(entry["text"]), found, [own] as Array[String], to_codex)],     # 170 定稿：只有名字描边；175 补 5.4：伤害字带色
		"terms": known, "only_name": only_name, "name": String(entry["name"]),
	}


## 子窗的那一扇：同深度藏着的复用，没有就新开；排到父窗后面、清状态、记下是哪个词开的
func _child_slot(parent: TipWindow, at: int, meta: String) -> TipWindow:
	_close_from(at + 1)
	var w: TipWindow = null
	for c in _windows:
		if not c.visible and c.depth == parent.depth + 1:
			w = c
			break
	if w == null:
		w = _new_window(parent.depth + 1, scaled(CHILD_WIDTH))
	_windows.erase(w)
	_windows.insert(at + 1, w)
	w.reset_state()
	w.origin_term = meta
	w.full_width = scaled(CHILD_WIDTH)     # 286：配方子窗用道具窗的宽，复用回关键词子窗时改回来
	return w


## 286：配方词开的子窗 —— 出件那把的整段道具窗 + 要求 / 品质 / 在哪锤（[method ItemTooltip.recipe_full]）；查不到配方返回 null
func _open_recipe(parent: TipWindow, at: int, meta: String) -> TipWindow:
	return _open_full(parent, at, meta, ItemTooltip.recipe_full(StringName(meta.trim_prefix(ItemTooltip.RECIPE_META))))


## 298：道具词开的子窗 —— 那件道具（品质 0）的整段道具窗；查不到返回 null
func _open_item(parent: TipWindow, at: int, meta: String) -> TipWindow:
	var def := ItemTooltip.item_def(StringName(meta.trim_prefix(ItemTooltip.ITEM_META)))
	if def == null:
		return null
	return _open_full(parent, at, meta, ItemTooltip.describe_full(ItemInstance.create(def, 0)))


func _open_full(parent: TipWindow, at: int, meta: String, full: Dictionary) -> TipWindow:
	if full.is_empty():
		return null
	var w := _child_slot(parent, at, meta)
	w.full_width = _panel.full_width     # 道具窗的宽（关键词子窗窄）
	w.set_item(full)
	w.terms = full.get("terms", {})
	w.set_fav(-1)
	w.clear_actions()
	w.visible = true
	w.reset_size()
	_place_child(w, parent)
	return w


## 220 E：词条名在百科里是哪一页（没挂钩子 / 查不到给空）
static func codex_for(p_name: String) -> String:
	if not codex_page.is_valid() or p_name == "":
		return ""
	return String(codex_page.call(p_name))


## 220 E：点了某扇窗底部的「百科 >」—— 整串收掉，开那一页
static func follow_codex(w: TipWindow, meta: String) -> void:
	if not meta.begins_with(CODEX_META) or not open_codex.is_valid():
		return
	var tip := w.get_parent() as HoverTip
	if tip != null:
		tip.hide_tip()
	open_codex.call(meta.trim_prefix(CODEX_META))


## 关掉第 [param index] 扇起（含）往后的窗
func _close_from(index: int) -> void:
	for i in range(maxi(index, 1), _windows.size()):
		_windows[i].visible = false
		_windows[i].reset_state()
		_windows[i].origin_term = ""


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event as InputEventMouseMotion).relative != Vector2.ZERO:
		_pointed = Vector2.INF
	if not _panel.visible:
		return
	var key := event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE and _panel.pinned:
		hide_tip()
		get_viewport().set_input_as_handled()     # Esc 先收悬浮窗，不再往下开菜单
		return
	var mb := event as InputEventMouseButton
	if mb != null and mb.pressed:
		click_at(mb.global_position)


## 点下去：点在开着的窗外（含开始拖拽）→ 钉住的整串收掉；没钉住的跟随窗照旧（点道具时它本来就在别处）
func click_at(global_at: Vector2) -> void:
	if not _panel.pinned:
		return
	for w in windows():
		if w.contains_global(global_at):
			return
	hide_tip()


func _on_view_input(view: ContainerView, event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm == null:
		return
	if (mm.button_mask & MOUSE_BUTTON_MASK_LEFT or UiCursor.holding) and not _panel.pinned:     # 按着左键 / 手上拿着东西 = 在拖：别弹道具窗盖住棋盘（314：停在搭档上也不弹）
		if _panel.visible:
			hide_tip()
		return
	var uid := _uid_under(view, mm.position)
	if _panel.pinned:
		_on_source = _panel.visible and view == _for_view and uid == _uid     # 钉住了：只记还在不在源上
		return
	var inst := _shown_item(view, uid)
	if inst != null and is_quiet(view, uid):
		inst = null
	if not _panel.visible:
		if inst != null:
			_show_for(view, uid, inst, mm.position)
		return
	if inst != null and view == _for_view and uid == _uid:
		_on_source = true
		_place(view.get_global_position() + mm.position)
		return
	_begin_leave(view, mm.position)     # 离开这件（换到别的、空格）：没钉住当场换 / 收（作者 10-27）


## 视图里这个 uid 能不能显示（有东西、can_show 放行）；不能返回 null
func _shown_item(view: ContainerView, uid: int) -> ItemInstance:
	if uid < 0 or uid == GridInventory.EMPTY_UID:
		return null
	var inst := view.container().get_item(uid)
	if inst == null or (can_show.is_valid() and not bool(can_show.call(view, uid))):
		return null
	return inst


## 419：这件在棋盘上是大地 / 穹顶 / 支柱（棋盘描着边才有；别的容器、没奉大地之神是空）
static func role_of(view: ContainerView, uid: int) -> StringName:
	if view is InventoryView:
		return StringName((view as InventoryView).earth_roles.get(uid, &""))
	return &""


## 419：这件是基石时悬浮窗里那行加成（棋盘给了才有）
static func stone_of(view: ContainerView, uid: int) -> String:
	if view is InventoryView:
		return String((view as InventoryView).earth_stones.get(uid, ""))
	return ""


## CHEST-01：棋盘上摆的是替身（秤盘）时，照原来那件、它原来在的棋盘写
static func _told_of(view: ContainerView, uid: int, inst: ItemInstance) -> ItemInstance:
	if view is InventoryView and (view as InventoryView).tip_item.is_valid():
		var real: ItemInstance = (view as InventoryView).tip_item.call(uid)
		return real if real != null else inst
	return inst


static func _board_of(view: ContainerView) -> GridInventory:
	if not view is InventoryView:
		return null
	var v := view as InventoryView
	return v.tip_board if v.tip_board != null else v.inventory


func _show_for(view: ContainerView, uid: int, inst: ItemInstance, local: Vector2) -> void:
	_for_view = view
	_uid = uid
	var board := _board_of(view)
	inst = _told_of(view, uid, inst)
	var r := view.item_rect(uid)
	var anchor := view.get_global_transform() * r if r.has_area() else Rect2()
	var note := String((view as InventoryView).pickup_fuse.get(uid, "")) if view is InventoryView else ""
	show_item(ItemTooltip.describe_full(inst, board, role_of(view, uid), stone_of(view, uid), note), view.get_global_position() + local, anchor, inst.def)
	set_actions(_actions_of(view, uid))     # 230


## 作者 10-27：离开源（换到别的、空格、出视图）不再给宽限 —— 没钉住就当场照鼠标现在的位置办：底下有能显示的就换成它，没有就收（移进悬浮窗也收）
func _begin_leave(view: ContainerView, local: Vector2) -> void:
	_on_source = false
	if _panel.pinned:
		return
	if view != null and _held_by_recipe(view.get_global_transform() * local):
		return     # 286：挪进了带配方词的窗 —— 不收、不换，接着走钉住进度
	if view == null or not is_instance_valid(view):
		hide_tip()
		return
	var uid := _uid_under(view, local)
	var inst := _shown_item(view, uid)
	if inst == null:
		hide_tip()
	elif view != _for_view or uid != _uid:
		_show_for(view, uid, inst, local)


func _uid_under(view: ContainerView, local: Vector2) -> int:
	if view is InventoryView:
		var iv := view as InventoryView
		if iv.inventory == null:
			return -1
		return iv.uid_at_cell(iv.cell_at_local(local), InventoryView.whole_bag_key())     # 274：按着 Ctrl = 包的说明
	if view.has_method("uid_at_local"):
		return view.uid_at_local(local)     # 128：地上；157：事件的收获行
	return -1


## 主窗按鼠标所在半屏摆（作者 2026-11-28，[method TipAnchor.by_half]）：左半屏出在右边、右半屏出在左边，上半屏往下、下半屏往上，再夹回屏里。
## 贴着物件的窗（[member _anchor]）贴物件外框，否则贴鼠标。「屏」是真正的视口，不是本控件的尺寸（背包浮窗那种比屏窄的宿主里也要按屏算）
func _place(global_at: Vector2) -> void:
	_last_at = global_at
	var local := global_at - global_position
	var lo := -global_position
	var hi := lo + (get_viewport_rect().size if is_inside_tree() else size)
	var bounds := Rect2(lo, hi - lo)
	_goes_right = TipAnchor.goes_right(local, bounds)
	_goes_down = TipAnchor.goes_down(local, bounds)
	if _anchor.has_area():
		_panel.position = beside_rect(Rect2(_anchor.position - global_position, _anchor.size), _panel.size, bounds, local)
		return
	_panel.position = TipAnchor.by_half(Rect2(local - Vector2(CURSOR_BEHIND, CURSOR_BEHIND), Vector2.ONE * (CURSOR_BEHIND + CURSOR_AHEAD)), _panel.size, bounds, local)


## 窗贴着 [param item] 的外框摆，哪一边看鼠标 [param mouse] 落在哪半屏（作者 11-28；以前是右、左、下、上挨个试）。都在同一坐标系里
static func beside_rect(item: Rect2, s: Vector2, bounds: Rect2, mouse: Vector2) -> Vector2:
	return TipAnchor.by_half(item, s, bounds, mouse, ANCHOR_GAP)


## 子窗：跟主窗同一个方向 —— 主窗往右出就挨在父窗右边，往左出就挨在左边；往下出顶对齐，往上出底对齐。再夹回屏幕里
func _place_child(w: TipWindow, parent: TipWindow) -> void:
	var lo := -global_position
	var hi := lo + (get_viewport_rect().size if is_inside_tree() else size)
	var s := w.size
	var p := Vector2(parent.position.x + parent.size.x + CHILD_GAP if _goes_right else parent.position.x - s.x - CHILD_GAP,
		parent.position.y if _goes_down else parent.position.y + parent.size.y - s.y)
	p.x = clampf(p.x, lo.x, maxf(lo.x, hi.x - s.x))
	p.y = clampf(p.y, lo.y, maxf(lo.y, hi.y - s.y))
	w.position = p


## 464：小环圆心（窗坐标）—— [param corner] 0 左上 / 1 右上 / 2 右下 / 3 左下。
## 左边两角正文贴着边（名字、价钱），小环压在框角上（[constant DIAL_CORNER_INSET]）；右边两角是空的，收进窗里 [constant DIAL_INSET]；
## 右上有收藏丝带时（[param fav]）让到铜杆左边
static func dial_center(win: Vector2, corner: int, fav: bool = false) -> Vector2:
	var right := corner == 1 or corner == 2
	var inset := DIAL_INSET if right else DIAL_CORNER_INSET
	var x := win.x - inset if right else inset
	var y := win.y - inset if corner >= 2 else inset
	if corner == 1 and fav:
		x = win.x - FAV_HIT_RIGHT - DIAL_R - 4.0
	return Vector2(x, y)


## 钉住进度线：从左上角起沿 [param r] 的外框顺时针走 [param p]（0..1）那么长 —— 上边、右边、下边、左边依次
## 画钉住进度线：先暗边再亮芯，线头加光点；任何边框、背景上都看得清
static func draw_pin_line(ci: CanvasItem, points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	ci.draw_polyline(points, RING_HALO_COLOR, RING_HALO_WIDTH)
	ci.draw_polyline(points, RING_COLOR, RING_WIDTH)
	var head: Vector2 = points[points.size() - 1]
	ci.draw_circle(head, RING_GLOW_RADIUS, RING_GLOW_COLOR)
	ci.draw_circle(head, RING_HEAD_RADIUS, RING_HEAD_COLOR)


static func ring_points(r: Rect2, p: float) -> PackedVector2Array:
	var corners := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	return path_progress(corners, p)


static func path_progress(corners: PackedVector2Array, p: float) -> PackedVector2Array:
	if corners.is_empty():
		return PackedVector2Array()
	var total := 0.0
	for i in corners.size() - 1:
		total += corners[i].distance_to(corners[i + 1])
	var left := clampf(p, 0.0, 1.0) * total
	var pts := PackedVector2Array([corners[0]])
	for i in corners.size() - 1:
		var a: Vector2 = corners[i]
		var b: Vector2 = corners[i + 1]
		var seg := a.distance_to(b)
		if left >= seg:
			pts.append(b)
			left -= seg
		else:
			pts.append(a + (b - a) * (left / maxf(seg, 0.001)))
			break
	return pts


## 登记一条「停留时不弹」的条件（同一 [param p_owner] 再登记 = 换掉，不叠）
func quiet_on(p_owner: Object, fn: Callable) -> void:
	if p_owner != null:
		_quiet[p_owner.get_instance_id()] = fn


## 撤掉 [param p_owner] 登记的条件（没登记过照样可以调）
func quiet_off(p_owner: Object) -> void:
	if p_owner != null:
		_quiet.erase(p_owner.get_instance_id())


## 现在挂着几条（测试看注册量不随开关面板增长）
func quiet_count() -> int:
	return _quiet.size()


## 停留在 [param uid] 上该不该不弹。登记者已经没了还没撤 = 生命周期写错了：丢掉那条并报警告，不调它
func is_quiet(view: ContainerView, uid: int) -> bool:
	for id in _quiet.keys():
		if not is_instance_id_valid(id):
			_quiet.erase(id)
			push_warning("HoverTip：登记「不弹」条件的对象已释放却没撤销（%d）" % id)
			continue
		if bool((_quiet[id] as Callable).call(view, uid)):
			return true
	return false

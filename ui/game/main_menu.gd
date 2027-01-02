## 主菜单（M6）：继续（有存档才显示）、读取存档（有任何一位有存档才显示）、新的游戏（= 开一份新存档）、仓库、开发工具、退出（089 作者定的顺序）。
## 085：多了一个「语言」按钮 —— 切 [GameSettings.language] 并存盘，[UiText.lang] 跟着改，菜单原地重建。
## 197（作者定稿）：不再是屏心一块石板 —— 整屏三张画轮换带慢镜头（[MenuBackdrop]）；补充三 §14（作者草图）：游戏名居中在上方天空，
## 菜单是左下角几行描边字，从底往上堆：主档（继续 / 新的游戏）、次档（读取存档 / 百科 / 设置 / 退出）、最底下一行小字（语言 / 开发工具）。
## 作者 2027-01-02：「退出」也是主要按键，排在这一列的最后，不再放在小字里。
## 不用木牌、不加暗纱（左下角的安静由画自己负责）；战绩行拿掉（在仓库与战绩页），备份 / 对账提示是右下角小字。
## 补充二 §12：游戏名做成字标图（`menu/title`）。
## 尺寸都按 1080 高写，随屏高等比缩放（游戏名照比例，菜单最小缩到 [constant MIN_SCALE]）
extends GameScreen

signal dev_tools_requested

## 设计稿按这个屏高写
const DESIGN_HEIGHT := 1080.0
## 菜单最小缩到这么多（1280 × 720）
const MIN_SCALE := 0.75
## 字标图的宽（美术 720 × 200 的画布放大 1.55 倍）与上沿 —— 居中
const ART_LOGO := "menu/title"
const LOGO_WIDTH := 1116.0
const LOGO_TOP := 90.0
## 菜单的左边线（字的左沿；行前菱形画在字左边的缩进里）、最底下一行离屏底
const LEFT := 96.0
const BOTTOM := 72.0
## 行距：主档 / 次档；档与档之间：主次、次末
const PRIMARY_GAP := 10
const SECONDARY_GAP := 8
const PRIMARY_TO_SECONDARY := 18
const SECONDARY_TO_FOOT := 24
## 右下提示离屏边、字号
const NOTICE_MARGIN := 48.0
const NOTICE_SIZE := 15

## 菜单第一次打开（刚从启动屏过来）：第一张画从启动屏那档暗亮起来；之后回菜单直接开镜头
static var _shown_once := false

var _scenery: MenuBackdrop = null
## 游戏名：字标图
var _title: TextureRect = null
## 左下角整块（主档、次档、最底下一行），从底往上堆
var _column: VBoxContainer = null
var _primary: VBoxContainer = null
var _secondary: VBoxContainer = null
var _foot: HBoxContainer = null
var _notices: VBoxContainer = null
## 226 批四：垫在提示下面的便条
var _note_paper: PanelContainer = null
## YARD-01：右下角门前的院子；没有存档 = null
const YardCorner := preload("res://ui/game/yard_corner.gd")
var yard: YardCorner = null


func open(_payload: Dictionary) -> void:
	UiText.apply(flow.settings)
	UiPalette.apply(flow.settings)
	_backdrop()
	_scenery = MenuBackdrop.new()
	add_child(_scenery)
	var brighten := not _shown_once
	_scenery.start(UiTheme.ART_MENU_BGS, brighten)
	_shown_once = true
	var area := Control.new()
	area.name = "MenuContent"
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiTheme.set_tone(area, UiTheme.art_tone(UiTheme.ART_MENU_BGS[0]))     # 三张都是暗画：亮字
	add_child(area)

	_title = UiTheme.picture(UiTheme.art_cached(UiTheme.lang_art(ART_LOGO)), TextureRect.STRETCH_KEEP_ASPECT)     # 221：英文字标 Pack & Extract，画布比例一样
	_title.name = "MenuLogo"
	area.add_child(_title)
	if brighten:     # 启动屏把字标压暗到 40 %：跟着画一起亮起来
		_title.modulate = Color(MenuBackdrop.BOOT_DIM, MenuBackdrop.BOOT_DIM, MenuBackdrop.BOOT_DIM)
		create_tween().tween_property(_title, "modulate", Color.WHITE, MenuBackdrop.BRIGHTEN).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# 089（作者定）：第一项「继续」（当前位有存档才显示）；「读取存档」（有任何一位有存档才显示）；「新的游戏」= 开一份新存档。只写这几个词，不写章名
	_column = _vbox(0)
	_column.name = "MenuColumn"
	area.add_child(_column)
	_primary = _vbox(PRIMARY_GAP)
	_column.add_child(_primary)
	# 089 补充二（作者 2026-10-27）：「继续」和「新的游戏」二选一 —— 有档只给「继续」（没有局就进基地），没档只给「新的游戏」；
	# 开第二份存档走「读取存档 → 在空位开新的游戏」
	if flow.profile_exists():
		KeyWalk.home(_line(_primary, UiText.t("menu.continue"), _continue, UiTheme.MENU_PRIMARY_SIZE))
	else:
		KeyWalk.home(_line(_primary, UiText.t("menu.new_run"), func(): flow.start_new_game(), UiTheme.MENU_PRIMARY_SIZE))
	_column.add_child(_spacer(PRIMARY_TO_SECONDARY))
	_secondary = _vbox(SECONDARY_GAP)
	_column.add_child(_secondary)
	if flow.slots != null and flow.slots.any():
		_line(_secondary, UiText.t("menu.load"), flow.show_slots)
	_line(_secondary, UiText.t("menu.encyclopedia"), func(): flow.show_encyclopedia())     # 114
	_line(_secondary, UiText.t("menu.settings"), flow.show_settings)
	_line(_secondary, UiText.t("menu.quit"), func(): get_tree().quit())
	_column.add_child(_spacer(SECONDARY_TO_FOOT))

	_foot = _hbox(28)     # 226 批二：链接之间的「·」删了，改成间距
	_foot.name = "MenuFoot"
	var indent := MarginContainer.new()     # 和上面几行字同一条左边线（它们左边留着菱形的缩进）
	UiTheme.margins(indent, UiTheme.MENU_LINE_INDENT, 0, 0, 0)
	indent.add_child(_foot)
	_column.add_child(indent)
	var links: Array[Button] = [UiTheme.make_menu_link(UiText.t("menu.lang_short"), toggle_language)]
	if GameSettings.dev_build():     # 作者 2026-10-17：开发工具只在开发环境
		links.append(UiTheme.make_menu_link(UiText.t("menu.dev_tools"), func(): dev_tools_requested.emit()))
	for link in links:
		_foot.add_child(link)

	yard = null
	if flow.yard_open():
		yard = YardCorner.new()
		area.add_child(yard)
		yard.setup(flow)
		yard.minimum_size_changed.connect(_layout, CONNECT_DEFERRED)
		if brighten:     # 跟着画一起亮起来
			yard.modulate.a = 0.0
			create_tween().tween_property(yard, "modulate:a", 1.0, MenuBackdrop.BRIGHTEN)
	# 098：这个存档位读不回来、已备份的那一句；173：读档时对账 / 挪位 / 打捞过 —— 右下角，没有不占位。
	# 226 批四：写在一张便条上（浅底墨字，`PANEL_SUMMARY_NOTE`）
	_note_paper = UiTheme.panel(PanelContainer.new(), -1, UiTheme.PANEL_SUMMARY_NOTE)
	_note_paper.name = "MenuNoticePaper"
	area.add_child(_note_paper)
	_notices = _vbox(4)
	_notices.name = "MenuNotices"
	_note_paper.add_child(_notices)
	for text in [flow.backup_notice(), flow.repair_notice()]:
		if text != "":
			_notices.add_child(UiTheme.rich_line(text, NOTICE_SIZE, UiTheme.INK_WARN, 0.0, false))     # 便条上左对齐（UI替换美术 v4.03 核对）；258：主菜单不跟字号档；10-31：退的钱画金币
	_note_paper.visible = _notices.get_child_count() > 0
	if not resized.is_connected(_layout):
		resized.connect(_layout)
	_layout()


## 一行字挂进 [param box]
func _line(box: VBoxContainer, text: String, handler: Callable, font_size: int = UiTheme.MENU_SECONDARY_SIZE) -> Button:
	var b := UiTheme.make_menu_line(text, font_size, handler)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(b)
	return b


## 档与档之间的空（VBox 两侧的间距是 0，空多高就隔多远）
static func _spacer(height: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = height
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## 这一屏比设计稿的缩放（游戏名按它）
func ui_scale() -> float:
	return (size.y if size.y > 0.0 else DESIGN_HEIGHT) / DESIGN_HEIGHT


## 菜单的缩放：同 [method ui_scale]，但不小于 [constant MIN_SCALE]
func column_scale() -> float:
	return maxf(ui_scale(), MIN_SCALE)


func _layout() -> void:
	if _column == null:
		return
	var s := ui_scale()
	var c := column_scale()
	var h := size.y if size.y > 0.0 else DESIGN_HEIGHT
	var w := size.x if size.x > 0.0 else DESIGN_HEIGHT * 1.6
	var tex := _title.texture
	if tex != null:
		var wide := LOGO_WIDTH * s
		_title.size = Vector2(wide, wide * tex.get_height() / maxf(tex.get_width(), 1.0))
		_title.position = Vector2((w - wide) * 0.5, LOGO_TOP * s)
	# 菜单从底往上堆：字的左沿对齐 LEFT（行前留给菱形的缩进挂在线左边），最底下一行离屏底 BOTTOM
	_column.scale = Vector2.ONE * c
	_column.reset_size()
	_column.position = Vector2((LEFT - UiTheme.MENU_LINE_INDENT) * c, h - (BOTTOM + _column.size.y) * c)
	_note_paper.reset_size()
	var low := h - NOTICE_MARGIN * c
	if yard != null:     # 提示便条让到院子上面
		yard.fit(c)
		yard.position = Vector2(w - NOTICE_MARGIN * c - yard.size.x, low - yard.size.y)
		low = yard.position.y - 12.0 * c
	_note_paper.position = Vector2(w - NOTICE_MARGIN * c - _note_paper.size.x, low - _note_paper.size.y)


## 清单 173：接不上（这一局的档坏了、已备份）就当场重画，把那一句说出来
func _continue() -> void:
	if not flow.continue_game() and flow.screen == GameFlow.Screen.MAIN_MENU:
		_reopen()


## 切到下一种界面语言：写进设置并存盘，然后把菜单原地重建（按钮文字立刻换）
func toggle_language() -> void:
	if flow.settings == null:
		flow.settings = GameSettings.new()
	flow.settings.language = UiText.next_lang(flow.settings.language)
	flow.save_settings()
	_reopen()


#region 测试看
func scenery() -> MenuBackdrop:
	return _scenery


func title_node() -> Control:
	return _title


func column() -> VBoxContainer:
	return _column


## 主档 / 次档那几行（测试看）
func lines() -> Array[Button]:
	var out: Array[Button] = []
	for box in [_primary, _secondary]:
		for n in box.get_children():
			if n is Button:
				out.append(n)
	return out


func foot() -> HBoxContainer:
	return _foot


func notices() -> VBoxContainer:
	return _notices
#endregion

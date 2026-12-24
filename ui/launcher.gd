## 启动选择器 —— 开发期的入口。
##
## 有好几个能单独跑的场景（战斗播放、编辑器），命令行还得记住路径。这里列出来，点一下就行。
## M6 之后项目的主场景是正式游戏（`ui/game/game.tscn`），这里退化成调试入口：
## 从主菜单的「开发工具」进来，F1 回去。
##
## [b]它只负责切场景，不碰任何游戏状态。[/b]
extends Control

## 说明文字的折行宽度（[method UiTheme.make_wrapped]：中文没有词边界，不给最小宽度整段会被压成一列）
const CARD_WIDTH := 500

const ENTRIES := [
	{
		"scene": "res://ui/game/game.tscn",
		"title": "正式游戏",
		"desc": "M6 场景流（也是项目的主场景）：主菜单 → 开局选装备 → 地图 ⇄ 战斗 / 搜刮 / 商店 / 事件 / 休息 → 结算 → 仓库",
		"keys": "地图上 B 开背包　F 缩到放下　F1 回这里",
	},
	{
		"scene": "res://ui/battle/replay_browser.tscn",
		"title_key": "battle.playback",
		"desc": "117：翻最近打过的战斗（user://battle_logs，设置里「战斗日志」开着时每场都存），照真打时一样重演；旁边能打开这场的逐条内部日志",
		"keys": "左边挑一场　播放 / 倍速 / 拖动　游戏里没有这个入口",
	},
	{
		"scene": "res://ui/editor/content_editor.tscn",
		"title": "道具编辑器",
		"desc": "给开发者与 MOD 作者：改属性、画形状与邻接标记、实时校验，存成 JSON",
		"keys": "存盘直接产出资产，不必再手动导入",
	},
	{
		"scene": "res://ui/help_editor/help_editor.tscn",
		"title": "百科编辑器",
		"desc": "467：百科里手写的机制页 —— 新建、修改、删除、排先后，正文里任意位置插图；右边按百科的样子预览",
		"keys": "保存 = JSON + .tres　也能双击项目根的「百科编辑器.bat」单独打开",
	},
	{
		"scene": "res://ui/event_editor/event_editor.tscn",
		"title": "事件编辑器",
		"desc": "给作者写事件：标题、正文、导入配图、选项与它们的条件 / 后果（构件下拉来自注册表），实时校验、右边看它在事件屏上的样子，存盘直接产出资产，顺手挂进节点规则",
		"keys": "保存 = JSON + .tres　导入的图复制到 assets/events/<id>",
	},
	{
		"scene": "res://ui/buff_editor/buff_editor.tscn",
		"title": "Buff 制作器",
		"desc": "给作者做 buff：可否叠层 / 叠层上限、永续 / 持续秒数、效果从预设里挑或直接改 JSON，实时校验，存盘直接产出资产。界面语言跟主菜单的设置走（中文 / English）",
		"keys": "保存 = JSON + .tres　可叠层的 buff 一律永续",
	},
	{
		"scene": "res://ui/tag_editor/tag_editor.tscn",
		"title": "标签制作器",
		"desc": "171：标签先在这里建 —— 名字、多语言、说明、大类（用途 / 属性 / 材料 / 归属 / 来源 / 内部）、弹不弹词条；道具的标签栏只能从这里登记过的里挑",
		"keys": "保存 = JSON + .tres　右边看哪些道具带着它",
	},
	{
		"scene": "res://ui/part_editor/part_editor.tscn",
		"title": "构件编辑器",
		"desc": "146：规则构件库 —— 填好数值、起了名字的扳机 / 节奏 / 消耗与检查 / 效果。别的编辑器「添加」的下拉里「库：」那一组就是这里的；改一份，引用它的规则都跟着变",
		"keys": "保存 = JSON + .tres　右边看谁在用",
	},
	{
		"scene": "res://ui/forge_editor/forge_editor.tscn",
		"title": "铸炉映射表",
		"desc": "175：铸炉的三张表 —— 时机 / 效果 / 数值槽各按材质、用途、稀有度查什么；右边挑三件道具试铸，看铸出来的前缀与那一句",
		"keys": "保存 = JSON + .tres　每列都要有 default 行",
	},
	{
		"scene": "res://ui/set_editor/set_editor.tscn",
		"title": "套装编辑器",
		"desc": "给作者做套装：id、名字、计数方式、各档位（集齐几件生效什么：属性修饰 / 规则 / 别的作用域的效果），右边看哪些道具属于这套，实时校验，存盘直接产出资产",
		"keys": "保存 = JSON + .tres　道具的 set_id 写这个 id 就是成员",
	},
	{
		"scene": "res://ui/palette_preview/palette_preview.tscn",
		"title": "配色",
		"desc": "169：字色模板 data/authoring/ui/text_colors.json —— 每个颜色名在深底、浅底上各一行样字，标对比度（不够标红）",
		"keys": "改完文件按 F5 重读",
	},
	{
		"scene": "res://ui/trial/trial_bench.tscn",
		"title": "试用台",
		"desc": "只试一个环节：挑一个事件、敌人、商店、搜索点……直接站到那个点上，用正式界面和规则，不用从开局走过去",
		"keys": "双击名单直接进　F1 回来接着换　也能双击项目根的「试用台.bat」单独打开",
	},
	{
		"scene": "res://ui/map_editor/map_editor.tscn",
		"title": "地图制作器",
		"desc": "在棋盘上手动放点、拖点、连路，写明每个点里有什么，存成固定地图；也能先随机生成一张再改。画完直接试玩，或让某一章固定用它",
		"keys": "点空格放点　拖点换格子　Shift+左键连 / 断　Ctrl+Z 撤销　也能双击项目根的「地图编辑器.bat」单独打开",
	},
]

var _font: Font


func _ready() -> void:
	_font = UiPalette.cjk_font()
	_build()


func _build() -> void:
	UiTheme.prepare_root(self)     # 091 / 121：底色跟设置走、装上界面主题

	# 卡片多了（171 加了标签制作器）1080 高放不下：外面套一层竖向滚动
	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.custom_minimum_size.x = CARD_WIDTH + 40
	center.add_child(col)

	col.add_child(UiTheme.make_label("背包搜打撤", 28, UiPalette.FG))
	col.add_child(UiTheme.make_label("第一项是正式游戏，其余是开发期的工具与编辑器。", 13, UiPalette.DIM))
	col.add_child(HSeparator.new())

	for entry in ENTRIES:
		col.add_child(_card(entry))

	col.add_child(HSeparator.new())
	col.add_child(UiTheme.make_label("进去之后按 F1 或点右上角回到这里　　Esc 退出", 12, UiPalette.DIM))


func _card(entry: Dictionary) -> Control:
	var panel := PanelContainer.new()
	UiTheme.panel(panel, 12)     # 121：主题的 PanelDark 变体

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	panel.add_child(box)

	var go := Button.new()
	go.text = UiText.t(entry["title_key"]) if entry.has("title_key") else entry["title"]
	go.add_theme_font_size_override("font_size", 16)
	var scene: String = entry["scene"]
	go.pressed.connect(func(): _open(scene))
	box.add_child(go)

	# 说明文字单独一行，不要塞进 HBox：
	# autowrap 的 Label 在 HBox 里最小宽度会退化成一个字符宽，
	# 中文没有词边界，于是整段被压成竖排的一列。
	box.add_child(UiTheme.make_wrapped(entry["desc"], 12, UiPalette.DIM, CARD_WIDTH))
	box.add_child(UiTheme.make_wrapped(entry["keys"], 11, UiPalette.DIM.darkened(0.25), CARD_WIDTH))
	return panel


func _open(scene: String) -> void:
	# change_scene_to_file 把本场景整个换掉，回来的路由 DevNav 那个 autoload 提供
	# （右上角按钮 / F1）—— 放在 autoload 里，是因为 F6 直接跑某个场景时
	# 也得能回来，而那时没有人替它装按钮。
	var err := get_tree().change_scene_to_file(scene)
	if err != OK:
		push_error("场景切换失败：" + scene)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit()

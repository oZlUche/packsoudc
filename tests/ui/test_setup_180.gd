## 180（作者 2026-10-17 09:05）：开局第二页减文案；第三页 左 地图 / 规模两级列表 | 中 晕开的地图预览 | 右 摘要 + 当前难度（加减、红字挑战）；
## 序章不进列表；种子玩家看不见（调试台可指定下一局）；上次的图 / 规模 / 难度记在局外旗标里
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const Support := preload("res://tests/run/flow_support.gd")


static func _game(root: Window, prefix: String, unlock_all: bool = true) -> Node:
	Support.cleanup(prefix)
	var p := Support.paths(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	if unlock_all:
		for d in flow.difficulties:
			if d.requires_unlock != &"":
				flow.meta.grant_unlock(d.requires_unlock)
		flow.meta.grant_unlock(Pact.UNLOCK)     # 466：契约铜板
	flow.meta.grant_unlock(&"main:clockwork_hourglass")     # 双图已开放的选图夹具
	flow.new_run()
	return game


static func _texts(n: Node) -> Array[String]:
	var out: Array[String] = []
	for c in n.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c in n.find_children("*", "Button", true, false):
		out.append((c as Button).text)
	for c in n.find_children("*", "RichTextLabel", true, false):
		out.append((c as RichTextLabel).get_parsed_text())
	return out


static func frame_kit_page_text(t: TestCase, root: Window) -> void:
	t.begin("180 · 第二页减文案：没有「往左边的包里拖……」；226 批二起仓库标题、棋盘标题也删了；读数只有负重一行（225：带入预算去掉了）")
	var game = _game(root, "setup180a")
	var setup = game.base()
	setup.show_page(1)
	var texts := _texts(setup._pages[1])
	t.check(not texts.any(func(s: String) -> bool: return s.contains("往左边") or s.contains("撤离了回来")), "没有那句说明")
	# 226 批二：仓库标题「仓库 N 页」与棋盘标题「行囊　名字　N × M 格」也删了（页签、背包皮框已说明）
	t.check(not texts.any(func(s: String) -> bool: return s.begins_with("仓库　") or s.begins_with("行囊　")), "仓库标题、棋盘标题删了")
	t.check(not texts.any(func(s: String) -> bool: return s.contains("已带") or s.contains("带上")), "没有「已带」「带上」")
	var readout: String = setup._readout.get_parsed_text()
	t.check(not readout.contains("带入预算"), "225：带入预算去掉了：%s" % readout)
	var bar: LoadBar = setup._load_bar
	t.check(bar != null and bar.is_visible_in_tree() and bar.head_text().begins_with("负重 "), "作者 11-28 选 B：负重是一根分段条（%s）" % (bar.head_text() if bar != null else "-"))
	if bar != null:
		t.eq(bar.segment_names(), ["轻装", "吃力", "超重"] as Array[String], "按规则分三段（轻装 / 吃力 / 超重）")
		var st: Dictionary = setup.encumbrance_state()
		t.check(is_equal_approx(bar.fill_ratio(), clampf(float(st["weight"]) / (2.2 * float(st["cap"])), 0.0, 1.0)), "灌入 = 重量 ÷（2.2 × 上限）")
		t.eq(bar.level, int(st["level"]), "档跟规则")
		t.eq(bar.get_node("Bar").tooltip_text, "" if bar.level == 0 else (st["rules"] as EncumbranceRules).effect_text(bar.level), "轻装不出悬浮窗，吃力及以上写后果")
	game.queue_free()
	Support.cleanup("setup180a")


static func frame_map_page(t: TestCase, root: Window) -> void:
	t.begin("180 · 第三页：序章不进地图列表；选中的图下面展开规模（「小型」+ 右边小字「4~5 环　倒计时 36」，193 补充一）；没有种子框、没有「默认（章节配置）」；预览按真生成的环数画圈、半径按规模")
	var game = _game(root, "setup180b")
	var flow: GameFlow = game.flow
	var setup = game.base()
	t.check(setup.map_chapters().all(func(c_: ChapterDef) -> bool: return c_.hidden_by_unlock == &""), "列表里没有教程章")
	t.check(not setup.map_chapters().is_empty(), "至少有一张图")
	for tut in flow.tutorial_chapters():
		t.check(not setup.map_chapters().has(tut), "教程章 %s 永远不列（只出现一次）" % tut.id)
	setup.show_page(2)
	var c: ChapterDef = setup.chapter()
	t.eq(Names.of(c), "魔法废墟", "图的名字")
	t.eq(c.map_skin, &"ruins", "魔法废墟铺遗迹的底图")
	var opts: Array = setup.scale_options()
	t.eq(opts, [&"small", &"medium", &"large"] as Array, "三档规模展开在下面")
	t.eq(setup.scale_id, &"small", "默认第一档")
	var sb: Button = setup._scale_btns[&"small"]
	t.eq(sb.text, "小型", "名字不带括号")
	t.check(sb is ScaleSeal and (sb as ScaleSeal).rings == 1 and (sb as ScaleSeal).countdown == 36, "作者 11-29 选 B：规模章，小型一圈、倒计时 36")
	t.eq([(setup._scale_btns[&"medium"] as ScaleSeal).rings, (setup._scale_btns[&"large"] as ScaleSeal).rings], [2, 3], "中型两圈、大型三圈")
	sb.mouse_entered.emit()
	t.eq(setup.bias_tip_text(), "4~5 环　倒计时 36", "停在章上：悬浮窗写环数与倒计时")
	sb.mouse_exited.emit()
	t.check(setup._map_list.get_children().filter(func(n) -> bool: return n is MapPlaque).size() == setup.map_chapters().size(), "每张图一块木名牌")
	t.check((setup._map_list.get_child(0) as MapPlaque).button_pressed, "选中的名牌压蜡封（按下态）")
	t.check(not (setup._scale_btns[&"large"] as Button).text.contains("占位"), "大型去掉「（占位）」")
	var texts := _texts(setup._pages[2])
	t.check(not texts.any(func(s: String) -> bool: return s.contains("种子") or s.contains("默认（章节配置）") or s.contains("自由模式")), "没有种子、默认项、自由模式")
	t.eq(setup._pages[2].find_children("*", "SpinBox", true, false).size(), 0, "没有种子框")

	var pv: MapPreview = setup.preview()
	t.not_null(pv, "中间是预览")
	pv.finish()
	t.eq(pv.skin, c.map_skin, "预览铺这张图的底")
	t.eq(pv.levels, setup.ring_levels(c, &"small"), "圈数 = 真生成的环数")
	t.check(pv.levels >= 4 and pv.levels <= 5, "小型 4~5 环（%d）" % pv.levels)
	t.check(is_equal_approx(pv.radius_frac, MapPreview.RADIUS_BY_SCALE[&"small"]), "小型半径 0.55")
	t.check((pv.material as ShaderMaterial).shader.resource_path.ends_with("ink_reveal.gdshader"), "墨化开的着色器")
	var g := c.map_source.resolve(setup.run_seed, &"small")
	t.eq(RingMapLayout.ring_count_of(g), pv.levels, "同一个种子再生成一遍，环数一样（确定性）")
	setup.choose_scale(&"large")
	pv.finish()
	t.check(pv.levels >= 9 and is_equal_approx(pv.radius_frac, MapPreview.RADIUS_BY_SCALE[&"large"]), "大型：圈多、几乎铺满（%d 环）" % pv.levels)
	t.check(pv.ring_width() < MapPreview.RING_WIDTH_MAX, "大型圈细")
	t.eq(setup._summary.text, Names.of(setup.character()), "180 补二：右上只写角色名")
	game.queue_free()
	Support.cleanup("setup180b")


static func frame_difficulty_and_memory(t: TestCase, root: Window) -> void:
	t.begin("180 / 466 · 契约铜板：首局收着，点开 0 点；加减改选择；出发记下图 / 规模 / 铜板，下次默认；调试台的下局种子只管一局")
	var game = _game(root, "setup180c")
	var flow: GameFlow = game.flow
	var setup = game.base()
	setup.show_page(2)
	var plate: PactPlate = setup._pact_plate
	t.check(flow.pact_open(), "解锁后铜板能开")
	t.eq(flow.meta.flag(&"guide_challenge_seen"), 1, "能开铜板的地图页触发首次挑战说明")
	t.check(not setup.difficulty_open() and plate.open_btn.visible and not plate.open_btn.disabled, "首局 0 点：收成「开启挑战」铜牌")
	t.eq(plate.open_btn.text, "开启挑战", "铜牌上的字")
	t.eq(setup.difficulty().id, &"normal", "0 点 = 普通")
	plate.open_btn.pressed.emit()
	plate.finish()
	t.check(setup.difficulty_open() and not plate.open_btn.visible, "点开：0 点的铜板")
	t.eq(plate.flipper.label.text, PactPlate.ZERO_MARK, "计数器 0 点")
	t.eq(plate.rows.size(), Pact.options().size(), "九行")
	var sel := Pact.legacy(6)
	setup.set_pact(sel)
	t.eq(setup.pact_selection, Pact.clean(sel), "摆上一份选择")
	t.eq(setup.difficulty().points, Pact.points(sel), "难度点数跟铜板走")
	t.eq(plate.flipper.label.text, PactPlate.counter_text(Pact.points(sel)), "计数器跟着变")
	setup.choose_scale(&"medium")
	flow.next_run_seed = 4242
	setup.show_page(1)
	setup.show_page(2)
	t.eq(setup.run_seed, 4242, "调试台指定了下一局种子：进第三页用它")
	setup.pick_spawn(setup.preview().entry_ids()[0])
	var went: bool = Support.depart(setup)
	t.check(went, "出发")
	if went:
		t.eq(flow.run.run_seed, 4242, "这一局用的是它")
		t.eq(flow.run.difficulty_id, Pact.ID, "这一局挂的是契约难度")
	t.eq(flow.next_run_seed, -1, "只管一局")
	t.eq(flow.meta.flag(&"last_map"), setup.chapter().order + 1, "记下图")
	t.eq(flow.meta.flag(&"last_scale"), 2, "记下规模（中型 = 第二档）")
	t.eq(flow.meta.last_pact, Pact.clean(sel), "记下铜板选择")
	flow.to_main_menu()
	flow.new_run()
	var again = game.base()
	t.eq(again.scale_id, &"medium", "下次默认上次的规模")
	t.eq(again.pact_selection, Pact.clean(sel), "下次默认上次的选择")
	t.check(again.difficulty_open(), "有点数：下次直接展开")
	again.show_page(2)
	game.queue_free()
	Support.cleanup("setup180c")


static func frame_reveal_into_run(t: TestCase, root: Window) -> void:
	t.begin("180 §4 · 入局转场：第一帧的圈和预览上的圈重合（缩放 = 圈距 ÷ 环距、画布中心在预览圆心）；纸化开、节点一环一环长出来、读数最后出来；点一下直接到头；换屏淡入关着就不转场")
	var was := GameDirector.fades_allowed
	GameDirector.fades_allowed = true
	var game = _game(root, "setup180d")
	var flow: GameFlow = game.flow
	flow.settings.ui_fades = true
	var setup = game.base()
	setup.show_page(2)
	var pv: MapPreview = setup.preview()
	pv.size = Vector2(640, 600)     # 第一帧里容器还没排版
	pv.finish()
	var want: Dictionary = setup.reveal_payload()
	t.check(not want.is_empty(), "第三页开着：有转场的几何")
	if want.is_empty():
		GameDirector.fades_allowed = was
		game.queue_free()
		return
	t.check(is_equal_approx(float(want["ring_gap"]), pv.ring_gap()) and int(want["levels"]) == pv.levels, "圈距、环数取预览的")
	setup.pick_spawn(pv.entry_ids()[0])
	want = setup.reveal_payload()
	t.check(is_equal_approx(float(want["ring_gap"]), pv.ring_gap()) and is_equal_approx(float(want["view_zoom"]), 1.0), "作者 11-28：挑了出生点不放大，圈距照旧")
	var spawn: int = setup.spawn_id
	t.check(Support.depart(setup), "出发")
	t.eq(flow.map_reveal, {}, "交出去就清")
	var map = game.base()
	t.eq(map.screen, GameFlow.Screen.MAP, "→ 地图屏")
	t.eq(map.modulate.a, 1.0, "不叠换屏淡入")
	t.check(map.revealing(), "在转场")
	var view: MapView = map._view
	t.check(is_equal_approx(view.zoom, float(want["ring_gap"]) / RingLayoutBase.RING_STEP), "缩放 = 圈距 ÷ 环距（%.3f）" % view.zoom)
	var c_local: Vector2 = view.get_global_transform().affine_inverse() * (want["center"] as Vector2)
	t.check(view.to_screen(view.canvas_rect().get_center()).distance_to(c_local) < 0.5, "画布中心落在预览圆心")
	t.check(absf(RingLayoutBase.RING_STEP * view.zoom - pv.ring_gap() * pv.view_zoom) < 0.01, "第一环和预览第一圈一样大（含微放大）")
	var spawn_local: Vector2 = view.get_global_transform().affine_inverse() * (want["spawn_at"] as Vector2)
	t.check(view.to_screen(view.positions()[spawn]).distance_to(spawn_local) < 1.0, "182：第一帧里出生点正好在纸上它的印记那里")
	t.not_null(map.reveal_paper(), "盖着一张纸")
	var mat := map.reveal_paper().material as ShaderMaterial
	t.check(mat.get_shader_parameter(&"invert") == true and is_equal_approx(float(mat.get_shader_parameter(&"radius")), float(want["radius"])), "纸从预览的半径化开")
	t.eq(view.node_front, 0.0, "节点还没长出来")
	t.eq(view.deco_alpha, 0.0, "装饰还没浮现")
	t.check(map._floating.all(func(c: Control) -> bool: return c.modulate.a == 0.0), "读数还藏着")
	t.is_null(map._rules, "规则卡等转场完")
	var to: Dictionary = map.reveal_target()
	map.apply_reveal(0.6)
	t.check(view.zoom > minf(float(want["ring_gap"]) / RingLayoutBase.RING_STEP, float(to["zoom"])) - 0.001 and view.zoom < maxf(float(want["ring_gap"]) / RingLayoutBase.RING_STEP, float(to["zoom"])) + 0.001, "半程：缩放在起止之间")
	t.check(view.node_front > 0.0 and view.node_front < float(view.level_count() + 1), "节点一环一环长（%.2f）" % view.node_front)
	var grow: Dictionary = view._grow_map()
	var origin := view.reveal_origin_ring()
	var rings: Dictionary = (view._layout as RingLayoutBase).levels_of(view.graph)
	var near := -1.0
	var far_ := 2.0
	for id in grow:
		var k := absi(int(rings[id]) - origin)
		if k == 0:
			near = maxf(near, float(grow[id]))
		if k == view.level_count() - 1:
			far_ = minf(far_, float(grow[id]))
	t.check(near > far_, "离出生环近的先长（%.2f > %.2f）" % [near, far_])
	map.apply_reveal(1.0)
	t.check(float(mat.get_shader_parameter(&"radius")) > Vector2(root.size).length(), "纸已经化出屏外")
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	map._input(ev)
	t.check(not map.revealing(), "点一下：直接到头")
	t.is_null(map.reveal_paper(), "纸撤了")
	t.check(is_equal_approx(view.zoom, float(to["zoom"])) and view.pan.distance_to(to["pan"]) < 0.5, "视角落到平时进图的那样")
	t.eq(view.current_id, spawn, "182：人站在挑的出生点上")
	var z := view.zoom
	var p := view.pan
	view.focus(spawn)
	t.check(view.pan.distance_to(p) < 0.5 and is_equal_approx(view.zoom, z), "182：转场终点 = 对准出生点（focus）")
	t.check(view.safe_rect().has_point(view.to_screen(view.positions()[spawn])), "出生点在屏上")
	t.eq(view.node_front, INF, "节点画全")
	t.eq(view.deco_alpha, 1.0, "装饰画全")
	t.check(map._floating.all(func(c: Control) -> bool: return c.modulate.a == 1.0), "读数出来了")
	t.eq(map.rules_open(), flow.rules_card_pending() or map._rules != null, "转场完才轮到规则卡")
	game.queue_free()
	Support.cleanup("setup180d")

	# 换屏淡入关着：直接进图
	var g2 = _game(root, "setup180e")
	g2.flow.settings.ui_fades = false
	var s2 = g2.base()
	s2.show_page(2)
	s2.preview().finish()
	s2.pick_spawn(s2.preview().entry_ids()[0])
	Support.depart(s2)
	t.check(not g2.base().revealing(), "淡入关着：不转场")
	t.eq(g2.base()._view.node_front, INF, "一步到位")
	g2.queue_free()
	Support.cleanup("setup180e")
	GameDirector.fades_allowed = was


static func run_map_deco(t: TestCase) -> void:
	t.begin("180 §4 · 地图装饰层 `<底图>_deco.png`：美术没交 = null；交了地图屏铺在底图上")
	t.is_null(MapSkin.deco(&"ruins") if not FileAccess.file_exists(MapSkin.root + "ruins_deco.png") else null, "遗迹的装饰层还没交")
	t.is_null(MapSkin.deco(&""), "没底图就没装饰")
	var keep := MapSkin.root
	var dir := "user://test_map_deco_180/"
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.4, 0.3))
	img.save_png(dir + "t180.png")
	img.fill(Color(0, 0, 0, 0))
	img.save_png(dir + "t180_deco.png")
	MapSkin.root = dir
	t.not_null(MapSkin.deco(&"t180"), "交了就读得到")
	var v := MapView.new()
	v.skin = &"t180"
	t.not_null(v._deco_tex, "地图屏铺上")
	v.free()
	MapSkin.root = keep
	for f in ["t180.png", "t180_deco.png"]:
		DirAccess.remove_absolute(dir + f)


static func frame_supplement_two(t: TestCase, root: Window) -> void:
	t.begin("180 补二（作者 10:09）：仓库框按自己的内容定大小、留滚动条位、放不下就滚，不和棋盘对齐；第三页右上只写角色名、没有「出发摘要」；「返回」大两号仍比「出发」小")
	var game = _game(root, "setup180f")
	var setup = game.base()
	setup.show_page(1)
	var scroll: ScrollContainer = setup.warehouse_scroll()
	t.not_null(scroll, "仓库在滚动区里")
	var want: Vector2 = setup._warehouse_pages.get_combined_minimum_size()
	t.eq(scroll.custom_minimum_size.x, want.x + setup.SCROLL_GUTTER, "宽 = 页签 + 格子 + 滚动条位（%s / %s）" % [scroll.custom_minimum_size, want])
	t.eq(scroll.horizontal_scroll_mode, ScrollContainer.SCROLL_MODE_DISABLED, "只竖着滚")
	t.check(scroll.custom_minimum_size.y <= want.y, "高不超过格子")
	t.check(setup._warehouse_box is PanelContainer and (setup._warehouse_box as PanelContainer).theme_type_variation == UiTheme.PANEL_BARE and setup._warehouse_pages.frame != null and setup._warehouse_pages.frame.theme_type_variation == UiTheme.PANEL_SHELF, "作者 10-31：仓库不垫黑框，格子套基地那副木架")
	t.check(setup._board_view != null and setup._board_view.seams.has("pad"), "作者 10-31：开局棋盘铺局内背包那块棕底")
	t.check(setup._tidy_btn != null and setup._warehouse_box.is_ancestor_of(setup._tidy_btn), "作者 10-31：仓库下面有【整理】")
	t.check(setup._warehouse_box.get_index() < setup._board_panel.get_index() and setup._board_panel.get_index() < setup._preset_scroll.get_index(), "出征草图：左仓库、右棋盘，预设一列在最右")
	t.check(setup._warehouse_box.get_parent() != setup._board_host.get_parent(), "和棋盘不在同一块板里")
	t.eq(setup._warehouse_box.size_flags_vertical, Control.SIZE_SHRINK_BEGIN, "按内容高、顶边对齐")
	# 一屏放不下：这一页只剩 300 高 → 滚动区夹在剩下的高里
	setup.fit_warehouse_to(300.0)
	t.check(scroll.custom_minimum_size.y < want.y, "放不下就滚（%.0f < %.0f）" % [scroll.custom_minimum_size.y, want.y])
	setup.show_page(2)
	var texts := _texts(setup._pages[2])
	t.check(not texts.any(func(s: String) -> bool: return s.contains("出发摘要") or s.contains("负重") or s.begins_with("地图　")), "没有「出发摘要」和其余各行")
	t.eq(setup._summary.text, Names.of(setup.character()), "只写角色名")
	t.eq([setup._back_btn.theme_type_variation, setup._enter_btn.theme_type_variation], [UiTheme.BUTTON_SETUP_BACK, UiTheme.BUTTON_SETUP_GO], "选人页 B：右下两颗的变体")
	t.eq([UiTheme.current().get_type_variation_base(UiTheme.BUTTON_SETUP_BACK), UiTheme.current().get_type_variation_base(UiTheme.BUTTON_SETUP_GO)], [UiTheme.BUTTON_HOME, UiTheme.BUTTON_HOME_PRIMARY], "是基地木键（返回浅木、出发橙色主键）")
	t.eq(setup._back_btn.get_theme_font_size("font_size"), UiTheme.sz(30), "「返回」30 号")
	t.check(setup._title.wood, "选人页 B：标题牌是木框羊皮纸")
	t.check(setup._back_btn.get_theme_font_size("font_size") < setup._enter_btn.get_theme_font_size("font_size"), "仍比「出发」小")
	game.queue_free()
	Support.cleanup("setup180f")


static func frame_full_warehouse(t: TestCase, root: Window) -> void:
	t.begin("CHK-1225-12 · 仓库塞满、带上那件的空位又被占了：换角色、回营地都不丢")
	var game = _game(root, "setup180full")
	var setup = game.base()
	var flow: GameFlow = game.flow
	var ware: Warehouse = flow.meta.warehouse
	var shield := ItemInstance.create(flow.items.get_def(&"tower_shield"), flow.meta.allocate_uid())
	t.check(ware.try_add(shield, true), "塔盾进仓库")
	while true:
		var roll := ItemInstance.create(flow.items.get_def(&"bandage"), flow.meta.allocate_uid())
		if not ware.try_add(roll, true):
			break
	var there := func() -> int: return (1 if setup.board != null and setup.board.has_item(shield.uid) else 0) + (1 if ware.has_item(shield.uid) else 0)
	var at := shield.origin
	var page := ware.page_of(shield.uid)
	ware.remove(shield.uid)
	t.check(setup.board.try_add(shield, true), "带上")
	var moved: ItemInstance = ware.items().back()
	ware.remove(moved.uid)
	t.check(ware.place(moved, at, 0, page), "纱布挪进它的空位")
	var n := ware.items().size()
	setup.choose_character(setup.character_index + 1)
	t.eq(there.call(), 1, "换角色：还在，只有一件")
	if ware.has_item(shield.uid):
		ware.remove(shield.uid)
		setup.board.try_add(shield, true)
	setup.cancel()
	t.check(ware.has_item(shield.uid), "回营地：在仓库里")
	t.eq(ware.items().size(), n + 1, "别的也一件没少")
	game.queue_free()
	Support.cleanup("setup180full")

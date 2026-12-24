## 地图编辑器（架构文档 5.3.1）：生成 → 手改 → 存成预设。
##
## 编辑器的每个改图动作都是公开方法，这里直接调，不伪造鼠标。
extends RefCounted

const SCENE := "res://ui/map_editor/map_editor.tscn"
const TMP_NAME := "__test_tmp_preset"


static func run_tables_cover_everything(t: TestCase) -> void:
	t.begin("地图界面 · 名单与配色表对得上")

	for type in MapNodeTypes.ALL:
		t.check(MapNodeStyle.STYLES.has(type), "类型 %s 有长相" % type)
	for type in MapNodeStyle.STYLES:
		t.check(MapNodeTypes.has(type), "配色表里的 %s 是名单上的类型" % type)
	# 155（作者定）：节点用图标；十三种都交了图（res://assets/nodes/<type>.png），缺图的退回写字
	for type in MapNodeTypes.ALL:
		var tex := MapNodeStyle.icon(type)
		t.check(tex != null and tex.get_size() == Vector2(64, 64), "类型 %s 有 64 px 的图标" % type)
	t.is_null(MapNodeStyle.icon(&"__no_such_type"), "没有图的类型返回空（画字）")
	t.eq(MapView.NODE_RADIUS, 21.0, "节点半径 13 → 16（155 待定 2）→ 21（作者 2026-11-22：地图整体放大）")

	# 每个登记过的生成器：给得出默认配置的，生成出来的图得有对应的布局可画
	for id in MapGeneratorRegistry.ids():
		var gen := MapGeneratorRegistry.create(id)
		var cfg := gen.default_config()
		if cfg == null:
			continue
		var g := gen.generate(cfg, 1)
		t.not_null(g, "生成器 %s 用默认配置生成得出来" % id)
		if g != null:
			t.not_null(MapLayout.for_graph(g), "形态 %s 登记了布局" % g.layout_kind)


static func frame_editing(t: TestCase, root: Window) -> void:
	t.begin("地图编辑器 · 生成后手改")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	t.check(ed.generate(), "生成一张")
	var g: MapGraph = ed.graph()
	if g == null:
		ed.queue_free()
		return
	t.check(ed.validation()["blocking"].ok(), "刚生成的图过校验")

	# --- 改类型 ---
	var some: int = g.entry_ids[0]
	ed.set_node_type(some, &"shop")
	t.eq(g.get_node(some).type, &"shop", "类型改得动")
	t.check(ed.has_unsaved_changes(), "改过就是脏的")

	# --- 091：给点指定事件（事件独立存在，节点只存 id） ---
	t.check(not ed.event_ids().is_empty(), "编辑器列出了作者目录里的事件（%d）" % ed.event_ids().size())
	var eid: String = ed.event_ids()[0]
	ed.set_node_event(some, eid)
	t.eq(String(g.get_node(some).content.get("event", "")), eid, "事件 id 写进节点内容")
	ed.select(some)
	ed.set_node_event(some, "")
	t.check(not g.get_node(some).content.has("event"), "清掉 = 按规则抽")

	# --- 连 / 断 ---
	var ids := g.node_ids()
	var a: int = ids[1]
	var b := -1
	for id in ids:
		if id != a and g.edge_between(a, id) == null and g.edge_between(id, a) == null:
			b = id
			break
	var before := g.edges.size()
	t.check(ed.toggle_edge(a, b), "没路 → 连上")
	t.eq(g.edges.size(), before + 1, "多了一条路")
	t.check(not ed.toggle_edge(b, a), "有路 → 断开（不分方向）")
	t.eq(g.edges.size(), before, "路数回到原样")
	ed.portal_mode = true
	t.check(ed.toggle_edge(a, b), "传送模式：连上传送路")
	ed.portal_mode = false
	t.check(ed.toggle_edge(a, b) and g.edge_between(a, b).is_portal(), "普通模式再点：传送路还在")
	ed.portal_mode = true
	t.check(not ed.toggle_edge(a, b), "传送模式再点：断开")
	ed.portal_mode = false
	t.eq(g.edges.size(), before, "路数又回到原样")

	# --- 在空位上加点 ---
	var slots: Array = MapLayout.for_graph(g).free_slots(g, Rect2(0, 0, 800, 800))
	if slots.is_empty():
		t.uncovered("这张图没有空位，跳过加点")
	else:
		var count := g.node_count()
		var new_id: int = ed.add_node_at(slots[0])
		t.eq(g.node_count(), count + 1, "多了一个点")
		t.eq(ed.selected_id(), new_id, "新点自动选中")
		t.eq(g.get_node(new_id).layout, slots[0]["layout"], "布局载荷来自那个空位")
		t.check(not ed.validation()["blocking"].ok(), "新点还没连路 → 校验说它孤立")
		ed.toggle_edge(new_id, a)
		t.check(ed.validation()["blocking"].ok(), "连上之后校验通过")
		ed.delete_node(new_id)
		t.eq(g.node_count(), count, "删掉之后点数回到原样")
		t.eq(ed.selected_id(), -1, "被删的点不再选中")

	# --- 高危区跟着节点字段走 ---
	ed.set_node_zone(a, 7)
	t.check(g.zones.has(7) and (g.zones[7]["node_ids"] as Array).has(a), "改 zone 字段，graph.zones 同步")
	ed.set_node_zone(a, 0)
	t.check(not g.zones.has(7), "改回 0，那片区就没了")

	# --- 把出生点全孤立：通用校验要拦 ---
	for entry in g.entry_ids.duplicate():
		for e in g.edges_of(entry):
			ed.remove_edge(e)
	t.check(not ed.validation()["blocking"].ok(), "出生点没路了 → 拦下")

	ed.queue_free()


static func frame_scale_panel(t: TestCase, root: Window) -> void:
	t.begin("地图编辑器 · 从规模选起")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	ed.use_generator(&"ring")
	var cfg: RingMapConfig = ed.config()
	for p in cfg.scales:
		# 故意要得离谱：换规模时会被夹回这一档的范围
		cfg.entry_count = 99
		cfg.zone_count = 99
		cfg.zone_soft_cap = 99
		ed.choose_scale(p.id, 999)
		t.eq(cfg.ring_count(), p.rings.y, "%s：环数夹到上限" % p.id)
		t.eq(cfg.entry_count, p.entries.y, "%s：出发点夹到上限" % p.id)
		t.eq(cfg.zone_count, p.zones.y, "%s：高危区数量夹到上限" % p.id)
		t.eq(cfg.zone_soft_cap, p.zone_size.y, "%s：高危区规模夹到上限" % p.id)
		t.check(ed.generate(), "%s：按这一档的上限生成得出来" % p.id)
		if ed.graph() != null:
			t.eq(int(ed.graph().layout_meta["ring_count"]), p.rings.y, "%s：图的环数对" % p.id)

		# 换过规模之后，新建的环从模板抄权重：非路线的点照样是混合的，不是只剩战斗
		if ed.graph() != null:
			var on_route := {}
			for route in ed.graph().routes:
				for id in (route["node_ids"] as Array):
					on_route[int(id)] = true
			var kinds := {}
			for id in ed.graph().node_ids():
				var n: MapNode = ed.graph().get_node(id)
				if not on_route.has(id) and n.zone == 0 and not MapNodeTypes.STRUCTURAL.has(n.type):
					kinds[n.type] = true
			var expect := mini(3, cfg.ring_template.type_weights.size())
			t.check(kinds.size() >= expect, "%s：非路线节点有 %d 种类型（至少 %d）—— 换规模之后权重表没丢" % [p.id, kinds.size(), expect])

	# 不支持规模模板的生成器：面板是空的，choose_scale 什么都不做，也不报错
	ed.use_generator(&"grid_script")
	ed.choose_scale(&"small", 4)
	t.check(ed.generate(), "手绘地图照常生成")
	t.eq(ed.graph().layout_kind, MapGridText.LAYOUT_KIND, "而且是手绘的那张")
	t.check(ed.validation()["blocking"].ok(), "手绘地图在编辑器里过校验")

	ed.queue_free()


static func frame_preset_io(t: TestCase, root: Window) -> void:
	t.begin("地图编辑器 · 存成预设再载入")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	t.eq(ed.save_preset("  "), ERR_INVALID_PARAMETER, "空名字存不了")
	t.eq(ed.save_preset("a/b"), ERR_INVALID_PARAMETER, "不能当文件名的也存不了")
	ed.generate()

	var g: MapGraph = ed.graph()
	ed.set_node_type(g.entry_ids[0], &"rest")
	var saved := JSON.stringify(g.to_dict())
	t.eq(ed.save_preset(TMP_NAME), OK, "存得下")
	t.check(not ed.has_unsaved_changes(), "存完就不脏了")
	t.check(MapPreset.list().has(TMP_NAME), "预设列表里看得到")

	ed.generate_with_new_seed()
	t.check(ed.load_preset(TMP_NAME), "载得回")
	t.eq(JSON.stringify(ed.graph().to_dict()), saved, "载回来的就是存进去的那张")

	# 编辑器存出来的，对局就能直接载入
	var src := MapSource.new()
	src.mode = MapSource.Mode.PRESET
	src.preset_path = MapPreset.path_for(TMP_NAME)
	t.not_null(src.resolve(1), "MapSource 载得进编辑器存的预设")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapPreset.path_for(TMP_NAME)))
	ed.queue_free()


static func frame_view_hit_test(t: TestCase, root: Window) -> void:
	t.begin("地图视图 · 点哪儿算哪儿")

	var view := MapView.new()
	view.size = Vector2(800, 800)
	root.add_child(view)
	var g := RingMapGenerator.new().generate(RingMapConfig.sample(4), 2)
	view.graph = g
	view.show_free_slots = true

	var pos := view.positions()
	t.eq(pos.size(), g.node_count(), "每个点都有位置")
	# 位置是画布坐标；画布由布局按固定环距算，可以比控件大 —— 看不全靠拖与缩放
	var inside := true
	for id in pos:
		if not view.canvas_rect().has_point(pos[id]):
			inside = false
	t.check(inside, "全都画在画布之内")
	t.check(view.canvas_rect().size.x > view.size.x, "四环图的画布比 800 宽 —— 环距是固定的，不随视口缩")
	view.fit()
	t.check(view.zoom < 1.0 and view.zoom >= view.ZOOM_MIN, "fit 缩到放得下")
	var corner := view.to_screen(view.canvas_rect().end)
	t.check(corner.x <= view.size.x + 1.0 and corner.y <= view.size.y + 1.0, "fit 之后画布右下角在控件之内")
	t.eq(view.to_canvas(view.to_screen(Vector2(123, 45))), Vector2(123, 45), "画布 ⇄ 屏幕来回一致")

	var hit: Array = []
	view.node_pressed.connect(func(id: int, _b: int, _s: bool): hit.append(id))
	var target: int = g.entry_ids[0]
	view.press(pos[target])
	t.eq(hit, [target], "点在节点上 → 报那个节点")

	var e: MapEdge = g.edges[0]
	var mid: Vector2 = ((pos[e.from_id] as Vector2) + (pos[e.to_id] as Vector2)) / 2.0
	if view.node_at(mid) < 0:
		t.not_null(view.edge_at(mid), "点在路的中点 → 命中一条路")

	view.queue_free()


## 空格子（[param col]，[param row]）
static func _cell(ed: Node, col: int, row: int) -> Dictionary:
	for slot in ed._view.free_slots():
		if slot["layout"] == {"col": col, "row": row}:
			return slot
	return {}


static func frame_board(t: TestCase, root: Window) -> void:
	t.begin("地图制作器 · 从空棋盘画一张：放点顺手连路、拖点换格、互换、撤销重做，存了游戏能载入")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	t.eq(ed.board_size(), ed.BOARD_DEFAULT, "开场是一张空棋盘")
	t.eq(ed.graph().node_count(), 0, "一个点都没有")
	t.check(not ed.has_unsaved_changes(), "没动过不算改动")
	t.eq(ed._view.free_slots().size(), 40, "八列五行，格格能放")

	# 走鼠标那条路：点格子中间偏一点也算
	for step in [[&"spawn", 0], [&"search", 1], [&"battle", 2], [&"extract", 3]]:
		ed.brush = step[0]
		ed._view.press(_cell(ed, step[1], 2)["pos"] + Vector2(40, 30))
	var g: MapGraph = ed.graph()
	t.eq(g.node_count(), 4, "放了四个")
	t.eq(g.edges.size(), 3, "一路点下去就连成一条")
	t.eq(g.entry_ids, [1] as Array[int], "出生点登记成入口")
	t.eq(g.goal_ids, [4] as Array[int], "撤离点登记成终点")
	t.eq(g.get_node(3).tier, 2, "深度默认按列")
	t.check(ed.validation()["blocking"].ok(), "画完就过校验")

	# 拖点：按下、挪、松手
	var view: MapView = ed._view
	view.size = Vector2(1000, 900)
	view.fit()
	var drag := func(from: Vector2, to: Vector2) -> void:
		for part in [[true, from], [null, to], [false, to]]:
			var ev: InputEventMouse
			if part[0] == null:
				ev = InputEventMouseMotion.new()
			else:
				ev = InputEventMouseButton.new()
				ev.button_index = MOUSE_BUTTON_LEFT
				ev.pressed = part[0]
			ev.position = view.to_screen(part[1])
			view._gui_input(ev)
	drag.call(view.positions()[3], _cell(ed, 5, 4)["pos"])
	t.eq(g.get_node(3).layout, {"col": 5, "row": 4}, "拖到空格：换了格子")
	t.eq(g.get_node(3).tier, 5, "深度跟着列走")
	t.eq(g.edges.size(), 3, "路跟着走，没断")
	drag.call(view.positions()[3], view.positions()[2])
	t.eq([g.get_node(3).layout["col"], g.get_node(2).layout["col"]], [1, 5], "拖到别的点上：互换")
	var pan := view.pan
	drag.call(Vector2.ZERO, Vector2(300, 0))
	t.eq(g.get_node(1).layout, {"col": 0, "row": 2}, "拖空白处不动点")
	t.check(view.pan != pan or view.zoom < 1.0, "挪的是视角")
	ed.set_node_tier(3, 9)
	ed.move_node(3, _cell(ed, 7, 0))
	t.eq(g.get_node(3).tier, 9, "手改过的深度，挪点不改它")

	# 撤销、重做
	t.check(ed.undo() and ed.undo() and ed.undo(), "撤三步")
	t.eq(ed.graph().get_node(3).layout, {"col": 5, "row": 4}, "回到互换之前")
	t.check(ed.redo(), "重做一步")
	t.eq(int(ed.graph().get_node(3).layout["col"]), 1, "又互换了")
	ed.set_node_danger(3, 1)
	t.check(not ed.redo(), "改过之后没有可重做的")

	# 路的方向
	var e: MapEdge = ed.graph().edges[0]
	var seen: Array = []
	for i in 3:
		ed.cycle_edge(e)
		seen.append([e.directed, e.from_id])
	t.eq(seen, [[true, 1], [true, 2], [false, 1]], "点路：单向 → 反过来 → 双向")

	# 棋盘大小、整张挪
	var used: Vector2i = ed._used_cells()
	t.check(used.x > 2 and used.y > 1, "点占着的比要的大")
	ed.resize_board(Vector2i(2, 1))
	t.eq(ed.board_size(), used, "裁不掉摆着点的格子")
	t.check(not ed.shift_all(Vector2i.LEFT), "贴着左边就挪不动")
	t.check(ed.shift_all(Vector2i.UP), "往上挪一行")

	t.eq(ed.save_preset(TMP_NAME), OK, "存得下")
	var src := MapSource.new()
	src.mode = MapSource.Mode.PRESET
	src.preset_path = MapPreset.path_for(TMP_NAME)
	var got := src.resolve(1)
	t.not_null(got, "游戏载得进")
	if got != null:
		t.check(not got.layout_meta.has("board"), "棋盘大小不带进游戏")
	var before := FileAccess.get_file_as_string(MapPreset.path_for(TMP_NAME))
	t.check(ed.load_preset(TMP_NAME), "载回来")
	t.check(not ed.undo(), "载入另一张图，从头记")
	ed.save_preset(TMP_NAME)
	t.eq(FileAccess.get_file_as_string(MapPreset.path_for(TMP_NAME)), before, "载入再存，一个字节不变")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapPreset.path_for(TMP_NAME)))
	ed.queue_free()


static func frame_tutorial_maps(t: TestCase, root: Window) -> void:
	t.begin("地图制作器 · 教程的固定地图打得开、放得进新点，存回去内容一样")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	for name_ in MapPreset.list():
		var raw := MapPreset.load_graph(MapPreset.path_for(name_))
		if raw.layout_kind != &"line":
			continue
		t.check(ed.load_preset(name_), "%s 打得开" % name_)
		t.check(not ed._view.free_slots().is_empty(), "%s 有空格放新点" % name_)
		var back := MapPreset.without_board(ed.graph())
		var layout := LineMapLayout.new()
		var rect := Rect2(Vector2.ZERO, layout.canvas_size(raw))
		t.eq(layout.canvas_size(back), rect.size, "%s 画布一样大" % name_)
		t.eq(layout.positions(back, rect), layout.positions(raw, rect), "%s 每个点还在原处" % name_)
		var same := true
		for id in raw.node_ids():
			same = same and raw.get_node(id).content == back.get_node(id).content and raw.get_node(id).tier == back.get_node(id).tier
		t.check(same, "%s 每个点的内容和深度没变" % name_)
	ed.queue_free()


static func frame_content(t: TestCase, root: Window) -> void:
	t.begin("地图制作器 · 点里的内容：点名敌人、写明搜出什么、整段改写；真开一局照着来")

	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	for step in [[&"spawn", 0], [&"battle", 1], [&"search", 2], [&"battle", 3], [&"extract", 4]]:
		ed.brush = step[0]
		ed._on_slot_pressed(_cell(ed, step[1], 2))
	t.check(ed.enemies().size() > 10, "列得出敌人")
	ed.set_node_enemy(2, "raider")
	t.eq(ed.set_node_finds(3, "没有这种东西"), "没有这种东西", "认不出的道具说出来")
	t.check(not ed.graph().get_node(3).content.has("search_finds"), "而且不写进去")
	var name_ := Names.of(ed.items().get_def(&"shortsword"))
	t.eq(ed.set_node_finds(3, "%s，knife / salve" % name_), "", "名字和 id 都认")
	t.eq(ed.graph().get_node(3).content["search_finds"], [["shortsword", "knife"], ["salve"]], "一次一段")
	ed.set_node_quiet(3, true)
	ed.select(3)
	t.check(ed.set_node_content(4, "[1]") != "", "不是对象就不写")
	t.eq(ed.set_node_content(4, '{"enemy": "raider", "strength": 0, "board": [4, 3], "items": [{"id": "bag_small"}, {"id": "knife"}]}'), "", "整段写死")
	ed.select(4)
	t.check(ed._write_playtest("free_mode"), "写得出试玩用的图")
	t.eq(MapPlaytest.take(), "free_mode", "条子写着借哪一章")
	t.eq(MapPlaytest.take(), "", "拿过就没了")
	MapPlaytest.playing = false

	var c := TestSupport.load_content("free_mode")
	var s := RunState.start(c.chapter.on_fixed_map(MapPlaytest.MAP_PATH), 5, c.items, c.enemies, c.sets)
	t.not_null(s, "开得了局")
	if s != null:
		t.eq(s.map.node_count(), 5, "就是画的那张")
		var foe := s.map.get_node(2).content
		t.eq(String(foe["enemy"]), "raider", "点名的敌人没被敌池换掉")
		t.check(not (foe["items"] as Array).is_empty(), "配装照章节规矩造好了")
		t.eq((s.map.get_node(4).content["items"] as Array).map(func(r: Dictionary) -> String: return String(r["id"])), ["bag_small", "knife"], "写死的配装原样用")
		s.pick_spawn(1)
		s.events._open_search(s.map.get_node(3))
		var session := s.events.current_search
		session.search()
		var ids: Array = session.last_new.map(func(i: ItemInstance) -> String: return String(i.def.id))
		ids.sort()
		t.eq(ids, ["knife", "shortsword"], "第一次搜出写明的两件")
		s.dispose()

	# 从试玩回来：接着改
	ed.queue_free()
	var again = load(SCENE).instantiate()
	root.add_child(again)
	t.eq(again.graph().node_count(), 5, "试玩回来图还在")
	t.check(again.has_unsaved_changes(), "没存过的还算没存")
	t.check(MapPlaytest.draft.is_empty(), "草稿只用一次")
	again.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(MapPlaytest.MAP_PATH))


static func frame_pin_chapter(t: TestCase, root: Window) -> void:
	t.begin("地图制作器 · 章节固定用一张图，再改回随机：生成参数一直留着")
	var id := "__test_tmp_chapter"
	var path := ContentPaths.authoring_file("chapters", id)
	var raw: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ContentPaths.authoring_file("chapters", "free_mode")))
	raw["id"] = id
	ContentExporter.save(raw, path)
	var ed = load(SCENE).instantiate()
	root.add_child(ed)
	var was: Dictionary = ContentExporter.dump(ed._read_chapter(id))["map_source"]
	t.check(ed.pin_chapter(id, "__no_such_map") != OK, "没有这张图就不改")
	t.eq(ed.pin_chapter(id, "slice_ruins"), OK, "固定")
	var ch := ResourceLoader.load(ContentPaths.asset_file("chapters", id), "", ResourceLoader.CACHE_MODE_IGNORE) as ChapterDef
	t.eq(ch.map_source.resolve(1).node_count(), ch.map_source.resolve(2).node_count(), "游戏资产也跟着换：每局同一张")
	t.eq(ch.map_source.mode, MapSource.Mode.PRESET, "资产是固定图")
	t.check(ed.load_chapter(id), "打开它的图")
	t.eq(ed.graph().node_count(), ch.map_source.resolve(1).node_count(), "打开的就是那张")
	t.eq(ed.pin_chapter(id, ""), OK, "改回随机")
	var now: Dictionary = ContentExporter.dump(ed._read_chapter(id))["map_source"]
	now.erase("preset_path")
	t.eq(now, was, "和原来一样随机")
	ed.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(ContentPaths.asset_file("chapters", id)))

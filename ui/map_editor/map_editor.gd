## 地图制作器：**在棋盘上手动摆点连路**（476），或先按参数随机生成再改，最后存成固定地图（架构文档 5.3.1）。
##
## [b]它不认识任何具体的生成器。[/b] 左边的参数表单是把生成器给的默认配置反射出来的
## （[PropertyForm]），中间的画法问 [MapLayout]。于是新增一种地图形态 ——
## 注册表登记一行生成器、一行布局 —— 这个文件一行都不用改。
##
## 一切改图的动作都是公开方法（[method toggle_edge]、[method add_node_at]……），
## 鼠标只是调它们；测试也直接调它们，不必伪造输入事件。
extends Control

## 两边的栏窄一点，中间的图多一点 —— 作者说图看着挤
const SIDE_WIDTH := 300
const INFO_WIDTH := 270

var _font: Font
var _graph: MapGraph = null
var _gen_id: StringName = &""
var _gen: MapGenerator = null
var _cfg: Resource = null
var _dirty: bool = false
var _selected: int = -1
## 091：作者目录里的事件 id（懒加载）
var _event_ids: Array[String] = []
## 476：敌人 / 道具目录（懒加载）
var _enemies: Array[EnemyDef] = []
var _items: ItemDatabase = null
## 新放的点是什么类型
var brush: StringName = &"battle"
## 放新点时顺手从选中的点连一条路过去：一路点下去就是一条路线
var auto_link: bool = true
## 存 / 载哪个目录：游戏用的，或只给测试用的
var preset_dir: String = MapPreset.DIR
## 撤销 / 重做：整张图的快照；_last = 现在这张
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _last: Dictionary = {}
## 这次打开以来写过的文件（【保存并同步】推的就是它们）
var _written: Array[String] = []
var _close_armed := false
const UNDO_LIMIT := 200
const BOARD_DEFAULT := Vector2i(8, 5)
const BOARD_MAX := 30
## 传送模式（8-1）：Shift+左键连的边是传送点，花 portal_cost 行动点
var portal_mode: bool = false
var portal_cost: int = 1

var _view: MapView
var _gen_pick: OptionButton
var _seed_box: SpinBox
var _status: Label
var _form_host: VBoxContainer
var _scale_host: VBoxContainer
var _name_edit: LineEdit
var _preset_pick: OptionButton
var _chapter_pick: OptionButton
var _props: VBoxContainer
var _report: RichTextLabel
var _dir_pick: OptionButton
var _cols: SpinBox
var _rows: SpinBox
var _brush_group := ButtonGroup.new()
var _undo_btn: Button
var _redo_btn: Button


func _ready() -> void:
	_font = UiPalette.cjk_font()
	_build()
	var first := MapGeneratorRegistry.default_id()
	if first != &"":
		_pick_generator(first)
		use_generator(first)
	MapPlaytest.playing = false
	if MapPlaytest.draft.is_empty():
		new_board(BOARD_DEFAULT)
		_dirty = false
		_say("点格子放点，拖点换格子", false)
	else:
		_resume_draft()
	_view.resized.connect(_view.fit)     # 进场时视图还没有尺寸，排好版再缩放一次；窗口变大也跟着看全图
	StandaloneEditor.setup(self, "地图制作器")     # 双击「地图编辑器.bat」直接打开时


## 截图工具的钩子（tools/capture_scene.gd）：环境变量 DEMO_GENERATOR = 注册表里的生成器 id（hourglass / tower……），
## DEMO_SEED = 种子。没设就是开场那张
func demo_fill() -> void:
	var want := StringName(OS.get_environment("DEMO_GENERATOR"))
	if want == &"" or not MapGeneratorRegistry.has(want):
		return
	_pick_generator(want)
	use_generator(want)
	# DEMO_CONFIG = "one_way=true;base_width=9"：截图前改几个配置字段
	for pair in OS.get_environment("DEMO_CONFIG").split(";", false):
		var kv := (pair as String).split("=")
		if kv.size() == 2 and _cfg != null:
			_cfg.set(kv[0].strip_edges(), str_to_var(kv[1].strip_edges()))
	_rebuild_form()
	var seed_text := OS.get_environment("DEMO_SEED")
	if seed_text.is_valid_int():
		_seed_box.value = int(seed_text)
	generate()
	_view.fit()


func has_unsaved_changes() -> bool:
	return _dirty


func graph() -> MapGraph:
	return _graph


func selected_id() -> int:
	return _selected


#region 生成
## 「生成器」下拉停到这一个（只换下拉里选中的那一项）
func _pick_generator(id: StringName) -> void:
	for i in _gen_pick.item_count:
		if _gen_pick.get_item_text(i) == String(id):
			_gen_pick.select(i)


func use_generator(id: StringName) -> void:
	_gen_id = id
	_gen = MapGeneratorRegistry.create(id)
	_cfg = _gen.default_config() if _gen != null else null
	_rebuild_form()
	_rebuild_scale_panel()


func _rebuild_form() -> void:
	UiTheme.clear_children(_form_host)
	if _cfg != null:
		_form_host.add_child(PropertyForm.create(_cfg, _font))


## 换规模 / 环数，并把出发点、高危区数量与规模夹进新规模允许的范围。
## 配置支持规模模板（有 apply_scale）才有用；不支持的生成器这里什么都不做。
func choose_scale(id: StringName, ring_count: int) -> void:
	if _cfg == null or not (_cfg is RingMapConfig):     # 281：沙漏也有规模，但这块面板按环形的规模模板画
		return
	_cfg.call("apply_scale", id, ring_count)
	_rebuild_form()
	_rebuild_scale_panel()


## 「从规模选起」的那几个旋钮。上限来自规模模板（[MapScaleProfile]），不是写在这里的。
func _rebuild_scale_panel() -> void:
	UiTheme.clear_children(_scale_host)
	if _cfg == null or not (_cfg is RingMapConfig):     # 281：沙漏也有规模，但这块面板按环形的规模模板画
		return
	var profiles: Array = _cfg.get("scales")
	var current: MapScaleProfile = _cfg.call("scale")
	_scale_host.add_child(UiTheme.make_label("规模", 14, UiPalette.FG))
	var pick := OptionButton.new()
	_style(pick)
	for i in profiles.size():
		var p: MapScaleProfile = profiles[i]
		pick.add_item(p.display_name)
		if current != null and p.id == current.id:
			pick.select(i)
	if current == null:
		pick.select(-1)
	pick.item_selected.connect(func(i: int):
		var p: MapScaleProfile = profiles[i]
		choose_scale(p.id, p.rings.x))
	_scale_host.add_child(_pair("地图规模", pick))
	if current == null:
		_scale_host.add_child(UiTheme.make_label("当前环数不属于任何规模：不设上限，也没有高危区", 12, UiPalette.DIM))
		return
	if current.placeholder:
		_scale_host.add_child(UiTheme.make_label("这一档的数值还没定，只是占位", 12, UiPalette.STAMINA))

	_scale_host.add_child(_pair("环数 %d～%d" % [current.rings.x, current.rings.y],
		_spin(int(_cfg.call("ring_count")), current.rings.x, current.rings.y,
			func(v: int): choose_scale(current.id, v))))
	_scale_host.add_child(_pair("出发点 %d～%d" % [current.entries.x, current.entries.y],
		_spin(int(_cfg.call("effective_entry_count")), current.entries.x, current.entries.y,
			func(v: int): _cfg.set("entry_count", v))))
	# -1 = 交给生成器在范围里随机
	_scale_host.add_child(_pair("高危区 %d～%d" % [current.zones.x, current.zones.y],
		_spin(int(_cfg.get("zone_count")), -1, current.zones.y,
			func(v: int): _cfg.set("zone_count", v))))
	_scale_host.add_child(_pair("高危区规模 %d～%d" % [current.zone_size.x, current.zone_size.y],
		_spin(int(_cfg.get("zone_soft_cap")), -1, current.zone_size.y,
			func(v: int): _cfg.set("zone_soft_cap", v))))
	_scale_host.add_child(UiTheme.make_label("后两项填 -1 = 在范围里随机 / 用上限", 11, UiPalette.DIM))


func config() -> Resource:
	return _cfg


## 按当前参数与种子生成一张。失败时旧图原样留着，状态栏说明哪条规则在咬。
func generate() -> bool:
	if _gen == null:
		return false
	var made := _gen.generate(_cfg, int(_seed_box.value))
	if made == null:
		_say("生成失败（试了 %d 次）：%s" % [_gen.attempts_used, str(_gen.failure_tally)], true)
		return false
	_say("种子 %d，第 %d 次尝试生成成功；%d 个点、%d 条路"
		% [int(_seed_box.value), _gen.attempts_used, made.node_count(), made.edges.size()], false)
	_set_graph(made)
	_dirty = true
	return true


func generate_with_new_seed() -> bool:
	_seed_box.value = randi() % 1000000
	return generate()


## [param keep_history]：生成、新建都能撤销；载入另一张图从头记
func _set_graph(g: MapGraph, keep_history: bool = true) -> void:
	if keep_history and _graph != null:
		_remember()
	elif not keep_history:
		_undo.clear()
		_redo.clear()
	_graph = g
	_last = g.to_dict()
	_view.graph = g
	select(-1)
	_sync_board_boxes()
	_revalidate()
	_sync_history_buttons()
#endregion


#region 476：棋盘
## 新建一张空棋盘（[param size_] = 列 × 行）
func new_board(size_: Vector2i) -> void:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	g.layout_meta = {"board": [clampi(size_.x, 1, BOARD_MAX), clampi(size_.y, 1, BOARD_MAX)]}
	_set_graph(g)
	_dirty = true


## 这张图是不是摆在棋盘上的（教程那种）；随机生成的环形、沙漏、塔有自己的格子，不改大小
func on_board() -> bool:
	return _graph != null and _graph.layout_kind == &"line"


func board_size() -> Vector2i:
	return LineMapLayout.board_of(_graph) if on_board() else Vector2i.ZERO


## 改棋盘大小。右边、下边加减；摆着点的格子裁不掉
func resize_board(size_: Vector2i) -> void:
	if not on_board():
		return
	var need := _used_cells()
	var now := Vector2i(clampi(size_.x, maxi(1, need.x), BOARD_MAX), clampi(size_.y, maxi(1, need.y), BOARD_MAX))
	if now != board_size():
		_graph.layout_meta["board"] = [now.x, now.y]
		_touch()
		_view.fit()
	_sync_board_boxes()


## 点占到第几列、第几行（从 1 数）
func _used_cells() -> Vector2i:
	var out := Vector2i.ZERO
	for id in _graph.node_ids():
		var at := _graph.get_node(id).layout
		out = Vector2i(maxi(out.x, int(at.get("col", 0)) + 1), maxi(out.y, int(at.get("row", 0)) + 1))
	return out


## 整张图一起挪一格；会挪出棋盘就不动
func shift_all(by: Vector2i) -> bool:
	if not on_board() or _graph.nodes.is_empty():
		return false
	var room := Rect2i(Vector2i.ZERO, board_size())
	for id in _graph.node_ids():
		var at := _graph.get_node(id).layout
		if not room.has_point(Vector2i(int(at.get("col", 0)), int(at.get("row", 0))) + by):
			return false
	for id in _graph.node_ids():
		var n := _graph.get_node(id)
		_place(n, {"col": int(n.layout.get("col", 0)) + by.x, "row": int(n.layout.get("row", 0)) + by.y})
	_touch()
	return true


## 载入的棋盘图：写明每个点在哪格，四周留出能放新点的空格
func _open_board(g: MapGraph) -> void:
	if g.layout_kind != &"line":
		return
	var next := 0
	for id in g.node_ids():
		var at := g.get_node(id).layout
		at["col"] = int(at.get("col", next))
		at["row"] = int(at.get("row", 0))
		next = int(at["col"]) + 1
	g.layout_meta["board"] = [BOARD_DEFAULT.x, BOARD_DEFAULT.y]
	for id in g.node_ids():
		var at := g.get_node(id).layout
		var board: Array = g.layout_meta["board"]
		g.layout_meta["board"] = [maxi(int(board[0]), int(at["col"]) + 3), maxi(int(board[1]), int(at["row"]) + 2)]


## 把点放到 [param place]。档位 / 侵蚀还是原来那格的默认值才跟着换 —— 手改过的不动
func _place(n: MapNode, place: Dictionary, slot: Dictionary = {}) -> void:
	var layout := MapLayout.for_graph(_graph)
	var was := layout.default_ranks(n.layout) if layout != null else {}
	var now := slot if not slot.is_empty() else (layout.default_ranks(place) if layout != null else {})
	if was.is_empty() or n.tier == int(was["tier"]):
		n.tier = int(now.get("tier", n.tier))
	if was.is_empty() or n.erosion_band == int(was["erosion_band"]):
		n.erosion_band = int(now.get("erosion_band", n.erosion_band))
	n.layout = place.merged(n.layout)


## 把点挪到一个空位上；路跟着走
func move_node(id: int, slot: Dictionary) -> bool:
	var n := _node(id)
	if n == null or slot.is_empty():
		return false
	_place(n, slot["layout"], slot)
	_rekind_edges(id)
	_touch()
	return true


## 两个点换位置
func swap_nodes(a: int, b: int) -> bool:
	var na := _node(a)
	var nb := _node(b)
	if na == null or nb == null or a == b:
		return false
	var at_a := {"layout": na.layout.duplicate(true), "tier": na.tier, "erosion_band": na.erosion_band}
	var at_b := {"layout": nb.layout.duplicate(true), "tier": nb.tier, "erosion_band": nb.erosion_band}
	if on_board():     # 棋盘上档位默认按列，手改过的跟着点走
		_place(na, at_b["layout"])
		_place(nb, at_a["layout"])
	else:
		_place(na, at_b["layout"], at_b)
		_place(nb, at_a["layout"], at_a)
	_rekind_edges(a)
	_rekind_edges(b)
	_touch()
	return true


## 点挪过之后，挨着它的路该怎么画重新问布局
func _rekind_edges(id: int) -> void:
	var layout := MapLayout.for_graph(_graph)
	if layout == null:
		return
	for e in _graph.edges_of(id):
		if not e.is_portal():
			e.kind = layout.edge_kind(_graph, e.from_id, e.to_id)


## 拖着的点松手
func _on_node_dropped(id: int, at: Vector2) -> void:
	var other := _view.node_at(at)
	if other == id:
		return
	if other >= 0:
		swap_nodes(id, other)
	elif not move_node(id, _view.drop_slot(at)):
		_say("那里没有格子", true)
		return
	select(id)


## 点了一个空格：放一个新点，顺手和选中的点连上
func _on_slot_pressed(slot: Dictionary) -> void:
	var from := _selected
	var id := add_node_at(slot, brush, from if auto_link else -1)
	if id >= 0:
		select(id)
#endregion


#region 476：撤销 / 重做
func _remember() -> void:
	_undo.append(_last)
	if _undo.size() > UNDO_LIMIT:
		_undo.pop_front()
	_redo.clear()


func undo() -> bool:
	return _step_history(_undo, _redo)


func redo() -> bool:
	return _step_history(_redo, _undo)


func _step_history(from: Array[Dictionary], to: Array[Dictionary]) -> bool:
	if from.is_empty():
		return false
	to.append(_last)
	_last = from.pop_back()
	_graph = MapGraph.from_dict(_last)
	var zoom := _view.zoom
	var pan := _view.pan
	_view.graph = _graph
	_view.zoom = zoom     # 换图会重新摆视角：撤销时视角别动
	_view.pan = pan
	_dirty = true
	select(_selected)
	_sync_board_boxes()
	_revalidate()
	_sync_history_buttons()
	return true


func _sync_history_buttons() -> void:
	if _undo_btn != null:
		_undo_btn.disabled = _undo.is_empty()
		_redo_btn.disabled = _redo.is_empty()


func _sync_board_boxes() -> void:
	if _cols == null or not on_board():
		return
	var b := board_size()
	_cols.set_value_no_signal(b.x)
	_rows.set_value_no_signal(b.y)
#endregion


#region 改图
func select(id: int) -> void:
	_selected = id if _graph != null and _graph.has_node(id) else -1
	_view.selected_id = _selected
	_rebuild_props()


func set_node_type(id: int, type: StringName) -> void:
	var n := _node(id)
	if n != null and n.type != type:
		_apply_type(n, type)
		_touch()


## 出生点是入口，撤离点和核心是终点：改类型时一起登记；要例外就用下面的勾选框改
func _apply_type(n: MapNode, type: StringName) -> void:
	n.type = type
	_register(_graph.entry_ids, n.id, type == &"spawn")
	_register(_graph.goal_ids, n.id, type == &"extract" or type == &"core")


func _register(ids: Array[int], id: int, on: bool) -> void:
	if on and not ids.has(id):
		ids.append(id)
		ids.sort()
	elif not on:
		ids.erase(id)


## 476：点名这里的敌人。配装照这一章的规矩造；换人时把写死的旧配装一起去掉。空 = 按敌池抽
func set_node_enemy(id: int, enemy_id: String) -> void:
	var n := _node(id)
	if n == null or String(n.content.get("enemy", "")) == enemy_id:
		return
	for key in ["enemy", "items", "board", "strength", "base_stats", "guaranteed_drops"]:
		n.content.erase(key)
	if enemy_id != "":
		n.content["enemy"] = enemy_id
	_touch()


## 全部敌人，按名字排（下拉框用）
func enemies() -> Array[EnemyDef]:
	if _enemies.is_empty():
		for res in ContentPaths.load_resources(EnemyDatabase.ENEMY_DIR):
			if res is EnemyDef:
				_enemies.append(res)
		_enemies.sort_custom(func(a: EnemyDef, b: EnemyDef) -> bool: return Names.of(a) < Names.of(b))
	return _enemies


## 道具目录
func items() -> ItemDatabase:
	if _items == null:
		_items = ItemDatabase.new()
		_items.load_dir()
	return _items


## 476：写明每次搜出什么。[param text] 一次一段用「/」隔开，一段里几件用顿号隔开，名字或 id 都行；空 = 照规则随机。
## 认不出的道具就不改，返回是哪几个；成功返回空串
func set_node_finds(id: int, text: String) -> String:
	var n := _node(id)
	if n == null:
		return ""
	var finds: Array = []
	var unknown: Array[String] = []
	for part in text.split("/"):
		var one: Array = []
		for raw in part.replace("，", ",").replace("、", ",").split(",", false):
			var word := (raw as String).strip_edges()
			if word == "":
				continue
			var found := _item_id(word)
			if found == "":
				unknown.append(word)
			else:
				one.append(found)
		finds.append(one)
	if not unknown.is_empty():
		return "、".join(unknown)
	if finds.all(func(one: Array) -> bool: return one.is_empty()):
		n.content.erase("search_finds")
		n.content.erase("search_max")
	else:
		n.content["search_finds"] = finds
		n.content["search_max"] = finds.size()
	_touch()
	return ""


func finds_text(n: MapNode) -> String:
	var parts: Array[String] = []
	for one in n.content.get("search_finds", []):
		var words: Array[String] = []
		for raw in one:
			var def := items().get_def(StringName(String(raw)))
			var shown := Names.of(def) if def != null else String(raw)
			words.append(shown if _item_id(shown) == String(raw) else String(raw))     # 重名的写 id
		parts.append("，".join(words))
	return " / ".join(parts)


func _item_id(word: String) -> String:
	if items().get_def(StringName(word)) != null:
		return word
	for id in items().all_ids():
		if Names.of(items().get_def(id)) == word:
			return String(id)
	return ""


## 476：搜这里会不会惊动人。不遇敌 = 遭遇概率写成 0
func set_node_quiet(id: int, quiet: bool) -> void:
	var n := _node(id)
	if n == null:
		return
	if quiet:
		n.content["search_curve"] = [0.0]
	else:
		n.content.erase("search_curve")
	_touch()


## 476：节点内容整段改写（教程点用到的全部写法都能写）。不是 JSON 对象就不改，返回原因
func set_node_content(id: int, text: String) -> String:
	var n := _node(id)
	if n == null:
		return ""
	var parsed: Variant = JSON.parse_string(text) if text.strip_edges() != "" else {}
	if not (parsed is Dictionary):
		return "不是一个 JSON 对象"
	n.content = MapGraph.normalize(parsed)
	_touch()
	return ""


func set_node_tier(id: int, tier: int) -> void:
	var n := _node(id)
	if n != null:
		n.tier = maxi(0, tier)
		_touch()


func set_node_band(id: int, band: int) -> void:
	var n := _node(id)
	if n != null:
		n.erosion_band = maxi(0, band)
		_touch()


## 476：一条路 双向 → 单向（编号小的往大的走）→ 反过来单向 → 双向。传送点不变
func cycle_edge(edge: MapEdge) -> void:
	if edge == null or edge.is_portal() or not _graph.edges.has(edge):
		return
	var lo := mini(edge.from_id, edge.to_id)
	var hi := maxi(edge.from_id, edge.to_id)
	var forward := not edge.directed
	edge.directed = forward or edge.from_id == lo
	edge.from_id = lo if forward or not edge.directed else hi
	edge.to_id = hi if edge.from_id == lo else lo
	_graph.version += 1
	_touch()


## 091（作者定：事件独立存在、节点只存 id）：给这个点指定事件；空 = 不指定、生成 / 揭开时按节点规则抽
func set_node_event(id: int, event_id: String) -> void:
	_set_content(id, "event", event_id.strip_edges())


## 作者目录里的事件 id（下拉框用）
func event_ids() -> Array[String]:
	if _event_ids.is_empty():
		_event_ids = ContentPaths.ids_in(ContentPaths.AUTHORING_EVENTS)
	return _event_ids


## 127：搜索点的档：""（跟高危区：危险等级 ≥ 1 就是进阶）/ "advanced" / "normal"
const SEARCH_TIERS := ["", "advanced", "normal"]
const SEARCH_TIER_LABELS := ["跟高危区", "进阶", "常规"]


func set_node_search_tier(id: int, tier: String) -> void:
	_set_content(id, "search_tier", tier)


## 节点内容里的一项（事件、搜索点的档）：空 = 不指定，去掉这一项；和原来一样就不动
func _set_content(id: int, key: String, value: String) -> void:
	var n := _node(id)
	if n == null or String(n.content.get(key, "")) == value:
		return
	if value == "":
		n.content.erase(key)
	else:
		n.content[key] = value
	_touch()


func set_node_danger(id: int, danger: int) -> void:
	var n := _node(id)
	if n != null:
		n.danger = clampi(danger, 0, 2)
		_touch()


## 改所属的高危区。`graph.zones` 是从节点上的 zone 字段重建的，两处不会对不上。
func set_node_zone(id: int, zone: int) -> void:
	var n := _node(id)
	if n != null:
		n.zone = maxi(0, zone)
		_sync_zones()
		_touch()


func toggle_entry(id: int) -> void:
	if _node(id) == null:
		return
	if _graph.entry_ids.has(id):
		_graph.entry_ids.erase(id)
		if _node(id).type == &"spawn":
			_node(id).type = &"battle"
	else:
		_graph.entry_ids.append(id)
		_graph.entry_ids.sort()
		_node(id).type = &"spawn"       # 出生点是一种节点，不只是一个标记
	_touch()


func toggle_goal(id: int) -> void:
	if _node(id) == null:
		return
	if _graph.goal_ids.has(id):
		_graph.goal_ids.erase(id)
	else:
		_graph.goal_ids.append(id)
		_graph.goal_ids.sort()
	_touch()


## 两点之间有路就断开，没有就连上。返回操作之后是否相连。
func toggle_edge(a: int, b: int) -> bool:
	if _node(a) == null or _node(b) == null or a == b:
		return false
	var e := _graph.edge_between(a, b)
	if e == null:
		e = _graph.edge_between(b, a)
	if e != null:
		_graph.remove_edge(e)
	elif portal_mode:
		_graph.connect_nodes(a, b, MapEdge.PORTAL, maxi(0, portal_cost))
	else:
		var layout := MapLayout.for_graph(_graph)
		_graph.connect_nodes(a, b, layout.edge_kind(_graph, a, b) if layout != null else &"")
	_sync_zones()
	_touch()
	return e == null


func remove_edge(edge: MapEdge) -> void:
	if _graph == null or edge == null:
		return
	_graph.remove_edge(edge)
	_sync_zones()
	_touch()


## 在布局给出的一个空位上加点。返回新点的 id。
## [param link_from] ≥ 0：同时从那个点连一条路过来（和放点算一步，一次撤销）
func add_node_at(slot: Dictionary, type: StringName = &"battle", link_from: int = -1) -> int:
	if _graph == null or slot.is_empty():
		return -1
	var n := MapNode.new()
	n.id = _graph.next_free_id()
	n.tier = int(slot.get("tier", 0))
	n.erosion_band = int(slot.get("erosion_band", 0))
	n.content_seed = hash("manual:%d" % n.id)
	n.layout = (slot.get("layout", {}) as Dictionary).duplicate(true)
	_graph.add_node(n)
	_apply_type(n, type)
	if _node(link_from) != null:
		var layout := MapLayout.for_graph(_graph)
		_graph.connect_nodes(link_from, n.id, layout.edge_kind(_graph, link_from, n.id) if layout != null else &"")
	_touch()
	select(n.id)
	return n.id


func delete_node(id: int) -> void:
	if _graph == null or not _graph.remove_node(id):
		return
	if _selected == id:
		select(-1)
	_sync_zones()
	_touch()


## 路线是生成器留下的标注。手改之后它多半对不上了 —— 要么修图让它重新走通，要么清掉。
func clear_routes() -> void:
	if _graph != null:
		_graph.routes = [] as Array[Dictionary]
		_touch()


func _node(id: int) -> MapNode:
	return _graph.get_node(id) if _graph != null else null


## 从节点的 zone 字段重建 graph.zones；出入口 = 区内有对外边的那些点。
func _sync_zones() -> void:
	var members := {}
	for id in _graph.node_ids():
		var z := _graph.get_node(id).zone
		if z != 0:
			(members.get_or_add(z, [] as Array[int]) as Array[int]).append(id)
	var zones := {}
	for z in members:
		zones[z] = {"node_ids": members[z], "gate_ids": ZoneRules.gate_ids(_graph, members[z])}
	_graph.zones = zones


func _touch() -> void:
	var now := _graph.to_dict()
	if now != _last:
		_remember()
		_last = now
		_dirty = true
		_sync_history_buttons()
	_view.queue_redraw()
	_rebuild_props()
	_revalidate()
#endregion


#region 校验
## 两档：**通用规矩**不过就不能当预设用（[MapSource] 载入时会拒）；
## **形态自己的规矩**只是提醒 —— 那是给生成器的约束，手绘的图有权不守。
func validation() -> Dictionary:
	var blocking := MapValidation.new()
	MapGenerator.validate_common(_graph, blocking)
	var advisory: Array[Dictionary] = []
	var checker := MapGeneratorRegistry.create(_graph.layout_kind) \
		if _graph != null and MapGeneratorRegistry.has(_graph.layout_kind) else null
	if checker != null:
		var full := MapValidation.new()
		checker.validate(_graph, full)
		var known := {}
		for f in blocking.failures:
			known["%s|%s" % [f["rule"], f["message"]]] = true
		for f in full.failures:
			if not known.has("%s|%s" % [f["rule"], f["message"]]):
				advisory.append(f)
	return {"blocking": blocking, "advisory": advisory}


func _revalidate() -> void:
	if _report == null:
		return
	_report.clear()
	if _graph == null:
		return
	var result := validation()
	var blocking: MapValidation = result["blocking"]
	var advisory: Array = result["advisory"]
	if blocking.ok() and advisory.is_empty():
		_report.push_color(UiPalette.GOOD)
		_report.add_text("✓ 全部校验通过")
		_report.pop()
		return
	for f in blocking.failures:
		_report.push_color(UiPalette.HP)
		_report.add_text("✗ [%s] %s\n" % [f["rule"], f["message"]])
		_report.pop()
	if not blocking.ok():
		_report.add_text("↑ 这些不修，这张图不能当预设用\n\n")
	for f in advisory:
		_report.push_color(UiPalette.STAMINA)
		_report.add_text("! [%s] %s\n" % [f["rule"], f["message"]])
		_report.pop()
	if not advisory.is_empty():
		_report.add_text("↑ 这些是生成器的规矩，手绘的图可以不守")
#endregion


#region 预设
func save_preset(preset_name: String) -> Error:
	var clean := preset_name.strip_edges()
	if _graph == null or clean == "" or not clean.is_valid_filename():
		_say("存不了：名字是空的，或者不能当文件名", true)
		return ERR_INVALID_PARAMETER
	var path := MapPreset.path_for(clean, preset_dir)
	var err := MapPreset.save(MapPreset.without_board(_graph), path)
	if err == OK:
		_dirty = false
		_name_edit.text = clean
		_note_written(path)
		_say("已存到 %s" % path, false)
		_refresh_presets()
	else:
		_say("存盘失败：%s" % error_string(err), true)
	return err


func load_preset(preset_name: String) -> bool:
	var g := MapPreset.load_graph(MapPreset.path_for(preset_name, preset_dir))
	if g == null:
		_say("载入失败：%s" % preset_name, true)
		return false
	_open_board(g)
	_set_graph(g, false)
	_name_edit.text = preset_name
	_dirty = false
	_say("已载入 %s" % preset_name, false)
	return true


#region 章节
func _refresh_chapters() -> void:
	_chapter_pick.clear()
	for n in ContentPaths.ids_in(ContentPaths.AUTHORING_CHAPTERS):
		_chapter_pick.add_item(n)


## 从一章的作者数据载入生成器与配置，再生成一张。
func load_chapter(chapter_id: String) -> bool:
	var path := ContentPaths.authoring_file("chapters", chapter_id)
	var report := ImportReport.new()
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not (parsed is Dictionary):
		_say("读不了 %s" % path, true)
		return false
	var chapter := ContentImporter.import_chapter(parsed, ContentImporter.Context.new(), report)
	if not report.ok():
		_say("章节有错：%s" % report.to_text(), true)
		return false
	var src := chapter.map_source
	if src.mode != MapSource.Mode.RANDOM:
		_pick_dir(src.preset_path.get_base_dir())
		return load_preset(src.preset_path.get_file().get_basename())     # 476：这一章用的是固定地图，直接打开它
	use_generator(src.generator_id)
	_cfg = src.generator_config
	_rebuild_form()
	_rebuild_scale_panel()
	_pick_generator(src.generator_id)
	_say("已载入章节 %s" % chapter_id, false)
	return generate()


## 把当前的生成器 + 配置存回一章：作者数据 JSON 与引擎资产 .tres 一起写 ——
## 和道具编辑器一样，存盘直接产出资产，不必再手动导入。
func save_chapter(chapter_id: String) -> Error:
	if _cfg == null or _gen_id == &"":
		_say("没有可存的配置", true)
		return ERR_INVALID_DATA
	var chapter := _read_chapter(chapter_id)
	if chapter == null:
		chapter = ChapterDef.new()
		chapter.id = StringName(chapter_id)
		chapter.display_name = chapter_id
	if chapter.map_source == null:
		chapter.map_source = MapSource.new()
	chapter.map_source.mode = MapSource.Mode.RANDOM
	chapter.map_source.generator_id = _gen_id
	chapter.map_source.generator_config = _cfg
	return _write_chapter(chapter, chapter_id)


func _read_chapter(chapter_id: String) -> ChapterDef:
	var path := ContentPaths.authoring_file("chapters", chapter_id)
	if FileAccess.file_exists(path):
		var parsed = JSON.parse_string(FileAccess.get_file_as_string(path))
		if parsed is Dictionary:
			return ContentImporter.import_chapter(parsed, ContentImporter.Context.new(), ImportReport.new())
	return null


## 476：让一章固定用一张存好的图；[param preset_name] 空 = 改回随机生成（原来的生成参数一直留着）
func pin_chapter(chapter_id: String, preset_name: String) -> Error:
	var chapter := _read_chapter(chapter_id)
	if chapter == null or chapter.map_source == null:
		_say("读不了章节 %s" % chapter_id, true)
		return ERR_INVALID_DATA
	var src := chapter.map_source
	if preset_name == "":
		if src.generator_config == null:
			_say("%s 没有随机生成的参数，改不回去" % chapter_id, true)
			return ERR_INVALID_DATA
		src.mode = MapSource.Mode.RANDOM
	elif not MapPreset.list().has(preset_name):
		_say("没有存过 %s 这张图" % preset_name, true)
		return ERR_FILE_NOT_FOUND
	else:
		src.mode = MapSource.Mode.PRESET
		src.preset_path = MapPreset.path_for(preset_name)
		if src.resolve(1) == null:
			_say(src.last_error, true)
			return ERR_INVALID_DATA
	var err := _write_chapter(chapter, chapter_id)
	if err == OK:
		_say("%s 现在%s" % [chapter_id, "随机生成地图" if preset_name == "" else "固定用 %s" % preset_name], false)
	return err


## 作者数据与引擎资产一起写
func _write_chapter(chapter: ChapterDef, chapter_id: String) -> Error:
	var path := ContentPaths.authoring_file("chapters", chapter_id)
	var data := ContentExporter.dump(chapter)
	# 存之前再导一遍：和命令行导入器同一套校验，界面说没问题，命令行就一定过得去
	var report := ImportReport.new()
	var built := ContentImporter.import_chapter(data, ContentImporter.Context.new(), report)
	if not report.ok():
		_say("存不了：%s" % report.to_text(), true)
		return ERR_INVALID_DATA
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var err := ContentExporter.save(data, path)
	if err != OK:
		_say("写不了 %s" % path, true)
		return err
	DirAccess.make_dir_recursive_absolute(ContentPaths.CHAPTERS)
	err = ResourceSaver.save(built, ContentPaths.asset_file("chapters", chapter_id))
	if err != OK:
		_say("资产写不了", true)
		return err
	_note_written(path)
	_note_written(ContentPaths.asset_file("chapters", chapter_id))
	_say("已存回章节 %s（作者数据 + 资产）" % chapter_id, false)
	_refresh_chapters()
	return OK
#endregion


## 【固定用这张】：先存，再让选中的章节用它
func _pin_current(chapter_id: String) -> void:
	if preset_dir != MapPreset.DIR:
		_say("测试用的图不能给章节用：先把存放位置换成「游戏」再存", true)
	elif save_preset(_name_edit.text) == OK:
		pin_chapter(chapter_id, _name_edit.text)


## 在选中的章节里试玩手上这张图（不用先存）。用试玩自己的存档，F1 或右上角按钮回来接着改
func playtest(chapter_id: String) -> bool:
	if not _write_playtest(chapter_id):
		return false
	return get_tree().change_scene_to_file(MapPlaytest.GAME) == OK


## 写好试玩的图与条子，不切场景
func _write_playtest(chapter_id: String) -> bool:
	var why: MapValidation = validation()["blocking"]
	if not why.ok():
		_say("还不能试玩：\n%s" % why.to_text(3), true)
		return false
	if MapPreset.save(MapPreset.without_board(_graph), MapPlaytest.MAP_PATH) != OK:
		_say("试玩用的图写不了", true)
		return false
	MapPlaytest.chapter = chapter_id
	MapPlaytest.draft = {"graph": _graph.to_dict(), "name": _name_edit.text, "dir": preset_dir, "dirty": _dirty,
		"chapter": chapter_id, "written": _written.duplicate()}
	return true


func _resume_draft() -> void:
	var d := MapPlaytest.draft
	MapPlaytest.draft = {}
	_pick_dir(String(d["dir"]))
	_set_graph(MapGraph.from_dict(d["graph"]), false)
	_name_edit.text = String(d["name"])
	_dirty = bool(d["dirty"])
	_written.assign(d["written"])
	for i in _chapter_pick.item_count:
		if _chapter_pick.get_item_text(i) == String(d["chapter"]):
			_chapter_pick.select(i)
	_say("试玩回来，接着改", false)


func _note_written(path: String) -> void:
	if not _written.has(path):
		_written.append(path)


## 存盘，再把这次改过的文件推到仓库的编辑器分支（和另外几个编辑器同一条路）
func save_and_sync() -> void:
	if save_preset(_name_edit.text) != OK:
		return
	var r := StandaloneEditor.sync(_written, "地图制作器：%s" % _name_edit.text)
	_say(String(r["text"]), not bool(r["ok"]))
	if bool(r["ok"]):
		_written.clear()


func _pick_dir(dir: String) -> void:
	preset_dir = MapPreset.TEST_DIR if dir == MapPreset.TEST_DIR else MapPreset.DIR
	_dir_pick.select(1 if preset_dir == MapPreset.TEST_DIR else 0)
	_refresh_presets()


func _refresh_presets() -> void:
	_preset_pick.clear()
	for n in MapPreset.list(preset_dir):
		_preset_pick.add_item(n)
#endregion


#region 界面
func _build() -> void:
	UiTheme.prepare_root(self)     # 091 / 121：底色跟设置走、装上界面主题

	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.add_theme_constant_override("separation", 0)
	add_child(row)

	row.add_child(_build_side())
	_view = MapView.new()
	_view.show_backdrop = true     # 编辑器里留着辅助圆
	_view.show_routes = true     # 编辑器里照旧按路线上色
	_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_view.show_free_slots = true
	_view.node_pressed.connect(_on_node_pressed)
	_view.edge_pressed.connect(_on_edge_pressed)
	_view.drag_nodes = true
	_view.slot_pressed.connect(_on_slot_pressed)
	_view.node_dropped.connect(_on_node_dropped)
	_view.empty_pressed.connect(func(): select(-1))
	row.add_child(_view)
	row.add_child(_build_info())


func _build_side() -> Control:
	var panel := _panel(SIDE_WIDTH)
	var outer: VBoxContainer = panel.get_child(0)
	outer.add_child(UiTheme.make_label("地图制作器", 18, UiPalette.FG))
	var history := HBoxContainer.new()
	_undo_btn = UiTheme.make_button("撤销", func(): undo(), UiTheme.TIER_PLAIN, 13)
	_redo_btn = UiTheme.make_button("重做", func(): redo(), UiTheme.TIER_PLAIN, 13)
	history.add_child(_undo_btn)
	history.add_child(_redo_btn)
	outer.add_child(history)
	_status = UiTheme.make_label("", 12, UiPalette.DIM)
	_status.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	_status.custom_minimum_size.x = SIDE_WIDTH - 30
	outer.add_child(_status)
	outer.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	outer.add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	scroll.add_child(col)

	col.add_child(UiTheme.make_label("放下的点", 14, UiPalette.FG))
	col.add_child(_build_brushes())
	col.add_child(_check("新点顺手连到选中的点", auto_link, func(on: bool): auto_link = on))
	var portal_row := HBoxContainer.new()
	portal_row.add_child(_check("Shift+左键连成传送点", portal_mode, func(on: bool): portal_mode = on))
	portal_row.add_child(_spin(portal_cost, 0, 9, func(v: int): portal_cost = v))
	col.add_child(portal_row)
	col.add_child(HSeparator.new())

	col.add_child(UiTheme.make_label("棋盘", 14, UiPalette.FG))
	_cols = _spin(BOARD_DEFAULT.x, 1, BOARD_MAX, func(v: int): resize_board(Vector2i(v, board_size().y)))
	_rows = _spin(BOARD_DEFAULT.y, 1, BOARD_MAX, func(v: int): resize_board(Vector2i(board_size().x, v)))
	col.add_child(_pair("列", _cols))
	col.add_child(_pair("行", _rows))
	var board_row := HBoxContainer.new()
	board_row.add_child(UiTheme.make_button("新建空棋盘", func(): new_board(Vector2i(int(_cols.value), int(_rows.value))), UiTheme.TIER_PLAIN, 13))
	for pair in [["←", Vector2i.LEFT], ["→", Vector2i.RIGHT], ["↑", Vector2i.UP], ["↓", Vector2i.DOWN]]:
		var by: Vector2i = pair[1]
		var arrow := UiTheme.make_button(pair[0], func(): shift_all(by), UiTheme.TIER_PLAIN, 13)
		arrow.tooltip_text = "整张图一起挪一格"
		board_row.add_child(arrow)
	col.add_child(board_row)
	col.add_child(HSeparator.new())

	col.add_child(UiTheme.make_label("固定地图", 14, UiPalette.FG))
	_dir_pick = OptionButton.new()
	_style(_dir_pick)
	_dir_pick.add_item("游戏（data/maps）")
	_dir_pick.add_item("只给测试（tests/fixtures/maps）")
	_dir_pick.item_selected.connect(func(i: int): _pick_dir(MapPreset.TEST_DIR if i == 1 else MapPreset.DIR))
	col.add_child(_dir_pick)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "地图名（当文件名）"
	_style(_name_edit)
	col.add_child(_name_edit)
	var save_row := HBoxContainer.new()
	save_row.add_child(UiTheme.make_button("保存", func(): save_preset(_name_edit.text), UiTheme.TIER_PLAIN, 13))
	save_row.add_child(UiTheme.make_button("保存并同步", save_and_sync, UiTheme.TIER_PLAIN, 13))
	col.add_child(save_row)
	var load_row := HBoxContainer.new()
	_preset_pick = OptionButton.new()
	_preset_pick.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style(_preset_pick)
	load_row.add_child(_preset_pick)
	load_row.add_child(UiTheme.make_button("载入", _call_picked.bind(_preset_pick, load_preset), UiTheme.TIER_PLAIN, 13))
	col.add_child(load_row)
	_refresh_presets()
	col.add_child(HSeparator.new())

	# 章节：试玩借它的敌人、事件和规则；也能让它固定用手上这张图
	col.add_child(UiTheme.make_label("章节", 14, UiPalette.FG))
	_chapter_pick = OptionButton.new()
	_style(_chapter_pick)
	col.add_child(_chapter_pick)
	var play_row := HBoxContainer.new()
	play_row.add_child(UiTheme.make_button("试玩这张图", _call_picked.bind(_chapter_pick, playtest), UiTheme.TIER_PLAIN, 13))
	play_row.add_child(UiTheme.make_button("打开它的图", _call_picked.bind(_chapter_pick, load_chapter), UiTheme.TIER_PLAIN, 13))
	col.add_child(play_row)
	var pin_row := HBoxContainer.new()
	pin_row.add_child(UiTheme.make_button("固定用这张", _call_picked.bind(_chapter_pick, _pin_current), UiTheme.TIER_PLAIN, 13))
	pin_row.add_child(UiTheme.make_button("改回随机", _call_picked.bind(_chapter_pick, pin_chapter.bind("")), UiTheme.TIER_PLAIN, 13))
	col.add_child(pin_row)
	_refresh_chapters()
	for i in _chapter_pick.item_count:
		if _chapter_pick.get_item_text(i) == "free_mode":
			_chapter_pick.select(i)
	col.add_child(HSeparator.new())

	# 随机生成一张再改：平时收着
	var gen_box := VBoxContainer.new()
	gen_box.add_theme_constant_override("separation", 6)
	gen_box.visible = false
	col.add_child(_check("随机生成一张再改", false, func(on: bool): gen_box.visible = on))
	col.add_child(gen_box)
	_gen_pick = OptionButton.new()
	_style(_gen_pick)
	for id in MapGeneratorRegistry.ids():
		_gen_pick.add_item(String(id))
	_gen_pick.item_selected.connect(func(i: int):
		use_generator(StringName(_gen_pick.get_item_text(i))))
	gen_box.add_child(_pair("生成器", _gen_pick))
	_seed_box = SpinBox.new()
	_seed_box.max_value = 999999999
	_seed_box.value = 1
	gen_box.add_child(_pair("种子", _seed_box))
	var buttons := HBoxContainer.new()
	buttons.add_child(UiTheme.make_button("生成", func(): generate(), UiTheme.TIER_PLAIN, 13))
	buttons.add_child(UiTheme.make_button("换个种子生成", func(): generate_with_new_seed(), UiTheme.TIER_PLAIN, 13))
	gen_box.add_child(buttons)
	gen_box.add_child(UiTheme.make_button("把生成参数存回这一章", _call_picked.bind(_chapter_pick, save_chapter), UiTheme.TIER_PLAIN, 13))
	_scale_host = VBoxContainer.new()
	_scale_host.add_theme_constant_override("separation", 6)
	gen_box.add_child(_scale_host)
	gen_box.add_child(UiTheme.make_label("全部生成参数", 14, UiPalette.FG))
	_form_host = VBoxContainer.new()
	_form_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gen_box.add_child(_form_host)
	return panel


## 选「放下的是什么点」：和地图上同一套图标
func _build_brushes() -> Control:
	var grid := GridContainer.new()
	grid.columns = 3
	for type in MapNodeTypes.ALL:
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = _brush_group
		b.button_pressed = type == brush
		b.text = MapNodeStyle.of(type)["label"]
		b.icon = MapNodeStyle.icon(type)
		b.add_theme_constant_override("icon_max_width", 18)
		b.add_theme_color_override("icon_normal_color", MapNodeStyle.of(type)["color"])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.tooltip_text = MapNodeTypes.hint_of(type)
		_style(b)
		b.pressed.connect(func(): brush = type)
		grid.add_child(b)
	return grid


func _build_info() -> Control:
	var panel := _panel(INFO_WIDTH)
	var col: VBoxContainer = panel.get_child(0)
	# 右上角是 DevNav 的「← 主界面」按钮，让出一行
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 26
	col.add_child(spacer)
	var hint := UiTheme.make_wrapped(
		"点空格：放点　　拖点：换格子（拖到别的点上 = 互换）\n选中后 Shift+左键另一点：连 / 断\n左键路：双向 / 单向　　右键路：断开　　Delete：删点\nCtrl+Z 撤销　Ctrl+Y 重做　Ctrl+S 保存\n拖空白处：挪视角　滚轮：缩放　F：看全图　1：原比例",
		12, UiPalette.DIM, INFO_WIDTH - 24)
	col.add_child(hint)
	col.add_child(HSeparator.new())
	var props_scroll := ScrollContainer.new()
	props_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	props_scroll.size_flags_stretch_ratio = 3.0
	props_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_props = VBoxContainer.new()
	_props.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_props.add_theme_constant_override("separation", 6)
	props_scroll.add_child(_props)
	col.add_child(props_scroll)
	col.add_child(HSeparator.new())
	col.add_child(UiTheme.make_label("校验", 14, UiPalette.FG))
	_report = RichTextLabel.new()
	_report.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_report.add_theme_font_override("normal_font", _font)
	_report.add_theme_font_size_override("normal_font_size", 12)
	col.add_child(_report)
	return panel


func _rebuild_props() -> void:
	if _props == null:
		return
	UiTheme.clear_children(_props)
	if _graph == null:
		return
	var n := _node(_selected)
	if n == null:
		_props.add_child(UiTheme.make_label("%d 个点　%d 条路　%d 个出生点　%d 片高危区"
			% [_graph.node_count(), _graph.edges.size(), _graph.entry_ids.size(), _graph.zones.size()],
			12, UiPalette.DIM))
		_props.add_child(_check("三点 / 四点互连画成岔路口", _view.merge_junctions, func(on: bool): _view.merge_junctions = on))
		_add_route_legend()
		return

	var id := n.id
	_props.add_child(UiTheme.make_label("%d 号点　第 %d 列第 %d 行" % [id, int(n.layout.get("col", 0)) + 1, int(n.layout.get("row", 0)) + 1] if on_board()
		else "%d 号点　%s" % [id, str(n.layout)], 12, UiPalette.DIM))
	var type_pick := OptionButton.new()
	_style(type_pick)
	for i in MapNodeTypes.ALL.size():
		var t := MapNodeTypes.ALL[i]
		type_pick.add_item("%s（%s）" % [MapNodeStyle.of(t)["label"], t])
		if t == n.type:
			type_pick.select(i)
	type_pick.item_selected.connect(func(i: int): set_node_type(id, MapNodeTypes.ALL[i]))
	_props.add_child(_pair("类型", type_pick))
	if FIGHTS.has(n.type):
		_props.add_child(_pair("敌人", _enemy_pick(n)))
	if n.type == &"search":
		_add_search_fields(n)
	# 091：这个点的事件 —— 事件独立存在（data/authoring/events），这里只挑一个 id 写进节点内容；不挑就按节点规则抽
	var event_pick := OptionButton.new()
	_style(event_pick)
	event_pick.add_item("（不指定：按节点规则抽）")
	var eids := event_ids()
	var cur := String(n.content.get("event", ""))
	for i in eids.size():
		event_pick.add_item(eids[i])
		if eids[i] == cur:
			event_pick.select(i + 1)
	if cur != "" and not eids.has(cur):
		event_pick.add_item(cur + "（作者目录里没有）")
		event_pick.select(eids.size() + 1)
	event_pick.item_selected.connect(func(i: int):
		set_node_event(id, "" if i == 0 else (eids[i - 1] if i - 1 < eids.size() else cur)))
	_props.add_child(_pair("事件", event_pick))
	_props.add_child(_pair("危险等级", _spin(n.danger, 0, 2, func(v: int): set_node_danger(id, v))))
	# 127：搜索点算常规还是进阶（保底不同）：跟高危区（默认）/ 进阶 / 常规
	if n.type == &"search":
		var tier_pick := OptionButton.new()
		_style(tier_pick)
		for label in SEARCH_TIER_LABELS:
			tier_pick.add_item(label)
		tier_pick.select(SEARCH_TIERS.find(String(n.content.get("search_tier", ""))))
		tier_pick.item_selected.connect(func(i: int): set_node_search_tier(id, SEARCH_TIERS[i]))
		_props.add_child(_pair("搜索点", tier_pick))
	_props.add_child(_pair("高危区编号", _spin(n.zone, 0, 99, func(v: int): set_node_zone(id, v))))
	var tier_box := _spin(n.tier, 0, 99, func(v: int): set_node_tier(id, v))
	tier_box.tooltip_text = "越大越深：敌人越强，箱子越好"
	_props.add_child(_pair("深度", tier_box))
	var band_box := _spin(n.erosion_band, 0, 99, func(v: int): set_node_band(id, v))
	band_box.tooltip_text = "越小越早被侵蚀"
	_props.add_child(_pair("侵蚀次序", band_box))

	var entry := _check("出生点", _graph.entry_ids.has(id), func(_on: bool): toggle_entry(id))
	var goal := _check("终点", _graph.goal_ids.has(id), func(_on: bool): toggle_goal(id))
	var flags := HBoxContainer.new()
	flags.add_child(entry)
	flags.add_child(goal)
	_props.add_child(flags)
	_add_content_box(n)
	_props.add_child(UiTheme.make_button("删除这个点", func(): delete_node(id), UiTheme.TIER_PLAIN, 13))


## 会打起来的点
const FIGHTS: Array[StringName] = [&"battle", &"elite", &"core"]


func _enemy_pick(n: MapNode) -> OptionButton:
	var id := n.id
	var pick := OptionButton.new()
	_style(pick)
	pick.add_item("（不指定：按敌池抽）")
	var cur := String(n.content.get("enemy", ""))
	var defs := enemies()
	for i in defs.size():
		pick.add_item("%s（%s）" % [Names.of(defs[i]), defs[i].id])
		if String(defs[i].id) == cur:
			pick.select(i + 1)
	pick.item_selected.connect(func(i: int): set_node_enemy(id, "" if i == 0 else String(defs[i - 1].id)))
	return pick


func _add_search_fields(n: MapNode) -> void:
	var id := n.id
	var edit := LineEdit.new()
	_style(edit)
	edit.text = finds_text(n)
	edit.placeholder_text = "不填 = 随机"
	edit.tooltip_text = "每次搜出什么：一次一段，用 / 隔开；一次几件用顿号隔开。名字或 id 都行"
	var commit := func():
		if edit.text == finds_text(_node(id)):
			return
		var unknown := set_node_finds(id, edit.text)
		if unknown != "":
			_say("没有这件道具：%s" % unknown, true)
	edit.text_submitted.connect(func(_text: String): commit.call())
	edit.focus_exited.connect(func():
		if _node(id) != null and _selected == id:
			commit.call())
	_props.add_child(_pair("搜出", edit))
	_props.add_child(_check("搜这里不会遇敌", n.content.get("search_curve", []) == [0.0], func(on: bool): set_node_quiet(id, on)))


## 全部内容的原文：教程点那些少见的写法（连着的事件、写死的配装、必掉）在这里改
func _add_content_box(n: MapNode) -> void:
	var id := n.id
	var box := VBoxContainer.new()
	box.visible = false
	var raw := TextEdit.new()
	raw.custom_minimum_size.y = 160
	raw.text = JSON.stringify(n.content, "  ") if not n.content.is_empty() else ""
	_style(raw)
	box.add_child(raw)
	box.add_child(UiTheme.make_button("写回", func():
		var why := set_node_content(id, raw.text)
		if why != "":
			_say("没写回：%s" % why, true), UiTheme.TIER_PLAIN, 13))
	_props.add_child(_check("内容原文（JSON）", false, func(on: bool): box.visible = on))
	_props.add_child(box)


## 彩色粗线是什么：生成器当初铺的路线。**只是标注** —— 它们是生成地图用的规则，
## 不参与校验，手改之后对不上也无妨。
func _add_route_legend() -> void:
	if _graph.routes.is_empty():
		return
	_props.add_child(HSeparator.new())
	_props.add_child(_check("描出生成路线（仅标注，不参与校验）", _view.show_routes, func(on: bool): _view.show_routes = on))
	for i in _graph.routes.size():
		var route: Dictionary = _graph.routes[i]
		var text := "━━  出生点 %d · %s → %s" % [route.get("entry_id", -1), route.get("style", "?"), route.get("ends_at", "?")]
		if route.has("risk_x100"):
			text += "　风险 %.1f  收益 %.1f" % [float(route["risk_x100"]) / 100.0, float(route["reward_x100"]) / 100.0]
		_props.add_child(UiTheme.make_label(text, 12, MapNodeStyle.route_color(i)))
	_props.add_child(UiTheme.make_button("清空路线标注（%d 条）" % _graph.routes.size(), clear_routes, UiTheme.TIER_PLAIN, 13))


func _on_node_pressed(id: int, button: int, shift: bool) -> void:
	if button != MOUSE_BUTTON_LEFT:
		return
	if shift and _selected >= 0 and _selected != id:
		toggle_edge(_selected, id)
	else:
		select(id)


func _on_edge_pressed(edge: MapEdge, button: int) -> void:
	if button == MOUSE_BUTTON_RIGHT:
		remove_edge(edge)
	elif button == MOUSE_BUTTON_LEFT:
		cycle_edge(edge)


func _notification(what: int) -> void:
	# 单独打开时关窗口：有没存的改动先提醒一次，再关一次才走
	if what == NOTIFICATION_WM_CLOSE_REQUEST and StandaloneEditor.title_of(self) != "":
		if _dirty and not _close_armed:
			_close_armed = true
			_say("还有没保存的改动。再关一次就不保存直接退出", true)
		else:
			get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.is_command_or_control_pressed():
		match key.keycode:
			KEY_Z when key.shift_pressed:
				redo()
			KEY_Z:
				undo()
			KEY_Y:
				redo()
			KEY_S:
				save_preset(_name_edit.text)
			_:
				return
		get_viewport().set_input_as_handled()
		return
	if key.keycode == KEY_DELETE and _selected >= 0:
		delete_node(_selected)
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_F:
		_view.fit()
		get_viewport().set_input_as_handled()
	elif key.keycode == KEY_1:
		_view.zoom = 1.0
		_view.center()
		get_viewport().set_input_as_handled()


func _say(text: String, is_error: bool) -> void:
	_status.text = text
	_status.add_theme_color_override("font_color", UiPalette.HP if is_error else UiPalette.DIM)


## 两边栏的样式：按键和下拉有底有边，没勾的框也看得见（游戏主题的这几样是给浅色羊皮纸配的）
func _panel_theme() -> Theme:
	var t := Theme.new()
	var looks := {"normal": [UiPalette.LINE.darkened(0.35), UiPalette.LINE], "hover": [UiPalette.LINE, UiPalette.DIM],
		"pressed": [UiPalette.LINE.lightened(0.1), UiPalette.FG], "hover_pressed": [UiPalette.LINE.lightened(0.1), UiPalette.FG],
		"disabled": [UiPalette.PANEL, UiPalette.LINE.darkened(0.35)]}
	for state: String in looks:
		var box := StyleBoxFlat.new()
		box.bg_color = looks[state][0]
		box.border_color = looks[state][1]
		box.set_border_width_all(1)
		box.set_corner_radius_all(3)
		box.content_margin_left = 8
		box.content_margin_right = 8
		box.content_margin_top = 3
		box.content_margin_bottom = 3
		t.set_stylebox(state, "Button", box)
		t.set_stylebox(state, "OptionButton", box)
		t.set_stylebox(state, "CheckBox", StyleBoxEmpty.new())
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(UiPalette.DIM)
	img.fill_rect(Rect2i(1, 1, 14, 14), UiPalette.BG)
	t.set_icon("unchecked", "CheckBox", ImageTexture.create_from_image(img))
	return t


func _panel(width: int) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.custom_minimum_size.x = width
	panel.theme = _panel_theme()
	var style := StyleBoxFlat.new()
	style.bg_color = UiPalette.PANEL
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	panel.add_child(col)
	return panel


## 编辑器的输入框 / 下拉 / 按钮用 13 号（字体在主题里）
func _style(c: Control) -> void:
	c.add_theme_font_size_override("font_size", 13)
	if c is OptionButton:     # 不跟着最长那项撑宽：两边的栏宽度固定
		(c as OptionButton).fit_to_longest_item = false
		(c as OptionButton).clip_text = true


## 一个勾选框：字、现在勾没勾、勾 / 取消时调 [param handler]
func _check(text: String, on: bool, handler: Callable) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.button_pressed = on
	_style(cb)
	cb.toggled.connect(handler)
	return cb


## 下拉里选中了哪一项，就拿那一项的字调 [param fn]；没选中不调
func _call_picked(ob: OptionButton, fn: Callable) -> void:
	if ob.selected >= 0:
		fn.call(ob.get_item_text(ob.selected))


func _pair(text: String, control: Control) -> Control:
	var row := HBoxContainer.new()
	var l := UiTheme.make_label(text, 13, UiPalette.DIM)
	l.custom_minimum_size.x = 90
	row.add_child(l)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row


func _spin(value: int, lo: int, hi: int, apply: Callable) -> SpinBox:
	var sb := SpinBox.new()
	sb.min_value = lo
	sb.max_value = hi
	sb.value = value
	sb.value_changed.connect(func(v: float): apply.call(int(v)))
	return sb
#endregion

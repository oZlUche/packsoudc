extends RefCounted
## MAP05-A 冰封渡口：两岸图（左右两岸各三列，中间一列河），只有冰桥能过河；入口在最下层、首领在最上层，上下都能走；
## 三档各 200 个种子：冰桥数和表一致、河上没有别的通路、两岸都到得了首领和两处撤离点；免费点在入口上一层（过半关），
## 付费渡船在中间层冰岸（一直开）；冰岸不出林地；矿井首胜后开放、旧档补开；前四张图同种子地图不变。

const SEEDS := 200
const SIZES := {&"small": [5, 1], &"medium": [6, 2], &"large": [8, 3]}
const RIVER := 3
## 改动前各图种子 0～29 的整图指纹（与 test_map04_sunken_mine 同一算法）；矿井那条是本分支改动前算的
const FINGERPRINTS := {&"slice_ruins": 1101345606, &"free_mode": 38737690, &"clockwork_hourglass": 2948549578, &"thunder_ridge": 2031759328,
	&"sunken_mine": 1826489589}
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "map05_ford"
const MINE := &"sunken_mine"
const FORD := &"frozen_ford"


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/frozen_ford.tres") as ChapterDef


static func _extract_rows(rows: int) -> Array:
	return [1, maxi(2, floori(rows / 2.0))]


static func _row(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("row", -1))


static func _col(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("col", -1))


static func run_scales(t: TestCase) -> void:
	t.begin("MAP05-A 三档各 200 种子：层数、冰桥数、河上没有别的路、两岸都到得了首领和两处撤离点、冰岸没有林地")
	var ch := _chapter()
	t.check(ch != null, "章节资产在")
	if ch == null:
		return
	t.eq(ch.map_source.generator_id, &"ford", "两岸生成器")
	var opts := ch.map_source.scale_options()
	t.eq(opts.map(func(o: Dictionary) -> String: return String(o["id"])), ["small", "medium", "large"], "开局屏三档")
	t.eq(opts.map(func(o: Dictionary) -> int: return int(o["step_limit"])), [22, 34, 48], "行动钟 22 / 34 / 48")
	for sid: StringName in SIZES:
		var rows := int(SIZES[sid][0])
		var bridges := int(SIZES[sid][1])
		var fails: Array = []
		var bridge_rows := {}
		for s in SEEDS:
			var g := ch.map_source.resolve(s, sid)
			if g == null:
				fails.append([s, "生成失败 " + ch.map_source.last_error])
				continue
			var why := _check(g, rows, bridges)
			if why != "":
				fails.append([s, why])
			for id in g.node_ids():
				if _col(g, id) == RIVER and _row(g, id) > 0 and _row(g, id) < rows - 1:
					bridge_rows[_row(g, id)] = true
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（%d 层、%d 座桥）" % [sid, SEEDS, rows, bridges])
		t.eq(bridge_rows.size(), rows - 2, "%s：桥落在哪层是随机的，中间每层都出现过" % sid)


## 空串 = 合格
static func _check(g: MapGraph, rows: int, bridges: int) -> String:
	var top := -1
	var extracts: Array[int] = []
	var core := -1
	var bridge_count := 0
	var groves := 0
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := _row(g, id)
		var c := _col(g, id)
		top = maxi(top, r)
		if n.erosion_band != r:
			return "节点 %d 在第 %d 层，侵蚀档 %d（该从入口往上推）" % [id, r, n.erosion_band]
		if c == RIVER and r > 0 and r < rows - 1:
			bridge_count += 1
		if n.type == &"extract":
			extracts.append(id)
		elif n.type == &"core":
			core = id
		var kind := String(n.content.get("search_kind", ""))
		if c > RIVER and (kind == "grove" or not (n.content.get(ResourceNodes.EXCLUDE, ["grove"]) as Array).has("grove")):
			return "冰岸节点 %d 可能出林地（%s）" % [id, kind]
		if kind == "grove":
			groves += 1
	if top != rows - 1:
		return "层数 %d" % (top + 1)
	if bridge_count != bridges:
		return "冰桥 %d 座（该 %d）" % [bridge_count, bridges]
	for r in range(2, rows - 1):
		if (g.layout_meta["cells"][r] as Array).has(RIVER) and (g.layout_meta["cells"][r - 1] as Array).has(RIVER):
			return "第 %d、%d 层的冰桥贴着" % [r - 1, r]
	if groves < 1:
		return "林岸没有林地"
	for e in g.edges:
		var ca := _col(g, e.from_id)
		var cb := _col(g, e.to_id)
		if mini(ca, cb) < RIVER and maxi(ca, cb) > RIVER:
			return "%d ↔ %d 直接跨河" % [e.from_id, e.to_id]
		if e.directed:
			return "%d → %d 是单向路，渡口上下都能走" % [e.from_id, e.to_id]
	if core < 0 or _row(g, core) != rows - 1 or _col(g, core) != RIVER:
		return "首领不在最上层正中"
	var got := extracts.map(func(id: int) -> int: return _row(g, id))
	got.sort()
	if got != _extract_rows(rows):
		return "撤离层 %s（该 %s）" % [got, _extract_rows(rows)]
	for id in extracts:
		if _row(g, id) != 1 and _col(g, id) <= RIVER:
			return "渡船 %d 不在冰岸" % id
		if _col(g, id) == RIVER:
			return "撤离点 %d 在河上" % id
	var sides := g.entry_ids.map(func(e: int) -> bool: return _col(g, e) < RIVER)
	if g.entry_ids.size() != 2 or sides.count(true) != 1:
		return "入口该两岸各一个：%s" % str(g.entry_ids.map(func(e: int) -> int: return _col(g, e)))
	for e in g.entry_ids:
		if _row(g, e) != 0:
			return "入口 %d 不在最下层" % e
		var dist := MapNavigator.distance_map(g, e)
		for goal in extracts + [core]:
			if not dist.has(goal):
				return "入口 %d 到不了 %d" % [e, goal]
			if not MapNavigator.distance_map(g, goal).has(e):
				return "%d 走不回入口 %d" % [goal, e]
	# 每一岸中间层任挑一点都到得了首领（两岸都到得了）
	for id in g.node_ids():
		if _row(g, id) > 0 and _row(g, id) < rows - 1 and not MapNavigator.distance_map(g, id).has(core):
			return "节点 %d 到不了首领" % id
	return ""


static func run_validation(t: TestCase) -> void:
	t.begin("MAP05-A 生成器自查：两岸图过校验，手改出一条跨河的路校验会拦")
	var g := _chapter().map_source.resolve(3, &"medium")
	t.not_null(g, "生成")
	if g == null:
		return
	var gen := MapGeneratorRegistry.create(&"ford")
	var v := MapValidation.new()
	gen.validate(g, v)
	t.check(v.ok(), "原图过校验 " + v.to_text())
	var left := -1
	var right := -1
	for id in g.node_ids():
		if _row(g, id) == 2 and _col(g, id) == RIVER - 1:
			left = id
		elif _row(g, id) == 2 and _col(g, id) == RIVER + 1:
			right = id
	if left < 0 or right < 0 or g.edges_of(left).any(func(e: MapEdge) -> bool: return e.other(left) == right):
		return
	g.connect_nodes(left, right, &"lateral")
	var v2 := MapValidation.new()
	gen.validate(g, v2)
	t.check(not v2.ok() and v2.to_text().contains("河"), "跨河的路被拦下")


static func run_other_maps_same(t: TestCase) -> void:
	t.begin("MAP05-A 前四张图同种子地图不变（种子 0～29 整图指纹）")
	for id: StringName in FINGERPRINTS:
		var ch := load("res://data/chapters/%s.tres" % id) as ChapterDef
		var parts: Array = []
		for s in 30:
			var g := ch.map_source.resolve(s)
			parts.append(JSON.stringify(g.to_dict()) if g != null else "null")
		t.eq(hash("|".join(parts)), int(FINGERPRINTS[id]), "%s 不变" % id)


static func run_ice_bank_kinds(t: TestCase) -> void:
	t.begin("MAP05-A 开局把资源点合成一种：冰岸的资源点里没有林地，林岸照常")
	var ch := _chapter()
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:frozen_ford")
	var seen_right := 0
	for s in [1, 2, 3, 4, 5, 6]:
		var r := f.begin(f.chapter_of(FORD), null, s, [], null, [], _normal(f), &"medium")
		if r == null:
			continue
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if not ResourceNodes.is_resource(n):
				continue
			if _col(r.map, id) > RIVER:
				seen_right += 1
				t.check(not ResourceNodes.kinds_of(n).has("grove"), "种子 %d 冰岸 %d 不能搜林地" % [s, id])
			elif String(n.content["search_kind"]) == "grove":
				t.check(ResourceNodes.kinds_of(n).has("grove"), "林岸 %d 能搜林地" % id)
		r.dispose()
	t.check(seen_right > 0, "冰岸有资源点")
	t.not_null(ch, "章节在")
	S.cleanup(SLOT)


static func _fresh(c: TestSupport.Content) -> GameFlow:
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	return f


static func _ids(f: GameFlow) -> Array:
	return f.available_chapters().map(func(ch: ChapterDef): return ch.id)


static func _normal(f: GameFlow) -> DifficultyDef:
	for d: DifficultyDef in GameFlow.load_difficulties():
		if d.level == 0:
			f.meta.grant_unlock(d.requires_unlock)
			return d
	return null


static func run_unlock(t: TestCase) -> void:
	t.begin("MAP05-A 矿井首胜后开放，旧档补开一次")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:sunken_mine")
	t.check(not _ids(f).has(FORD), "只开了矿井时看不到渡口")
	var r := f.begin(f.chapter_of(MINE), null, 7, [], null, [], _normal(f), &"small")
	t.not_null(r, "矿井开局")
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		for id in r.map.node_ids():
			if r.map.get_node(id).type == &"core":
				r.travel.start_at(id)
				r.events._settle_won(r.map.get_node(id), &"core", r.map.get_node(id).content)
				f.resume()
				break
		t.check(f.meta.core_clears.has(MINE), "记下矿井首胜")
		t.eq(f.meta.pending_maps, [FORD, &"moving_day"], "提示新地图一次（AREA-02：连同小型区域）")
		t.check(_ids(f).has(FORD), "矿井首胜后能选渡口")
		r.dispose()
	var old := _fresh(c)
	old.meta.grant_unlock(&"main:sunken_mine")
	old.meta.core_clears.append(MINE)
	t.check(not _ids(old).has(FORD), "补开前没有")
	old._backfill_main_successors()
	t.check(_ids(old).has(FORD), "读档补开")
	t.eq(old.meta.pending_maps, [FORD], "补开那次提示一次")
	old.acknowledge_map(FORD)
	old._backfill_main_successors()
	t.eq(old.meta.pending_maps, [], "再读档不重复提示")
	S.cleanup(SLOT)


static func run_extracts_in_run(t: TestCase) -> void:
	t.begin("MAP05-A 开局后：入口上一层免费、过半关闭；中间层冰岸付费渡船一直开")
	var c := Base._content()
	for sid: StringName in SIZES:
		var f := _fresh(c)
		f.meta.grant_unlock(&"main:frozen_ford")
		var r := f.begin(f.chapter_of(FORD), null, 11, [], null, [], _normal(f), sid)
		t.not_null(r, "%s 开局" % sid)
		if r == null:
			continue
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
		var rows := _extract_rows(int(SIZES[sid][0]))
		var n_ex := 0
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if n.type != &"extract":
				continue
			n_ex += 1
			var row := int(n.layout["row"])
			if row == rows[0]:
				t.eq(PaidExtracts.fee_of(n), 0, "%s 入口上一层免费" % sid)
				t.check(PaidExtracts.closes_at(n) >= 0, "%s 免费点过半关闭" % sid)
			else:
				t.check(PaidExtracts.fee_of(n) > 0, "%s 渡船付费" % sid)
				t.eq(PaidExtracts.closes_at(n), -1, "%s 渡船一直开" % sid)
				t.check(_col(r.map, id) > RIVER, "%s 渡船在冰岸" % sid)
		t.eq(n_ex, 2, "%s 两处撤离" % sid)
		r.dispose()
	S.cleanup(SLOT)


static func run_river_gap(t: TestCase) -> void:
	t.begin("MAP05-A 画图时河道留空：没有桥的层断成两根横线，有桥的层和首尾两层是一整根；预览照旧用圆角矩形框")
	var g := _chapter().map_source.resolve(5, &"large")
	var lay := MapLayout.for_graph(g) as LatticeMapLayout
	t.not_null(lay, "两岸图用格阵布局")
	if lay == null:
		return
	var rect := Rect2(Vector2.ZERO, lay.canvas_size(g))
	for r in LatticeMapLayout.rows_of(g):
		var has_river := (g.layout_meta["cells"][r] as Array).has(RIVER)
		var lines := lay.row_lines(g, rect, r)
		t.eq(lines.size(), 1 if has_river else 2, "第 %d 层横线数" % r)
		var x := lay.cell_pos(g, rect, r, RIVER).x
		if lines.size() == 2:
			t.check(lines[0][1].x < x and lines[1][0].x > x, "第 %d 层河道空着" % r)
	var tower := (load("res://data/chapters/sunken_mine.tres") as ChapterDef).map_source.resolve(5)
	var other := MapLayout.for_graph(tower) as LatticeMapLayout
	t.eq(other.row_lines(tower, rect, 1), [other.row_segment(tower, rect, 1)], "别的格阵图横线不变")
	t.eq(lay.preview_shape(), other.preview_shape(), "预览框和别的格阵图一样")

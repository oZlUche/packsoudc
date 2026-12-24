extends RefCounted
## MAP07-A 搁浅船骸的地图：几层甲板叠着，每层分左舷、船中、右舷；三档各 200 个种子：层数、点数、舷梯、入口、首领、撤离位置和表一致，
## 每个点都走得到；林海首胜后开放、旧档补开一次；前六张图同种子地图不变。

const SEEDS := 200
## 档 → [甲板层数, 至少几个点, 至多几个点]
const SIZES := {&"small": [3, 14, 16], &"medium": [4, 20, 23], &"large": [5, 28, 32]}
## 改动前各图种子 0～29 的整图指纹（与 test_map06_tangled_wood 同一算法）
const FINGERPRINTS := {&"slice_ruins": 1101345606, &"free_mode": 38737690, &"clockwork_hourglass": 2948549578, &"thunder_ridge": 2031759328,
	&"sunken_mine": 1440678632, &"frozen_ford": 1159339873, &"tangled_wood": 1021710619}
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "map07_hulk"
const WOOD := &"tangled_wood"
const HULK := &"stranded_hulk"


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/stranded_hulk.tres") as ChapterDef


static func run_scales(t: TestCase) -> void:
	t.begin("MAP07-A 三档各 200 种子：层数、点数、舷梯、入口、首领、撤离位置；每个点都走得到")
	var ch := _chapter()
	var opts := ch.map_source.scale_options()
	t.eq(opts.map(func(o: Dictionary) -> String: return String(o["id"])), ["small", "medium", "large"], "开局屏三档")
	t.eq(opts.map(func(o: Dictionary) -> int: return int(o["step_limit"])), [22, 34, 48], "行动钟 22 / 34 / 48")
	for sid: StringName in SIZES:
		var fails: Array = []
		var types := {}
		for s in SEEDS:
			var g := ch.map_source.resolve(s, sid)
			if g == null:
				fails.append([s, "生成失败 " + ch.map_source.last_error])
				continue
			var why := _check(g, SIZES[sid])
			if why != "":
				fails.append([s, why])
			for id in g.node_ids():
				types[g.get_node(id).type] = int(types.get(g.get_node(id).type, 0)) + 1
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（不合格 %d）" % [sid, SEEDS, fails.size()])
		print("MAP07-A %s 的点：%s" % [sid, types])


## 空串 = 合格
static func _check(g: MapGraph, want: Array) -> String:
	if int(g.layout_meta["rows"]) != int(want[0]):
		return "%d 层" % int(g.layout_meta["rows"])
	if g.node_count() < int(want[1]) or g.node_count() > int(want[2]):
		return "一共 %d 个点" % g.node_count()
	if MapNavigator.distance_map(g, g.entry_ids[0]).size() != g.node_count():
		return "有点走不到"
	var stairs := {}
	for e in g.edges:
		if e.directed:
			return "有单向路"
		var a := g.get_node(e.from_id).layout
		var b := g.get_node(e.to_id).layout
		if a["row"] != b["row"]:
			if a["side"] != b["side"] or absi(int(a["row"]) - int(b["row"])) != 1:
				return "舷梯跨了舷或跨了层"
			var up := mini(int(a["row"]), int(b["row"]))
			stairs[up] = int(stairs.get(up, 0)) + 1
	if stairs.size() != int(want[0]) - 1 or stairs.values().any(func(n: int) -> bool: return n < 2 or n > 3):
		return "舷梯 %s" % stairs
	var entry := g.get_node(g.entry_ids[0]).layout
	if g.entry_ids.size() != 1 or int(entry["row"]) != 0 or int(entry["side"]) != 0:
		return "入口不在最上层船中"
	var core := -1
	var extracts: Array = []
	for id in g.node_ids():
		var n := g.get_node(id)
		if n.type == &"core":
			core = int(n.layout["row"])
		elif n.type == &"extract":
			extracts.append([int(n.layout["row"]), int(n.layout["side"])])
	if core != int(want[0]) - 1:
		return "首领在第 %d 层" % core
	if extracts != [[1, -1], [1, 1]]:
		return "撤离点 %s" % str(extracts)
	return ""


static func run_validation(t: TestCase) -> void:
	t.begin("MAP07-A 生成器自查：原图过校验；跨层的梯子、断开的甲板都会拦")
	var gen := MapGeneratorRegistry.create(&"deck")
	for cut in [0, 1, 2]:
		var g := _chapter().map_source.resolve(3, &"medium")
		if cut == 1:
			g.connect_nodes(g.entry_ids[0], g.goal_ids[0], &"forward")
		elif cut == 2:
			g.remove_edge(g.edges[0])
		var v := MapValidation.new()
		gen.validate(g, v)
		t.eq(v.ok(), cut == 0, "%d：%s" % [cut, v.to_text().left(80)])


static func run_other_maps_same(t: TestCase) -> void:
	t.begin("MAP07-A 前六张图同种子地图不变（种子 0～29 整图指纹）")
	for id: StringName in FINGERPRINTS:
		var ch := load("res://data/chapters/%s.tres" % id) as ChapterDef
		var parts: Array = []
		for s in 30:
			var g := ch.map_source.resolve(s)
			parts.append(JSON.stringify(g.to_dict()) if g != null else "null")
		t.eq(hash("|".join(parts)), int(FINGERPRINTS[id]), "%s 不变" % id)


static func _ids(f: GameFlow) -> Array:
	return f.available_chapters().map(func(ch: ChapterDef): return ch.id)


static func run_unlock(t: TestCase) -> void:
	t.begin("MAP07-A 林海首胜后开放，旧档补开一次；三档都开得了局，存读后地图不变")
	var c := Base._content()
	var f := S.flow(c, SLOT)
	f.chapters = GameFlow.load_chapters()
	f.skip_prologue()
	for id in [&"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", WOOD]:
		f.meta.grant_unlock(StringName("main:%s" % id))
	t.check(not _ids(f).has(HULK), "林海没赢过：看不到")
	f.meta.core_clears.append(WOOD)
	f._backfill_main_successors()
	t.check(_ids(f).has(HULK) and f.meta.pending_maps.has(HULK), "旧档赢过：补开，提示一次")
	f.meta.pending_maps.clear()
	f._backfill_main_successors()
	t.eq(f.meta.pending_maps, [], "不再提示")
	for sid: StringName in SIZES:
		var r := f.begin(f.chapter_of(HULK), null, 7, [], null, [], null, sid)
		t.not_null(r, "%s 开局" % sid)
		if r == null:
			continue
		var back := RunSave.from_text(RunSave.to_text(r), c.items, c.enemies, c.sets)
		t.eq(JSON.stringify(back.map.to_dict()), JSON.stringify(r.map.to_dict()), "%s 存档往返" % sid)
		var free: Array = r.map.node_ids().filter(func(id: int) -> bool: return PaidExtracts.closes_at(r.map.get_node(id)) >= 0)
		t.eq(free.map(func(id: int) -> int: return int(r.map.get_node(id).layout["side"])), [-1], "%s 会关的那个在左舷" % sid)
		back.dispose()
		r.dispose()
	S.cleanup(SLOT)


static func run_layout(t: TestCase) -> void:
	t.begin("MAP07-A 画法：最上层在最上面，一层一条甲板线，点不叠在一起")
	for sid: StringName in SIZES:
		var g := _chapter().map_source.resolve(5, sid)
		var lay := MapLayout.for_graph(g) as DeckMapLayout
		var rect := Rect2(Vector2.ZERO, lay.canvas_size(g))
		var pos := lay.positions(g, rect)
		t.eq(lay.planks(g, rect).size(), int(SIZES[sid][0]), "%s 甲板线" % sid)
		t.check(pos[g.entry_ids[0]].y < pos[g.goal_ids[0]].y, "入口在上，首领在下")
		var near := INF
		for a in pos:
			if not rect.has_point(pos[a]):
				t.check(false, "%s 点 %d 在画布外" % [sid, a])
			for b in pos:
				if a < b:
					near = minf(near, (pos[a] as Vector2).distance_to(pos[b]))
		t.check(near >= 100.0, "%s 最近的两个点隔 %.0f" % [sid, near])

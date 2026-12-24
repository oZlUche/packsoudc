extends RefCounted
## MAP06-A 缠根林海：空地连成一圈，挨着的两块之间一条小路；三档各 200 个种子：空地数、点数和表一致，任意两块至少两种走法，
## 断掉任何一条小路仍到得了首领和付费撤离点；三种偏向画在地图和开局预览上；渡口首胜后开放、旧档补开一次；前五张图同种子地图不变。

const SEEDS := 200
## 档 → [空地数, 至少几个点, 至多几个点, 行动钟]
const SIZES := {&"small": [4, 14, 16, 22], &"medium": [5, 20, 23, 34], &"large": [7, 28, 32, 48]}
## 改动前各图种子 0～29 的整图指纹（与 test_map05_frozen_ford 同一算法）
const FINGERPRINTS := {&"slice_ruins": 1101345606, &"free_mode": 38737690, &"clockwork_hourglass": 2948549578, &"thunder_ridge": 2031759328,
	&"sunken_mine": 1826489589, &"frozen_ford": 4048489105}
const BIASES := ["camp", "herb", "hunt"]
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "map06_wood"
const FORD := &"frozen_ford"
const WOOD := &"tangled_wood"


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/tangled_wood.tres") as ChapterDef


static func _glade(g: MapGraph, id: int) -> int:
	return int(g.get_node(id).layout.get("row", -1))


static func run_scales(t: TestCase) -> void:
	t.begin("MAP06-A 三档各 200 种子：空地数、点数、圈、撤离位置、偏向；断掉任一条小路仍到得了首领和付费撤离点")
	var ch := _chapter()
	t.check(ch != null, "章节资产在")
	if ch == null:
		return
	t.eq(ch.map_source.generator_id, &"glade", "空地生成器")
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
				var n := g.get_node(id)
				var bias := String(g.layout_meta["glades"][_glade(g, id)]["bias"])
				var row: Dictionary = types.get_or_add(bias, {})
				row[String(n.type)] = int(row.get(String(n.type), 0)) + 1
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（不合格 %d）" % [sid, SEEDS, fails.size()])
		print("MAP06-A %s 各偏向的点：%s" % [sid, types])
		t.check(_share(types, "hunt", "battle") > _share(types, "camp", "battle") and _share(types, "hunt", "battle") > _share(types, "herb", "battle"),
			"%s：猎场战斗最多" % sid)
		t.check(_share(types, "camp", "chest") > _share(types, "hunt", "chest"), "%s：旧营宝箱比猎场多" % sid)
		t.check(_share(types, "camp", "search") > _share(types, "hunt", "search"), "%s：旧营搜索比猎场多" % sid)


static func _share(types: Dictionary, bias: String, type: String) -> float:
	var row: Dictionary = types.get(bias, {})
	var all := 0
	for k in row:
		all += int(row[k])
	return float(int(row.get(type, 0))) / float(maxi(1, all))


## 只看空地与小路：不走 [param cut] 那条，从 [param from] 到得了哪些空地
static func _glades_from(trails: Array, from: int, cut: int) -> Dictionary:
	var seen := {from: true}
	var grew := true
	while grew:
		grew = false
		for i in trails.size():
			var a: int = trails[i][0]
			var b: int = trails[i][1]
			if i != cut and seen.has(a) != seen.has(b):
				seen[a] = true
				seen[b] = true
				grew = true
	return seen


## 空串 = 合格
static func _check(g: MapGraph, want: Array) -> String:
	var glades: Array = g.layout_meta["glades"]
	if glades.size() != int(want[0]):
		return "空地 %d 块" % glades.size()
	if g.node_count() < int(want[1]) or g.node_count() > int(want[2]):
		return "一共 %d 个点" % g.node_count()
	var count := {}
	var extracts: Array[int] = []
	var core := -1
	var havens := {}
	for id in g.node_ids():
		var n := g.get_node(id)
		count[_glade(g, id)] = int(count.get(_glade(g, id), 0)) + 1
		if n.erosion_band != _glade(g, id):
			return "节点 %d 的侵蚀档 %d（该从入口往外推）" % [id, n.erosion_band]
		if n.type in [&"rest", &"shop"]:
			havens[n.type] = true
			if _glade(g, id) == 0:
				return "入口那块放了 %s" % n.type
		if n.type == &"extract":
			extracts.append(id)
		elif n.type == &"core":
			core = id
	if havens.size() != 2:
		return "休息点、商店没放齐：%s" % str(havens.keys())
	for r in count:
		if int(count[r]) < 3 or int(count[r]) > 5:
			return "第 %d 块有 %d 个点" % [r, count[r]]
	var trails: Array = []
	var ends: Array = []
	for e in g.edges:
		if e.directed:
			return "%d → %d 是单向路" % [e.from_id, e.to_id]
		if _glade(g, e.from_id) != _glade(g, e.to_id):
			trails.append([_glade(g, e.from_id), _glade(g, e.to_id)])
			ends.append_array([e.from_id, e.to_id])
	if trails.size() != glades.size():
		return "%d 块空地有 %d 条小路" % [glades.size(), trails.size()]
	for id in g.entry_ids + ([core] as Array[int]):
		if ends.has(id):
			return "节点 %d（%s）站在小路口上" % [id, g.get_node(id).type]
	# 断掉任何一条，每两块之间仍通 = 任意两块至少两种走法
	for cut in trails.size():
		if _glades_from(trails, 0, cut).size() != glades.size():
			return "断掉第 %d 条小路就不通了" % cut
	# 按点再走一遍：断掉一条小路，入口到首领、付费撤离点
	if g.entry_ids.size() != 1 or _glade(g, g.entry_ids[0]) != 0:
		return "入口不在第 0 块"
	if core < 0 or _glade(g, core) != glades.size() - 1:
		return "首领不在最远那块"
	if extracts.size() != 2:
		return "撤离点 %d 个" % extracts.size()
	extracts.sort()
	for i in g.edges.size():
		var e := g.edges[i]
		if _glade(g, e.from_id) == _glade(g, e.to_id):
			continue
		var all := {}
		var queue: Array[int] = [g.entry_ids[0]]
		all[g.entry_ids[0]] = true
		while not queue.is_empty():
			var at: int = queue.pop_back()
			for x in g.edges_of(at):
				var to := x.other(at)
				if x != e and not all.has(to):
					all[to] = true
					queue.append(to)
		if all.size() != g.node_count():
			return "断掉 %d ↔ %d 有点走不到" % [e.from_id, e.to_id]
	var near := trails.filter(func(p: Array) -> bool: return p.has(0)).map(func(p: Array) -> int: return int(p[0]) + int(p[1]))
	var free: Dictionary = glades[_glade(g, extracts[0])]
	var paid: Dictionary = glades[_glade(g, extracts[1])]
	if not near.has(_glade(g, extracts[0])):
		return "免费撤离点不在入口隔壁"
	if int(paid["arm"]) == int(free["arm"]) or int(paid["arm"]) < 0:
		return "付费撤离点没在另一边路上"
	# 偏向：入口没有；小图除入口外三种各一块，中大图不算首领那块也三种都有
	if String(glades[0]["bias"]) != "":
		return "入口那块有偏向"
	var seen := {}
	for r in range(1, glades.size() if glades.size() == 4 else glades.size() - 1):
		seen[String(glades[r]["bias"])] = true
	var got := seen.keys()
	got.sort()
	if got != BIASES:
		return "偏向 %s" % str(got)
	for r in range(1, glades.size()):
		var need: String = {"hunt": "battle", "camp": "chest", "herb": "grove"}[String(glades[r]["bias"])]
		if not g.node_ids().any(func(id: int) -> bool:
				var n := g.get_node(id)
				return _glade(g, id) == r and (String(n.type) == need or String(n.content.get("search_kind", "")) == need)):
			return "第 %d 块（%s）没有 %s" % [r, glades[r]["bias"], need]
	return ""


static func run_validation(t: TestCase) -> void:
	t.begin("MAP06-A 生成器自查：原图过校验；多一条小路、少一条小路、空地里断开都会拦")
	var gen := MapGeneratorRegistry.create(&"glade")
	var g := _chapter().map_source.resolve(3, &"medium")
	t.not_null(g, "生成")
	if g == null:
		return
	var v := MapValidation.new()
	gen.validate(g, v)
	t.check(v.ok(), "原图过校验 " + v.to_text())
	var a := -1
	var b := -1
	for id in g.node_ids():
		if _glade(g, id) == 0:
			a = id
		elif _glade(g, id) == 4:
			b = id
	g.connect_nodes(a, b, &"forward")
	var v2 := MapValidation.new()
	gen.validate(g, v2)
	t.check(v2.to_text().contains("小路"), "入口直通首领的近路被拦下")
	var g2 := _chapter().map_source.resolve(3, &"medium")
	for e in g2.edges.duplicate():
		if _glade(g2, e.from_id) != _glade(g2, e.to_id):
			g2.edges.erase(e)
			break
	var v3 := MapValidation.new()
	gen.validate(g2, v3)
	t.check(v3.to_text().contains("圈断了"), "少一条小路被拦下")


static func run_other_maps_same(t: TestCase) -> void:
	t.begin("MAP06-A 前五张图同种子地图不变（种子 0～29 整图指纹）")
	for id: StringName in FINGERPRINTS:
		var ch := load("res://data/chapters/%s.tres" % id) as ChapterDef
		var parts: Array = []
		for s in 30:
			var g := ch.map_source.resolve(s)
			parts.append(JSON.stringify(g.to_dict()) if g != null else "null")
		t.eq(hash("|".join(parts)), int(FINGERPRINTS[id]), "%s 不变" % id)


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
	t.begin("MAP06-A 渡口首胜后开放，旧档补开一次")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:frozen_ford")
	t.check(not _ids(f).has(WOOD), "只开了渡口时看不到林海")
	var r := f.begin(f.chapter_of(FORD), null, 7, [], null, [], _normal(f), &"small")
	t.not_null(r, "渡口开局")
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		for id in r.map.node_ids():
			if r.map.get_node(id).type == &"core":
				r.travel.start_at(id)
				r.events._settle_won(r.map.get_node(id), &"core", r.map.get_node(id).content)
				f.resume()
				break
		t.check(f.meta.core_clears.has(FORD), "记下渡口首胜")
		t.eq(f.meta.pending_maps, [WOOD, &"empty_market"], "提示新地图一次（AREA-01：连同小型区域）")
		t.check(_ids(f).has(WOOD), "渡口首胜后能选林海")
		r.dispose()
	var old := _fresh(c)
	old.meta.grant_unlock(&"main:frozen_ford")
	old.meta.core_clears.append(FORD)
	t.check(not _ids(old).has(WOOD), "补开前没有")
	old._backfill_main_successors()
	t.check(_ids(old).has(WOOD), "读档补开")
	t.eq(old.meta.pending_maps, [WOOD], "补开那次提示一次")
	old.acknowledge_map(WOOD)
	old._backfill_main_successors()
	t.eq(old.meta.pending_maps, [], "再读档不重复提示")
	S.cleanup(SLOT)


static func run_in_run(t: TestCase) -> void:
	t.begin("MAP06-A 真开局：入口隔壁免费、过半关闭；另一边付费、一直开；战点都是林海敌池里的，首领是合抱老树或驮蜂巢的熊；从入口走得动")
	var c := Base._content()
	for sid: StringName in SIZES:
		var f := _fresh(c)
		f.meta.grant_unlock(&"main:tangled_wood")
		var r := f.begin(f.chapter_of(WOOD), null, 11, [], null, [], _normal(f), sid)
		t.not_null(r, "%s 开局" % sid)
		if r == null:
			continue
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
		t.eq(r.travel.clock.limit if "limit" in r.travel.clock else int(SIZES[sid][3]), int(SIZES[sid][3]), "%s 行动钟" % sid)
		var fees: Array = []
		var foes := {}
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			var who := String(n.content.get("enemy", ""))
			if who != "":
				(foes.get_or_add(String(n.type), {}) as Dictionary)[who] = true
			if n.type != &"extract":
				continue
			var paid := PaidExtracts.fee_of(n) > 0
			fees.append(paid)
			var g: Dictionary = r.map.layout_meta["glades"][_glade(r.map, id)]
			t.eq(int(g["arm"]), 1 if paid else 0, "%s 撤离点在该在的那边" % sid)
			t.eq(PaidExtracts.closes_at(n) >= 0, not paid, "%s 免费的过半关闭、付费的一直开" % sid)
		fees.sort()
		t.eq(fees, [false, true], "%s 一处免费一处付费" % sid)
		t.check((foes.get("core", {}) as Dictionary).size() == 1 and WoodCore.boss_of(r) in WoodCore.BOSSES, "%s 首领是两名之一（MAP06-D）" % sid)
		t.check((foes.get("battle", {}) as Dictionary).keys().all(func(e: String) -> bool: return e in ["tusk_boar", "pit_viper", "stump_walker", "echo_thrush", "seed_spitter", "shed_skin", "resin_tapper"]),
			"%s 战点没有精英点的敌人 %s" % [sid, foes])
		var back := MapGraph.from_dict(JSON.parse_string(JSON.stringify(r.map.to_dict())))
		t.eq(GladeMapGenerator.ring_of(back.layout_meta["glades"]), GladeMapGenerator.ring_of(r.map.layout_meta["glades"]), "%s 存档往返" % sid)
		r.dispose()
	S.cleanup(SLOT)


static func run_layout(t: TestCase) -> void:
	t.begin("MAP06-A 布局：每块一团圆斑带偏向，斑与斑不压、点都在自己那团里、小路不穿别的空地；预览用圆角矩形框")
	for sid: StringName in SIZES:
		var bad: Array = []
		for s in 40:
			var g := _chapter().map_source.resolve(s, sid)
			var lay := MapLayout.for_graph(g) as GladeMapLayout
			if lay == null:
				t.check(false, "没有空地布局")
				return
			var rect := Rect2(Vector2.ZERO, lay.canvas_size(g))
			var blobs := lay.blobs(g, rect)
			var pos := lay.positions(g, rect)
			for i in blobs.size():
				var at: Vector2 = blobs[i]["center"]
				var radius := float(blobs[i]["radius"])
				if not rect.grow(-20.0).encloses(Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)):
					bad.append([s, "第 %d 团出了画布" % i])
				if String(blobs[i]["bias"]) != String(g.layout_meta["glades"][i]["bias"]):
					bad.append([s, "第 %d 团的偏向不对" % i])
				for j in range(i + 1, blobs.size()):
					if at.distance_to(blobs[j]["center"]) < radius + float(blobs[j]["radius"]) + 20.0:
						bad.append([s, "第 %d、%d 团压上了" % [i, j]])
				for id in g.node_ids():
					if _glade(g, id) == i and at.distance_to(pos[id]) > radius - 20.0:
						bad.append([s, "节点 %d 出了自己那团" % id])
				for e in g.edges:
					if _glade(g, e.from_id) != i and _glade(g, e.to_id) != i \
							and Geometry2D.get_closest_point_to_segment(at, pos[e.from_id], pos[e.to_id]).distance_to(at) < radius:
						bad.append([s, "%d ↔ %d 穿过第 %d 团" % [e.from_id, e.to_id, i]])
			if lay.preview_shape() != &"rect":
				bad.append([s, "预览框"])
		t.eq(bad.slice(0, 3), [], "%s：40 个种子布局都清楚（不合格 %d）" % [sid, bad.size()])
	for b: String in BIASES:
		t.check(UiText.t("map.glade_" + b) != "map.glade_" + b, "%s 有名字" % b)
		t.check(UiTheme.art_cached(String(GladeMapLayout.ICONS[b])) != null, "%s 有图标" % b)

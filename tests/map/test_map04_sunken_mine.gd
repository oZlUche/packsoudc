extends RefCounted
## MAP04-A 沉根矿井：塔形倒着用（入口在最宽的底层、首领在最里头），上下都能走；侵蚀从最深处往入口推；
## 三档各 200 个种子：入口到得了两处撤离和首领，也走得回来；撤离在入口下一层（免费、过半关）与中间层（付费罐笼）；
## 山径首胜后开放、旧档补开；废墟、沙漏、山径同种子地图不变。

const SEEDS := 200
const ROWS := {&"small": 4, &"medium": 5, &"large": 6}
## 改动前（main af64ee6f9 + #3028）各图种子 0～29 的整图指纹（tools 临时脚本：hash("|".join(JSON(to_dict)))）
const FINGERPRINTS := {&"slice_ruins": 1101345606, &"free_mode": 38737690, &"clockwork_hourglass": 2948549578, &"thunder_ridge": 2031759328}
const S := preload("res://tests/run/flow_support.gd")
const Base := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "map04_mine"
const RIDGE := &"thunder_ridge"
const MINE := &"sunken_mine"


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/sunken_mine.tres") as ChapterDef


@warning_ignore("integer_division")
static func _extract_rows(rows: int) -> Array:
	return [1, maxi(2, rows / 2)]


static func run_scales(t: TestCase) -> void:
	t.begin("MAP04-A 三档规模各 200 种子：层数、首领在最里、两处撤离、来回都走得通、侵蚀从最深处起")
	var ch := _chapter()
	t.check(ch != null, "章节资产在")
	if ch == null:
		return
	var opts := ch.map_source.scale_options()
	t.eq(opts.map(func(o: Dictionary) -> String: return String(o["id"])), ["small", "medium", "large"], "开局屏三档")
	t.eq(opts.map(func(o: Dictionary) -> int: return int(o["step_limit"])), [24, 38, 54], "行动钟 24 / 38 / 54")
	for sid: StringName in ROWS:
		var rows: int = ROWS[sid]
		var fails: Array = []
		for s in SEEDS:
			var g := ch.map_source.resolve(s, sid)
			if g == null:
				fails.append([s, "生成失败 " + ch.map_source.last_error])
				continue
			var why := _check(g, rows)
			if why != "":
				fails.append([s, why])
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（层数 %d）" % [sid, SEEDS, rows])


## 空串 = 合格
static func _check(g: MapGraph, rows: int) -> String:
	var top := -1
	var extracts: Array[int] = []
	var core := -1
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("row", -1))
		top = maxi(top, r)
		if n.erosion_band != rows - 1 - r:
			return "节点 %d 在第 %d 层，侵蚀档 %d（该 %d）" % [id, r, n.erosion_band, rows - 1 - r]
		if n.type == &"extract":
			extracts.append(id)
		elif n.type == &"core":
			core = id
	if top != rows - 1:
		return "层数 %d" % (top + 1)
	if core < 0 or int(g.get_node(core).layout.get("row", -1)) != rows - 1:
		return "首领不在最里层"
	var got := extracts.map(func(id: int) -> int: return int(g.get_node(id).layout.get("row", -1)))
	got.sort()
	if got != _extract_rows(rows):
		return "撤离层 %s（该 %s）" % [got, _extract_rows(rows)]
	for e in g.entry_ids:
		if int(g.get_node(e).layout.get("row", -1)) != 0:
			return "入口 %d 不在最宽的底层" % e
		var dist := MapNavigator.distance_map(g, e)
		for goal in extracts + [core]:
			if not dist.has(goal):
				return "入口 %d 到不了 %d" % [e, goal]
			if not MapNavigator.distance_map(g, goal).has(e):
				return "%d 走不回入口 %d" % [goal, e]
	return ""


static func run_other_maps_same(t: TestCase) -> void:
	t.begin("MAP04-A 废墟、沙漏、山径同种子地图不变（种子 0～29 整图指纹）")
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
	t.begin("MAP04-A 山径首胜后开放，旧档补开一次")
	var c := Base._content()
	var f := _fresh(c)
	f.meta.grant_unlock(&"main:thunder_ridge")
	t.check(not _ids(f).has(MINE), "只开了山径时看不到矿井")
	var r := f.begin(f.chapter_of(RIDGE), null, 7, [], null, [], _normal(f), &"small")
	t.not_null(r, "山径开局")
	if r != null:
		f.pick_spawn(r.map.entry_ids[0])
		for id in r.map.node_ids():
			if r.map.get_node(id).type == &"core":
				r.travel.start_at(id)
				r.events._settle_won(r.map.get_node(id), &"core", r.map.get_node(id).content)
				f.resume()
				break
		t.check(f.meta.core_clears.has(RIDGE), "记下山径首胜")
		t.eq(f.meta.pending_maps, [MINE], "提示新地图一次")
		t.check(_ids(f).has(MINE), "山径首胜后能选矿井")
		r.dispose()
	var old := _fresh(c)
	old.meta.grant_unlock(&"main:thunder_ridge")
	old.meta.core_clears.append(RIDGE)
	t.check(not _ids(old).has(MINE), "补开前没有")
	old._backfill_main_successors()
	t.check(_ids(old).has(MINE), "读档补开")
	t.eq(old.meta.pending_maps, [MINE], "补开那次提示一次")
	old.acknowledge_map(MINE)
	old._backfill_main_successors()
	t.eq(old.meta.pending_maps, [], "再读档不重复提示")
	S.cleanup(SLOT)


static func run_extracts_in_run(t: TestCase) -> void:
	t.begin("MAP04-A 开局后：入口下一层免费、过半关闭；中间层付费罐笼一直开；侵蚀先到最深处")
	var c := Base._content()
	for sid: StringName in ROWS:
		var f := _fresh(c)
		f.meta.grant_unlock(&"main:sunken_mine")
		var r := f.begin(f.chapter_of(MINE), null, 11, [], null, [], _normal(f), sid)
		t.not_null(r, "%s 开局" % sid)
		if r == null:
			continue
		f.pick_spawn(r.map.entry_ids[0])
		S.settle(f)
		var rows := _extract_rows(int(ROWS[sid]))
		for id in r.map.node_ids():
			var n := r.map.get_node(id)
			if n.type != &"extract":
				continue
			var row := int(n.layout["row"])
			if row == rows[0]:
				t.eq(PaidExtracts.fee_of(n), 0, "%s 入口下一层免费" % sid)
				t.check(PaidExtracts.closes_at(n) >= 0, "%s 免费点过半关闭" % sid)
			else:
				t.check(PaidExtracts.fee_of(n) > 0, "%s 中间层付费" % sid)
				t.eq(PaidExtracts.closes_at(n), -1, "%s 罐笼一直开" % sid)
		t.check(bool(r.map.layout_meta.get("erosion_reversed", false)), "%s 侵蚀反向" % sid)
		r.dispose()
	S.cleanup(SLOT)

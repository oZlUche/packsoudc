extends RefCounted
## MAP03-A 雷鸣山径：塔形三档规模各 200 个种子都能生成；层数 4 / 5 / 6；撤离点两处（半山一处、山顶下一处）；
## 每个出生点顺着单向路走得到两个撤离点和山顶首领；材料点两处。

const SEEDS := 200
const ROWS := {&"small": 4, &"medium": 5, &"large": 6}


static func _chapter() -> ChapterDef:
	return load("res://data/chapters/thunder_ridge.tres") as ChapterDef


static func run_scales(t: TestCase) -> void:
	t.begin("MAP03-A 三档规模各 200 种子")
	var ch := _chapter()
	t.check(ch != null, "章节资产在")
	if ch == null:
		return
	var opts := ch.map_source.scale_options()
	t.eq(opts.map(func(o: Dictionary) -> String: return String(o["id"])), ["small", "medium", "large"], "开局屏三档")
	t.eq(opts.map(func(o: Dictionary) -> int: return int(o["step_limit"])), [18, 30, 44], "行动钟 18 / 30 / 44")
	for sid: StringName in ROWS:
		var rows: int = ROWS[sid]
		var fails: Array = []
		var counts := {}
		for s in SEEDS:
			var g := ch.map_source.resolve(s, sid)
			if g == null:
				fails.append([s, "生成失败 " + ch.map_source.last_error])
				continue
			var why := _check(g, rows)
			if why != "":
				fails.append([s, why])
			counts[g.node_ids().size()] = true
		t.eq(fails.slice(0, 3), [], "%s：%d 个种子全部合格（层数 %d、两处撤离、走得到首领）" % [sid, SEEDS, rows])


## 空串 = 合格
static func _check(g: MapGraph, rows: int) -> String:
	var top := -1
	var extracts: Array[int] = []
	var core := -1
	var mats := 0
	for id in g.node_ids():
		var n := g.get_node(id)
		var r := int(n.layout.get("row", -1))
		top = maxi(top, r)
		if n.type == &"extract":
			extracts.append(id)
		elif n.type == &"core":
			core = id
		if String(n.content.get("search_kind", "")) != "":
			mats += 1
	if top != rows - 1:
		return "层数 %d" % (top + 1)
	if core < 0 or int(g.get_node(core).layout.get("row", -1)) != rows - 1:
		return "首领不在塔尖"
	if extracts.size() != 2:
		return "撤离点 %d 个" % extracts.size()
	@warning_ignore("integer_division")
	var want := [(rows - 1) / 2, rows - 2]
	var got := extracts.map(func(id: int) -> int: return int(g.get_node(id).layout.get("row", -1)))
	got.sort()
	if got != want:
		return "撤离层 %s（该 %s）" % [got, want]
	if mats < 2:
		return "材料点 %d" % mats
	for e in g.entry_ids:
		var dist := MapNavigator.distance_map(g, e)
		for goal in extracts + [core]:
			if not dist.has(goal):
				return "出生点 %d 到不了 %d" % [e, goal]
	return ""

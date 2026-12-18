extends RefCounted
## MOD-205：搜索节点计数与实际搜索次数分离。真开搜索会话：首次开即退、同点多次、异点、资源点、独立发掘、遇敌（会话还开着）再开、
## 两次存读、新局同号；对照原版 tally.searches 与计分输入；查询不动随机流与收获；旧档缺集合单列。

const K := preload("res://core/run/mod_205/mod205_keys.gd")
const M := preload("res://core/run/mod_205/mod205_tally.gd")


static func _run(p_seed: int = 7) -> RunState:
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := RunState.start(c.chapter, p_seed, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	s.meta = MetaState.new()
	return s


static func _search_nodes(s: RunState) -> Array:
	var out: Array = []
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search":
			out.append(n)
	return out


## 原版入口打开搜索点；返回会话（可能 null）
static func _open(s: RunState, n: MapNode) -> SearchSession:
	s.events._open_search(n, false)
	return s.events.current_search


static func _leave(s: RunState) -> void:
	var cur := s.events.current_search
	if cur != null:
		cur.leave()


static func run_counts(t: TestCase) -> void:
	t.begin("MOD-205 · 首次开即退记 1；同点再开不加；异点加；会话开着再开不加；每一次都先问 would_count，结果与原版计数一致")
	var s := _run()
	var spots := _search_nodes(s)
	t.check(spots.size() >= 2, "地图上有 %d 个搜索点" % spots.size())
	var a: MapNode = spots[0]
	var b: MapNode = spots[1]
	var w := M.would_count(s, a, null)
	t.eq(w["why"], "new", "A 没翻过：new")
	_open(s, a)
	_leave(s)
	t.eq(int(s.tally.get("searches", 0)), 1, "开即退：原版记 1")
	t.eq(int(a.content.get("searches", 0)), 0, "实际一下没搜")
	t.eq(M.would_count(s, a, null)["why"], "already", "A 再开：already")
	_open(s, a)
	var cur := s.events.current_search
	if cur != null and cur.can_search():
		cur.search()
	_open(s, a)
	t.eq(int(s.tally["searches"]), 1, "同点再开、会话开着再开：都不加")
	_leave(s)
	_open(s, b)
	_leave(s)
	var f := M.facts(s)
	t.eq([f["searches"], f["nodes"].size(), f["status"], f["score_input"]], [2, 2, "ok", 2], "异点：2，集合与计数一致")
	t.eq(f["score_input"], RunResult.estimate(s).searches, "计分输入同原版")


static func run_resource_and_dig(t: TestCase) -> void:
	t.begin("MOD-205 · 资源点照常计 1；独立发掘不计（detached），发掘之后再正常开才计")
	var s := _run()
	var spots := _search_nodes(s)
	var res: MapNode = null
	for n in spots:
		if ResourceNodes.is_resource(n):
			res = n
	t.check(res != null, "地图上有资源点")
	if res != null:
		_open(s, res)
		_leave(s)
		t.eq(M.facts(s)["rows"][0]["kind"], "resource", "资源点：明细标 resource")
	var before := int(s.tally.get("searches", 0))
	var spot: MapNode = spots[spots.size() - 1]
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var dig := s.events.open_dig(spot, [], rng)
	t.not_null(dig, "开了发掘")
	t.eq(M.would_count(s, spot, dig)["why"], "detached", "发掘：detached")
	_leave(s)
	t.eq(int(s.tally.get("searches", 0)), before, "发掘不加搜点数（同原版）")
	_open(s, spot)
	_leave(s)
	t.eq(int(s.tally["searches"]), before + 1, "之后正常开：加 1")


static func run_rng_untouched(t: TestCase) -> void:
	t.begin("MOD-205 · 查询只读：同种子两局，一局每步都查，另一局不查，搜出的东西与计数相同；查询前后局档逐字节相同")
	var x := _run(11)
	var y := _run(11)
	var nx: MapNode = _search_nodes(x)[0]
	var ny: MapNode = _search_nodes(y)[0]
	M.would_count(x, nx, null)
	M.facts(x)
	var sx := _open(x, nx)
	var sy := _open(y, ny)
	M.facts(x)
	var gx: Array = []
	var gy: Array = []
	for i in 3:
		if sx != null and sx.active and sx.can_search():
			gx.append(sx.search().get("found", []))
			M.facts(x)
		if sy != null and sy.active and sy.can_search():
			gy.append(sy.search().get("found", []))
	t.eq(str(gx), str(gy), "搜出的东西一样")
	_leave(x)
	_leave(y)
	var snap := JSON.stringify(x.to_dict())
	M.facts(x)
	M.would_count(x, nx, null)
	M.read_save(x.to_dict())
	t.eq(JSON.stringify(x.to_dict()), snap, "查询前后局档逐字节一样")
	t.eq([int(x.tally["searches"]), x.searched_nodes.keys()], [int(y.tally["searches"]), y.searched_nodes.keys()], "两局计数一样")


static func run_saves(t: TestCase) -> void:
	t.begin("MOD-205 · 两次存读集合与计数不变；新局同号点不串；旧档缺集合单列 missing_set，不猜")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var s := _run()
	var spots := _search_nodes(s)
	_open(s, spots[0])
	_leave(s)
	var f0 := M.facts(s)
	var back := s
	for turn in 2:
		back = RunState.from_dict(JSON.parse_string(JSON.stringify(back.to_dict())), c.chapter, c.items, c.enemies, c.sets)
		var fb := M.facts(back)
		t.eq([fb["nodes"], fb["searches"]], [f0["nodes"], f0["searches"]], "第 %d 次读回：集合与计数不变" % (turn + 1))
		t.eq(M.would_count(back, back.map.get_node(int(f0["nodes"][0])), null)["why"], "already", "第 %d 次读回：翻过的还是 already" % (turn + 1))
	var fresh := _run()
	t.eq([M.facts(fresh)["nodes"], M.would_count(fresh, fresh.map.get_node(int(f0["nodes"][0])), null)["why"]], [[], "new"], "新局同号点：new，不串")
	var d: Dictionary = JSON.parse_string(JSON.stringify(s.to_dict()))
	t.eq(M.read_save(d)["status"], "ok", "现档：ok")
	d.erase("searched_nodes")
	var old := M.read_save(d)
	t.eq([old["has_set"], old["status"], old["searches"], old["nodes"]], [false, "missing_set", 1, []], "旧档缺集合：单列，原样报 tally，不猜")
	d["searched_nodes"] = [1, 2]
	t.eq(M.read_save(d)["status"], "mismatch", "集合与计数对不上：mismatch")


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-205 · 明细开关：关 / 坏值只去明细，计数与计分输入不变")
	var s := _run()
	_open(s, _search_nodes(s)[0])
	_leave(s)
	var on := M.facts(s)
	var off := M.facts(s, {K.KEY: false})
	var bad := M.facts(s, {K.KEY: 0})
	t.eq((on["rows"] as Array).size(), 1, "开：一行明细")
	t.eq([off["rows"], off["score_input"], off["nodes"]], [[], on["score_input"], on["nodes"]], "关：没明细，计数不变")
	t.eq([bad["assist"], bad["assist_why"]], [false, "bad_value"], "坏值：只停明细")

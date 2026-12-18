extends RefCounted
## MOD-305：多猎手出生点和领地重叠。真局（free_mode，只开猎手机制、还没出现）：逐只预算家点再调原 spawn 按 uid 对照；
## 点位不足、最低距离放宽、多只同距、半径非正、自身领地边界、别的猎手占点、领地相交、死亡后释放；读回后家点位置领地与首步相同；重复查看不重生。

const K := preload("res://core/run/mod_305/mod305_keys.gd")
const M := preload("res://core/run/mod_305/mod305_homes.gd")
const H := preload("res://tests/run/test_hunters.gd")


## 开一局还没出现的：count 只、离玩家至少 min_dist、领地半径 radius
static func _setup(count: int, min_dist: float, radius: float) -> Dictionary:
	var c := H._content()
	var defs := H._copy_defs(c.hunter_defs)
	var id: StringName = H._first_def(c).id
	var def: HunterDef = defs[id]
	def.speed = 0
	def.engage_range = 0.0
	def.territory_radius = radius
	var diff := H._difficulty([id] as Array[StringName], count, min_dist, 999)
	var s := H._start(c, defs, diff)
	if s == null or s.hunters == null:
		return {}
	(diff.mechanics[0] as HunterMechanic).count_by_scale[String(s.scale_id())] = count
	return {"c": c, "s": s, "diff": diff, "defs": defs, "def": def, "sys": s.hunters}


static func _homes(sys: HunterSystem) -> Array:
	var out: Array = []
	for h in sys.hunters:
		out.append([h.uid, h.home_id, h.node_id, Array(h.territory)])
	return out


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-305 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: 2}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.plan_spawn(null, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.view(null)["why"], "no_system", "没有系统")


static func run_spawn(t: TestCase) -> void:
	t.begin("MOD-305 · 逐只预算家点 = 原 spawn；同距取先到的；重复查看不重生")
	var su := _setup(3, 3.0, 2.0)
	t.check(not su.is_empty(), "开得了局")
	if su.is_empty():
		return
	var sys: HunterSystem = su["sys"]
	t.check(not sys.has_spawned, "还没出现")
	t.eq(M.view(sys)["why"], "not_spawned", "没出现：不列")
	var rng0 := sys.run.rng.index_of(HunterSystem.STREAM)
	var p := M.plan_spawn(sys)
	t.eq([p["why"], (p["rows"] as Array).size()], ["ok", 3], "预算三只")
	t.eq(sys.run.rng.index_of(HunterSystem.STREAM), rng0, "预算不取随机数")
	t.check(not sys.has_spawned and sys.hunters.is_empty(), "预算不生成")
	var prev: Array = [sys.player_node()]
	for row in p["rows"]:
		t.check(row["same"], "第 %d 只：与原 _farthest_node 同（%d）" % [row["index"], row["home"]])
		t.eq(row["taken"], prev, "第 %d 只：已占 = 玩家 + 前序家点" % row["index"])
		t.eq(row["home"], row["ties"][0] if not (row["ties"] as Array).is_empty() else row["home"], "第 %d 只：同距取先到的（并列 %d 个）" % [row["index"], (row["ties"] as Array).size()])
		prev = prev + [row["home"]]
	sys.spawn()
	var real := _homes(sys)
	t.eq(real.size(), 3, "原 spawn 生成三只")
	for i in real.size():
		var row: Dictionary = p["rows"][i]
		t.eq([real[i][1], real[i][3]], [row["home"], row["territory"]], "uid %d：家点与领地与预算相同" % real[i][0])
	var v := M.view(sys)
	t.check(v["same"], "可走集合与原 allowed_moves 相同")
	t.eq(M.plan_spawn(sys)["why"], "spawned", "已出现：不再预算")
	M.view(sys)
	t.eq(_homes(sys), real, "重复查看不重生、不动位置")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-305 · 点位不足、最低距离放宽、半径非正")
	var big := _setup(1, 3.0, 1.0)
	if big.is_empty():
		t.check(false, "开不了局")
		return
	var n: int = (big["s"] as RunState).map.node_count()
	var many := _setup(n + 2, 0.0, 0.0)
	var pm := M.plan_spawn(many["sys"])
	var last: Dictionary = (pm["rows"] as Array).back()
	t.eq(last["why"], "no_node", "点位不足：最后一只没有点")
	t.eq(last["real"], -1, "原 _farthest_node 也给 -1")
	t.eq((pm["rows"] as Array).size(), n, "只排出 %d 只（玩家占一点）就停" % (n - 1))
	(many["sys"] as HunterSystem).spawn()
	t.eq((many["sys"] as HunterSystem).hunters.size(), n - 1, "原 spawn 也停在 %d 只" % (n - 1))
	var far := _setup(2, 999.0, 0.0)
	var pf := M.plan_spawn(far["sys"])
	for row in pf["rows"]:
		t.eq([row["why"], row["same"]], ["relaxed", true], "最低距离 999 达不到：放宽，与原版同")
	var zero := _setup(1, 3.0, 0.0)
	var pz := M.plan_spawn(zero["sys"])
	t.eq([pz["rows"][0]["whole_map"], pz["rows"][0]["territory"]], [true, []], "半径 0：领地空 = 整张图")
	var neg := _setup(1, 3.0, -2.0)
	t.eq(M.plan_spawn(neg["sys"])["rows"][0]["territory"], [], "半径负：同样整张图")


static func run_overlap(t: TestCase) -> void:
	t.begin("MOD-305 · 自身领地边界、别的猎手占点、领地相交、死亡后释放")
	# 领地相交：两只半径大的
	var su := _setup(2, 0.0, 3.0)
	var sys: HunterSystem = su["sys"]
	sys.spawn()
	var a: Hunter = sys.hunters[0]
	var b: Hunter = sys.hunters[1]
	var v := M.view(sys)
	var shared: Array = []
	for id in a.territory:
		if b.territory.has(id):
			shared.append(id)
	var listed: Array = v["rows"][0]["overlaps"][0]["shared"] if not (v["rows"][0]["overlaps"] as Array).is_empty() else []
	t.check(not shared.is_empty(), "两只领地确有相交")
	t.eq(listed, shared, "领地相交的点列出（%d 个）" % shared.size())
	for m in v["rows"][0]["moves"]:
		if shared.has(m["id"]) and m["ok"] == false:
			t.check(m["why"] in ["other_territory", "occupied"], "相交点 %d：被对方领地或站位挡住" % m["id"])
	t.check(v["same"], "与原 allowed_moves 相同")
	# 自身领地边界：把 a 放到领地边上，往外的相邻点 outside_own
	var edge := -1
	for id in a.territory:
		if sys.metric.distance(a.home_id, id) == float(su["def"].territory_radius):
			edge = id
			break
	t.check(edge >= 0, "找到领地边上的点")
	if edge >= 0:
		a.node_id = edge
		b.alive = false
		var ve := M.view(sys)
		var out_ok := false
		for m in ve["rows"][0]["moves"]:
			if m["why"] == "outside_own":
				out_ok = true
				t.check(not a.territory.has(m["id"]), "点 %d 不在自己领地里" % m["id"])
		t.check(out_ok, "领地边上：有往外的相邻点被拦（outside_own）")
		t.check(ve["same"], "与原 allowed_moves 相同")
		b.alive = true
	# 别的猎手占点、死后释放：两只都整张图
	var su2 := _setup(2, 0.0, 0.0)
	var sys2: HunterSystem = su2["sys"]
	sys2.spawn()
	var x: Hunter = sys2.hunters[0]
	var y: Hunter = sys2.hunters[1]
	var nb: int = sys2.run.map.neighbors(x.node_id)[0]
	y.node_id = nb
	var vo := M.view(sys2)
	var hit: Dictionary = {}
	for m in vo["rows"][0]["moves"]:
		if m["id"] == nb:
			hit = m
	t.eq([hit.get("ok"), hit.get("why"), hit.get("by")], [false, "occupied", y.uid], "相邻点被另一只站着：occupied")
	t.check(vo["same"], "与原 allowed_moves 相同")
	y.alive = false
	var vd := M.view(sys2)
	t.check((vd["rows"][0]["allowed"] as Array).has(nb), "另一只死了：那个点放出来")
	t.eq([vd["rows"][1]["alive"], vd["rows"][1].has("moves")], [false, false], "死了的不列可走集合")
	t.check(vd["same"], "与原 allowed_moves 相同")


static func run_readback(t: TestCase) -> void:
	t.begin("MOD-305 · 读回后家点、位置、领地相同，首步相同")
	var su := _setup(2, 3.0, 2.0)
	var s: RunState = su["s"]
	var sys: HunterSystem = su["sys"]
	sys.spawn()
	var c: TestSupport.Content = su["c"]
	var s2 := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, c.items, c.enemies, c.sets)
	s2.difficulty = su["diff"]
	s2.hunter_defs = su["defs"]
	s2.install_modules()
	var sys2 := s2.hunters
	t.not_null(sys2, "读回后猎手系统装上了")
	if sys2 == null:
		return
	t.eq(_homes(sys2), _homes(sys), "读回：uid、家点、位置、领地相同")
	t.eq(M.view(sys2)["rows"].map(func(r: Dictionary) -> Array: return r.get("allowed", [])), M.view(sys)["rows"].map(func(r: Dictionary) -> Array: return r.get("allowed", [])), "读回：可走集合相同")
	(su["def"] as HunterDef).speed = 1
	for i in sys.hunters.size():
		sys._move(sys.hunters[i])
		sys2._move(sys2.hunters[i])
	t.eq(_homes(sys2), _homes(sys), "首步之后位置相同")
	t.eq(s2.rng.index_of(HunterSystem.STREAM), s.rng.index_of(HunterSystem.STREAM), "随机流序号相同")

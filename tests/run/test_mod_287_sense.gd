extends RefCounted
## MOD-287：猎手感知距离与坐标回退。真猎手系统（绝对模式）：直线最近与步数最近落在不同点，注入坐标前后、只缺一端、同点、等距、
## 断路、恰在感知边界、切图复用点号；逐项对照原 closest / farthest / senses_player，查询不动随机流与存档；读档后重新注入坐标再比。

const K := preload("res://core/run/mod_287/mod287_keys.gd")
const M := preload("res://core/run/mod_287/mod287_sense.gd")
const H := preload("res://tests/run/test_hunters.gd")


static func _setup() -> Dictionary:
	var c := H._content()
	var defs := H._copy_defs(c.hunter_defs)
	var id: StringName = H._first_def(c).id
	(defs[id] as HunterDef).speed = 0
	(defs[id] as HunterDef).engage_range = 0.0
	var diff := H._difficulty([id] as Array[StringName])
	(diff.mechanics[0] as HunterMechanic).metric = MapMetric.ABSOLUTE
	var s := H._start(c, defs, diff)
	if s == null or not H._step_once(s) or s.hunters == null or s.hunters.alive().is_empty():
		return {}
	s.events.pending = {}
	return {"c": c, "s": s, "diff": diff, "defs": defs, "h": s.hunters.alive()[0]}


## 玩家脚下 p、一步的 a、三步以上的 b、两步的 e（不给坐标）
static func _picks(s: RunState) -> Dictionary:
	var p := s.travel.current_id
	var dist := MapNavigator.distance_map(s.map, p)
	var out := {"p": p, "a": -1, "b": -1, "e": -1}
	for id in s.map.node_ids():
		var d := int(dist.get(id, 1 << 20))
		if d == 1 and out["a"] < 0:
			out["a"] = id
		elif d == 2 and out["e"] < 0:
			out["e"] = id
		elif d >= 3 and d < (1 << 20) and out["b"] < 0:
			out["b"] = id
	return out


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-287 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: "abs"}) == {"on": false, "why": "bad_value"}, "字符串：只停这一项")
	t.check(M.choose(null, [] as Array[int], 0, false, {K.KEY: false}) == {"on": false, "why": "set"}, "关了只给开关结果")


static func run_choose(t: TestCase) -> void:
	t.begin("MOD-287 · 选点：注入坐标前按步数、注入后按直线；只缺一端退回步数；同点、等距；与原入口逐项相同；不动随机流")
	var su := _setup()
	t.check(not su.is_empty(), "开局、猎手出来了")
	if su.is_empty():
		return
	var s: RunState = su["s"]
	var hs := s.hunters
	var k := _picks(s)
	t.check(k["a"] >= 0 and k["b"] >= 0 and k["e"] >= 0, "脚下 %d、一步 %d、两步 %d、三步以上 %d" % [k["p"], k["a"], k["e"], k["b"]])
	if k["a"] < 0 or k["b"] < 0 or k["e"] < 0:
		return
	var rng_before := s.rng.index_of(HunterSystem.STREAM)
	var save_before := JSON.stringify(s.to_dict())
	var opts: Array[int] = [k["a"], k["b"]]
	var v0 := M.choose(hs, opts, k["b"])
	t.eq([v0["pick"], (v0["rows"] as Array)[1]["via"], v0["metric"]["source"]], [k["a"], "steps", "none"], "没注入坐标：按步数，一步那点最近")
	t.eq(v0["pick"], hs.closest_to_player(opts, k["b"]), "与原 closest 相同")
	var pos := {}
	for id in s.map.node_ids():
		pos[id] = Vector2(50, 50)
	pos[k["p"]] = Vector2(0, 0)
	pos[k["a"]] = Vector2(5, 0)
	pos[k["b"]] = Vector2(1, 0)
	pos.erase(k["e"])
	s.map_positions = pos
	var vp := M.choose(hs, opts, k["b"])
	t.eq([vp["metric"]["inject_pending"], vp["pick"]], [true, k["a"]], "图有坐标、系统还没注入：标出待注入，仍按步数（与原版一致）")
	hs.metric.set_positions(pos)
	var v1 := M.choose(hs, opts, k["a"])
	t.eq([v1["pick"], (v1["rows"] as Array)[2]["via"], v1["metric"]["source"]], [k["b"], "absolute", "system"], "注入后：直线最近的是三步那点")
	t.eq(v1["pick"], hs.closest_to_player(opts, k["a"]), "与原 closest 相同")
	var far := M.choose(hs, opts, k["b"], true)
	t.eq(far["pick"], hs.farthest_from_player(opts, k["b"]), "最远：与原 farthest 相同（%d）" % far["pick"])
	var half: Array[int] = [k["e"], k["a"]]
	var v2 := M.choose(hs, half, k["a"])
	t.eq([(v2["rows"] as Array)[1]["via"], (v2["rows"] as Array)[1]["d"]], ["steps", 2.0], "只缺一端：退回步数 2")
	t.eq(v2["pick"], hs.closest_to_player(half, k["a"]), "与原入口相同（直线 5 vs 步数 2 → %d）" % v2["pick"])
	var same: Array[int] = [k["p"]]
	var v3 := M.choose(hs, same, k["a"])
	t.eq([v3["pick"], v3["d"], (v3["rows"] as Array)[1]["via"]], [k["p"], 0.0, "same"], "同点：距离 0")
	pos[k["b"]] = Vector2(0, 5)
	pos[k["a"]] = Vector2(5, 0)
	var tie: Array[int] = [k["a"], k["b"]]
	var v4 := M.choose(hs, tie, k["a"])
	t.eq([v4["pick"], v4["ties"]], [k["a"], [k["b"]]], "等距：留先到的，后来的记为并列")
	t.eq(v4["pick"], hs.closest_to_player(tie, k["a"]), "与原入口相同")
	t.eq([s.rng.index_of(HunterSystem.STREAM)], [rng_before], "查询不取猎手随机流")
	s.map_positions = {}
	hs.metric.set_positions({})
	t.eq(JSON.stringify(s.to_dict()), save_before, "存档不变")


static func run_sense(t: TestCase) -> void:
	t.begin("MOD-287 · 感知：恰在边界算感知到、差一点算没有；与原 senses_player 相同")
	var su := _setup()
	if su.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = su["s"]
	var hs := s.hunters
	var h: Hunter = su["h"]
	var def := hs.def_of(h)
	var d := hs.distance_to_player(h)
	var keep := def.sense_range
	var mult := s.buff_context().sense_mult
	t.check(mult > 0.0, "感知倍率 %.2f" % mult)
	def.sense_range = d / mult
	var on := M.sense(hs, h)
	t.eq([on["senses"], on["edge"], on["senses"] == hs.senses_player(h)], [true, true, true], "恰在边界（距离 %.1f）：感知到，与原版同" % d)
	def.sense_range = d / mult - 0.5
	var off := M.sense(hs, h)
	t.eq([off["senses"], off["senses"] == hs.senses_player(h)], [false, true], "差半步：没有，与原版同")
	def.sense_range = keep
	t.eq(on["via"], "steps" if hs.metric.positions.is_empty() else "absolute", "没注入坐标时按步数")


static func run_unreachable(t: TestCase) -> void:
	t.begin("MOD-287 · 断路：到不了的点按很大的数，原度量同样")
	var g := MapGraph.new()
	for i in 4:
		var n := MapNode.new()
		n.id = i
		g.add_node(n)
	g.connect_nodes(0, 1)
	g.connect_nodes(1, 2)
	var m := MapMetric.new(g, MapMetric.ABSOLUTE)
	m.set_positions({0: Vector2(0, 0), 3: Vector2(1, 0)})
	var p := M.pair(m, 0, 2)
	t.eq([p["via"], p["d"]], ["steps", 2.0], "缺一端坐标：步数 2")
	var q := M.pair(m, 0, 3)
	t.eq([q["via"], q["d"]], ["absolute", 1.0], "两端都有坐标：直线 1，哪怕图上不通")
	var m2 := MapMetric.new(g, MapMetric.STEPS)
	var r := M.pair(m2, 0, 3)
	t.eq([r["via"], r["d"], r["d"] == m2.distance(0, 3)], ["unreachable", float(1 << 20), true], "步数模式到不了：很大的数，与原度量同")


static func run_switch_reload(t: TestCase) -> void:
	t.begin("MOD-287 · 切图复用点号：不沿用旧图步数；读档后重新注入坐标再比")
	var su := _setup()
	if su.is_empty():
		t.check(false, "开局")
		return
	var s: RunState = su["s"]
	var hs := s.hunters
	var c: TestSupport.Content = su["c"]
	var other: RunState = null
	for seed_ in range(41, 80):
		other = RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets)
		if other != null and other.map.has_node(s.travel.current_id):
			break
	t.check(other != null, "另一张图")
	if other == null:
		return
	var p := s.travel.current_id
	var stale := 0
	var fresh_ok := 0
	var old_map := s.map
	for id in old_map.node_ids():
		hs.metric.steps(p, id)     # 原度量把旧图的步数缓存起来
	s.map = other.map
	var mf := M.metric_for(hs)
	t.eq([mf["rebuilt"], mf["source"]], [true, "none"], "切图：服务另建度量（旧坐标不带过来）")
	var want := MapNavigator.distance_map(other.map, p)
	for id in other.map.node_ids():
		var mine := int(M.pair(mf["metric"], p, id)["steps"])
		if mine == int(want.get(id, 1 << 20)) or (id == p and mine == 0):
			fresh_ok += 1
		if hs.metric.steps(p, id) != int(want.get(id, 1 << 20)) and id != p:
			stale += 1
	t.eq(fresh_ok, other.map.node_ids().size(), "新图每个点的步数按新图算")
	t.check(stale > 0, "对照：原度量还拿着旧图的步数（%d 个点不同）" % stale)
	s.map = old_map
	# 读档：坐标不存档，系统重装后要重新注入
	var k := _picks(s)
	var pos := {k["p"]: Vector2(0, 0), k["a"]: Vector2(5, 0), k["b"]: Vector2(1, 0)}
	s.map_positions = pos
	hs.metric.set_positions(pos)
	var opts: Array[int] = [k["a"], k["b"]]
	var before := M.choose(hs, opts, k["a"])
	var s2 := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, c.items, c.enemies, c.sets)
	s2.difficulty = su["diff"]
	s2.hunter_defs = su["defs"]
	s2.install_modules()
	var hs2 := s2.hunters
	t.not_null(hs2, "读回后猎手系统装上了")
	if hs2 == null:
		return
	var r1 := M.choose(hs2, opts, k["a"])
	t.eq([r1["metric"]["source"], r1["pick"], r1["pick"] == hs2.closest_to_player(opts, k["a"])], ["none", k["a"], true], "读回、未注入：按步数，与原版同")
	s2.map_positions = pos
	hs2.metric.set_positions(pos)
	var r2 := M.choose(hs2, opts, k["a"])
	t.eq([r2["pick"], r2["pick"] == hs2.closest_to_player(opts, k["a"]), r2["pick"] == before["pick"]], [k["b"], true, true], "重新注入后：与存档前、与原版都相同")

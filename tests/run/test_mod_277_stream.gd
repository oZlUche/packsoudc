extends RefCounted
## MOD-277：局内独立随机流的预演与续接。真实调用方：猎手系统 HunterSystem.rng()（hunters 流）与侵蚀结算 ErosionField.settle（erosion 流）。
## 两条流交错取用，连续跑与中途两轮存读逐次相同；只多取一条流另一条不变；预演、取消、重复提交、切局不偷耗；服务与原调用逐项比种子与结果。

const K := preload("res://core/run/mod_277/mod277_keys.gd")
const M := preload("res://core/run/mod_277/mod277_stream.gd")
const OPS := "HEHHEHEEH"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["difficulties"])


static func _difficulty() -> DifficultyDef:
	var d := DifficultyDef.new()
	d.id = &"probe_mod277"
	var m := ErosionMechanic.new()
	m.first_at_action = 1
	m.interval_actions = 100
	m.warn_lead_actions = 1
	d.mechanics.append(m)
	return d


static func _start(c: TestSupport.Content, diff: DifficultyDef, seed_: int = 7) -> RunState:
	var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword", &"knife"] as Array[StringName], {}, [] as Array[StringName], null, [], diff)
	if s == null:
		return null
	s.pick_spawn(s.map.entry_ids[0])
	var moves := s.travel.available_moves()
	if not moves.is_empty():
		s.step_to(moves[0])
		s.close_sessions()
	return s


static func _eroded(s: RunState) -> int:
	var f := s.travel.erosion as ErosionField
	if f == null:
		return -1
	for id in s.map.node_ids():
		if f.is_eroded(s.map.get_node(id)):
			return id
	return -1


static func _reload(s: RunState, c: TestSupport.Content, diff: DifficultyDef) -> RunState:
	var s2 := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	s2.difficulty = diff     # 读档只记难度编号，难度对象与机制由宿主接回
	s2.install_modules()
	return s2


## 一次真实取用：H = 猎手 rng() 的第一个 randi；E = 侵蚀结算前后 erosion 流的序号
static func _op(s: RunState, op: String, node_id: int) -> String:
	if op == "H":
		var hs := HunterSystem.new()
		hs.run = s
		return "H%d" % hs.rng().randi()
	var before := s.rng.index_of(ErosionField.STREAM)
	(s.travel.erosion as ErosionField).settle(s.map.get_node(node_id), false)
	return "E%d+%d" % [before, s.rng.index_of(ErosionField.STREAM) - before]


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-277 · 开关：缺键开着、布尔照用、别的值只停这一项")
	t.check(K.resolve({}) == {"on": true, "why": "default"}, "缺键 = 开着")
	t.check(K.resolve({K.KEY: false}) == {"on": false, "why": "set"}, "布尔 false 关")
	t.check(K.resolve({K.KEY: true}) == {"on": true, "why": "set"}, "布尔 true 开")
	t.check(K.resolve({K.KEY: [1]}) == {"on": false, "why": "bad_value"}, "数组：只停这一项")
	var rr := RunRNG.new(3)
	var p := M.preview(rr, &"hunters", 1, {K.KEY: false})
	t.check(p == {"on": false, "why": "set"} and M.take(rr, p)["why"] == "off" and rr.index_of(&"hunters") == 0, "关了只给开关结果，取用被拒，真流不动")


static func run_derive(t: TestCase) -> void:
	t.begin("MOD-277 · 派生：服务的种子与原 RunRNG.next 逐次相同；预演不动真流")
	var bad := 0
	for seed_ in [0, 7, -3, 123456789]:
		for stream in [&"hunters", &"erosion", &"probe"]:
			var rr := RunRNG.new(seed_)
			var p := M.preview(rr, stream, 6)
			if rr.index_of(stream) != 0 or JSON.stringify(rr.to_dict()) != JSON.stringify(RunRNG.new(seed_).to_dict()):
				bad += 1
			for i in range(6):
				var g := rr.next(stream)
				if int(g.seed) != M.seed_at(seed_, stream, i) or int(g.seed) != int((p["seeds"] as Array)[i]) or int(g.randi()) != int((p["firsts"] as Array)[i]):
					bad += 1
	t.eq(bad, 0, "4 个局种 × 3 条流 × 6 次，种子与首个结果逐一相同，预演后真流原样")


static func run_interleave(t: TestCase) -> void:
	t.begin("MOD-277 · 真实调用方两条流交错：连续跑 = 中途两轮存读；只多取一条流另一条不变")
	var c := _content()
	var diff := _difficulty()
	var a := _start(c, diff)
	var b := _start(c, diff)
	t.check(a != null and b != null, "开两局同种子")
	if a == null or b == null:
		return
	var node := _eroded(a)
	t.check(node >= 0 and node == _eroded(b), "有被侵蚀的点（%d）" % node)
	if node < 0:
		return
	var seq_a: Array[String] = []
	var seq_b: Array[String] = []
	var reloads := 0
	for i in OPS.length():
		seq_a.append(_op(a, OPS[i], node))
		if i == 2 or i == 5:
			b = _reload(b, c, diff)
			reloads += 1
		seq_b.append(_op(b, OPS[i], node))
	t.eq(reloads, 2, "中途存读两轮")
	t.eq(seq_b, seq_a, "逐次相同（%s）" % ",".join(seq_a))
	t.check(not seq_a.has("E0+0") and seq_a.filter(func(x: String) -> bool: return x.begins_with("E") and not x.ends_with("+1")).is_empty(), "每次侵蚀结算正好取一次")
	t.eq([a.rng.index_of(&"hunters"), a.rng.index_of(&"erosion")], [b.rng.index_of(&"hunters"), b.rng.index_of(&"erosion")], "两局计数相同")
	# 只多取 hunters：erosion 下一次不变
	var e_next := M.preview(a.rng, &"erosion")
	var hs := HunterSystem.new()
	hs.run = a
	hs.rng()
	hs.rng()
	var e_after := M.preview(a.rng, &"erosion")
	t.eq([e_after["at"], e_after["seeds"]], [e_next["at"], e_next["seeds"]], "多取两次猎手：侵蚀的下一次种子不变")
	t.eq(M.check(a.rng, e_next), "ok", "侵蚀那份预演仍有效")
	var h_old := M.preview(b.rng, &"hunters")
	t.eq(int(M.preview(a.rng, &"hunters")["at"]), int(h_old["at"]) + 2, "猎手流前进 2")
	# 服务取用 = 原调用方：预演的种子就是侵蚀结算真用的那次
	var p := M.preview(b.rng, &"erosion")
	_op(b, "E", node)
	t.eq(M.check(b.rng, p), "stale", "原调用方取用后，那份预演过期")
	t.eq(b.rng.index_of(&"erosion"), int(p["at"]) + 1, "原调用只取了一次")


static func run_take(t: TestCase) -> void:
	t.begin("MOD-277 · 预演、取消、重复提交、切局、存读：不偷耗次数，过期拒绝")
	var c := _content()
	var diff := _difficulty()
	var s := _start(c, diff)
	var other := _start(c, diff, 8)
	if s == null or other == null:
		t.check(false, "开局")
		return
	var before := JSON.stringify(s.to_dict())
	var p := M.preview(s.rng, &"hunters", 3)
	t.eq(JSON.stringify(s.to_dict()), before, "预演：整份存档不变")
	var cancel := M.preview(s.rng, &"hunters")
	cancel.clear()     # 取消 = 丢掉预演
	t.eq(JSON.stringify(s.to_dict()), before, "取消：不变")
	t.eq(M.take(other.rng, p)["why"], "seed", "切局：别的局拒绝")
	t.eq(other.rng.index_of(&"hunters"), M.preview(other.rng, &"hunters")["at"], "（别的局没被耗）")
	var copy := RunRNG.from_dict(s.rng.to_dict())
	var r := M.take(s.rng, p)
	t.check(bool(r["ok"]) and int(r["seed"]) == int((p["seeds"] as Array)[0]) and int(r["seed"]) == int(copy.next(&"hunters").seed), "核对通过：取到的就是预演那次、也是原 next 那次")
	t.eq((r["rng"] as RandomNumberGenerator).randi(), int((p["firsts"] as Array)[0]), "结果相同")
	var idx := s.rng.index_of(&"hunters")
	t.eq(M.take(s.rng, p)["why"], "stale", "重复提交：过期拒绝")
	t.eq(s.rng.index_of(&"hunters"), idx, "重复提交不耗")
	t.eq(M.take(s.rng, {"on": true, "stream": "hunters"})["why"], "bad", "残缺预演：拒绝")
	t.eq(M.take(null, p)["why"], "no_rng", "没有随机源：拒绝")
	# 预演跨存读：序号没变就接着有效，取到的一样
	var p2 := M.preview(s.rng, &"erosion")
	var s2 := _reload(s, c, diff)
	t.eq(M.counters_of(s.rng.to_dict()), M.counters_of(s2.rng.to_dict()), "续接：逐流计数与存档相同")
	t.eq(M.check(s2.rng, p2), "ok", "跨存读：预演仍对得上")
	var r2 := M.take(s2.rng, p2)
	t.eq(int(r2["seed"]), int((p2["seeds"] as Array)[0]), "读回后取到的就是预演那次")
	t.eq(M.check(s.rng, p2), "ok", "原局那份仍没被取（两局各自记）")

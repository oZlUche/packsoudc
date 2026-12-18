## MOD-325 猎手感知前后的行动选择（[Mod325Config] [Mod325Move] [Mod325Run]）：真实一局（free_mode + 只开猎手机制的探针难度）、
## 真实追猎者（靠近）走实步（原 step_to → _arrival_gate → on_player_step），与直接调原 _move 对照五类行动逻辑：
## 空集、单出口、等距、周期为零与临界步、周期外突然感知、游荡概率两端、被别的猎手拦；逐步比原位置、选点、落点与随机序号，换猎手与存读不串用候选。
extends RefCounted

const H := preload("res://tests/run/test_hunters.gd")


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


## 开一局、走到猎手出现：{run, sys, h, def}
static func _live(behavior: HunterBehavior = null, count: int = 1, def_id: StringName = &"") -> Dictionary:
	var c := H._content()
	var defs := H._copy_defs(c.hunter_defs)
	var def: HunterDef = c.hunter_defs.get(def_id, null) if def_id != &"" else H._first_def(c)
	if def == null:
		return {}
	var mine: HunterDef = defs[def.id]
	if behavior != null:
		mine.behavior = behavior
	var diff := H._difficulty([def.id] as Array[StringName], count, 0.0)
	if count > 1:
		(diff.mechanics[0] as HunterMechanic).default_count = count
	var s := H._start(c, defs, diff)
	if s == null:
		return {}
	for i in 3:
		if s.hunters.has_spawned:
			break
		H._step_once(s)
	if s.hunters.alive().is_empty():
		return {}
	s.events.pending = {}
	return {"run": s, "sys": s.hunters, "h": s.hunters.alive()[0], "def": mine, "c": c}


## 离玩家有一定距离、至少两个邻点的点
static func _spot(sys: HunterSystem, min_nb: int = 2) -> int:
	var me := sys.player_node()
	var best := -1
	for id in sys.run.map.node_ids():
		if id == me or sys.run.map.neighbors(id).size() < min_nb:
			continue
		if best < 0 or sys.metric.distance(id, me) > sys.metric.distance(best, me):
			best = id
	return best


static func _patrol(every: int) -> PatrolBehavior:
	var b := PatrolBehavior.new()
	b.every_steps = every
	return b


static func _approach(wc: float) -> ApproachBehavior:
	var b := ApproachBehavior.new()
	b.wander_chance = wc
	return b


static func run_config(t: TestCase) -> void:
	t.begin("MOD-325 · 开关：缺省开，关 / 非布尔只停明细，存读，未知键原样")
	t.eq(Mod325Config.from({}).why(), "", "缺省开")
	t.eq(Mod325Config.from({"hunter.move_detail": false}).why(), "off", "关")
	t.eq(Mod325Config.from({"hunter.move_detail": "on"}).why(), "invalid", "非布尔只停明细")
	var cfg := Mod325Config.from({"hunter.move_detail": false, "q": 1})
	t.eq(cfg.unknown, {"q": 1}, "未知键原样留")
	t.eq(Mod325Run.restore(JSON.parse_string(JSON.stringify(Mod325Run.save(cfg)))).why(), "off", "存读后仍关")
	t.eq(Mod325Run.restore({}).why(), "", "旧档没这键 = 缺省开")
	t.check(Mod325Run.HOST_POINTS.size() >= 4, "列了宿主接点")


static func run_real_steps(t: TestCase) -> void:
	t.begin("MOD-325 · 真实猎手定义（hunter_1 靠近、hunter_2 巡逻）走实步：玩家落点之后、猎手回合之前现算，逐步落点与随机序号 = 原 on_player_step")
	for did in [&"hunter_1", &"hunter_2"]:
		_real(t, did)


static func _real(t: TestCase, did: StringName) -> void:
	var st := _live(null, 1, did)
	t.check(not st.is_empty(), "%s：开得了局、猎手出现了" % String(did))
	if st.is_empty():
		return
	var s: RunState = st["run"]
	var whys := {}
	var steps := 0
	for i in 10:
		if s.is_over() or not s.events.pending.is_empty():
			break
		var mv := s.travel.available_moves()
		if mv.is_empty():
			break
		var r := Mod325Move.step(s, mv[i % mv.size()])
		if String(r["why"]) == "inexact":
			continue
		_ok(t, r, "%s 第 %d 步" % [String(did), i + 1])
		for p in r["plan"]["rows"]:
			for sp in p["steps"]:
				whys[String(sp["why"])] = true
		steps += 1
		if bool(r.get("engaged", false)):
			break
	t.check(steps >= 1, "%s：至少核了一步（%d 步；走到的情形 %s）" % [String(did), steps, str(whys.keys())])


static func run_kinds_direct(t: TestCase) -> void:
	t.begin("MOD-325 · 五类逐个直接调原 _move：埋伏 / 巡逻 / 游荡 / 靠近 / 远离，选点、落点、随机序号")
	var kinds: Array = [AmbushBehavior.new(), _patrol(1), WanderBehavior.new(), _approach(0.5), FleeBehavior.new()]
	for b in kinds:
		var st := _live(b)
		if st.is_empty():
			t.skip("开不了局")
			continue
		var sys: HunterSystem = st["sys"]
		var h: Hunter = st["h"]
		var def: HunterDef = st["def"]
		h.territory.clear()
		h.node_id = _spot(sys)
		for sense in [0.0, 99.0]:
			def.sense_range = sense
			var p := Mod325Move.plan(sys, h)
			var r := Mod325Move.act(sys, h.uid)
			_ok(t, r, "%s · 感知 %.0f（%s）" % [Mod325Move._kind(b), sense, String(p["why"])])
			h.node_id = int(p["from"])
	# 几个固定口径
	var st2 := _live(AmbushBehavior.new())
	if st2.is_empty():
		return
	var sys2: HunterSystem = st2["sys"]
	var h2: Hunter = st2["h"]
	h2.territory.clear()
	h2.node_id = _spot(sys2)
	var k0 := sys2.run.rng.index_of(HunterSystem.STREAM)
	t.eq(int(Mod325Move.act(sys2, h2.uid)["k"]), k0, "埋伏：不动、不抽随机数")


static func run_edges(t: TestCase) -> void:
	t.begin("MOD-325 · 空集、单出口、等距、周期为零 / 临界步、周期外突然感知、游荡概率 0 / 1、远离没感知、被别的猎手拦")
	var st := _live(WanderBehavior.new(), 2)
	if st.is_empty():
		t.skip("开不了局")
		return
	var s: RunState = st["run"]
	var sys: HunterSystem = st["sys"]
	var h: Hunter = st["h"]
	var def: HunterDef = st["def"]
	var others := sys.alive()
	var other: Hunter = others[1] if others.size() > 1 else null
	if other != null:
		other.territory.clear()
		other.node_id = sys.run.map.node_ids()[0] if sys.run.map.node_ids()[0] != sys.player_node() else sys.run.map.node_ids()[1]
	var spot := _spot(sys, 2)
	var nbs: Array = sys.run.map.neighbors(spot)
	h.node_id = spot
	if other != null and nbs.has(other.node_id):
		other.node_id = sys.player_node()
	# 空集
	h.territory.assign([spot])
	var k := s.rng.index_of(HunterSystem.STREAM)
	var p := Mod325Move.pick(sys, h, spot)
	t.eq(String(p["why"]), "empty", "领地只有自己：空集")
	var r := Mod325Move.act(sys, h.uid)
	_ok(t, r, "空集游荡")
	t.eq(int(r["k"]), k, "空集：不抽随机数")
	t.eq(h.node_id, spot, "空集：原地")
	# 单出口
	h.territory.assign([spot, int(nbs[0])])
	p = Mod325Move.pick(sys, h, spot)
	t.eq(p["options"], [int(nbs[0])], "单出口：只剩一个邻点")
	r = Mod325Move.act(sys, h.uid)
	_ok(t, r, "单出口游荡")
	t.eq(h.node_id, int(nbs[0]), "单出口：走过去")
	t.eq(int(r["k"]), k + 1, "单出口：照样抽一次")
	h.node_id = spot
	h.territory.clear()
	# 被别的猎手拦
	if other != null:
		other.node_id = int(nbs[0])
		var rows: Array = Mod325Move.moves(sys, h, spot)
		t.eq(String(rows[0]["why"]), "hunter_on:%d" % other.uid, "邻点上站着别的猎手：拦")
		t.check(not Mod325Move.pick(sys, h, spot)["options"].has(int(nbs[0])), "被拦的不在能走的里")
		_ok(t, Mod325Move.act(sys, h.uid), "被拦时游荡")
		h.node_id = spot
		other.node_id = sys.player_node()
	# 周期为零 / 临界步 / 周期外突然感知
	var step_now := sys.step_count()
	def.sense_range = 0.0
	def.behavior = _patrol(0)
	k = s.rng.index_of(HunterSystem.STREAM)
	t.eq(String(Mod325Move.pick(sys, h, spot)["why"]), "period_zero", "周期 0：不挪")
	r = Mod325Move.act(sys, h.uid)
	_ok(t, r, "周期 0")
	t.eq(int(r["k"]), k, "周期 0：不抽随机数")
	def.behavior = _patrol(maxi(1, step_now))
	t.eq(String(Mod325Move.pick(sys, h, spot)["why"]), "period_on", "周期 = 当前步数 %d：临界步要挪" % step_now)
	_ok(t, Mod325Move.act(sys, h.uid), "临界步")
	h.node_id = spot
	def.behavior = _patrol(step_now + 1)
	t.eq(String(Mod325Move.pick(sys, h, spot)["why"]), "period_off", "周期 = 步数 + 1：不挪")
	def.sense_range = 99.0
	p = Mod325Move.pick(sys, h, spot)
	t.eq(String(p["why"]), "sense_close", "周期外突然感知：照样靠近")
	t.eq(int(p["draws"]), 0, "感知靠近：不抽随机数")
	_ok(t, Mod325Move.act(sys, h.uid), "周期外感知")
	h.node_id = spot
	# 等距：找两个邻点离玩家一样远的点
	var tie := -1
	for id in sys.run.map.node_ids():
		if id == sys.player_node():
			continue
		var ds := {}
		for nb in sys.run.map.neighbors(id):
			var d := sys.metric.distance(nb, sys.player_node())
			if d < sys.metric.distance(id, sys.player_node()):
				ds[d] = int(ds.get(d, 0)) + 1
		for d in ds:
			if int(ds[d]) >= 2:
				tie = id
		if tie >= 0:
			break
	if tie >= 0:
		def.behavior = _approach(0.5)
		var pt := Mod325Move.pick(sys, h, tie)
		var near := INF
		for o in pt["options"]:
			near = minf(near, sys.metric.distance(o, sys.player_node()))
		var first := -1
		for o in pt["options"]:
			if sys.metric.distance(o, sys.player_node()) == near:
				first = o
				break
		t.eq(int(pt["choice"]), first, "等距：取邻点顺序里第一个（%d）" % first)
		h.node_id = tie
		_ok(t, Mod325Move.act(sys, h.uid), "等距靠近")
		h.node_id = spot
	else:
		t.skip("图上没有等距的点")
	# 游荡概率两端
	def.sense_range = 0.0
	for wc in [0.0, 1.0]:
		def.behavior = _approach(wc)
		k = s.rng.index_of(HunterSystem.STREAM)
		p = Mod325Move.pick(sys, h, spot)
		r = Mod325Move.act(sys, h.uid)
		_ok(t, r, "靠近没感知 · 游荡概率 %.0f" % wc)
		t.eq(int(r["k"]) - k, 1 if wc == 0.0 else 2, "游荡概率 %.0f：抽 %d 次（先掷一次概率%s）" % [wc, 1 if wc == 0.0 else 2, "，再挑点" if wc > 0.0 else "，不走也算"])
		t.eq(h.node_id != spot, wc > 0.0, "游荡概率 %.0f：%s" % [wc, "走" if wc > 0.0 else "不走"])
		h.node_id = spot
	# 远离没感知
	def.behavior = FleeBehavior.new()
	k = s.rng.index_of(HunterSystem.STREAM)
	t.eq(String(Mod325Move.pick(sys, h, spot)["why"]), "not_sensed", "远离没感知：不动")
	r = Mod325Move.act(sys, h.uid)
	t.eq(int(r["k"]), k, "远离：不抽随机数")


static func run_swap_and_reload(t: TestCase) -> void:
	t.begin("MOD-325 · 两只猎手按各自领地出候选、不串用；存读后复演同一选点与随机序号；速度 2 连走")
	var st := _live(WanderBehavior.new(), 2)
	if st.is_empty():
		t.skip("开不了局")
		return
	var s: RunState = st["run"]
	var sys: HunterSystem = st["sys"]
	var c: TestSupport.Content = st["c"]
	var hs := sys.alive()
	if hs.size() < 2:
		t.skip("只出了一只")
		return
	var a: Hunter = hs[0]
	var b: Hunter = hs[1]
	var pa := Mod325Move.pick(sys, a, a.node_id)
	var pb := Mod325Move.pick(sys, b, b.node_id)
	var bad := false
	for o in pa["options"]:
		bad = bad or (not b.territory.is_empty() and b.territory.has(o))
	t.check(not bad, "a 的候选不在 b 的领地里")
	t.check(pa["rows"] != pb["rows"] or a.node_id == b.node_id, "两只的候选各算各的")
	var tp := Mod325Move.turn_plan(sys)
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null or back.hunters == null:
		return
	var tp2 := Mod325Move.turn_plan(back.hunters)
	var la: Array = []
	var lb: Array = []
	for p in tp["rows"]:
		la.append([int(p["uid"]), int(p["land"])])
	for p in tp2["rows"]:
		lb.append([int(p["uid"]), int(p["land"])])
	t.eq(lb, la, "读回：每只的复演落点一样")
	t.eq(int(tp2["k_end"]), int(tp["k_end"]), "读回：随机序号一样")
	for h in back.hunters.alive():
		_ok(t, Mod325Move.act(back.hunters, h.uid), "读回后直接走猎手 %d" % h.uid)
	# 速度 2
	var def: HunterDef = st["def"]
	def.speed = 2
	a.territory.clear()
	_ok(t, Mod325Move.act(sys, a.uid), "速度 2 连走两小步")

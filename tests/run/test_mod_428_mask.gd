extends RefCounted
## MOD-428：回放跳转时的冷却遮罩与就绪显示。几何（CooldownClock.sector 的点）与回放里遮罩的实际状态（CooldownOverlay）分列；
## 连续播放、暂停、倍速、前跳、后跳到同一时刻逐件比。

const K := preload("res://core/run/mod_428/mod428_keys.gd")
const M := preload("res://core/run/mod_428/mod428_mask.gd")
const FX := preload("res://tests/battle/test_effect_system.gd")


static func _cost(n: float) -> ResourceCost:
	var c := ResourceCost.new()
	c.amount = n
	return c


## 通用武器：7 冷却 2 秒、每下 1 耐力；8 冷却 1.5 秒、每下 6 耐力（耐力 10 不回 → 第二下起跳过，跳过也开新一轮）
static func _result() -> BattleResult:
	var s := FX._spec(100.0, [FX._compiled(7, "w7", {"damage": 1.0}, [FX._rule(OnSchedule.new(), FX._cooldown(2.0), [FX._damage()], [_cost(1.0)])]),
		FX._compiled(8, "w8", {"damage": 1.0}, [FX._rule(OnSchedule.new(), FX._cooldown(1.5), [FX._damage()], [_cost(6.0)])])])
	s.baseline = StatSet.new()
	s.baseline.set_base(BattleStats.MAX_STAMINA, StatMath.from_float(10.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	return BattleSim.run(s, FX._spec(1000.0, []), rng, 10.0)


static func _view(r: BattleResult) -> BattleView:
	var view := BattleView.new()
	view.label_font = UiPalette.cjk_font()
	view._ready()
	view.set_board(0, GridInventory.new(Vector2i(4, 3)))
	view.play(r, ["A", "B"])
	return view


## 连续播放到 t：从 0 开播，按 speed 倍速、每步真实 0.05 秒，最后一步补齐
static func _play_to(view: BattleView, t: float, speed_idx: int) -> void:
	view.seek(0.0)
	view._speed_idx = speed_idx
	view.toggle_play()
	var sp := view.speed()
	while view.now() + 0.05 * sp < t:
		view._process(0.05)
	view._process((t - view.now()) / sp)


static func _p(view: BattleView, uid: int) -> float:
	return view.overlay(0).progress_of(uid)


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-428 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: 1}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	var r := _result()
	t.eq(M.detail(r, 0, 7, 1.0, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.detail(r, 0, 7, 1.0)["cycle"], [0.0, 2.0], "缺键：照常出表")


static func run_geometry(t: TestCase) -> void:
	t.begin("MOD-428 · 几何：扇形从「走到的位置」顺时针扫到 12 点；刚出手整圈、半程左半边、就绪消失、零长区间不画")
	var rows: Array = []
	for p in [0.0, 0.25, 0.5, 0.9995, 1.0]:
		var x := M.expect([0.0, 1.0], p)
		var g := M.geometry(p)
		rows.append([p, M.geometry_ok(x, g)])
	t.eq(rows.filter(func(r: Array) -> bool: return not r[1]), [], "5 个进度：起止角、扫角、方向、半径、圆心都对（%s）" % str(rows))
	var half := M.geometry(0.5)
	t.eq([snappedf(half["start_deg"], 0.01), snappedf(half["end_deg"], 0.01), half["dir"]], [90.0, 270.0, "cw"], "半程：6 点顺时针到 12 点（左半边）")
	var tiny := M.geometry(0.9995)
	t.eq([tiny["visible"], tiny["points"]], [true, 4], "就绪前一点点：还画一小片（圆心 + 3 点，最少两段）")
	t.eq([M.expect([5.0, 5.0], 5.0)["why"], M.geometry(1.0)["visible"]], ["zero_length", false], "零长区间：进度 1、不画")


static func run_replay(t: TestCase) -> void:
	t.begin("MOD-428 · 回放里遮罩的实际状态：首击前、刚出手、半程、就绪点两侧、多轮交界、跳过开新轮、结束后")
	var r := _result()
	var view := _view(r)
	var notes := M.notes_of(r, 0)
	t.eq((notes[8] as Array).size() >= 3, true, "8 有开战那条 + 出手 + 跳过（%d 条）" % (notes[8] as Array).size())
	var times := [0.0, 1.0, 1.5, 1.9999, 2.0, 3.0, 3.9999, 4.0, 4.5, 9.0, r.duration_sec() + 3.0]
	var bad: Array = []
	var seen: Array = []
	for tt in times:
		view.seek(tt)
		for uid in [7, 8]:
			var x := M.expect(M.cycle_at(notes[uid], tt), tt)
			var a := M.actual(view.overlay(0), uid)
			if absf(float(x["p"]) - float(a["p"])) > 0.0001 or x["visible"] != a["visible"]:
				bad.append([tt, uid, x, a])
			if uid == 7:
				seen.append([tt, snappedf(float(x["p"]), 0.0001), x["why"]])
	t.eq(bad, [], "11 个时刻 × 2 件：独立复算与遮罩一致")
	t.eq(seen.slice(0, 8), [[0.0, 0.0, ""], [1.0, 0.5, ""], [1.5, 0.75, ""], [1.9999, 1.0, ""], [2.0, 0.0, ""], [3.0, 0.5, ""], [3.9999, 0.9999, ""], [4.0, 0.0, ""]],
		"7：首击前从 0 起算、半程 0.5、就绪前一刻仍遮、就绪那一刻已是新一轮整圈")
	t.eq(seen[-1][2], "ready", "战斗结束 3 秒后：最后一轮（结束那刻出手开的 2 秒）走完，遮罩消失")
	view.free()


static func run_routes(t: TestCase) -> void:
	t.begin("MOD-428 · 同一时刻五种到达方式：连续 1×、连续 4×、暂停、前跳、后跳")
	var r := _result()
	var view := _view(r)
	var bad: Array = []
	for tt in [1.0, 3.0, 4.6, 7.3]:
		var got: Array = []
		view.seek(tt)
		got.append([_p(view, 7), _p(view, 8)])
		view.seek(9.5)
		view.seek(tt)
		got.append([_p(view, 7), _p(view, 8)])
		_play_to(view, tt, 0)
		got.append([_p(view, 7), _p(view, 8)])
		view.toggle_play()
		view._process(1.0)
		got.append([_p(view, 7), _p(view, 8)])
		_play_to(view, tt, 2)
		got.append([_p(view, 7), _p(view, 8)])
		for g in got:
			if absf(float(g[0]) - float(got[0][0])) > 0.0001 or absf(float(g[1]) - float(got[0][1])) > 0.0001:
				bad.append([tt, got])
				break
	t.eq(bad, [], "4 个非交界时刻：五种方式进度一致（暂停后再走 1 秒真实时间不动）")
	view.free()


static func run_boundary(t: TestCase) -> void:
	t.begin("MOD-428 · 交界时刻：连续播放能否恰好停在出手那一刻（只记）")
	var r := _result()
	var view := _view(r)
	view.seek(4.0)
	var jump := _p(view, 7)
	_play_to(view, 4.0, 0)
	var play := _p(view, 7)
	t.eq(jump, 0.0, "跳到 4 秒：出手事件已放，整圈")
	t.check(play == 0.0 or play > 0.999, "连续播到 4 秒：%s（0 = 事件已放；≈1 = 浮点累加差一点没到，事件留到下一帧）" % str(play))
	view.free()


static func run_cycles(t: TestCase) -> void:
	t.begin("MOD-428 · 遮罩只跟最长的那条：独立排轮与 note_cycle 一致")
	var o := CooldownOverlay.new()
	o.reset({3: 4.0})
	var notes: Array = [[0.0, 0.0, 4.0]]
	var seq := [[1.0, 2.0, 0.0], [4.0, 8.0, 4.0], [8.0, 10.0, 0.0]]
	var bad: Array = []
	for s in seq:
		o.now = float(s[2])
		o.note_cycle(3, float(s[0]), float(s[1]))
		notes.append([float(s[0]), float(s[0]), float(s[1])])
		var mine := M.cycle_at(notes, float(s[0]))
		if mine != [float(o.cycles[3][0]), float(o.cycles[3][1])]:
			bad.append([s, mine, o.cycles[3]])
	t.eq(bad, [], "短周期不盖长周期；长周期走完后接上更短的")
	o.note_cycle(5, 6.0, 6.0)
	o.now = 6.0
	t.eq([o.progress_of(5), M.expect([6.0, 6.0], 6.0)["visible"]], [1.0, false], "零长区间：遮罩进度 1，不画")
	o.free()

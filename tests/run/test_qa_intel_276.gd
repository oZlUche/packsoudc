## MOD-276（QA-Entrust-Coverage#decision-276）：A11 敌情按实际落位记入已见，浮窗与预览只读。
## 复测 #2238 的四组（种子 7、3→2→3→2）；补首次落位、挂起未进 / 接着进 / 取消抵达、无望远镜、旧档与重开。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const F := preload("res://tests/run/test_game_flow.gd")
const A11 := preload("res://tests/run/test_difficulty_a11_360.gd")

const NEAR := 16     # 离 3 两步
const FAR := 47      # 离 3 七步


static func _flow(c: TestSupport.Content, prefix: String, spyglass: bool = true) -> GameFlow:
	var f := S.flow(c, prefix, 0.0)
	S.pass_tutorials(f)
	f.meta.grant_unlock(&"ascension_11")
	if spyglass:
		f.meta.grant_keepsake(&"spyglass")
	f.begin(c.chapter, F._loadout(c, &"standard"), 7, [] as Array[int], null, [], A11._eleven())
	return f


## 落在 [param at] 时该揭示的一圈（原距离 + 侦察取整）
static func _ring(r: RunState, at: int) -> Array:
	var reach := r.difficulty.intel_range + int(floor(r.hooks.run_context().scout_range))
	var dist := MapNavigator.distance_map(r.map, at)
	var out: Array = []
	for id in dist:
		if int(dist[id]) <= reach:
			out.append(int(id))
	out.sort()
	return out


static func _seen(r: RunState) -> Array:
	var out: Array = []
	for id in r.intel_seen:
		out.append(int(id))
	out.sort()
	return out


static func _covers(r: RunState, at: int) -> bool:
	for id in _ring(r, at):
		if not r.intel_seen.has(id):
			return false
	return true


## 浮窗和预览把全图问一遍：返回 [已见, _intel_at] 有没有变
static func _query_all(r: RunState) -> bool:
	var before := [_seen(r), r._intel_at]
	for id in r.map.node_ids():
		r.intel_visible(id)
		NodeTooltip.text_for(r, r.chapter, r.map.get_node(id))
	return before == [_seen(r), r._intel_at]


static func _step(t: TestCase, f: GameFlow, to: int, tag: String) -> void:
	t.check(f.step_to(to), "%s：走到 %d" % [tag, to])
	S.settle(f)


static func run_route(t: TestCase) -> void:
	t.begin("MOD-276 · #2238 四组：到站即记，回到 2 与续玩都记得 16，47 仍未知；查询不改集合")
	var c := F._content()
	var finals: Array = []
	for mode in ["none", "far", "near", "read"]:
		var f := _flow(c, "q276_" + mode)
		var r := f.run
		t.not_null(r, "%s：开局" % mode)
		if r == null:
			return
		t.check(r.pick_spawn(r.map.entry_ids[0]) and r.travel.current_id == 3, "%s：出生在 3" % mode)
		t.check(_covers(r, 3), "%s：出生落位即记一圈" % mode)
		_step(t, f, 2, mode)
		t.check(r.travel.current_id == 2 and f.screen == GameFlow.Screen.MAP and _covers(r, 2), "%s：到 2 记一圈" % mode)
		_step(t, f, 3, mode)
		t.check(r.travel.current_id == 3 and _covers(r, 3) and r._intel_at == 3, "%s：回到 3 不查询也已记（_intel_at=%d）" % [mode, r._intel_at])
		if mode == "read":
			t.check(f.save_and_quit() and f.continue_run(), "read：到 3 立即存读")
			r = f.run
			t.check(_covers(r, 3) and r._intel_at == 3, "read：读回仍记着 3 这一圈")
		var before := _seen(r)
		if mode == "far":
			t.check(_query_all(r), "far：先问远敌再问近敌，集合不变")
		elif mode == "near":
			for id in [NEAR, FAR]:
				r.intel_visible(id)
				NodeTooltip.text_for(r, r.chapter, r.map.get_node(id))
			t.eq(_seen(r), before, "near：先问近敌，集合不变")
		t.check(r.intel_visible(NEAR) and not r.intel_visible(FAR), "%s：在 3 看得清 16、看不清 47" % mode)
		_step(t, f, 2, mode)
		t.check(r.intel_visible(NEAR) and not r.intel_visible(FAR), "%s：回到 2 记得 16，47 仍未知" % mode)
		t.check(not NodeTooltip.text_for(r, r.chapter, r.map.get_node(NEAR)).contains(UiText.t("node.unknown_enemy")), "%s：16 的浮窗写出敌人" % mode)
		t.check(NodeTooltip.text_for(r, r.chapter, r.map.get_node(FAR)).contains(UiText.t("node.unknown_enemy")), "%s：47 的浮窗写敌情不明" % mode)
		var kept := _seen(r)
		t.check(f.save_and_quit() and f.continue_run(), "%s：在 2 存读" % mode)
		r = f.run
		t.eq(_seen(r), kept, "%s：续玩集合不变" % mode)
		t.check(r.intel_visible(NEAR) and not r.intel_visible(FAR), "%s：续玩记得 16，47 仍未知" % mode)
		t.check(_query_all(r), "%s：续玩后全图查询不改集合" % mode)
		finals.append(_seen(r))
		S.cleanup("q276_" + mode)
	t.check(finals.size() == 4 and finals.count(finals[0]) == 4, "四组同路线同集合")


static func run_spawn(t: TestCase) -> void:
	t.begin("MOD-276 · 首次落位：没站上出生点什么都不记、查询也不记；站上即记出生点一圈；无望远镜照样到站记")
	var c := F._content()
	for spy in [true, false]:
		var tag := "望远镜" if spy else "无望远镜"
		var f := _flow(c, "q276_spawn", spy)
		var r := f.run
		t.eq(f.tooltips_enabled(), spy, "%s：浮窗开关" % tag)
		t.check(r.travel.current_id < 0 and _query_all(r) and r.intel_seen.is_empty(), "%s：挑出生点前查询不揭示" % tag)
		t.check(not r.intel_visible(NEAR), "%s：挑出生点前看不清" % tag)
		r.pick_spawn(r.map.entry_ids[0])
		t.eq(_seen(r), _ring(r, 3), "%s：出生落位 = 出生点一圈" % tag)
		_step(t, f, 2, tag)
		var want := _ring(r, 3)
		for id in _ring(r, 2):
			if not want.has(id):
				want.append(id)
		want.sort()
		t.eq(_seen(r), want, "%s：再落 2 = 两圈之并，不多不少" % tag)
		S.cleanup("q276_spawn")


## 找一个出生点的邻点：落上去会多揭示新的点
static func _fresh_next(r: RunState) -> int:
	for n in r.travel.available_moves():
		for id in _ring(r, n):
			if not r.intel_seen.has(id):
				return n
	return -1


static func _reload(r: RunState, c: TestSupport.Content) -> RunState:
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict())), r.chapter, c.items, c.enemies, c.sets)
	if back != null:
		back.difficulty = back.resolve_difficulty(A11._eleven())     # 同 GameFlow._adopt：读回只有 id，找回难度再装一次
		back.install_modules()
	return back


static func run_held(t: TestCase) -> void:
	t.begin("MOD-276 · 挂起未进不揭示、存读后仍不揭示；接着进才揭示；取消抵达退回不揭示")
	var c := F._content()
	var d := A11._eleven()
	for finish in [true, false]:
		var tag := "接着进" if finish else "取消"
		var r := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], d)
		r.pick_spawn(r.map.entry_ids[0])
		var start := r.travel.current_id
		var n := _fresh_next(r)
		t.check(n >= 0, "%s：有能多揭示的邻点（%d）" % [tag, n])
		if n < 0:
			return
		var before := _seen(r)
		var gate := r.travel.arrival_gate
		r.travel.arrival_gate = func(_i: MoveIntent, _first: bool) -> bool: return true     # 替身：猎手进点前追上
		t.check(r.step_to(n) and r.travel.is_holding() and r.travel.current_id == n, "%s：挂起在 %d" % [tag, n])
		r.travel.arrival_gate = gate
		t.eq(_seen(r), before, "%s：挂起未进不揭示" % tag)
		t.check(_query_all(r), "%s：挂起时查询不揭示" % tag)
		r = _reload(r, c)
		t.check(r != null and r.travel.is_holding(), "%s：存读后仍挂着" % tag)
		if r == null:
			return
		t.eq(_seen(r), before, "%s：存读后仍不揭示" % tag)
		if finish:
			t.check(r.resume_arrival() and not r.travel.is_holding(), "接着进：进点")
			t.check(_covers(r, n) and r._intel_at == n, "接着进：进了才揭示 %d 一圈" % n)
			r = _reload(r, c)
			t.check(_covers(r, n), "接着进：存读后仍记着")
		else:
			t.check(r.travel.cancel_arrival(), "取消：取消进点")
			r.travel.current_id = start     # 同 HunterSystem.expel_player：退回上一个点
			r.travel.history.append(start)
			t.eq(_seen(r), before, "取消：退回后不揭示 %d 一圈" % n)
			r = _reload(r, c)
			t.eq(_seen(r), before, "取消：存读后仍不揭示")
		r.dispose()


static func run_legacy(t: TestCase) -> void:
	t.begin("MOD-276 · 旧档（没有 intel_at、到站没查询就存的）读回按脚下补一圈；重开一局从空开始")
	var c := F._content()
	var f := _flow(c, "q276_old")
	var r := f.run
	r.pick_spawn(r.map.entry_ids[0])
	_step(t, f, 2, "旧档")
	_step(t, f, 3, "旧档")
	var data: Dictionary = JSON.parse_string(JSON.stringify(r.to_dict()))
	data.erase("intel_at")
	var missing: Array = []
	for id in _ring(r, 3):
		if not _ring(r, 2).has(id):
			missing.append(id)
	t.check(missing.has(NEAR), "16 只在 3 这一圈里")
	var old_seen: Array = []
	for id in data.get("intel_seen", []):
		if not missing.has(int(id)):
			old_seen.append(id)
	data["intel_seen"] = old_seen     # 旧代码：只落过 2（结算时查询过），回到 3 没查询就存了
	var back := RunState.from_dict(data, r.chapter, c.items, c.enemies, c.sets)
	t.check(back != null and not back.intel_seen.has(NEAR), "旧档读回前缺 16")
	back.difficulty = back.resolve_difficulty(A11._eleven())
	back.install_modules()
	t.check(back.intel_visible(NEAR) and _covers(back, 3) and back._intel_at == 3, "装好后按脚下 3 补齐")
	t.check(not back.intel_visible(FAR), "47 仍未知")
	back.dispose()
	S.cleanup("q276_old")
	var again := _flow(c, "q276_old")
	t.check(again.run.intel_seen.is_empty() and again.run._intel_at == -2, "重开一局：已见从空开始")
	again.run.pick_spawn(again.run.map.entry_ids[0])
	t.eq(_seen(again.run), _ring(again.run, 3), "重开一局：只记出生点一圈")
	S.cleanup("q276_old")


static func run_plain(t: TestCase) -> void:
	t.begin("MOD-276 · 没开 A11：都看得清，落位不记")
	var c := F._content()
	var r := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets)
	r.pick_spawn(r.map.entry_ids[0])
	t.check(r.intel_visible(FAR) and r.intel_seen.is_empty(), "普通难度：都看得清、集合为空")
	r.dispose()

extends RefCounted
## QA-Entrust-Coverage #map-ruling-2007 P1：选出生点后入口降级、两头图同侧撤离点改型，要再按本趟地图开关收成过路点。
## map.search 关：这些点不给搜索命令，真走到、直调都不建搜索会话、不动随机流、不加搜索次数；对侧撤离仍可达。开着照旧可搜。
## 覆盖：候选开局（Mod06Run.start）种子 7 —— free_mode 选 3 后 6、10 完整行走；双向图 clockwork_hourglass 选 3 / 31 全图扫一遍；
## 正式 GameFlow 新局与续玩（两轮）—— 只定位最后一边（travel.start_at 到前一点再 step_to），不证明玩家全程路线。

const P := preload("res://tests/run/test_mod_06_policy.gd")
const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "qa_mod07_spawn"


static func _path(m: MapGraph, a: int, b: int) -> Array:
	var queue := [[a]]
	var seen := {a: true}
	while not queue.is_empty():
		var p: Array = queue.pop_front()
		if int(p.back()) == b:
			return p
		for k in m.neighbors(int(p.back())):
			if not seen.has(k):
				seen[k] = true
				queue.append(p + [k])
	return []


static func _cmds(run: RunState, id: int) -> Array:
	var out: Array = []
	for c in Mod06Actions.row(run, id).get("commands", []):
		out.append(String((c as Dictionary).get("cmd", "")))
	return out


## 全图还有搜索命令的点
static func _searchable(run: RunState) -> Array:
	var out: Array = []
	for id in run.map.node_ids():
		if _cmds(run, id).has("search"):
			out.append(id)
	return out


## JSON 存读一轮
static func _rt(run: RunState, c: Dictionary) -> RunState:
	return RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, c.items, c.enemies, c.sets)


static func _probe(run: RunState) -> Array:
	return [JSON.stringify(run.rng.to_dict()), run.events.searches_total()]


## 走到 [param id]：先按图逐步走，走不通就把人放到前一点再走最后一边。返回 {full, at}
static func _walk(run: RunState, from: int, id: int) -> Dictionary:
	var p := _path(run.map, from, id)
	for j in range(1, p.size()):
		run.events.pending = {}
		run.events.pending_battle = {}
		if not run.step_to(int(p[j])):
			break
	var full := run.travel.current_id == id
	if not full and p.size() >= 2:
		run.travel.start_at(int(p[-2]))
		run.events.pending = {}
		run.events.pending_battle = {}
		run.step_to(id)
	return {"full": full, "at": run.travel.current_id}


static func _start(c: Dictionary, chapter: String, on: bool) -> RunState:
	return P._cand(c, P._chapter(chapter), {"map.search": on})["run"]


static func run_free_mode(t: TestCase) -> void:
	t.begin("MOD-07 选点 · free_mode 种子 7 选 3：没挑的入口 6、10 关搜索 = 过路点，走到与直调都不搜；开着照旧")
	var c := P._content()
	for on in [false, true]:
		var tag := "开" if on else "关"
		var run := _start(c, "free_mode", on)
		t.eq([String(run.map.get_node(6).type), String(run.map.get_node(10).type)], ["spawn", "spawn"], "%s：选前 6、10 是入口" % tag)
		t.check(run.pick_spawn(3), "%s：选 3" % tag)
		for id in [6, 10]:
			t.eq(_cmds(run, id).has("search"), on, "%s：%d 搜索命令" % [tag, id])
			t.eq(Mod06MapSource.original_type(run.map.get_node(id)), &"" if on else &"search", "%s：%d 原类型" % [tag, id])
		if not on:
			t.eq(_searchable(run), [], "关：全图没有搜索命令")
			var a := _rt(run, c)
			var b := _rt(a, c)
			t.eq([Mod06MapSource.is_pass_through(b.map.get_node(6)), Mod06MapSource.is_pass_through(b.map.get_node(10))], [true, true], "关：两轮存读仍是过路点")
		for id in [6, 10]:
			var r := _start(c, "free_mode", on)
			r.pick_spawn(3)
			var w := _walk(r, 3, id)
			var walked := r.events.current_search != null
			t.eq([w["at"], walked], [id, on], "%s：走到 %d（完整行走 %s），搜索会话" % [tag, id, w["full"]])
			if not on:
				t.check(bool(w["full"]), "关：%d 从 3 完整走到（不是定位）" % id)
			var d := _start(c, "free_mode", on)
			d.pick_spawn(3)
			d.travel.start_at(id)
			var before := _probe(d)
			d.events.handle(d.current_node())
			t.eq(d.events.current_search != null, on, "%s：%d 直调 handle 搜索会话" % [tag, id])
			if not on:
				t.eq(_probe(d), before, "关：%d 直调后随机流与搜索次数不变" % id)


static func run_two_sided(t: TestCase) -> void:
	t.begin("MOD-07 选点 · 双向图 clockwork_hourglass 种子 7：选 3 / 31 后没挑的入口与同侧撤离点关搜索 = 过路点；对侧撤离仍可达")
	var c := P._content()
	for spec in [[3, [31, 1, 5]], [31, [3, 29, 33]]]:
		var spawn: int = spec[0]
		for on in [false, true]:
			var tag := "%s 选 %d" % ["开" if on else "关", spawn]
			var run := _start(c, "clockwork_hourglass", on)
			t.check(run.pick_spawn(spawn), tag)
			var changed: Array = []
			for id in spec[1]:
				changed.append([id, _cmds(run, id).has("search")])
			t.eq(changed, (spec[1] as Array).map(func(i: int) -> Array: return [i, on]), "%s：没挑的入口与同侧撤离点搜索命令" % tag)
			t.check(not run.map.goal_ids.is_empty(), "%s：还有撤离点" % tag)
			for g in run.map.goal_ids:
				t.check(not _path(run.map, spawn, g).is_empty(), "%s：撤离点 %d 有路" % [tag, g])
			if on:
				continue
			t.eq(_searchable(run), [], "%s：全图没有搜索命令" % tag)
			for id in spec[1]:
				var r := _start(c, "clockwork_hourglass", false)
				r.pick_spawn(spawn)
				var before := _probe(r)
				var w := _walk(r, spawn, id)
				t.eq([w["at"], r.events.current_search == null], [id, true], "%s：走到 %d（完整行走 %s）不建搜索会话" % [tag, id, w["full"]])
				t.check(bool(w["full"]), "%s：%d 从出生点完整走到（不是定位）" % [tag, id])
				var d := _start(c, "clockwork_hourglass", false)
				d.pick_spawn(spawn)
				d.travel.start_at(id)
				var b0 := _probe(d)
				d.events.handle(d.current_node())
				t.eq([d.events.current_search == null, _probe(d)], [true, b0], "%s：%d 直调不搜、随机流不变" % [tag, id])
				t.eq(before[1], r.events.searches_total(), "%s：走到 %d 搜索次数不变" % [tag, id])


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-07 选点 · 旧档（选点后入口已变搜索点）读档收尾：按本趟快照收成过路点，不掷随机数")
	var c := P._content()
	var run := _start(c, "free_mode", false)
	run.pick_spawn(3)
	for id in [6, 10]:
		var n := run.map.get_node(id)
		n.content.erase(Mod06MapSource.OFF_KEY)
		n.type = &"search"
	t.eq(_searchable(run), [6, 10], "造旧档：6、10 又能搜")
	var back := _rt(run, c)
	var rng := JSON.stringify(back.rng.to_dict())
	Mod06Run.restore(back, back.module_inputs.get(Mod06Run.INPUT, {}))
	t.eq([_searchable(back), JSON.stringify(back.rng.to_dict())], [[], rng], "读档收尾：没有搜索命令，随机流不变")
	var again := _rt(back, c)
	Mod06Run.restore(again, again.module_inputs.get(Mod06Run.INPUT, {}))
	t.eq(_searchable(again), [], "再存读一轮仍关")


static func run_flow(t: TestCase) -> void:
	t.begin("MOD-07 选点 · 正式 GameFlow 种子 7 选 3：新局与续玩（两轮）关搜索时 6、10 无搜索、到达不建会话；开着可搜（只定位最后一边）")
	var c := TestSupport.load_content("free_mode")
	for on in [false, true]:
		for reload in [0, 2]:
			var tag := "%s%s" % ["开" if on else "关", "新局" if reload == 0 else "续玩两轮"]
			for id in [6, 10]:
				var key := "%s_%s_%d_%d" % [PREFIX, on, reload, id]
				var f := S.flow(c, key)
				f.module_switches = {"map.search": on}
				f.save_settings()
				t.check(f.begin(c.chapter, null, 7) != null, "%s：开局" % tag)
				t.check(f.pick_spawn(3), "%s：选 3" % tag)
				f.save()
				for i in reload:
					f = S.flow(c, key, 10000.0, null, true)
					f.settings = GameSettings.load_from(f.settings_path)
					t.check(f.continue_run(), "%s：续玩 %d" % [tag, i + 1])
					f.save()
				t.eq(_cmds(f.run, id).has("search"), on, "%s：%d 搜索命令" % [tag, id])
				var p := _path(f.run.map, 3, id)
				f.run.travel.start_at(int(p[-2]))
				f.run.events.pending = {}
				f.run.events.pending_battle = {}
				var before := _probe(f.run)
				t.check(f.step_to(id), "%s：最后一边到 %d" % [tag, id])
				t.eq(f.run.events.current_search != null, on, "%s：%d 搜索会话" % [tag, id])
				if not on:
					t.eq(_probe(f.run)[1], before[1], "%s：%d 搜索次数不变" % [tag, id])
				S.cleanup(key)

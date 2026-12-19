## MOD-572：侵蚀预警带与实际扩散时点。自然开进阶二（侵蚀开始的那一档）自由模式；真实入口：地图屏 step（来回走）、
## MapTravel.wait（一次花很多点）、模块开关、存档退出再继续、开新一局。每步比视图的绘制输入和 [Mod572ErosionBands] 的推算
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q := preload("res://core/run/mod_572/mod572_erosion_bands.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_572"


static func open(root: Window) -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.meta.grant_unlock(&"ascension_1")
	flow.meta.grant_unlock(&"ascension_2")
	var map = depart(game, flow)
	return [game, flow, map]


## 选自由模式、进阶二，出发；返回地图屏
static func depart(game, flow: GameFlow):
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	var avail := flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == &"ascension_2":
			setup.choose_difficulty(i)
	Support.depart(setup)
	var map = game.base()
	if flow.run != null and flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	Support.skip_opening_pick(map, flow.run)
	if flow.run != null:
		flow.run.set_module_enabled(&"hunters", false)     # 来回走只看侵蚀，猎手不来拦
		flow.run.set_module_enabled(&"countdown", false)     # 倒计时走完 = 行动失败：关掉，好走到终局
	return map


## 来回走的邻点（先标走过：不触发点事件）
static func partner(run: RunState) -> int:
	var a := run.travel.current_id
	var best := -1
	for id in run.travel.available_moves():
		if MapNavigator.resolve_step(run.map, id, a) != null and (best < 0 or id < best):
			best = id
	if best >= 0:
		run.travel.mark_visited(best)
	return best


## 接侵蚀场的真实推进 / 预警事件
static func hook(run: RunState, events: Array) -> void:
	var f := run.travel.retained_erosion
	f.advanced.connect(func(b: int) -> void: events.append("推进→%d @%d" % [b, run.module_actions(&"erosion", run.travel.clock.total)]))
	f.warned.connect(func(b: int, left: int) -> void: events.append("预警 %d 剩 %d" % [b, left]))


## 体力抬到很高（注入）：只看显示交接，免得被侵蚀扣死、局结束后走不动
static func top_up(run: RunState) -> void:
	if run.vitality != null:
		run.vitality.maximum = maxi(run.vitality.maximum, 9999)
		run.vitality.current = run.vitality.maximum


## 走一步，标题带上走没走成
static func walk(map, run: RunState, to: int, tag: String) -> String:
	var from := run.travel.current_id
	var ok: bool = map.step(to)
	return "%s %d→%d%s" % [tag, from, to, "" if ok else "（没走成）"]


## 记一行：时钟、推算、场、视图、带内节点、判定
static func snap_row(run: RunState, view, tag: String, events: Array) -> Dictionary:
	var e := Q.expect(run)
	var v: Dictionary = (view.erosion as Dictionary).duplicate()
	var j := Q.judge(run, v, e)
	var n := Q.nodes(run.map, int(v.get("eroded", -1)), int(v.get("warn", -1)))
	var f := run.travel.retained_erosion
	var out := {"tag": tag, "clock": run.travel.clock.total, "eclock": e.get("clock", -1), "want": e, "view": v,
		"field": {"eroded": f.eroded_bands, "next_at": f.next_at_action} if f != null else {},
		"ero_n": (n["eroded"] as Array).size(), "warn_ids": n["warn"], "status": j[0], "diffs": j[1], "events": events.duplicate()}
	events.clear()
	return out


static func collect(root: Window) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var map = got[2]
	var run: RunState = flow.run
	var out := {"ok": run != null and run.travel.retained_erosion != null, "rows": [] as Array[Dictionary]}
	if not out["ok"]:
		out["why"] = "没有侵蚀场（难度 %s）" % (String(run.difficulty.id) if run != null and run.difficulty != null else "?")
		game.queue_free()
		return out
	var f := run.travel.retained_erosion
	out["mech"] = {"first": f.mechanic.first_at_action, "interval": f.mechanic.interval_actions, "lead": f.mechanic.warn_lead_actions, "max": f.max_band,
		"difficulty": String(run.difficulty.id)}
	var rows: Array[Dictionary] = out["rows"]
	var events := []
	hook(run, events)
	var view = map._view
	rows.append(snap_row(run, view, "开局", events))
	var b := partner(run)
	var a := run.travel.current_id
	# 一步一步走到第一档推进之后（跨预警提前量边界）
	top_up(run)
	var guard := 0
	while f.eroded_bands < 0 and guard < 60:
		guard += 1
		var to := b if run.travel.current_id == a else a
		var ok: bool = map.step(to)
		rows.append(snap_row(run, view, "走 %d→%d%s" % [a if to == b else b, to, "" if ok else "（没走成）"], events))
		if not ok:
			break
	# 一次跨多点：原地耗 25 点（跨两档）
	top_up(run)
	run.travel.wait(25)
	rows.append(snap_row(run, view, "原地等 25（补满体力）", events))
	# 停用侵蚀 → 走两步 → 再启用
	run.set_module_enabled(&"erosion", false)
	rows.append(snap_row(run, view, "停用侵蚀", events))
	for i in 2:
		rows.append(snap_row(run, view, walk(map, run, b if run.travel.current_id == a else a, "停用中走 %d" % (i + 1)), events))
	run.set_module_enabled(&"erosion", true)
	rows.append(snap_row(run, view, "再启用", events))
	top_up(run)
	rows.append(snap_row(run, view, walk(map, run, b if run.travel.current_id == a else a, "再启用后走"), events))
	# 重开地图：存档退出 → 继续
	flow.save_and_quit()
	var cont := flow.continue_run()
	map = game.base()
	run = flow.run
	out["continued"] = cont and run != null
	if bool(out["continued"]):
		view = map._view
		hook(run, events)
		rows.append(snap_row(run, view, "存档退出后继续", events))
		# 走到终局（一次耗很多点）
		top_up(run)
		run.travel.wait(60)
		rows.append(snap_row(run, view, "原地等 60（终局）", events))
		top_up(run)
		rows.append(snap_row(run, view, walk(map, run, partner(run), "终局后走"), events))
	# 换图：放弃这一局、开新一局
	flow.save_and_quit()
	game.queue_free()
	Support.cleanup(PREFIX)
	var got2 := open(root)
	var flow2: GameFlow = got2[1]
	if flow2.run != null and flow2.run.travel.retained_erosion != null:
		rows.append(snap_row(flow2.run, got2[2]._view, "换图：新一局开局", []))
		out["new_map"] = flow2.run.map != null
	got2[0].queue_free()
	Support.cleanup(PREFIX)
	return out


static func frame_erosion_bands(t: TestCase, root: Window) -> void:
	t.begin("MOD-572 · 侵蚀：每步按侵蚀时钟推算当前档 / 下一档 / 预警，场与地图视图的绘制输入对上；跨多档、停用、继续、终局、换图")
	var r := collect(root)
	t.check(bool(r["ok"]), "进阶二自由模式有侵蚀场：%s" % r.get("why", ""))
	if not bool(r["ok"]):
		return
	var rows: Array = r["rows"]
	var by := {}
	for row in rows:
		t.check((row["diffs"] as Array).is_empty(), "%s（时钟 %d，侵蚀时钟 %d）：%s" % [row["tag"], row["clock"], row["eclock"], "；".join(row["diffs"])])
		by[row["tag"]] = row
	var warned := rows.filter(func(x: Dictionary) -> bool: return x["status"] == "对上" and int(x["view"].get("warn", -1)) == 0)
	t.check(not warned.is_empty(), "走到第一档推进前出现过预警第 0 档")
	var before := rows.filter(func(x: Dictionary) -> bool: return String(x["tag"]).begins_with("走") and x["status"] == "无预警")
	t.check(not before.is_empty(), "预警提前量之外：无预警")
	t.check(int(by["原地等 25（补满体力）"]["view"].get("eroded", -1)) - int(rows.filter(func(x: Dictionary) -> bool: return String(x["tag"]).begins_with("走"))[-1]["view"].get("eroded", -1)) >= 2, "原地等 30：一次推进了不止一档")
	t.eq(by["停用侵蚀"]["status"], "停用", "停用侵蚀：视图清空")
	var paused := rows.filter(func(x: Dictionary) -> bool: return String(x["tag"]).begins_with("停用中走"))
	t.check(paused.size() == 2 and paused.all(func(x: Dictionary) -> bool: return x["status"] == "停用" and not String(x["tag"]).contains("没走成")), "停用中走两步：走成了、不画")
	t.eq(int(paused[-1]["eclock"]), int(by["停用侵蚀"]["eclock"]), "停用中侵蚀时钟不走")
	t.check(bool(r.get("continued", false)), "存档退出后继续")
	if by.has("原地等 60（终局）"):
		var fin: Dictionary = by["原地等 60（终局）"]
		t.check(bool(fin["want"]["total"]) and int(fin["view"].get("warn", 0)) == -1, "终局：没有下一档，预警 -1")
	t.check(by.has("换图：新一局开局"), "换图后新一局")


static func run_math(t: TestCase) -> void:
	t.begin("MOD-572 · 推算本身")
	t.eq(Q.schedule(13, 18, 12, 4, 5)["warn"], -1, "差 5 点：不预警")
	t.eq(Q.schedule(14, 18, 12, 4, 5)["warn"], 0, "差 4 点：预警第 0 档")
	t.eq(Q.schedule(18, 18, 12, 4, 5)["eroded"], 0, "到 18：第 0 档推进")
	t.eq(Q.schedule(18, 18, 12, 4, 5)["warn"], -1, "推进后下一档还差 12：不预警")
	t.eq(Q.schedule(48, 18, 12, 4, 5)["eroded"], 2, "48：一次跨到第 2 档")
	var fin := Q.schedule(500, 18, 12, 4, 5)
	t.eq([fin["eroded"], fin["warn"], fin["left"]], [5, -1, -1], "终局：最内一档、没有下一档")

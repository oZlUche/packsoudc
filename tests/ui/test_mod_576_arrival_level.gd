## MOD-576：自然升级时选牌与进点界面的先后。普通出装走实际路线（地图屏 step，往更深的环走，路上的界面按玩家常见选择看完），
## 找「这一步首次深入的经验正好升级、点上又有界面」的自然样例；再按同一章节、种子、路线重走到那一步，看压着的界面、选牌、焦点、Esc 去向，
## 选完 / 收起 / 重开以后这一屏只开一次。动画关着（同步）；开着动画的真实引擎帧在 tools/mod_576_arrival_frames.gd
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Q := preload("res://core/run/mod_576/mod576_arrival_trace.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_576"
## 搜索范围：章节 × 种子，每局最多走几步
const CHAPTERS: Array[StringName] = [&"free_mode", &"slice_ruins"]
const SEEDS := 6
const MAX_STEPS := 12


## 开游戏场景（[param fades] = 走一步的动画开不开：设置里的淡入 + 导演的总开关；[param seen] = 老玩家：讲解层都看过）
static func open(root: Window, fades: bool = false, seen: bool = false) -> Array:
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
	Support.pass_tutorials(flow)
	if seen:
		var dir := DirAccess.open(CoachOverlay.DIR)
		if dir != null:
			for f in dir.get_files():
				if f.ends_with(".json") and not flow.meta.coach_seen.has(f.get_basename()):
					flow.meta.coach_seen.append(f.get_basename())
	GameDirector.fades_allowed = fades
	if flow.settings != null:
		flow.settings.ui_fades = fades
	return [game, flow]


## 选章节、指定种子、默认出装出发，落在第一个入口；开局那次选牌按玩家选第一张。返回地图屏（没开成 null）
static func depart(game, flow: GameFlow, chapter: StringName, run_seed: int, entry: int = -1):
	flow.next_run_seed = run_seed
	flow.new_run()
	var setup = game.base()
	var found := false
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == chapter:
			setup.choose_chapter(gi)
			found = true
	if not found or not Support.depart(setup) or flow.run == null:
		return null
	var map = game.base()
	if flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(entry if entry >= 0 else flow.run.map.entry_ids[0])
	choose_all(map)
	return map


## 开着的选牌按玩家点第一张，点到不欠为止
static func choose_all(map) -> int:
	var n := 0
	while map._level_pick_panel != null and n < 12:
		n += 1
		map._level_pick_panel.choose(0)
	return n


## 往深走：没走过的邻点里环数最深的，同环取编号小的
static func next_move(run: RunState) -> int:
	var best := -1
	for id in run.travel.available_moves():
		var nd := run.map.get_node(id)
		if nd.is_visited():
			continue
		if best < 0 or nd.tier > run.map.get_node(best).tier or (nd.tier == run.map.get_node(best).tier and id < best):
			best = id
	return best


## 当前叠层的名字（空 = 没开）
static func overlay_name(game) -> String:
	var o = game._overlay
	if o == null or not is_instance_valid(o):
		return ""
	return String(o.name)


## 走一步并记一行（走完那一刻：界面压没压着、选牌开没开、焦点在哪）
static func step_row(game, flow: GameFlow, map, to: int) -> Dictionary:
	var run := flow.run
	var lv := LevelModule.of(run)
	var before := Q.snap(lv)
	var from := run.travel.current_id
	var ok: bool = map.step(to)
	var after := Q.snap(lv)
	var held: Array = game.held_screen()
	var pick: bool = map._level_pick != null
	var arrival: bool = pick and map._level_pick == map._arrival_pick
	var focus: Control = game.get_viewport().gui_get_focus_owner()
	var has_screen := GameFlow.is_overlay(flow.screen)
	return {"from": from, "to": to, "ok": ok, "tier": run.map.get_node(to).tier, "type": String(run.map.get_node(to).type),
		"before": before, "after": after, "gained": Q.gained(lv, before), "screen": flow.screen, "held": held.size() == 2,
		"held_screen": int(held[0]) if held.size() == 2 else -1, "pick": pick, "arrival": arrival, "overlay": overlay_name(game),
		"focus": "" if focus == null else String(focus.get_path()), "class": Q.classify(before, after, has_screen),
		"outcome": Q.outcome(held.size() == 2, pick, arrival, overlay_name(game) != "")}


## 叠层一路看完回地图：事件选第一个走得通的选项（体力不够撬箱就「走开」），别的屏照 [method Support.settle_one]
static func settle(flow: GameFlow) -> void:
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and guard < 30:
		guard += 1
		if flow.screen == GameFlow.Screen.EVENT and flow.run != null and flow.run.events.pending_event() != null:
			var done := false
			for i in 6:
				if flow.choose_event(i):
					done = true
					break
			if not done:
				flow.resume()
		else:
			Support.settle_one(flow)


## 一步之后按玩家常见做法收尾：选牌选第一张、放出压着的界面、界面看完回地图、回到地图又弹的选牌也选掉
static func finish_step(game, flow: GameFlow, map) -> void:
	choose_all(map)
	game._try_release()
	settle(flow)
	choose_all(map)
	game._try_release()


## 一局：沿 [method next_move] 走，最多 [param max_steps] 步；碰到同帧样例就停（不收尾，留给调用方看）
static func walk_run(game, flow: GameFlow, chapter: StringName, run_seed: int, max_steps: int) -> Dictionary:
	var out := {"chapter": String(chapter), "seed": run_seed, "path": [] as Array[int], "rows": [] as Array[Dictionary], "same": -1, "why": ""}
	var map = depart(game, flow, chapter, run_seed)
	if map == null:
		out["why"] = "没开成"
		return out
	(out["path"] as Array[int]).append(flow.run.travel.current_id)
	for i in max_steps:
		var run := flow.run
		if run == null or run.is_over() or run.phase != RunState.Phase.ON_MAP or flow.screen != GameFlow.Screen.MAP:
			out["why"] = "不在地图上（第 %d 步前，%s）" % [i, "局结束" if run == null or run.is_over() else screen_name(flow.screen)]
			break
		var to := next_move(run)
		if to < 0:
			out["why"] = "没有新点可走"
			break
		var row := step_row(game, flow, map, to)
		(out["rows"] as Array[Dictionary]).append(row)
		if not bool(row["ok"]):
			out["why"] = "没走成"
			break
		(out["path"] as Array[int]).append(to)
		if row["class"] == Q.SAME and int(row["screen"]) == GameFlow.Screen.EVENT:
			out["same"] = i     # 进点事件：要找的就是它；同帧但点上是开打前 / 休息之类的照常走过去，记在行里
			return out
		finish_step(game, flow, map)
	return out


## 搜：章节 × 种子；返回 {found（第一局有样例的那份 walk_run，或空）, tried 走过的局数, steps 一共走了几步, nearest 最近的反例}
static func search(root: Window, chapters: Array[StringName] = CHAPTERS, seeds: int = SEEDS, max_steps: int = MAX_STEPS) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var out := {"found": {}, "tried": 0, "steps": 0, "nearest": {}, "runs": [] as Array[Dictionary]}
	for ch in chapters:
		for s in range(1, seeds + 1):
			var r := walk_run(game, flow, ch, s, max_steps)
			out["tried"] = int(out["tried"]) + 1
			out["steps"] = int(out["steps"]) + (r["rows"] as Array).size()
			(out["runs"] as Array[Dictionary]).append(r)
			if int(r["same"]) >= 0:
				out["found"] = r
				game.queue_free()
				return out
			for row in r["rows"]:
				if row["class"] == Q.SAME or row["class"] == Q.LEVEL_ONLY or row["class"] == Q.OLD_OWED:
					if (out["nearest"] as Dictionary).is_empty():
						out["nearest"] = {"chapter": r["chapter"], "seed": r["seed"], "row": row}
	game.queue_free()
	return out


## 按样例重走到那一步之前（每步照常收尾）；返回地图屏，最后一步交给调用方走
static func replay_to_last(game, flow: GameFlow, sample: Dictionary):
	var path: Array = sample["path"]
	var map = depart(game, flow, StringName(String(sample["chapter"])), int(sample["seed"]), int(path[0]))
	if map == null:
		return null
	for i in range(1, path.size() - 1):
		map.step(int(path[i]))
		finish_step(game, flow, map)
	return map


## 每屏开了几次（flow 换屏信号）
static func count_screens(flow: GameFlow) -> Dictionary:
	var counts := {}
	flow.screen_changed.connect(func(s: int, _p: Dictionary) -> void: counts[s] = int(counts.get(s, 0)) + 1)
	return counts


static func screen_name(s: int) -> String:
	return String(GameFlow.Screen.find_key(s)) if GameFlow.Screen.values().has(s) else str(s)


## 样例那一步：[param mode] choose = 点第一张牌；esc = Esc 收起再从经验值管重开。返回检查用的读数
static func play_last(root: Window, sample: Dictionary, mode: String) -> Dictionary:
	var got := open(root)
	var game = got[0]
	var flow: GameFlow = got[1]
	var out := {"ok": false}
	var map = replay_to_last(game, flow, sample)
	if map == null:
		game.queue_free()
		return out
	var counts := count_screens(flow)
	var path: Array = sample["path"]
	var row := step_row(game, flow, map, int(path[path.size() - 1]))
	var first_overlay = game._overlay
	out["row"] = row
	out["ok"] = true
	var lv := LevelModule.of(flow.run)
	var screen := int(row["screen"])
	out["shows_at_step"] = int(counts.get(screen, 0))
	out["cards"] = (map._level_pick_panel.offered() as Array).size() if map._level_pick_panel != null else 0
	if mode == "esc":
		var ev := InputEventAction.new()
		ev.action = &"ui_cancel"
		ev.pressed = true
		game._input(ev)
		out["after_input_pick"] = map._level_pick != null
		out["after_input_pending"] = lv.pending()
	else:
		var before_pending := lv.pending()
		var n := 0
		while map._level_pick_panel != null and n < 12:
			n += 1
			map._level_pick_panel.choose(0)
			if map._level_pick_panel != null:
				out["held_mid"] = game.held_screen().size() == 2 and overlay_name(game) == ""     # 欠不止一次：选一张还压着
		out["chosen"] = n
		out["after_input_pick"] = map._level_pick != null
		out["after_input_pending"] = lv.pending()
		out["pending_drop"] = before_pending - lv.pending()
	out["held_before_release"] = game.held_screen().size() == 2
	out["released"] = game._try_release()
	out["overlay"] = overlay_name(game)
	out["screen"] = flow.screen
	out["shows_after_release"] = int(counts.get(screen, 0))
	out["released_again"] = game._try_release()
	out["same_overlay"] = first_overlay == null or game._overlay == first_overlay     # 同时开着那种：放不放都还是进点时那一块
	# 界面看完回地图
	settle(flow)
	out["back_on_map"] = flow.screen == GameFlow.Screen.MAP
	out["shows_after_settle"] = int(counts.get(screen, 0))
	if mode == "esc":
		out["map_pick_after_back"] = map._level_pick != null     # 收起过：回到地图不自己弹；Esc 给了界面的那种：选牌一直开着
		out["reopened"] = out["map_pick_after_back"] or map.show_level_pick()     # 玩家点经验值管重开
		out["chosen"] = choose_all(map)
		game._try_release()
	out["pending_end"] = lv.pending()
	out["shows_end"] = int(counts.get(screen, 0))
	out["screen_end"] = flow.screen
	out["visited"] = flow.run.map.get_node(int(path[path.size() - 1])).is_visited()
	game.queue_free()
	Support.cleanup(PREFIX)
	return out


static func frame_search_and_order(t: TestCase, root: Window) -> void:
	var s := search(root)
	var found: Dictionary = s["found"]
	t.check(not found.is_empty(), "范围内找到自然同帧样例（试了 %d 局 %d 步；最近反例 %s）" % [s["tried"], s["steps"], s["nearest"]])
	if found.is_empty():
		return
	var rows: Array = found["rows"]
	var last: Dictionary = rows[rows.size() - 1]
	t.eq(last["class"], Q.SAME, "最后一步是同帧样例")
	t.eq(int(last["screen"]), GameFlow.Screen.EVENT, "点上是事件")
	t.check(int(last["after"]["level"]) > int(last["before"]["level"]), "这一步升了级")
	t.check(float(last["gained"].get("depth", 0.0)) > 0.0, "这一步有首次深入经验（%s）" % [last["gained"]])
	t.check(int(last["after"]["pending"]) > int(last["before"]["pending"]), "欠选多了（%d → %d）" % [int(last["before"]["pending"]), int(last["after"]["pending"])])
	t.check(bool(last["pick"]), "走完那一刻选牌开着")
	t.check(last["outcome"] in [&"held", &"both"], "界面要么压着、要么和选牌同时开（动画关着：%s）" % last["outcome"])
	# 点第一张牌
	var a := play_last(root, found, "choose")
	t.check(bool(a["ok"]), "重走到样例那一步")
	if not bool(a["ok"]):
		return
	t.eq(a["row"]["class"], Q.SAME, "重走：同一步还是同帧样例")
	t.eq(a["row"]["outcome"], last["outcome"], "重走：走完那一刻一样")
	t.eq(int(a["shows_at_step"]), 1, "进点时换屏信号发了一次")
	t.check(not bool(a["after_input_pick"]) and int(a["after_input_pending"]) == 0, "选到不欠，选牌收了")
	t.check(String(a["overlay"]) != "", "选完界面开着（%s）" % a["overlay"])
	t.check(not bool(a["released_again"]), "再放一次：没有压着的")
	t.check(bool(a["same_overlay"]), "还是进点时那一块界面")
	t.eq(int(a["shows_after_release"]), 1, "不再发换屏")
	t.check(bool(a["back_on_map"]), "界面看完回地图")
	t.eq(int(a["shows_end"]), 1, "这一屏总共开一次")
	t.check(bool(a["visited"]), "点记成走过")
	# Esc → 回地图 → 选完（收起了就从经验值管重开）
	var b := play_last(root, found, "esc")
	t.check(bool(b["ok"]) and b["row"]["class"] == Q.SAME, "重走：Esc 那趟也是同帧样例")
	if not bool(b["ok"]):
		return
	t.check(int(b["after_input_pending"]) > 0, "Esc 不算选：还欠 %d" % int(b["after_input_pending"]))
	t.check(String(b["overlay"]) != "", "界面开着（%s）" % b["overlay"])
	t.eq(int(b["shows_after_release"]), 1, "界面开一次")
	t.check(bool(b["back_on_map"]), "界面看完回地图")
	t.check(bool(b["reopened"]) and int(b["chosen"]) >= 1 and int(b["pending_end"]) == 0, "回地图后选完（Esc 收起了 %s）" % ("否" if bool(b["map_pick_after_back"]) else "是"))
	t.eq(int(b["shows_end"]), 1, "选完：那一屏没再开")
	t.eq(int(b["screen_end"]), GameFlow.Screen.MAP, "停在地图")
	t.check(bool(b["visited"]), "点记成走过")


## 分类与逐帧判定的纯逻辑（不进游戏）
static func run_judge(t: TestCase) -> void:
	var b := {"level": 2, "pending": 0}
	t.eq(Q.classify(b, {"level": 3, "pending": 1}, true), Q.SAME, "新升 + 有界面")
	t.eq(Q.classify(b, {"level": 3, "pending": 1}, false), Q.LEVEL_ONLY, "新升没界面")
	t.eq(Q.classify({"level": 2, "pending": 1}, {"level": 2, "pending": 1}, true), Q.OLD_OWED, "旧欠")
	t.eq(Q.classify(b, b, true), Q.SCREEN_ONLY, "只有界面")
	t.eq(Q.classify(b, b, false), Q.PLAIN, "都没有")
	t.eq(Q.outcome(true, true, true, false), &"held", "压着 + 为这步弹")
	t.eq(Q.outcome(false, true, false, true), &"both", "同时开")
	t.eq(Q.outcome(true, false, false, false), &"moving", "压着、没弹")
	var good := [{"f": 1, "held": true, "pick": true, "overlay": "", "shows": 1}, {"f": 2, "held": true, "pick": false, "overlay": "", "shows": 1},
		{"f": 3, "held": false, "pick": false, "overlay": "Event", "shows": 1}]
	t.check(bool(Q.judge(good)[0]), "选牌 → 收起 → 界面：对")
	var early := [{"f": 1, "held": false, "pick": true, "overlay": "Event", "shows": 1}]
	t.check(not bool(Q.judge(early)[0]), "选牌开着界面也开：错")
	var twice := good.duplicate(true)
	twice.append({"f": 4, "held": false, "pick": false, "overlay": "Event", "shows": 2})
	t.check(not bool(Q.judge(twice)[0]), "开了两次：错")
	t.check(not bool(Q.judge([{"f": 1, "held": true, "pick": false, "overlay": "", "shows": 1}])[0]), "没弹选牌也没开：错")

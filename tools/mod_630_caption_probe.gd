## MOD-630 界面层这一半：真实地图屏上读升级选牌窗两层标题的实际文字，副本按当前批刷新外层（不改宿主文件）。
## 测试（tests/ui/test_mod_630_pick_caption.gd）与截图工具（tools/mod_630_caption_shots.gd）共用。
extends RefCounted

const C := preload("res://core/run/mod_630/mod630_caption.gd")
const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod_630"
const PRESET := "preset_offense"
const MAX_STEPS := 18


## 副本：挂在选牌遮罩上，每帧看当前批，外层不对就按这一批改写，面板那行按副本规则显隐（只改这两处文字 / 显隐，不动输入与布局）
class CaptionSync extends Node:
	const Probe := preload("res://tools/mod_630_caption_probe.gd")
	var map: Object
	var writes := 0
	func _process(_dt: float) -> void:
		sync()
	func sync() -> void:
		var lv := LevelModule.of(map.get("_run"))
		var panel = map.get("_level_pick_panel")
		var frame: OverlayFrame = Probe.frame_of(map)
		if lv == null or panel == null or frame == null or lv.pending() <= 0:
			return
		var cur := lv.current_pick()
		var o := C.outer_copy(cur)
		var want := C.text(String(o["key"]), int(o["arg"]))
		if frame.title_label.text != want:
			frame.title_label.text = want
			writes += 1
		var shown := C.inner_shown_copy(cur, lv.pending())
		var label: Label = panel.get("_title")
		if label != null and label.visible != shown:
			label.visible = shown


## 选牌窗的外层石板（[OverlayFrame]）
static func frame_of(map: Object) -> OverlayFrame:
	var panel = map.get("_level_pick_panel") if map != null else null
	var n: Node = panel
	while n != null and not (n is OverlayFrame):
		n = n.get_parent()
	return n as OverlayFrame


## 开游戏：老玩家（万神院到了、自然之神解锁、讲解都看过）
static func open(root: Window, lang: String = "zh") -> Array:
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	UiText.lang = lang
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	Support.pass_tutorials(flow)
	flow.meta.commissions.arrived[String(Pantheon.FACTION)] = 0
	Pantheon.unlock(flow.meta, &"nature")
	flow.choose_god(&"nature")
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not flow.meta.coach_seen.has(f.get_basename()):
				flow.meta.coach_seen.append(f.get_basename())
	GameDirector.fades_allowed = false
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	return [game, flow]


static func close(game) -> void:
	if game != null and is_instance_valid(game):
		game.get_parent().remove_child(game)
		game.free()
	UiText.lang = "zh"
	Support.cleanup(PREFIX)


## 出发到地图：自由模式、「进攻」那套、奉自然；开局质变窗弹出来就停（不选）
static func depart(game, flow: GameFlow, run_seed: int):
	flow.next_run_seed = run_seed
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	var sets: Array = setup._preset_list()
	for k in sets.size():
		if String((sets[k] as LoadoutDef).id) == PRESET:
			setup.choose_preset(k)
	setup.select_faith(&"nature")
	if not Support.depart(setup) or flow.run == null:
		return null
	var map = game.base()
	if flow.run.phase == RunState.Phase.PICK_SPAWN:
		map.pick_spawn(flow.run.map.entry_ids[0])
	if flow.run.vitality != null:
		flow.run.vitality.maximum = maxi(flow.run.vitality.maximum, 9999)     # 布置：体力抬满（走路不因败仗停）
		flow.run.vitality.current = flow.run.vitality.maximum
	flow.run.set_module_enabled(&"hunters", false)     # 布置：关猎手
	if map._level_pick == null:
		map._maybe_level_pick()
	return map


## 此刻两层标题的实际样子 + 本批
static func look(map) -> Dictionary:
	var lv := LevelModule.of(map._run)
	var frame := frame_of(map)
	var panel = map._level_pick_panel
	var cur := lv.current_pick() if lv != null else {}
	var label: Label = panel._title if panel != null else null
	return {"open": map._level_pick != null, "level_now": lv.level() if lv != null else -1, "pending": lv.pending() if lv != null else 0,
		"cur": cur, "kind": C.kind_of(cur), "batch_level": int(cur.get("level", 0)), "inner_key": C.inner_key(cur),
		"outer": frame.title_label.text if frame != null else "", "inner": label.text if label != null else "",
		"inner_shown": label.visible if label != null else false, "offer": (lv.offer() if lv != null and map._level_pick != null else []).map(func(x): return String(x)),
		"picks_done": lv.picks_done if lv != null else -1, "qual_done": lv.qual_done if lv != null else -1}


static func next_move(run: RunState) -> int:
	var best := -1
	var best_key := -99999
	for id in run.travel.available_moves():
		var nd := run.map.get_node(id)
		var ty := NodeEvents.effective_type(nd)
		if nd.is_visited() or ty == &"extract":
			continue
		var fight := 2 if ty in [&"elite", &"core"] else (1 if ty == &"battle" else 0)
		var key := -fight * 100 + nd.tier
		if best < 0 or key > best_key or (key == best_key and id < best):
			best = id
			best_key = key
	return best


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


static func back_to_map(game, flow: GameFlow, map) -> void:
	game._try_release()
	settle(flow)
	game._try_release()
	if map._level_pick == null:
		map._maybe_level_pick()


## 真实开局：开局质变窗按收起（Esc 那条 close_level_pick），自然走路攒经验，直到选牌窗自己再弹出来（2 级）。返回走过的点
static func walk_until_reopen(game, flow: GameFlow, map) -> Array[int]:
	var path: Array[int] = []
	map.close_level_pick()
	for i in MAX_STEPS:
		var run := flow.run
		if run == null or run.is_over() or flow.screen != GameFlow.Screen.MAP:
			break
		var to := next_move(run)
		if to < 0 or not map.step(to):
			break
		path.append(to)
		back_to_map(game, flow, map)
		if map._level_pick != null:
			break
	return path


## 【直接置位】经验写到第 [param lv_to] 级的起点
static func set_level(lv: LevelModule, lv_to: int) -> void:
	lv.xp = float(lv.rules().total_for(lv_to))
	lv.level_changed.emit()


## 一批一批选第 [param pick] 张到窗关上，每批选之前记一行（+ 判定）。[param sync] 给了就先同步一次（副本）
static func drain(map, sync: CaptionSync = null, pick: int = 0, cap: int = 12) -> Array:
	var rows := []
	var n := 0
	while map._level_pick != null and n < cap:
		n += 1
		if sync != null:
			sync.sync()
		var r := look(map)
		r["judge"] = C.judge(r["cur"], _outer_of(r["outer"], int(r["level_now"])), bool(r["inner_shown"]))
		rows.append(r)
		map._level_pick_panel.choose(mini(pick, (r["offer"] as Array).size() - 1))
	return rows


## 外层文字倒推成 {key, arg}（比级别用）
static func _outer_of(txt: String, cap: int) -> Dictionary:
	if txt == UiText.t("level.title_opening"):
		return {"key": "level.title_opening", "arg": -1}
	for l in range(2, maxi(cap, 2) + 30):
		if txt == UiText.t("level.title") % l:
			return {"key": "level.title", "arg": l}
	return {"key": "", "arg": 0}


## 【直接置位】初种长到幼芽、等着选
static func make_seed_due(lv: LevelModule) -> void:
	lv.god_state[NatureCyclePerk.SEED_STAGE] = 1
	lv.god_state[NatureCyclePerk.SEED_PTS] = 0
	lv.god_state[NatureCyclePerk.SEED_CHOICE] = true
	lv.level_changed.emit()


## 一行表
static func row_text(r: Dictionary) -> String:
	var j: Dictionary = r["judge"]
	return "| %d | %s | %d | %s | %s | %s%s | %s |" % [int(r["level_now"]), String(r["kind"]), int(r["batch_level"]), String(r["inner_key"]), String(r["outer"]),
		String(r["inner"]) if bool(r["inner_shown"]) else "（藏）", "", ("对" if bool(j["outer_ok"]) else "**外层 %d 不等于 本批 %d**" % [int(j["outer_level"]), int(j["batch_level"])]) + ("，重复" if bool(j["dup"]) else "") + ("" if bool(j["level_shown"]) else "，**没写本批级别**")]

## MOD-650：整局里的地图按下 / 松开（只读：存档写到 user://mod650_tmp/，走完删掉；不改正式入口）。
## 真实游戏场景（game.tscn）挂在根窗口上：鼠标事件经根窗口 push_input 真分发（先过地图屏 _input，再给地图视图），
## 走步与花费读真实的 run.travel（history 条数 = 走了几步，clock.total = 花掉的行动数）。
class_name Mod650Walk
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const DIR := "user://mod650_tmp"
const SEED := 20266500

var root: Window = null
var game = null
var flow: GameFlow = null


func start(p_root: Window) -> Mod650Walk:
	root = p_root
	UiText.lang = "zh"
	GameDirector.fades_allowed = false
	DirAccess.make_dir_recursive_absolute(DIR)
	game = load(GAME).instantiate()
	game.save_path = DIR + "/run.json"
	game.meta_path = DIR + "/meta.json"
	game.settings_path = DIR + "/settings.json"
	var sf := FileAccess.open(DIR + "/settings.json", FileAccess.WRITE)
	sf.store_string(JSON.stringify({"version": GameSettings.SAVE_VERSION, "language": "zh", "text_size": "medium", "ui_fades": false, "window_mode": "windowed"}))
	sf.close()
	root.add_child(game)
	return self


## 场景 _ready 之后调：跳过序章与教程，直开自由模式、站上第一个入口
func begin() -> bool:
	flow = game.flow
	if flow == null:
		return false
	flow.skip_prologue()
	flow.meta.set_flag(GameFlow.TUTORIAL_ASKED)
	flow.meta.set_flag(GameFlow.PROLOGUE_SKIPPED)
	for c in flow.tutorial_chapters():
		flow.meta.grant_unlock(c.hidden_by_unlock)
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
		if gch.departure_event != &"" and not flow.meta.briefing_seen.has(gch.departure_event):
			flow.meta.briefing_seen.append(gch.departure_event)
	flow.meta.coach_seen.append("god_pick")
	if flow.settings != null:
		flow.settings.ui_fades = false
	var nl = NoticeLayer.current()
	if nl != null:
		nl.set_process(false)
	var ch: ChapterDef = null
	for c in flow.chapters:
		if c.id == &"free_mode":
			ch = c
	for key in [&"map", &"spawn", &"level"]:
		var cid := String(ch.coach_for(key)) if ch != null and ch.has_method("coach_for") else ""
		if cid != "" and not flow.meta.coach_seen.has(cid):
			flow.meta.coach_seen.append(cid)
	if flow.begin(ch, null, SEED) == null or map() == null:
		return false
	var entries: Array = flow.run.map.entry_ids
	return not entries.is_empty() and bool(map().pick_spawn(int(entries[0])))


func finish() -> void:
	if game != null and is_instance_valid(game):
		game.free()
	game = null
	var d := DirAccess.open(DIR)
	if d != null:
		for f in d.get_files():
			d.remove(f)
		DirAccess.remove_absolute(DIR)
	GameDirector.fades_allowed = true


func base():
	return game.base() if game != null else null


func map():
	var b = base()
	return b if b != null and b.screen == GameFlow.Screen.MAP else null


func view():
	var m = map()
	return m.get("_view") if m != null else null


## 关掉盖在地图上的教程纸条（走玩家自己的「关闭」），返回关了几张
func dismiss_coach() -> int:
	var n := 0
	for c in root.find_children("*", "CoachOverlay", true, false):
		if (c as CanvasItem).is_visible_in_tree():
			c.dismiss()
			n += 1
	return n


## 开局先弹的东西（教程纸条、开局选牌）按玩家的走法收掉：纸条点关闭，选牌选第一张。返回还挡没挡着
func clear_one() -> bool:
	if dismiss_coach() > 0:
		return true
	var m = map()
	if m != null and bool(m.level_pick_open()) and m.level_pick_panel() != null:
		m.level_pick_panel().choose(0)
		return true
	return false


## 地图屏能不能接下一下点击（没在走、没开面板、没有转场）
func idle() -> bool:
	var m = map()
	var v = view()
	return m != null and v != null and not bool(m.walking()) and not bool(v.settling()) and not bool(m.revealing())


## 挡在地图上的东西（事件 / 战斗 / 面板）
func overlay_name() -> String:
	if game == null:
		return ""
	if map() == null:
		return "离开地图屏（屏 %d）" % int(flow.screen)
	var o = game.overlay()
	return String(o.get_script().get_global_name()) if o != null and o.get_script() != null else ""


## 给 [Mod650Bench] 的宿主：视图坐标换成窗口坐标再交给根窗口；改尺寸 = 改根窗口
func calls() -> Dictionary:
	return {"push": _push,
		"resize": func(s: Vector2) -> void:
			var v = view()
			root.size = root.size + Vector2i((s - Vector2(v.size)).round()),
		"state": state,
		"walkable": func() -> Array: return Array(flow.run.travel.available_moves()) if flow.run != null else []}


func state() -> Dictionary:
	var tv = flow.run.travel if flow.run != null else null
	if tv == null:
		return {"cur": -1, "steps": 0, "cost": 0}
	return {"cur": int(tv.current_id), "steps": tv.history.size(), "cost": int(tv.clock.total)}


func _push(e: InputEvent) -> void:
	var v = view()
	var me := e as InputEventMouse
	if me != null and v != null:
		var g: Vector2 = v.get_global_transform_with_canvas() * me.position
		me.position = g
		me.global_position = g
	root.push_input(e, true)

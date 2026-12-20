## MOD-627：真实开局到第一步的走法（只读：存档写到 user://mod627_tmp/，走完删掉；不改正式入口）。
## 真实游戏场景（game.tscn）挂在调用方给的根上：开局屏第三页点旗 / 点空白 / 点「出发」，地图屏点节点 —— 鼠标事件直接交给
## 收它的那个控件（开局预览的 _gui_input；地图屏先过 _input（转场中任意点击 = 到头），再给地图视图的 _gui_input），一按一松各记一行。
## 告示层的走时由这里喂（关掉它自己的 _process），同步跑与逐帧跑结果一样。每一行记：动作、按下与松开时指针下是谁、成没成、
## 屏、阶段、遮罩（开局预览的旗描金 / 地图的挑出生点蒙灰）、转场、站在哪、走了几步、告示卷（来源、要紧、还剩几秒、挂着还是排队）。
class_name Mod627Walk
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const DIR := "user://mod627_tmp"
const BOGUS := 99999

var root: Node = null
var game = null
var flow: GameFlow = null
var rows: Array = []
var clock := 0.0
## 副本做法：成功之后只撤出生提示
var retract := false
var retracted := 0
const SEED := 20266270
## 最近一次挑首步时，看得见却被别的部件盖住的邻点个数
var covered_nb := 0
var _last_coach := ""


func start(p_root: Node, lang: String, motion: bool) -> Mod627Walk:
	root = p_root
	UiText.lang = lang
	GameDirector.fades_allowed = motion
	DirAccess.make_dir_recursive_absolute(DIR)
	game = load(GAME).instantiate()
	game.save_path = DIR + "/run.json"
	game.meta_path = DIR + "/meta.json"
	game.settings_path = DIR + "/settings.json"
	var sf := FileAccess.open(DIR + "/settings.json", FileAccess.WRITE)
	sf.store_string(JSON.stringify({"version": GameSettings.SAVE_VERSION, "language": lang, "text_size": "medium", "ui_fades": motion, "window_mode": "windowed"}))
	sf.close()
	root.add_child(game)
	return self


## 场景进树、_ready 跑过之后（下一帧）再调：记教程通过、关告示层自走
func prepare(motion: bool, brief_seen: bool = false) -> bool:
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
	flow.meta.coach_seen.append("god_pick")
	if brief_seen:
		for gch in flow.chapters:
			if gch.departure_event != &"" and not flow.meta.briefing_seen.has(gch.departure_event):
				flow.meta.briefing_seen.append(gch.departure_event)
	if flow.settings != null:
		flow.settings.ui_fades = motion
	var nl = NoticeLayer.current()
	if nl != null:
		nl.set_process(false)
		nl.motion = motion
	return true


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
	UiText.lang = "zh"


func layer():
	return NoticeLayer.current()


func base():
	return game.base() if game != null else null


## 走时间：告示层按这么多秒走（转场的补间不归这里管）
func advance(sec: float, note: String = "") -> void:
	var l = layer()
	if l != null:
		l.step(sec)
	clock += sec
	if note != "":
		_row("等 %.1f 秒" % sec, "—", "—", true, note)


# --- 开局屏 ---

## 新的一局，到第三页、自由模式
func to_setup_map(carry: bool = true) -> bool:
	flow.new_run()
	var s = base()
	if s == null or s.screen != GameFlow.Screen.SETUP:
		return false
	s.set_run_seed(SEED)     # 同一张图，每次走查一样
	if carry:
		for it in flow.meta.warehouse.items():
			if s.carry_in((it as ItemInstance).uid):
				break
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.show_page(2)
			s.choose_chapter(i)
			s._sync_preview()
			break
	s._refresh()
	if s.preview() != null:
		s.preview().finish()
	_row("开局第三页", "—", "—", true, "带着 %d 件" % s.carried().size())
	return true


func entries() -> Array:
	var s = base()
	return s.preview().entry_ids() if s != null and s.preview() != null else []


## 开局预览上点（一按一松）：[param id] = 旗号；-1 = 点预览中心的空白处
func click_flag(id: int, note: String = "") -> bool:
	var s = base()
	var pv = s.preview()
	var at: Vector2 = pv.entry_point(id) if id >= 0 else _blank_on(pv)
	var before: int = s.spawn_id
	var hit: int = pv.entry_at(at)
	var tg := click_at(pv, at)
	var ok: bool = s.spawn_id == id and id >= 0
	_row("开局预览点%s" % ("旗 %d" % id if id >= 0 else "空白"), "%s·%s" % [_flag_name(hit), tg[0]], tg[1], ok, note if note != "" else ("原先 %d" % before))
	if ok:
		_after_spawn()
	return ok


## 真输入：在 [param ctrl] 的本地点 [param at] 处挪过去、按下、松开，都从根视口进（_input、叠层、模态照常拦）。
## 返回 [按下时鼠标下的部件名, 松开时鼠标下的部件名]
func click_at(ctrl: Control, at: Vector2) -> Array:
	var g: Vector2 = ctrl.get_global_transform_with_canvas() * at
	var mv := InputEventMouseMotion.new()
	mv.position = g
	mv.global_position = g
	root.push_input(mv, true)
	var hc: Control = root.gui_get_hovered_control()
	var t0 := _ctl_name(hc)
	if hc != null and t0 == "PanelContainer":
		t0 += "（%s/%s）" % [hc.get_parent().name, hc.name]
	root.push_input(_mb(g, true), true)
	root.push_input(_mb(g, false), true)
	var t1 := _ctl_name(root.gui_get_hovered_control())
	return [t0, t1]


static func _ctl_name(c: Control) -> String:
	if c == null:
		return "无"
	var sc = c.get_script()
	var gn: String = String(sc.get_global_name()) if sc != null else ""
	return gn if gn != "" else c.get_class()


func _blank_on(pv) -> Vector2:
	var c: Vector2 = pv.size * 0.5
	for k in 40:
		var p := c + Vector2.from_angle(k * 0.7) * (10.0 + k * 6.0)
		if pv.entry_at(p) < 0:
			return p
	return c


func _flag_name(hit: int) -> String:
	return "旗 %d" % hit if hit >= 0 else "空白"


## 开局屏的方法调用（工具路径）
func call_setup_pick(id: int) -> bool:
	var ok: bool = base().pick_spawn(id)
	_row("开局屏方法调用 pick_spawn(%d)" % id, "—", "—", ok, "")
	if ok:
		_after_spawn()
	return ok


## 点「出发」（按键的 pressed 信号，同真按）
func press_depart() -> bool:
	var s = base()
	var before = s
	var btn = s.get("_enter_btn")
	var dis := btn != null and bool(btn.disabled)
	if btn != null and not dis:
		btn.pressed.emit()
	elif btn == null:
		s.depart()
	var moved: bool = base() != before or briefing_up()
	_row("点「出发」", "出发键%s" % ("（灰着）" if dis else ""), "出发键", moved, "交代弹出" if briefing_up() else "")
	if base() != before:
		_after_spawn()
	return moved


## 出发前的交代（每份存档头一回）还开着
func briefing_up() -> bool:
	return flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false))


## 交代上点「知道了」：接着真出发
func ack_briefing() -> bool:
	if not briefing_up():
		return false
	var before = base()
	flow.close_briefing()
	var moved: bool = base() != before
	_row("交代「知道了」", "知道了", "知道了", moved, "")
	if moved:
		_after_spawn()
	return moved


# --- 地图屏 ---

func map():
	var b = base()
	return b if b != null and b.screen == GameFlow.Screen.MAP else null


## 直接开一局、不在开局屏挑出生点（旧存档与直开那条路）：落在挑出生点阶段
func begin_unpicked(seed_v: int) -> bool:
	var ch: ChapterDef = null
	for c in flow.chapters:
		if c.id == &"free_mode":
			ch = c
	var run := flow.begin(ch, null, seed_v)
	_row("直开一局（不挑出生点）", "—", "—", run != null, "")
	return run != null


## 地图上点节点（一按一松）。按下先过地图屏的 _input（转场中任意按下 = 到头、这一下被吃掉），没被吃才给视图
func click_node(id: int, note: String = "") -> bool:
	var m = map()
	if m == null or id < 0:
		_row("地图点节点 %d" % id, "—", "—", false, "不在地图屏" if m == null else "没有这个点")
		return false
	var v = m.get("_view")
	var at: Vector2 = v.to_screen(v.positions()[id])
	var steps0 := _steps()
	var cur0 := _cur()
	var phase0 := _phase()
	var hit_d: int = v.node_at(v.to_canvas(at))
	var was_rev: bool = bool(m.revealing())
	var tg := click_at(v, at)
	var gp: Vector2 = v.get_global_transform_with_canvas() * at
	if not Rect2(Vector2.ZERO, Vector2(root.size)).has_point(gp):
		note = ("点在窗外 %s" % str(gp.round())) + (("；" + note) if note != "" else "")
	var changed := _steps() != steps0 or _cur() != cur0 or _phase() != phase0
	_row("地图点节点 %d" % id, "节点 %d·%s%s" % [hit_d, tg[0], "（转场中）" if was_rev else ""], tg[1], changed, note)
	if phase0 == RunState.Phase.PICK_SPAWN and _phase() == RunState.Phase.ON_MAP:
		_after_spawn()
	return changed


## 地图屏的方法调用（工具路径）
func call_map_pick(id: int) -> bool:
	var ok: bool = map().pick_spawn(id)
	_row("地图屏方法调用 pick_spawn(%d)" % id, "—", "—", ok, "")
	if ok:
		_after_spawn()
	return ok


## 副本做法：成功站上出生点后只撤出生提示
func _after_spawn() -> void:
	if retract:
		var n := Mod627Notices.retract(layer())
		retracted += n
		if n > 0:
			_row("副本：撤出生提示 %d 句" % n, "—", "—", true, "")


## 再压一句别的告示（核「不误清队列」）
func push_other(text: String, urgent: bool) -> void:
	var l = layer()
	if l != null:
		l.push(text, urgent)
	_row("另压一句告示", "—", "—", true, text)


func neighbors() -> Array:
	var run := flow.run
	if run == null:
		return []
	return run.travel.available_moves()


func entry_ids_on_map() -> Array:
	return flow.run.map.entry_ids.duplicate() if flow.run != null else []


func non_entry() -> int:
	var run := flow.run
	for id in run.map.node_ids():
		if not run.map.entry_ids.has(id):
			return id
	return -1


func overlay_name() -> String:
	var out: PackedStringArray = []
	var o = game.overlay() if game != null else null
	if o != null:
		out.append(String(o.get_script().get_global_name()))
	var m = map()
	if m != null and m.get("_level_pick") != null:
		out.append("质变选牌")
	for c in root.find_children("*", "CoachOverlay", true, false):
		if (c as CanvasItem).is_visible_in_tree():
			out.append("教程纸条")
			break
	return "、".join(out)


func _cur() -> int:
	return flow.run.travel.current_id if flow.run != null and flow.run.travel != null else -1


func _steps() -> int:
	return flow.run.travel.clock.total if flow.run != null and flow.run.travel != null else 0


func _phase() -> int:
	return flow.run.phase if flow.run != null else -1


func _mb(at: Vector2, down: bool) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = at
	e.global_position = at
	return e


func _row(act: String, press: String, release: String, ok: bool, note: String) -> void:
	var b = base()
	var scr := "—"
	var mask := "—"
	var reveal := false
	if briefing_up():
		scr = "出发前交代"
	elif b != null and b.screen == GameFlow.Screen.SETUP:
		scr = "开局屏第 %d 页" % (int(b.page()) + 1)
		var pv = b.preview()
		if pv != null:
			mask = "旗描金" if bool(pv.beckon) else "—"
	elif b != null and b.screen == GameFlow.Screen.MAP:
		scr = "地图屏"
		var v = b.get("_view")
		mask = "挑出生点蒙灰" if v != null and bool(v.spawn_mask) else "—"
		reveal = bool(b.revealing())
	var ph: String = {-1: "—", RunState.Phase.PICK_SPAWN: "挑出生点", RunState.Phase.ON_MAP: "在图上"}.get(_phase(), "其他（%d）" % _phase())
	rows.append({"t": clock, "act": act, "press": press, "release": release, "ok": ok, "screen": scr, "phase": ph, "mask": mask,
		"reveal": reveal, "flow": String(GameFlow.Screen.keys()[flow.screen]), "at": _cur(), "steps": _steps(), "overlay": overlay_name(), "notices": Mod627Notices.snapshot(layer()), "note": note})


## 出生提示此刻还挂着 / 排着几句
func spawn_notices() -> Array:
	var out: Array = []
	for s in Mod627Notices.snapshot(layer()):
		if Mod627Notices.is_spawn(String(s["text"])):
			out.append(s)
	return out


## 不动手，只记一行此刻的样子
func look(note: String = "") -> void:
	_row("看一眼", "—", "—", true, note)


## 首步：从能走的邻点里挑一个（[param want_screen] = 想让它开哪种屏，挑得到就挑那种类型的点，否则第一个）
func first_step(prefer: Array = []) -> int:
	var nb := neighbors()
	if nb.is_empty():
		return -1
	var seen: Array = nb.filter(func(id): return on_screen(int(id)))     # 人点的是看得见的那几个
	if seen.is_empty() and map() != null:
		map().get("_view").follow_current(false)     # 一个都看不见：像玩家那样把镜头拉回棋子
		_row("镜头拉回棋子", "—", "—", true, "可走的邻点一个都不在窗内")
		seen = nb.filter(func(id): return on_screen(int(id)))
	if not seen.is_empty():
		nb = seen
	var open: Array = nb.filter(func(id): return not covered(int(id)))     # 再去掉被读数层盖住的
	covered_nb = nb.size() - open.size()
	if not open.is_empty():
		nb = open
	for want in prefer:
		for id in nb:
			if flow.run.map.get_node(int(id)).type == StringName(want):
				return int(id)
	return int(nb[0])


func node_type(id: int) -> String:
	return String(flow.run.map.get_node(id).type) if flow.run != null and id >= 0 else ""


## 手柄 / 键盘：焦点给预览，往右换一面旗（出出生点卡片），确认 = 挑它
func key_pick() -> bool:
	var s = base()
	var pv = s.preview()
	pv.grab_focus()
	var r := InputEventAction.new()
	r.action = &"ui_right"
	r.pressed = true
	pv._gui_input(r)
	var tip = s.hint_card()
	var tip_up: bool = tip != null and bool(tip.visible)
	var a := InputEventAction.new()
	a.action = &"ui_accept"
	a.pressed = true
	pv._gui_input(a)
	var ok: bool = s.spawn_id >= 0 and s.spawn_id == int(pv.hovered)
	_row("手柄换旗并确认（旗 %d）" % int(pv.hovered), "出生点卡片%s" % ("出着" if tip_up else "没出"), "确认键", ok, "")
	if ok:
		_after_spawn()
	return ok


## 转场还在走（动效开着时地图屏的入局化开）
func revealing() -> bool:
	var m = map()
	return m != null and bool(m.revealing())


## 像玩家那样收掉一层挡路的：教程纸条按回车（= 知道了），开局质变选牌点第一张牌（真点）。收了一层返回 true
func clear_one() -> bool:
	for c in root.find_children("*", "CoachOverlay", true, false):
		if (c as CanvasItem).is_visible_in_tree():
			var line: String = String(c.line_text())
			if line == _last_coach:
				c.acknowledge()     # 回车没被纸条接住（有窗口时焦点在别的键上）：直接按纸上的「知道了」
				_row("教程纸条点「知道了」", "知道了", "知道了", true, line.left(24))
				_last_coach = ""
				return true
			_last_coach = line
			var k := InputEventKey.new()
			k.keycode = KEY_ENTER
			k.physical_keycode = KEY_ENTER
			k.pressed = true
			root.push_input(k, true)
			var k2: InputEventKey = k.duplicate()
			k2.pressed = false
			root.push_input(k2, true)
			_row("教程纸条按回车", "回车", "回车", true, line.left(24))
			return true
	var m = map()
	if m != null and m.get("_level_pick") != null:
		var panel = m.get("_level_pick_panel")
		var card: Control = panel.find_child("Card0", true, false) if panel != null else null
		if card != null:
			var tg := click_at(card, card.size * 0.5)
			_row("开局质变选牌点第一张", tg[0], tg[1], m.get("_level_pick") == null, "")
			return true
	return false


## 地图的镜头还在跟棋子 / 棋子还没站定（点下去之前等它停）
func settling() -> bool:
	var m = map()
	if m == null:
		return false
	var v = m.get("_view")
	return v != null and (bool(v.settling()) or bool(v.following()))


## 这个点此刻画在窗内（能直接点到）
func on_screen(id: int) -> bool:
	var m = map()
	if m == null:
		return false
	var v = m.get("_view")
	var pos: Dictionary = v.positions()
	if not pos.has(id):
		return false
	var gp: Vector2 = v.get_global_transform_with_canvas() * v.to_screen(pos[id])
	return Rect2(Vector2(20, 20), Vector2(root.size) - Vector2(40, 40)).has_point(gp)


## 鼠标挪到这个点上，最上面接住的不是地图（被读数层、叠层盖着）
func covered(id: int) -> bool:
	var m = map()
	var v = m.get("_view")
	var gp: Vector2 = v.get_global_transform_with_canvas() * v.to_screen(v.positions()[id])
	var mv := InputEventMouseMotion.new()
	mv.position = gp
	mv.global_position = gp
	root.push_input(mv, true)
	return root.gui_get_hovered_control() != v

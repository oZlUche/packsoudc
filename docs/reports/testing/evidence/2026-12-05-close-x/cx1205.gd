extends SceneTree
## 作者 2026-12-05：局内叠层右上角 ×（商店 / 神坛 / 宝箱 / 铸炉）的真游戏截图。参数 <outdir>
const TAG := "CX1205"
var out := ""
var _game: Node
var _flow: GameFlow
var _f := 0
var _st := 0
var _wait := 0
var _shots := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if OS.get_environment("WSIZE") != "":
		var wh := OS.get_environment("WSIZE").split("x")
		DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	if OS.get_environment("CROSS") != "":
		CrossKey.default_style = StringName(OS.get_environment("CROSS"))
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	current_scene = _game


func L(s: String) -> void:
	print(TAG + " " + s)


func shot(n: String) -> void:
	_shots += 1
	var img := root.get_texture().get_image()
	if img != null and out != "": img.save_png("%s/%s_%02d_%s.png" % [out, TAG.to_lower(), _shots, n])


func _mouse_at(p_canvas: Vector2, button: int) -> void:
	var c := root.get_final_transform() * p_canvas
	Input.warp_mouse(c)
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = button
		e.pressed = down
		e.position = c
		e.global_position = c
		Input.parse_input_event(e)


func _hover_at(p_canvas: Vector2) -> void:
	var c := root.get_final_transform() * p_canvas
	Input.warp_mouse(c)
	var e := InputEventMouseMotion.new()
	e.position = c
	e.global_position = c
	Input.parse_input_event(e)


func _click(b: Control) -> void:
	if b == null: L("（要点的键不在）"); return
	var p := b.get_parent()
	while p != null:
		if p is ScrollContainer:
			(p as ScrollContainer).ensure_control_visible(b)
			break
		p = p.get_parent()
	_mouse_at(b.get_global_rect().get_center(), MOUSE_BUTTON_LEFT)


func _named(nm: String) -> Control:
	for n in root.find_children(nm, "Control", true, false):
		if (n as Control).is_visible_in_tree(): return n
	return null


func _labels_under(n: Node) -> String:
	if n == null: return "（无）"
	var o := []
	for l in n.find_children("*", "", true, false):
		if not (l is Label or l is RichTextLabel or l is Button) or not (l as Control).is_visible_in_tree(): continue
		var t: String = (l as RichTextLabel).get_parsed_text() if l is RichTextLabel else ((l as Button).text if l is Button else (l as Label).text)
		if t.strip_edges() != "": o.append(("[%s]" if l is Button else "%s") % t.strip_edges().replace("\n", " "))
	return " / ".join(o)


func _ms() -> Node:
	return _game.base()


func _tab(key: String) -> void:
	_click(_ms()._tab_btns[key])


func _put(id: String, grid = null) -> ItemInstance:
	var d := _flow.items.get_def(StringName(id))
	if d == null: L("（道具库没有 %s）" % id); return null
	var inst := ItemInstance.create(d, 0)
	inst.uid = _flow.meta.allocate_uid()
	var g = grid if grid != null else _flow.meta.warehouse
	if g is Canteen: (g as Canteen).stash(inst)
	else: g.try_add(inst)
	return inst


func _ids(g) -> Array:
	return g.items().map(func(i): return String((i as ItemInstance).def.id))


## 新档、拒教程，到营地返回 true
func _boot() -> bool:
	match _st:
		0:
			if _f < 60: return false
			_flow.start_new_game(); _st = 1
		1:
			var b = _game.base()
			if b != null and b.has_method("tutorial_ask_open") and b.tutorial_ask_open():
				b.decline_tutorial(); _wait = 30; _st = 2
			elif _f > 240:
				_flow.decline_tutorial(); _wait = 30; _st = 2
		2:
			if _flow.screen == GameFlow.Screen.META: return true
	return false


## 测试辅助：把 [param ids] 这几份委托直接记办成（前置一并办），声望补到 [param rep]
func _assist_done(ids: Array, faction: StringName = &"", rep: int = 0) -> void:
	var bk := _flow.meta.commissions
	for id in ids:
		var d := Commissions.def(StringName(id))
		if d == null or bk.state_of(d.id) == CommissionBook.DONE: continue
		if not bk.taken().has(d.id) and bk.state_of(d.id) != CommissionBook.READY: Commissions.take(bk, d)
		Commissions._complete(_flow.meta, d, _flow.items)
	if faction != &"":
		while bk.rep_of(faction) < rep: bk.rep[String(faction)] = bk.rep_of(faction) + 1
	_flow.sync_commissions(); _flow.save_meta(); _flow.meta.changed.emit()


## 排版溢出：可见的字落在它最近的 PanelContainer 外，或者不换行的字比自己的框宽
func _overflow(top: Node) -> String:
	if top == null: return "（无）"
	var bad := []
	var n_checked := 0
	for l in top.find_children("*", "", true, false):
		if not (l is Label or l is Button or l is RichTextLabel) or not (l as Control).is_visible_in_tree(): continue
		var c := l as Control
		n_checked += 1
		var r := c.get_global_rect()
		var p := c.get_parent()
		while p != null and not (p is PanelContainer): p = p.get_parent()
		var t: String = (l as RichTextLabel).get_parsed_text() if l is RichTextLabel else ((l as Button).text if l is Button else (l as Label).text)
		t = t.strip_edges().replace("\n", " ").left(24)
		if p != null and p != c and not (p as Control).get_global_rect().grow(2).encloses(r):
			bad.append("「%s」出 %s 框" % [t, p.name])
		elif l is Label and (l as Label).autowrap_mode == TextServer.AUTOWRAP_OFF and (l as Label).text_overrun_behavior == TextServer.OVERRUN_NO_TRIMMING and c.get_minimum_size().x > c.size.x + 1:
			bad.append("「%s」比自己的框宽（%d > %d）" % [t, int(c.get_minimum_size().x), int(c.size.x)])
	return "查了 %d 处，%s" % [n_checked, "没有溢出" if bad.is_empty() else "溢出 %d：%s" % [bad.size(), "；".join(bad.slice(0, 6))]]
var _dir := Vector2.ZERO
var _mine: Array = []
var _step := 0
var _tgt := -1
var _pan0 := Vector2.ZERO
var _t0 := 0
var _hf := 0
var _bs: Node = null
var _seen: Array = []
var _cur := ""
var _cur_ms := 0
var _cur_t := 0.0
var _round := 0
var _open1 := ""
var _hdef: StringName = &""
var _t_end := 0
func _settle() -> bool:
	var scr := _flow.screen
	if scr == GameFlow.Screen.EVENT:
		if bool(_flow.last_payload.get("briefing", false)): _flow.close_briefing()
		else:
			var top = _game.overlay() if _game.overlay() != null else _game.base()
			if top != null and top.has_method("choose_event"): top.choose_event(0)
			elif top != null and top.has_method("proceed"): top.proceed()
			else: _flow.resume()
		return false
	if scr == GameFlow.Screen.SHOP:
		var sh = _game.overlay() if _game.overlay() != null else _game.base()
		if sh != null and sh.has_method("leave"): L("（商店：离开）"); sh.leave()
		return false
	if scr != GameFlow.Screen.MAP: return false
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return false
	for p in root.find_children("*", "LevelPickPanel", true, false):
		if (p as Control).is_visible_in_tree():
			L("（升级选牌窗：选第 1 张）"); (p as LevelPickPanel).choose(0); return false
	return true


func _start_click() -> void:
	var sb: Button = _ms().get("_new_run_btn")
	if sb != null and sb.is_visible_in_tree(): _click(sb)
	elif sb != null: sb.pressed.emit()


func _setup_go() -> void:
	var sp: Node = null
	for n in root.find_children("*", "", true, false):
		if n.has_method("step_difficulty") and n.has_method("depart"): sp = n
	if sp == null: return
	var gb = sp.god_book() if sp.has_method("god_book") else null
	if gb != null: sp.close_god_book(); return
	for c in root.find_children("*", "CoachOverlay", true, false):
		(c as CoachOverlay).next(); return
	if OS.get_environment("CHAP") != "" and sp.chapter_index != int(OS.get_environment("CHAP")):
		sp.choose_chapter(int(OS.get_environment("CHAP"))); L("地图：第 %s 张" % OS.get_environment("CHAP")); return
	if sp.difficulty_index != 3:
		sp.choose_difficulty(3); L("难度：%s" % str(sp.difficulty().id if sp.difficulty() != null else "?")); return
	if sp.needs_spawn(): sp.pick_spawn(sp._preview.entry_ids()[0]); return
	if not sp.next_page(): sp.depart()


func _mv() -> MapView:
	for n in root.find_children("*", "MapView", true, false):
		if (n as CanvasItem).is_visible_in_tree(): return n
	return null


func _wheel(mv: MapView, up: bool) -> void:
	var p: Vector2 = root.get_final_transform() * (mv.get_global_transform() * mv.safe_rect().get_center())
	Input.warp_mouse(p)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_WHEEL_UP if up else MOUSE_BUTTON_WHEEL_DOWN
		b.pressed = down; b.position = p; b.global_position = p
		Input.parse_input_event(b)


func _space(down: bool) -> void:
	var k := InputEventKey.new()
	k.keycode = KEY_SPACE; k.physical_keycode = KEY_SPACE; k.pressed = down
	Input.parse_input_event(k)


func _band(mv: MapView) -> Rect2:
	var safe := mv.safe_rect()
	return Rect2(safe.position + safe.size * (1.0 - MapView.FOLLOW_BAND) * 0.5, safe.size * MapView.FOLLOW_BAND)


func _pawn_scr(mv: MapView) -> Vector2:
	var pos := mv.positions()
	return mv.to_screen(pos[mv.current_id]) if pos.has(mv.current_id) else Vector2(-1, -1)


func _pick(mv: MapView, unvisited: bool) -> int:
	var pos := mv.positions()
	var cur := mv.current_id
	var best := -1
	var bs := -INF
	for id in _flow.run.travel.available_moves():
		if _mine.has(id) or not pos.has(id): continue
		var n: MapNode = _flow.run.map.get_node(id)
		if unvisited:
			if n.is_visited() or n.type in [&"battle", &"elite", &"extract", &"core", &"junction"]: continue
		var s: float = ((pos[id] as Vector2) - (pos[cur] as Vector2)).normalized().dot(_dir)
		if s > bs: bs = s; best = id
	return best


func _click_node(mv: MapView, id: int) -> void:
	var p: Vector2 = mv.get_global_transform() * mv.to_screen(mv.positions()[id])
	_mouse_at(p, MOUSE_BUTTON_LEFT)


var _ex := -1
var _btn_txt := ""

func _ov() -> Node:
	return _game.overlay() if _game.overlay() != null else _game.base()


func _opt_btn(label: String) -> Button:
	var top := _ov()
	if top == null: return null
	for b in top.find_children("*", "Button", true, false):
		if (b as Button).is_visible_in_tree() and (b as Button).text.strip_edges() == label: return b
	return null


func _opts() -> String:
	var top := _ov()
	var o := []
	if top != null and "_option_btns" in top:
		for b in top.get("_option_btns"):
			if is_instance_valid(b) and (b as Button).is_visible_in_tree(): o.append("[%s%s]" % [(b as Button).text, "·灰" if (b as Button).disabled else ""])
	return " ".join(o)


func _ev_title() -> String:
	var top := _ov()
	for l in top.find_children("*", "Label", true, false):
		if (l as Label).is_visible_in_tree() and (l as Label).text.strip_edges() != "": return (l as Label).text.strip_edges()
	return "（无）"




func _bs_now() -> Node:
	var o = _game.overlay()
	if o != null and o.has_method("barks"): return o
	return null


func _plan_str(s: Node) -> String:
	return str(s.barks().map(func(p): return "%.1f %s「%s」" % [p["time"], p["key"], (p["line"] as BarkLine).said()]))


func _engage(def_id: StringName) -> bool:
	var hs := _flow.run.hunters
	if hs == null: L("（这一局没有猎手系统）"); return false
	var pick: Hunter = null
	for h in hs.alive():
		if def_id == &"" or h.def_id == def_id: pick = h; break
	if pick == null and def_id != &"" and not hs.alive().is_empty():
		pick = hs.alive()[0]; L("（测试辅助：把猎手 %d 的定义改成 %s）" % [pick.uid, def_id]); pick.def_id = def_id
	if pick == null: L("（没有活着的猎手）"); return false
	pick.node_id = _flow.run.travel.current_id; pick.cooldown = 0
	_hdef = pick.def_id
	L("测试辅助：猎手 %d（%s）站到玩家脚下；记仇存档 %s" % [pick.uid, pick.def_id, str(_flow.meta.bark_memory)])
	_flow.run.poke_hunters(); _flow.resume()
	return true


## 跟着回放记气泡：每换一句记一行（回放时刻、真时、上一句显示了多久）
func _watch(s: Node) -> void:
	var b: BarkBubble = s.bark_bubble()
	var sh: String = b.shown if b != null and b.visible else ""
	if sh != _cur:
		var now_ms := Time.get_ticks_msec()
		if _cur != "": _seen.append("「%s」显示 %d ms（回放 %.1f→%.1f 秒）" % [_cur, now_ms - _cur_ms, _cur_t, s.view().now()])
		_cur = sh; _cur_ms = now_ms; _cur_t = s.view().now()
		if sh != "": shot("r%d_bubble" % _round)



var _which := 0
const SCREENS := ["shop", "altar", "chest", "forge"]


func _open_one(n: String) -> bool:
	var here := _flow.run.current_node()
	match n:
		"shop":
			var econ: EconomyRules = (load(ContentPaths.asset_file("economy_rules", "standard")) as EconomyRules).duplicate()
			var node := MapNode.new()
			node.content_seed = 17
			var session := ShopSession.new(node, econ, _flow.items, _flow.run.wallet)
			_flow._go(GameFlow.Screen.SHOP, {"node": node, "session": session})
		"altar":
			_flow._go(GameFlow.Screen.ALTAR, {"node": here})
		"chest":
			_flow._go(GameFlow.Screen.CHEST, {"node": here})
		"forge":
			_flow._go(GameFlow.Screen.FORGE, {"node": here})
	return true


func _process(_d: float) -> bool:
	_f += 1
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 20000:
		L("超时 st %d 屏 %d" % [_st, _flow.screen]); shot("timeout"); quit(1); return true
	if _wait > 0:
		_wait -= 1
		return false
	var scr := _flow.screen
	if _st < 3:
		if _boot(): _st = 3
		return false
	match _st:
		3:
			_flow.settings.unlock_all = true
			_tab("expedition"); _wait = 30; _st = 4
		4:
			_start_click(); _wait = 40; _st = 5
		5:
			if scr == GameFlow.Screen.META:
				_start_click(); _wait = 40; return false
			if scr == GameFlow.Screen.SETUP:
				_setup_go(); _wait = 20; return false
			if not _settle(): _wait = 10; return false
			if _flow.run.phase == RunState.Phase.PICK_SPAWN:
				_game.base().pick_spawn(_flow.run.map.entry_ids[0]); _wait = 20; return false
			_st = 10
		10:
			if _which >= SCREENS.size():
				L("完"); quit(0); return true
			var n: String = SCREENS[_which]
			_open_one(n); _wait = 40; _st = 11
		11:
			var top = _game.overlay() if _game.overlay() != null else _game.base()
			var ck: Button = top.get("close_key") if top != null else null
			L("%s：屏 %d，关闭键 %s %s 说明「%s」；按钮文字 %s" % [SCREENS[_which], scr, "有" if ck != null else "无", str(ck.get_global_rect()) if ck != null else "", ck.tooltip_text if ck != null else "", _labels_under(top)])
			shot(SCREENS[_which])
			if ck != null:
				_hover_at(ck.get_global_rect().get_center()); _wait = 20; _st = 12
			else:
				_st = 13
		12:
			shot(SCREENS[_which] + "_hover_" + String(CrossKey.default_style))
			var top = _game.overlay() if _game.overlay() != null else _game.base()
			var ck: Button = top.get("close_key")
			_click(ck); _wait = 30; _st = 13
		13:
			L("%s：点 × 之后屏 %d（地图 %d）" % [SCREENS[_which], scr, GameFlow.Screen.MAP])
			if scr != GameFlow.Screen.MAP: _flow.hide_overlay()
			_which += 1; _wait = 20; _st = 10
	return false

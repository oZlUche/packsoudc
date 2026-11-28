extends SceneTree
## 游戏测试 v9.76（PR #1055）局内地图：进图缩放 ×1.5、滚轮上限 3、走一步镜头跟人、按住空格每帧跟、进点等棋子落地再开界面。真鼠标点点。参数 <outdir>
const TAG := "MZ1055"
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
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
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
var _log_hop: Array = []
var _hop_seen := false
var _hop_end_ms := -1
var _ov_ms := -1
var _held_seen := false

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
		if not mv.visible_rect().grow(-40).has_point(mv.to_screen(pos[id])): continue     # 只点屏上看得见的点
		var n: MapNode = _flow.run.map.get_node(id)
		if unvisited:
			if n.is_visited() or n.type in [&"battle", &"elite", &"extract", &"core", &"junction"]: continue
		var s: float = ((pos[id] as Vector2) - (pos[cur] as Vector2)).normalized().dot(_dir)
		if s > bs: bs = s; best = id
	return best


func _click_node(mv: MapView, id: int) -> void:
	var p: Vector2 = mv.get_global_transform() * mv.to_screen(mv.positions()[id])
	_mouse_at(p, MOUSE_BUTTON_LEFT)


func _process(_d: float) -> bool:
	_f += 1
	if _f % 250 == 0: print("%s ♥ f %d st %d 屏 %d wait %d" % [TAG, _f, _st, _flow.screen if _flow != null else -1, _wait])
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 12000:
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
			for p in root.find_children("*", "LevelPickPanel", true, false):
				if (p as Control).is_visible_in_tree():
					(p as LevelPickPanel).choose(0); _wait = 30; return false
			_st = 10
		# —— 1 进图缩放
		10:
			var mv := _mv()
			if mv == null: L("（没找到地图视图）"); quit(1); return true
			var c := mv.canvas_rect().size
			var room := mv.safe_rect().size
			var whole := clampf(minf(room.x / c.x, room.y / c.y), MapView.ZOOM_MIN, 1.0)
			var gap := mv.shortest_edge()
			var base := maxf(whole, MapView.START_GAP / gap) if gap > 0.0 else whole
			var old := clampf(base, MapView.ZOOM_MIN, 1.5)
			L("进图：现在缩放 %.3f；start_zoom %.3f；看全图 %.3f，最短边 %.1f → 旧公式 %.3f，新公式 %.3f（×%.2f）；设置里记的 %.3f" % [mv.zoom, mv.start_zoom(), whole, gap, old, clampf(base * 1.5, MapView.ZOOM_MIN, MapView.START_ZOOM_MAX), mv.start_zoom() / old, _flow.settings.map_zoom if "map_zoom" in _flow.settings else -1.0])
			var pos := mv.positions()
			_dir = (mv.canvas_rect().get_center() - (pos[mv.current_id] as Vector2)).normalized()
			L("　　视图 %s；安全区 %s；人在屏上 %s（在中央三分之一 %s）；往 %s 方向走" % [str(mv.size), str(mv.safe_rect()), str(_pawn_scr(mv).round()), str(_band(mv).has_point(_pawn_scr(mv))), str(_dir.snapped(Vector2(0.01, 0.01)))])
			shot("map_open")
			_st = 11
		11:
			var mv := _mv()
			for i in 16: _wheel(mv, true)
			_wait = 10; _st = 12
		12:
			var mv := _mv()
			L("滚轮放大 16 下：缩放 %.3f（上限 %.1f）；设置里记成 %s；normalize_zoom(3.0) = %.2f、(3.5) = %.2f" % [mv.zoom, MapView.ZOOM_MAX, str(_flow.settings.get("map_zoom")), GameSettings.normalize_zoom(3.0), GameSettings.normalize_zoom(3.5)])
			shot("map_zoom_max")
			mv.zoom = mv.start_zoom(); mv.focus(mv.current_id)
			GameDirector.fades_allowed = true
			_flow.settings.leave_ground_warn = false
			L("回到进图缩放 %.3f、镜头对准自己；打开动画（fades_allowed、ui_fades %s）" % [mv.zoom, str(_flow.settings.ui_fades)])
			_wait = 20; _st = 30
		# —— 2 走一步镜头跟人（目标点先标成走过，不开界面）
		30:
			if not _settle(): _wait = 10; return false
			var mv := _mv()
			if _step >= 7: _st = 40; return false
			_tgt = _pick(mv, false)
			if _tgt < 0: L("（没路可走了）"); _st = 40; return false
			_flow.run.map.get_node(_tgt).state = MapNode.State.VISITED
			_mine.append(mv.current_id)
			_pan0 = mv.pan
			var ps := _pawn_scr(mv)
			_step += 1
			_log_hop = []
			_hop_seen = false
			_hf = 0
			L("第 %d 步 %d → %d：走前人在屏上 %s（中央三分之一 %s）" % [_step, mv.current_id, _tgt, str(ps.round()), str(_band(mv).has_point(ps))])
			_click_node(mv, _tgt)
			_t0 = Time.get_ticks_msec()
			_st = 31
		31:
			var mv := _mv()
			_hf += 1
			if mv.hopping(): _hop_seen = true
			if _hf in [2, 8, 14, 20]: _log_hop.append("%dms 跳 %s 镜头动了 %.0f 跟随中 %s" % [Time.get_ticks_msec() - _t0, str(mv.hopping()), mv.pan.distance_to(_pan0), str(mv.following())])
			if _hf < 50: return false
			var ps := _pawn_scr(mv)
			L("　　到点 %s；跳过 %s；%s" % [str(mv.current_id == _tgt), str(_hop_seen), "；".join(_log_hop)])
			L("　　走完：镜头挪了 %.0f 像素；人在屏上 %s（中央三分之一 %s；离安全区中心 %.0f）；屏 %d" % [mv.pan.distance_to(_pan0), str(ps.round()), str(_band(mv).has_point(ps)), ps.distance_to(mv.safe_rect().get_center()), _flow.screen])
			if _step in [1, 4, 7]: shot("step%d" % _step)
			_wait = 10; _st = 30
		# —— 3 按住空格走一步：每帧跟着棋子
		40:
			if not _settle(): _wait = 10; return false
			_space(true)
			_wait = 6; _st = 41
		41:
			var mv := _mv()
			L("按住空格：锁住 %s；人离安全区中心 %.0f" % [str(mv.lock_on_player), _pawn_scr(mv).distance_to(mv.safe_rect().get_center())])
			_tgt = _pick(mv, false)
			if _tgt < 0: L("（没路）"); _st = 50; return false
			_flow.run.map.get_node(_tgt).state = MapNode.State.VISITED
			_mine.append(mv.current_id)
			_pan0 = mv.pan
			_log_hop = []
			_hf = 0
			_click_node(mv, _tgt)
			_t0 = Time.get_ticks_msec()
			_st = 42
		42:
			var mv := _mv()
			_hf += 1
			if mv.hopping():
				var pc: Vector2 = mv.to_screen(mv._hop_canvas())
				_log_hop.append("%dms 跳中棋子离中心 %.1f 镜头已挪 %.0f" % [Time.get_ticks_msec() - _t0, pc.distance_to(mv.safe_rect().get_center()), mv.pan.distance_to(_pan0)])
			if _hf == 10: shot("space_mid_hop")
			if _hf < 40: return false
			var step := maxi(1, _log_hop.size() / 5)
			var sm: Array = []
			for i in range(0, _log_hop.size(), step): sm.append(_log_hop[i])
			L("　　第 %d → %d 步（按着空格）跳了 %d 帧：%s" % [_mine[-1], _tgt, _log_hop.size(), "；".join(sm)])
			L("　　落地：人离中心 %.1f；镜头共挪 %.0f" % [_pawn_scr(mv).distance_to(mv.safe_rect().get_center()), mv.pan.distance_to(_pan0)])
			_space(false)
			_wait = 6; _st = 43
		43:
			L("　　松开空格：锁住 %s" % str(_mv().lock_on_player))
			_st = 50
		# —— 4 进一个没用过的点：等棋子落地再开界面
		50:
			if not _settle(): _wait = 10; return false
			var mv := _mv()
			_tgt = _pick(mv, true)
			if _tgt < 0:
				_mine.clear()
				_tgt = _pick(mv, true)
			if _tgt < 0: L("（附近没有没用过的非战斗点）"); _st = 60; return false
			L("进点 %d（%s）：" % [_tgt, String(_flow.run.map.get_node(_tgt).type)])
			_hf = 0; _hop_seen = false; _hop_end_ms = -1; _ov_ms = -1; _held_seen = false; _log_hop = []
			_click_node(mv, _tgt)
			_t0 = Time.get_ticks_msec()
			_st = 51
		51:
			var mv := _mv()
			_hf += 1
			var ms := Time.get_ticks_msec() - _t0
			var hop: bool = mv != null and mv.hopping()
			if hop: _hop_seen = true
			if _hop_seen and not hop and _hop_end_ms < 0: _hop_end_ms = ms
			var held: Array = _game.held_screen()
			if not held.is_empty(): _held_seen = true
			var ov = _game.overlay()
			if ov != null and _ov_ms < 0:
				_ov_ms = ms
				_log_hop.append("%dms 界面开了（%s）" % [ms, ov.name])
			if _hf in [2, 6, 12, 18]: _log_hop.append("%dms 跳 %s 等着开 %s 屏 %d 叠层 %s" % [ms, str(hop), str(held.slice(0, 1)), _flow.screen, str(ov != null)])
			if _hf == 6: shot("enter_hopping")
			if _hf < 60: return false
			L("　　%s" % "；".join(_log_hop))
			L("　　跳过 %s，%d ms 落地；等过界面 %s；界面在 %d ms 开（落地后 %d ms）；屏 %d" % [str(_hop_seen), _hop_end_ms, str(_held_seen), _ov_ms, _ov_ms - _hop_end_ms, _flow.screen])
			shot("enter_opened")
			_st = 60
		60:
			L("完")
			quit(0); return true
	return false

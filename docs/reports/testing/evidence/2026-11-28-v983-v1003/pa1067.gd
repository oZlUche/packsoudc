extends SceneTree
## 游戏测试 v9.81（PR #1067）《远道而来》：带着委托进局，走到撤离点，选项里有【接应万神院的代表】，真点 → 对话「万神院的代表」只有【返回】 → 回撤离点这一项没了 → 撤离 → 委托可交。参数 <outdir>
const TAG := "PA1067"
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


func _path_to_extract() -> Array:
	var m := _flow.run.map
	var from := _flow.run.travel.current_id
	var prev := {from: -1}
	var q: Array = [from]
	while not q.is_empty():
		var at: int = q.pop_front()
		if at != from and m.get_node(at).type == &"extract":
			var p: Array = []
			var b := at
			while b != from: p.push_front(b); b = int(prev[b])
			return p
		for nb in m.neighbors(at):
			if not prev.has(nb): prev[nb] = at; q.append(nb)
	return []


func _process(_d: float) -> bool:
	_f += 1
	if _f % 250 == 0: print("%s ♥ f %d st %d 屏 %d wait %d" % [TAG, _f, _st, _flow.screen if _flow != null else -1, _wait])
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 9000:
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
			_flow.meta.commissions.formal_extractions = 3
			_flow.sync_commissions(); _flow.save_meta()
			L("测试辅助：成功撤离记成 3 次；《远道而来》状态 %s" % _flow.meta.commissions.state_of(&"pantheon_arrival"))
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
		10:
			var p := _path_to_extract()
			if p.is_empty(): L("（找不到撤离点）"); quit(1); return true
			_ex = p[-1]
			for id in p.slice(0, p.size() - 1): _flow.run.map.get_node(id).state = MapNode.State.VISITED
			L("最近的撤离点 %d，路上 %d 个点（测试辅助：路上的点标成走过，不开界面）" % [_ex, p.size() - 1])
			_flow.settings.leave_ground_warn = false
			_flow.run.wallet.earn(500)
			L("（测试辅助：给这一局 500 钱，够付撤离费）")
			if p.size() == 1: _game.base().step(_ex)
			else: _game.base().walk_to(_ex)
			_wait = 30; _st = 11
		11:
			if scr == GameFlow.Screen.MAP:
				if _flow.run.travel.current_id != _ex and not _game.base().walking():
					L("（停在 %d，接着走）" % _flow.run.travel.current_id)
					var p := _path_to_extract()
					for id in p.slice(0, p.size() - 1): _flow.run.map.get_node(id).state = MapNode.State.VISITED
					if p.size() == 1: _ex = p[-1]; _game.base().step(_ex)
					elif not p.is_empty(): _ex = p[-1]; _game.base().walk_to(_ex)
				_wait = 20; return false
			if scr == GameFlow.Screen.SHOP or scr == GameFlow.Screen.SEARCH: _settle(); _wait = 20; return false
			if scr != GameFlow.Screen.EVENT: L("（屏 %d）" % scr); _wait = 20; return false
			L("到撤离点：事件 %s；选项 %s" % [_ev_title(), _opts()])
			shot("extract_options")
			var b := _opt_btn("接应万神院的代表")
			if b == null: b = _opt_btn("Meet the Senatus envoy")
			if b == null: L("BAD 没有【接应万神院的代表】"); quit(1); return true
			L("　　点【%s】" % b.text)
			_click(b); _wait = 20; _st = 12
		12:
			L("对话：事件 %s；字：%s" % [_ev_title(), _labels_under(_ov()).left(300)])
			L("　　选项 %s；《远道而来》这一步进度 %d" % [_opts(), CommissionModule.of(_flow.run).progress(&"pantheon_arrival", 0)])
			shot("envoy_talk")
			var b := _opt_btn("返回")
			if b == null: b = _opt_btn("Back")
			if b == null:
				var c := _opt_btn("继续")
				if c == null: c = _opt_btn("Continue")
				if c != null and _wait == 0 and not has_meta("cont"):
					set_meta("cont", 1); L("　　（先是结果页，点【%s】）" % c.text); shot("talk_result"); _click(c); _wait = 20; return false
				L("BAD 没有【返回】"); quit(1); return true
			_click(b); _wait = 20; _st = 13
		13:
			L("返回后：事件 %s；选项 %s" % [_ev_title(), _opts()])
			L("　　【接应万神院的代表】还在：%s" % str(_opt_btn("接应万神院的代表") != null or _opt_btn("Meet the Senatus envoy") != null))
			shot("extract_after_talk")
			_st = 14
		14:
			var b := _opt_btn("撤离")
			if b == null: b = _opt_btn("Extract")
			L("点【%s】撤离" % ("（没找到，choose(0)）" if b == null else b.text))
			if b != null: _click(b)
			else: _ov().choose(0)
			_wait = 40; _st = 15
		15:
			if scr == GameFlow.Screen.RESULT:
				if not has_meta("res"): set_meta("res", 1); shot("result"); L("结算页：%s" % _labels_under(_ov()).left(300))
				_flow.finish_result(); _wait = 40; return false
			if scr == GameFlow.Screen.EVENT:
				var cb := _opt_btn("继续")
				if cb == null: cb = _opt_btn("Continue")
				if not has_meta("evshot"): set_meta("evshot", 1); shot("after_extract_click"); L("（点撤离后还在事件屏：%s）" % _labels_under(_ov()).left(300))
				if cb != null: _click(cb); _wait = 30; return false
			if scr != GameFlow.Screen.META: _wait = 20; return false
			L("回营地：《远道而来》状态 %s；万神院来了 %s" % [_flow.meta.commissions.state_of(&"pantheon_arrival"), str(Pantheon.arrived(_flow.meta))])
			_tab("commissions"); _wait = 20; _st = 16
		16:
			shot("camp_story")
			L("委托页：%s" % _labels_under(_ms().commission_panel()).left(300))
			L("完"); quit(0); return true
	return false

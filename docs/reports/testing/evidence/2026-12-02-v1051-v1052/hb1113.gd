extends SceneTree
## 游戏测试 v10.35（PR #1113，报告 423）：真实猎手战与核心战的对手气泡短句；4 倍速可读性；拖时间轴 / 跳过；同一猎手第二次开场白（跨局记仇）。参数 <outdir>
const TAG := "HB1113"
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
var _used := {}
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


func _process(_d: float) -> bool:
	_f += 1
	if _f % 250 == 0: print("%s ♥ f %d st %d 屏 %d wait %d" % [TAG, _f, _st, _flow.screen if _flow != null else -1, _wait])
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 20000:
		L("超时 st %d 屏 %d" % [_st, _flow.screen]); shot("timeout"); quit(1); return true
	if _flow != null and _flow.screen == GameFlow.Screen.BATTLE and _round == 0 and get_meta("tr", 0) < 70 and _f % 3 == 0:
		var bb = _bs_now()
		if bb != null:
			set_meta("tr", get_meta("tr", 0) + 1)
			L("　　　追踪 f%d st%d：回放 %.2f 秒 在播 %s 速度 %.0f 过场 %s 教程 %s 气泡「%s」" % [_f, _st, bb.view().now(), str(bb.view().is_playing()), bb.view().speed(), str(bb.intro_running()), str(bb.coach() != null), bb.bark_bubble().shown if bb.bark_bubble() != null and bb.bark_bubble().visible else ""])
	if _bs != null and is_instance_valid(_bs) and _st in [21, 22] and _flow.screen == GameFlow.Screen.BATTLE: _watch(_bs)
	if _wait > 0:
		_wait -= 1
		return false
	var scr := _flow.screen
	if _st < 3:
		if _boot(): _st = 3
		return false
	match _st:
		3:
			_flow.player_baseline = CombatantBaseline.with_hp(10000.0)
			_flow.settings.unlock_all = true
			L("测试辅助：我方生命 10000（保证打赢、不中途死）")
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
			if OS.get_environment("MODE") == "ob": _st = 55; return false
			_flow.run.player_baseline = CombatantBaseline.with_hp(10000.0)
			var hs := _flow.run.hunters
			L("猎手：%s" % (str(hs.alive().map(func(h): return "%d=%s" % [h.uid, h.def_id])) if hs != null else "无"))
			if hs != null and hs.alive().is_empty(): hs.spawn(); L("测试辅助：放出猎手 %s" % str(hs.alive().map(func(h): return "%d=%s" % [h.uid, h.def_id])))
			if not _engage(&"" if _round == 0 else _hdef): quit(1); return true
			_wait = 30; _st = 11
		11:
			if scr == GameFlow.Screen.EVENT:
				L("事件：%s；选项 %s" % [_ev_title(), _opts()])
				shot("r%d_event" % _round)
				var top = _game.overlay() if _game.overlay() != null else _game.base()
				if top.has_method("choose"): top.choose(0)
				else: top.choose_event(0)
				_wait = 20; return false
			if scr == GameFlow.Screen.PREBATTLE:
				_game.overlay().start_battle(); _wait = 20; return false
			if scr == GameFlow.Screen.BATTLE:
				_bs = _bs_now(); _st = 20; return false
			if scr == GameFlow.Screen.MAP and _settle(): L("（回到地图，没开打）"); quit(1); return true
			_wait = 10
		20:
			var s := _bs
			L("【第 %d 场】回放屏：气泡 %s；短句 %d 句：%s" % [_round + 1, str(s.bark_bubble() != null), s.barks().size(), _plan_str(s)])
			L("　　载荷 speaker=%s bark_memory=%s" % [str(_flow.last_payload.get("speaker", "")), str(_flow.last_payload.get("bark_memory", {}))])
			if not s.barks().is_empty() and _round == 0: _open1 = (s.barks()[0]["line"] as BarkLine).said()
			s.view().set_speed(4.0)
			_seen.clear(); _cur = ""; _t_end = Time.get_ticks_msec() + 60000
			_st = 21
		21:
			var s := _bs
			if s.intro_running(): return false
			var co = s.coach()
			if co != null and is_instance_valid(co) and (co as Control).is_visible_in_tree():
				(co as CoachOverlay).next(); _wait = 5; return false
			if s.view().now() < 1.5 and _f % 6 == 0:
				L("　　　开头 回放 %.2f 秒：在播 %s，气泡「%s」" % [s.view().now(), str(s.view().is_playing()), s.bark_bubble().shown if s.bark_bubble() != null and s.bark_bubble().visible else ""])
			if s.view().is_playing() == false and s.view().now() > 0.5 or Time.get_ticks_msec() > _t_end:
				_wait = 30; _st = 22
		22:
			var s := _bs
			if _cur != "": _seen.append("「%s」最后停着（回放 %.1f 秒起）" % [_cur, _cur_t])
			L("　　4 倍速放完（回放 %.1f 秒）：%s" % [s.view().now(), "；".join(_seen)])
			shot("r%d_end" % _round)
			_st = 30 if _round == 0 else 40
		30:
			var s := _bs
			var plan: Array = s.barks()
			if plan.size() >= 3:
				var k := 1
				var t := float(plan[k]["time"]) + 0.5
				s.view().seek(t)
				set_meta("sk", [k, t])
			_wait = 10; _st = 31
		31:
			var s := _bs
			if has_meta("sk"):
				var k: int = get_meta("sk")[0]
				L("　　拖到第 %d 句之后 0.5 秒（%.1f）：气泡「%s」，应为「%s」" % [k + 1, get_meta("sk")[1], s.bark_bubble().shown if s.bark_bubble().visible else "（没有）", (s.barks()[k]["line"] as BarkLine).said()])
				shot("r0_seek")
				var plan: Array = s.barks()
				var t2 := float(plan[k]["time"]) + BarkScript.GAP + 0.3
				if k + 1 < plan.size() and t2 >= float(plan[k + 1]["time"]): t2 = float(plan[k + 1]["time"]) - 0.1
				s.view().seek(t2); set_meta("sk2", t2)
			_wait = 10; _st = 32
		32:
			var s := _bs
			if has_meta("sk2"):
				L("　　再拖到 %.1f（那一句过去很久、下一句还没到）：气泡「%s」" % [get_meta("sk2"), s.bark_bubble().shown if s.bark_bubble().visible else "（没有）"])
			s.view().skip_to_end()
			_wait = 20; _st = 33
		33:
			var s := _bs
			L("　　跳过到末尾：气泡「%s」，最后一句是「%s」" % [s.bark_bubble().shown if s.bark_bubble().visible else "（没有）", (s.barks()[-1]["line"] as BarkLine).said() if not s.barks().is_empty() else ""])
			shot("r0_skip_end")
			_wait = 200; _st = 34
		34:
			var s := _bs
			L("　　跳过后再等约 3 秒：气泡还在 %s" % str(s.bark_bubble().visible))
			L("　　记仇存档（打完就写）：%s" % str(_flow.meta.bark_memory))
			_st = 40
		40:
			# 离开回放与战利品，回地图
			if scr == GameFlow.Screen.BATTLE:
				var s := _bs_now()
				if s != null and s.has_method("proceed"): s.proceed()
				elif s != null and s.has_method("close"): s.close()
				else: _flow.resume()
				_wait = 20; return false
			if scr == GameFlow.Screen.LOOT:
				_flow.hide_overlay(); _wait = 20; return false
			if scr == GameFlow.Screen.RANSOM: L("（输了，赎金屏：不给）"); _flow.refuse_ransom(); _wait = 20; return false
			if scr == GameFlow.Screen.RESULT: L("（一局结束了）"); quit(1); return true
			if not _settle(): _wait = 10; return false
			if OS.get_environment("MODE") == "ob":
				L("　　记仇存档（普通 / 精英不该写）：%s" % str(_flow.meta.bark_memory))
				if _round == 0: _round = 1; _wait = 10; _st = 55
				else: _st = 90
				return false
			if _round == 0 and OS.get_environment("TRACE_ONLY") != "": _st = 90; return false
			if _round == 0: _round = 1; _wait = 10; _st = 10
			elif _round == 1: _st = 50
			else: _st = 90
		50:
			var m := _flow.run.map
			var core := -1
			for n in m.nodes.values(): if n.type == &"core": core = n.id
			if core < 0: L("（这张图没有核心点）"); _st = 90; return false
			var nb: int = m.neighbors(core)[0]
			L("核心点 %d，敌人 %s；测试辅助：玩家直接站到它隔壁 %d，再走一步进去" % [core, str(m.get_node(core).content.get("enemy", "")), nb])
			_flow.run.travel.current_id = nb
			m.get_node(nb).state = MapNode.State.VISITED
			_game.base().step(core)
			_round = 2; _wait = 40; _st = 11
		55:
			_flow.run.player_baseline = CombatantBaseline.with_hp(10000.0)
			var want := &"battle" if _round == 0 else &"elite"
			var m := _flow.run.map
			var tgt := -1
			for n in m.nodes.values():
				var sps := OS.get_environment("SPS").split(",", false)
				var tok: bool = (n.type == want) if sps.is_empty() else (n.type in [&"battle", &"elite"])
				if tok and not n.is_visited() and EnemyKit.has_enemy(n.content):
					var e: EnemyDef = _flow.enemies.enemy(StringName(String(n.content.get("enemy", "")))) if _flow.get("enemies") != null else null
					L("　候选 %s 点 %d：敌人 %s 物种 %s 有短句 %s" % [n.type, n.id, str(n.content.get("enemy", "")), str(e.species) if e != null else "?", str(BarkDef.get_def(StringName(String(n.content.get("enemy", "")))) != null)])
					var sp_ok: bool = sps.is_empty() or (e != null and String(e.species) == sps[mini(_round, sps.size() - 1)] and not _used.has(String(n.content.get("enemy", ""))))
					if sp_ok and BarkDef.get_def(StringName(String(n.content.get("enemy", "")))) != null and tgt < 0: tgt = n.id; _used[String(n.content.get("enemy", ""))] = true
			var force := OS.get_environment("FORCE").split(",", false)
			if tgt < 0 and not force.is_empty():
				for n in m.nodes.values():
					if n.type == want and not n.is_visited() and EnemyKit.has_enemy(n.content):
						var fid: String = force[mini(_round, force.size() - 1)]
						L("测试辅助：图上没有合适的点，把 %s 点 %d 的敌人 %s 换成 %s" % [want, n.id, str(n.content.get("enemy", "")), fid])
						var fdef: EnemyDef = _flow.enemies.enemy(StringName(fid))
						var frng := RandomNumberGenerator.new(); frng.seed = 1132 + _round
						var built: Dictionary = EnemyPlacer.build_content(fdef, _flow.run.pool, _flow.run.items, fdef.strength, frng)
						n.content = built["content"]
						L("　　按游戏的规则重新生成这一点：%s" % str(n.content).left(300))
						tgt = n.id; break
			if tgt < 0: L("（没找到会说话的 %s 点）" % want); _st = 90; return false
			var nb: int = m.neighbors(tgt)[0]
			L("测试辅助：站到 %s 点 %d 隔壁 %d，再走一步进去" % [want, tgt, nb])
			_flow.run.travel.current_id = nb
			m.get_node(nb).state = MapNode.State.VISITED
			_game.base().step(tgt)
			_wait = 40; _st = 11
		90:
			L("完"); quit(0); return true
	return false

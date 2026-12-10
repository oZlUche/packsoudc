extends SceneTree
## 游戏测试 v9.83–v10.02 出征三屏走查：第一屏神龛悬浮（v9.92）；第二屏道具悬浮窗（v9.83 半屏定方向、v9.87 / v10.02 双持与战斗小节、v9.88 包的一行）、
## 负重条（v9.94）；第三屏材料倾向键（v10.00）、出生点悬浮窗与灰【出发】原因（v9.90）。参数 <outdir>
const TAG := "DP1002"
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
var _sp: Node = null
var _hov: Array = []
var _hi := 0

func _setup() -> Node:
	for n in root.find_children("*", "", true, false):
		if n.has_method("step_difficulty") and n.has_method("depart"): return n
	return null


func _start_click() -> void:
	var sb: Button = _ms().get("_new_run_btn")
	if sb != null and sb.is_visible_in_tree(): _click(sb)
	elif sb != null: sb.pressed.emit()


func _tip_rects() -> Array:
	var o := []
	for n in root.find_children("*", "", true, false):
		if n is Control and (n as Control).is_visible_in_tree() and (String(n.name).contains("Tip") or n.get_class() == "TooltipPanel" or n is HoverTip):
			var r := (n as Control).get_global_rect()
			if r.size.x > 1700:
				var best: Control = null
				for p in n.find_children("*", "PanelContainer", true, false):
					var pr := (p as Control).get_global_rect()
					if (p as Control).is_visible_in_tree() and pr.size.x < 1700 and (best == null or pr.get_area() > best.get_global_rect().get_area()): best = p
				if best != null: r = best.get_global_rect()
			if r.size.x > 40 and r.size.y > 20: o.append([String(n.name), r, _labels_under(n).left(400)])
	for w in root.get_children(true):
		if w is Window and (w as Window).visible and w != root: o.append(["窗", Rect2((w as Window).position, (w as Window).size), _labels_under(w).left(400)])
	return o


func _cell_of(board: GridInventory, uid: int) -> Vector2i:
	for y in board.size.y:
		for x in board.size.x:
			if board.cell_uid(Vector2i(x, y)) == uid: return Vector2i(x, y)
	return Vector2i(-1, -1)


func _add(board: GridInventory, id: String) -> ItemInstance:
	var d := _flow.items.get_def(StringName(id))
	if d == null: L("（道具库没有 %s）" % id); return null
	var inst := ItemInstance.create(d, 0)
	inst.uid = _flow.meta.allocate_uid()
	if not board.try_add(inst, true): L("（%s 放不下）" % id); return null
	return inst


func _process(_d: float) -> bool:
	_f += 1
	if _flow == null:
		_flow = _game.flow
		return false
	if _f > 9000:
		L("超时 st %d" % _st); shot("timeout"); quit(1); return true
	if _wait > 0:
		_wait -= 1
		return false
	if _st < 3:
		if _boot(): _st = 3
		return false
	match _st:
		3:
			var bk := _flow.meta.commissions
			bk.arrived[String(Pantheon.FACTION)] = 0
			bk.rep[String(Pantheon.FACTION)] = 100
			bk.signed[String(Pantheon.FACTION)] = 1
			for g in [&"brute", &"sun", &"nature", &"skill", &"hunt", &"earth"]:
				if not _flow.meta.temples.has(g): _flow.meta.temples.append(g)
			bk.grants["bias"] = true
			_flow.save_meta()
			L("测试辅助：万神院已到、六座神殿都解锁；材料倾向开了（%s）" % str(_flow.bias_open()))
			_tab("expedition"); _wait = 30; _st = 4
		4:
			_start_click(); _wait = 40; _st = 5
		5:
			if _flow.screen == GameFlow.Screen.META: _start_click(); _wait = 40; return false
			_sp = _setup()
			if _sp == null: _wait = 20; return false
			var gb = _sp.god_book()
			if gb != null: _sp.close_god_book(); _wait = 10; return false
			for c in root.find_children("*", "CoachOverlay", true, false):
				(c as CoachOverlay).next(); _wait = 10; return false
			_sp.show_page(0); _wait = 20; _st = 10
		# —— 第一屏：神龛
		10:
			var shr: Array = []
			for n in root.find_children("Shrine_*", "Control", true, false):
				if (n as Control).is_visible_in_tree(): shr.append(n)
			L("第一屏神龛 %d 个" % shr.size())
			for n in shr: L("　　%s：%s" % [n.name, (n as Control).tooltip_text])
			if not shr.is_empty():
				_hov = [shr[1] if shr.size() > 1 else shr[0]]
				_hover_at((_hov[0] as Control).get_global_rect().get_center())
			_wait = 100; _st = 11
		11:
			L("悬停 %s 后：%s" % [(_hov[0] as Control).name if not _hov.is_empty() else "-", str(_tip_rects().map(func(t): return t[2]))])
			shot("p1_shrine_hover")
			_hover_at(Vector2(5, 5))
			_sp.show_page(1); _wait = 30; _st = 20
		# —— 第二屏：道具与负重
		20:
			var b: GridInventory = _sp.board
			if b == null: L("（没有棋盘）"); _st = 30; return false
			_hov = []
			for id in ["fanny_pack", "quiver", "bag_long"]:
				_add(b, id)
			for id in ["berserker_twin_axes", "magic_staff", "shortbow", "arrows", "fire_crystal", "knife"]:
				var inst := _add(b, id)
				if inst != null: _hov.append(inst)
			for id in ["fanny_pack", "quiver"]:
				for it in b.items():
					if (it as ItemInstance).def.id == StringName(id): _hov.append(it); break
			_sp._refresh()
			L("棋盘上：%s" % str(b.items().map(func(i): return String((i as ItemInstance).def.id))))
			L("负重条：%s；分段 %s；灌入 %.2f" % [_sp._load_bar.head_text(), str(_sp._load_bar.segment_names()), _sp._load_bar.fill_ratio()])
			_hi = 0; _wait = 20; _st = 21
		21:
			if _hi >= _hov.size(): _st = 23; return false
			var inst := _hov[_hi] as ItemInstance
			var v: InventoryView = _sp._board_view
			var c := _cell_of(_sp.board, inst.uid)
			var p: Vector2 = v.get_global_transform() * (v.cell_origin_px(c) + Vector2(v.cell_px, v.cell_px) * 0.5)
			_hover_at(p); set_meta("p", p)
			_wait = 40; _st = 22
		22:
			var inst := _hov[_hi] as ItemInstance
			var p: Vector2 = get_meta("p")
			var tips := _tip_rects()
			var side := "-"
			for t in tips:
				var r: Rect2 = t[1]
				side = ("右" if r.position.x >= p.x else ("左" if r.end.x <= p.x else "压着")) + ("下" if r.position.y >= p.y - 40 else "上")
			L("悬停 %s（鼠标 %s，在%s半屏）：窗在鼠标%s；%s" % [inst.def.id, str(p.round()), "左" if p.x < 888 else "右", side, str(tips.map(func(t): return "%s %s：%s" % [t[0], str((t[1] as Rect2).position.round()) + "+" + str((t[1] as Rect2).size.round()), t[2]]))])
			shot("p2_tip_%s" % String(inst.def.id))
			_hover_at(Vector2(5, 5))
			_hi += 1; _wait = 15; _st = 21
		23:
			var v: InventoryView = _sp._warehouse_view
			var inv = v.inventory
			var it := (inv.items()[0] as ItemInstance) if not inv.items().is_empty() else null
			if it == null: L("（仓库没东西）"); _st = 25; return false
			var c := Vector2i(-1, -1)
			for y in inv.size.y:
				for x in inv.size.x:
					if c.x < 0 and inv.cell_uid(Vector2i(x, y)) == it.uid: c = Vector2i(x, y)
			var p: Vector2 = v.get_global_transform() * (v.cell_origin_px(c) + Vector2(v.cell_px, v.cell_px) * 0.5)
			_hover_at(p); set_meta("p", p); set_meta("wit", String(it.def.id))
			_wait = 40; _st = 24
		24:
			var p: Vector2 = get_meta("p")
			var tips := _tip_rects()
			var side := "-"
			for t in tips:
				var r: Rect2 = t[1]
				side = ("右" if r.position.x >= p.x else ("左" if r.end.x <= p.x else "压着")) + ("下" if r.position.y >= p.y - 40 else "上")
			L("悬停仓库里的 %s（鼠标 %s，在%s半屏）：窗在鼠标%s；%s" % [get_meta("wit"), str(p.round()), "左" if p.x < 888 else "右", side, str(tips.map(func(t): return "%s+%s" % [str((t[1] as Rect2).position.round()), str((t[1] as Rect2).size.round())]))])
			shot("p2_tip_warehouse_right")
			_hover_at(Vector2(5, 5)); _wait = 15; _st = 25
		25:
			var b: GridInventory = _sp.board
			for id in ["bag_long", "bag_long", "bag_long", "plate_cuirass", "tower_shield", "warhammer", "plate_cuirass", "tower_shield", "warhammer"]:
				_add(b, id)
			_sp._refresh()
			_wait = 20; _st = 26
		26:
			L("加重后负重条：%s；灌入 %.2f；条的提示：%s" % [_sp._load_bar.head_text(), _sp._load_bar.fill_ratio(), _sp._load_bar._bar.tooltip_text])
			_hover_at(_sp._load_bar._bar.get_global_rect().get_center())
			_wait = 100; _st = 27
		27:
			L("悬停负重条：%s" % str(_tip_rects().map(func(t): return t[2])))
			shot("p2_loadbar_hover")
			_hover_at(Vector2(5, 5))
			_sp.show_page(2); _wait = 40; _st = 30
		# —— 第三屏：倾向、出生点
		30:
			var offers: Array = _sp.bias_offers()
			var btns: Dictionary = _sp.bias_buttons()
			L("第三屏：倾向 %s；键 %s；选中 %s" % [str(offers), str(btns.keys().map(func(k): return "%s=%s%s" % [k, (btns[k] as Button).text, "（按下）" if (btns[k] as Button).button_pressed else ""])), str(_sp.chosen_bias())])
			L("出发键灰 %s；原因：%s" % [str(_sp._enter_btn.disabled), _sp._why.text if _sp._why != null and _sp._why.is_visible_in_tree() else "（没露）"])
			shot("p3_map")
			var ids: Array = _sp.preview().entry_ids()
			L("出生点 %s" % str(ids))
			if not ids.is_empty():
				var fp: Vector2 = _sp.preview().get_global_transform() * _sp.preview().entry_point(ids[0])
				set_meta("fp", fp); set_meta("fid", ids[0])
			_wait = 10; _st = 50
		50:
			if OS.get_environment("WSIZE") != "" and not has_meta("resized"):
				var wh := OS.get_environment("WSIZE").split("x")
				root.unresizable = false
				root.size = Vector2i(int(wh[0]), int(wh[1]))
				set_meta("resized", true); _wait = 30; return false
			var seals: Array = root.find_children("ScaleSeal_*", "", true, false)
			L("规模章 %d 块：%s；按下 %s" % [seals.size(), str(seals.map(func(n): return String(n.name).trim_prefix("ScaleSeal_"))), str(seals.filter(func(n): return (n as Button).button_pressed).map(func(n): return String(n.name).trim_prefix("ScaleSeal_")))])
			var plaques: Array = root.find_children("*", "MapPlaque", true, false)
			L("地图名牌 %d 块：%s；按下 %s" % [plaques.size(), str(plaques.map(func(n): return (n as Button).text)), str(plaques.filter(func(n): return (n as Button).button_pressed).map(func(n): return (n as Button).text))])
			if seals.size() > 1:
				_hover_at((seals[1] as Control).get_global_rect().get_center()); set_meta("seal", seals[1])
			_wait = 20; _st = 51
		51:
			var vr := root.get_visible_rect()
			L("窗口 %s，画布 %s" % [str(DisplayServer.window_get_size()), str(vr.size)])
			if has_meta("seal"):
				var tip: Control = _sp.bias_tip()
				L("悬停第二块规模章：窗露着 %s；字「%s」" % [str(tip != null and tip.visible), _sp.bias_tip_text().replace("\n", " / ")])
			shot("p3_seal_hover")
			var outs := []
			var lowest := 0.0
			for n in root.find_children("*", "", true, false):
				if (n is MapPlaque or n is ScaleSeal or n is BiasTag) and (n as Control).is_visible_in_tree():
					var r := (n as Control).get_global_rect()
					lowest = maxf(lowest, r.end.y)
					if not vr.encloses(r): outs.append("%s %s" % [n.name, str(r)])
			L("左栏：名牌 / 规模章 / 倾向签最低到 y=%d（画布高 %d）；出屏 %s" % [int(lowest), int(vr.size.y), "无" if outs.is_empty() else str(outs)])
			_hover_at(get_meta("fp"))
			_wait = 30; _st = 31
		31:
			var card = _sp.hint_card()
			L("悬停出生点 %d：窗露着 %s；%s；缩放没变 %s" % [get_meta("fid"), str(card != null and card.visible), _labels_under(card), "-"])
			shot("p3_spawn_hover")
			var offers: Array = _sp.bias_offers()
			if not offers.is_empty():
				_click(_sp.bias_buttons()[offers[0]])
			_wait = 20; _st = 32
		32:
			var btns: Dictionary = _sp.bias_buttons()
			L("点第一个倾向后：选中 %s；按下 %s" % [str(_sp.chosen_bias()), str(btns.keys().filter(func(k): return (btns[k] as Button).button_pressed))])
			var t0: Control = _sp.bias_buttons()[_sp.bias_offers()[1]] as Control
			_hover_at(t0.get_global_rect().get_center())
			_wait = 20; _st = 40
		40:
			var tip: Control = _sp.bias_tip()
			L("悬停第二张倾向签：窗露着 %s；字「%s」；窗在签右边 %s" % [str(tip != null and tip.visible), _sp.bias_tip_text(), str(tip != null and tip.visible and tip.get_global_rect().position.x >= (_sp.bias_buttons()[_sp.bias_offers()[1]] as Control).get_global_rect().end.x)])
			shot("p3_bias_hover")
			var nb: Control = _sp.bias_buttons().get(&"", null)
			if nb != null: _hover_at(nb.get_global_rect().get_center())
			_wait = 20; _st = 41
		41:
			L("悬停「无倾向」：窗露着 %s" % str(_sp.bias_tip() != null and _sp.bias_tip().visible))
			_mouse_at(get_meta("fp"), MOUSE_BUTTON_LEFT)
			_wait = 30; _st = 33
		33:
			L("点出生点后：出发键灰 %s；原因：%s；倾向还是 %s" % [str(_sp._enter_btn.disabled), _sp._why.text if _sp._why != null and _sp._why.is_visible_in_tree() else "（没露）", str(_sp.chosen_bias())])
			shot("p3_spawn_picked")
			set_meta("off0", str(_sp.bias_offers()))
			_sp.show_page(1); _wait = 20; _st = 34
		34:
			_sp.show_page(2); _wait = 30; _st = 35
		35:
			L("回第二屏再进第三屏：倾向 %s（之前 %s）；选中「%s」" % [str(_sp.bias_offers()), get_meta("off0"), str(_sp.chosen_bias())])
			L("完"); quit(0); return true
	return false

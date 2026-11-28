extends SceneTree
## 游戏测试 v9.77（PR #1043）：左列「委托」三颗小键真点、按下态（含页里上排键翻页时跟着）、阵营小键红点与委托键同数、阵营圆章石刻悬浮窗、排版。参数 <outdir>
const TAG := "CS1043"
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


func _pressed() -> String:
	var subs: Dictionary = _ms().sub_tab_buttons("commissions")
	var o := []
	for k in subs: o.append("%s=%s" % [(subs[k] as Button).text, "按" if (subs[k] as Button).button_pressed else "·"])
	return " ".join(o)


func _dot(b: Control) -> String:
	var d := b.get_node_or_null("RedDot") as RedDot
	return "无" if d == null or not d.visible else str(d.count)


func _process(_d: float) -> bool:
	_f += 1
	if _wait > 0:
		_wait -= 1
		return false
	if _st < 10:
		if _flow == null: _flow = _game.flow
		if _flow == null: return false
		if _boot():
			_st = 10
		return false
	match _st:
		10:
			L("没进委托页时小键露着：%s" % str(_ms()._comm_sub_box.is_visible_in_tree()))
			_tab("commissions"); _wait = 10; _st = 11
		11:
			L("左列委托小键：%s；露着 %s" % [_labels_under(_ms()._comm_sub_box), str(_ms()._comm_sub_box.is_visible_in_tree())])
			L("进委托页：子页 %s；按下 %s" % [_ms().commission_panel().sub(), _pressed()])
			L(_overflow(_ms()._comm_sub_box.get_parent()))
			shot("story")
			_click(_ms().sub_tab_buttons("commissions")["commission_regular"]); _wait = 10; _st = 12
		12:
			L("点左列告示栏：子页 %s；按下 %s" % [_ms().commission_panel().sub(), _pressed()])
			shot("notice_board")
			_click(_ms().sub_tab_buttons("commissions")["commission_reputation"]); _wait = 10; _st = 13
		13:
			L("点左列阵营：子页 %s；按下 %s" % [_ms().commission_panel().sub(), _pressed()])
			var top := _named("Sub_story")
			L("页里上排键：%s" % ("没找到" if top == null else (top as Button).text))
			_click(top); _wait = 10; _st = 14
		14:
			L("点页里上排【%s】：子页 %s；左列按下 %s" % [(_named("Sub_story") as Button).text, _ms().commission_panel().sub(), _pressed()])
			_click(_named("Sub_regular")); _wait = 10; _st = 15
		15:
			L("点页里上排告示栏：子页 %s；左列按下 %s" % [_ms().commission_panel().sub(), _pressed()])
			_tab("expedition"); _wait = 10; _st = 16
		16:
			L("回出征页：委托小键露着 %s" % str(_ms()._comm_sub_box.is_visible_in_tree()))
			L("红点（还没礼）：委托键 %s，阵营小键 %s；gifts_due_total %d" % [_dot(_ms()._tab_btns["commissions"]), _dot(_ms().sub_tab_buttons("commissions")["commission_reputation"]), Commissions.gifts_due_total(_flow.meta)])
			_assist_done([], &"legion", 30)
			_assist_done([], &"society", 12)
			_wait = 10; _st = 17
		17:
			_ms()._sync_gift_dot()
			L("红点（测试辅助加声望后）：委托键 %s，阵营小键 %s；gifts_due_total %d" % [_dot(_ms()._tab_btns["commissions"]), _dot(_ms().sub_tab_buttons("commissions")["commission_reputation"]), Commissions.gifts_due_total(_flow.meta)])
			_tab("commissions"); _wait = 10; _st = 18
		18:
			L("再进委托页：子页 %s（记着上次的）；按下 %s" % [_ms().commission_panel().sub(), _pressed()])
			shot("dots")
			_click(_ms().sub_tab_buttons("commissions")["commission_reputation"]); _wait = 10; _st = 19
		19:
			shot("factions")
			var m: Control = null
			for n in root.find_children("Node_*", "RepMedal", true, false):
				if (n as Control).is_visible_in_tree(): m = n as Control; break
			L("阵营页圆章：%s" % ("没找到" if m == null else m.name))
			if m != null: _hover_at(m.get_global_rect().get_center())
			_wait = 30; _st = 20
		20:
			var any := false
			for t in root.find_children("*", "HoverTip", true, false):
				if (t as HoverTip).is_showing():
					any = true
					L("悬浮窗：%s；框 %s" % [(t as HoverTip).text().replace("\n", " / "), str((t as Control).get_global_rect())])
			if not any: L("悬停后没有悬浮窗")
			L(_overflow(_ms().commission_panel()))
			shot("node_hover")
			_hover_at(Vector2(5, 5)); _wait = 20; _st = 21
		21:
			var any := false
			for t in root.find_children("*", "HoverTip", true, false):
				if (t as HoverTip).is_showing(): any = true
			L("移开后悬浮窗还在：%s" % str(any))
			_st = 99
		99:
			L("DONE"); quit(0)
	if _f > 5000: L("TIMEOUT"); quit(1)
	return false

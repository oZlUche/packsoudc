## MOD-653：顶栏看得见的那一块（Mod653Shape）、地图前的闸（Mod653Gate），以及真实游戏屏里种子 28 / 22 的栏下邻点。
## 整局各种按法与中英宽窄窗在 tools/mod_653_hud_pointer.gd
extends RefCounted

const VIEW := preload("res://ui/map/map_view.gd")
const BAND := 72.0


## 手搭一块：宽 400、石面 72、日晷 80×60 挂在 (160, 40)，下半圆；一块读数、一颗圆钮
static func _shape() -> Mod653Shape:
	var s := Mod653Shape.new()
	s.width = 400.0
	s.band_h = BAND
	var img := Image.create(80, 60, false, Image.FORMAT_RGBA8)
	for y in 60:
		for x in 80:
			var inside := Vector2(x + 0.5 - 40.0, y + 0.5).length() <= 40.0
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if inside else 0.0))
	s.dial_mask = img
	s.dial_rect = Rect2(160, 40, 80, 60)
	s.boxes = [[Mod653Shape.ENDS, Rect2(8, 4, 56, 56)], [Mod653Shape.PART, Rect2(100, 10, 40, 40)]]
	return s


static func run_shape(t: TestCase) -> void:
	var s := _shape()
	t.eq(s.part_at(Vector2(300, 30)), Mod653Shape.BAND, "石面上")
	t.eq(s.part_at(Vector2(300, BAND - 0.5)), Mod653Shape.BAND, "石面下沿内")
	t.eq(s.part_at(Vector2(300, BAND + 0.5)), "", "石面下沿外（日晷左右）")
	t.eq(s.part_at(Vector2(200, 78)), Mod653Shape.DIAL, "日晷下半圆里")
	t.eq(s.part_at(Vector2(165, 95)), "", "日晷图框角上透明处不算")
	t.eq(s.part_at(Vector2(30, 30)), Mod653Shape.ENDS, "圆钮")
	t.eq(s.part_at(Vector2(120, 30)), Mod653Shape.PART, "读数")
	t.eq(s.part_at(Vector2(410, 30)), "", "栏宽之外")
	t.check(absf(s.bottom() - 80.0) < 1.01, "最低到日晷不透明的最后一行（%.1f）" % s.bottom())


class Host:
	extends RefCounted
	var port: SubViewport = null
	var view = null
	var steps := 0
	var signals: Array[String] = []


static func _graph() -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	var at := {0: [0, 1], 1: [1, 0], 2: [1, 2]}
	for id in at:
		var n := MapNode.new()
		n.id = id
		n.type = &"battle"
		n.layout = {"col": at[id][0], "row": at[id][1]}
		g.add_node(n)
	g.connect_nodes(0, 1)
	g.connect_nodes(0, 2)
	g.entry_ids.append(0)
	g.goal_ids.append(2)
	return g


static func _host(root: Window) -> Host:
	var h := Host.new()
	h.port = SubViewport.new()
	h.port.size = Vector2i(1600, 1000)
	root.add_child(h.port)
	var v = VIEW.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.port.add_child(v)
	v.size = Vector2(1600, 1000)
	v.graph = _graph()
	v.current_id = 0
	v.zoom_at(v.size * 0.5, 1.6)
	v.node_pressed.connect(func(id: int, _b: int, _s: bool) -> void:
		h.signals.append("node %d" % id)
		if id != v.current_id:
			h.steps += 1
			v.current_id = id)
	v.empty_pressed.connect(func() -> void: h.signals.append("empty"))
	h.view = v
	return h


static func _push(h: Host, kind: String, at: Vector2) -> void:
	var e: InputEvent
	if kind == "move":
		var m := InputEventMouseMotion.new()
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		e = m
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = kind == "down"
		e = b
	(e as InputEventMouse).position = at
	(e as InputEventMouse).global_position = at
	h.port.push_input(e, true)


static func _click(h: Host, a: Vector2, b: Variant = null) -> void:
	_push(h, "down", a)
	if b is Vector2:
		_push(h, "move", b)
	_push(h, "up", b if b is Vector2 else a)


## 子视口里的地图视图前挂闸，栏 = 顶上 [constant BAND] 高的一条（手给的 cover）：按法与原入口对照
static func frame_gate(t: TestCase, root: Window) -> void:
	for gated in [false, true]:
		var tag := "副本" if gated else "原入口"
		var h := _host(root)
		var v = h.view
		var g: Mod653Gate = null
		if gated:
			g = Mod653Gate.new().attach(v, func(p: Vector2) -> String: return Mod653Shape.BAND if p.y < BAND else "")
		var n1: Vector2 = v.to_screen(v.positions()[1])
		# 把邻点 1 挪到栏里（y 30）
		v.pan += Vector2(0, 30.0 - n1.y)
		n1 = v.to_screen(v.positions()[1])
		var n2: Vector2 = v.to_screen(v.positions()[2])
		_click(h, n1)
		t.eq(h.steps, 0 if gated else 1, tag + " 栏下的邻点：副本不走，原入口穿过栏走了")
		v.current_id = 0
		h.steps = 0
		h.signals.clear()
		# 栏内按下、挪 4 像素到栏外松开（不到拖动阈值）
		_click(h, Vector2(n1.x, BAND - 2.0), Vector2(n1.x, BAND + 2.0))
		t.check(h.signals.size() == (0 if gated else 1), tag + " 栏内按、栏外松：副本什么也不发（%s）" % [h.signals])
		h.signals.clear()
		# 栏外按下、挪进栏内松开
		_click(h, Vector2(n1.x, BAND + 2.0), Vector2(n1.x, BAND - 2.0))
		t.check(h.signals.size() == (0 if gated else 1), tag + " 栏外按、栏内松：副本取消这一下（%s）" % [h.signals])
		h.signals.clear()
		# 栏外的邻点正常点击：两边都走一步
		_click(h, n2)
		t.eq(h.steps, 1, tag + " 栏外邻点正常点击走一步")
		t.check(not bool(v.get("_left_down")), tag + " 之后视图没留按着的状态")
		if gated:
			t.eq(g.swallowed, 2, "副本吞了两次按下（栏下邻点、栏内按下）")
			t.eq(g.cancelled, 1, "副本取消一次（栏外按、栏内松）")
			# 闸关着 = 原入口
			g.on = false
			v.current_id = 0
			h.steps = 0
			_click(h, n1)
			t.eq(h.steps, 1, "闸关着：栏下邻点照原入口走")
			g.detach()
		h.port.free()


## 真实游戏屏：种子 28 起点 1 的邻点 9、种子 22 起点 2 的邻点 1 在顶栏石面里
static func frame_game(t: TestCase, root: Window) -> void:
	for sc in [[28, 1, 9], [22, 2, 1]]:
		for cp in [false, true]:
			var tag := "种子 %d %s" % [sc[0], "副本" if cp else "原入口"]
			var w := Mod653Walk.open(root, "mod653_test", sc[0], sc[1], Vector2i(1600, 1000), "zh", cp)
			t.check(w.run != null, tag + " 开局")
			if w.run == null:
				w.close()
				continue
			var at := w.node_at_screen(sc[2])
			t.eq(w.bar.part_at(at), Mod653Shape.BAND, tag + " 邻点 %d 在顶栏石面里" % sc[2])
			t.check(w.hit_at(at) == w.view(), tag + " 指针下是地图视图（栏本身不接鼠标）")
			var r := w.press(at, "栏下邻点")
			t.eq(int(r["steps"]), 0 if cp else 1, tag + " 按栏下邻点走 %d 步" % (0 if cp else 1))
			t.eq(int(r["cost"]), 0 if cp else 1, tag + " 花费")
			w.close()
			w = Mod653Walk.open(root, "mod653_test", sc[0], sc[1], Vector2i(1600, 1000), "zh", cp)
			var menu := w.press(w.hud().rect_of(&"menu_end").get_center(), "左端圆钮")
			t.check(bool(w.map().pause_open()) and int(menu["steps"]) == 0, tag + " 左端圆钮照常开菜单、不走")
			w.close()
			w = Mod653Walk.open(root, "mod653_test", sc[0], sc[1], Vector2i(1600, 1000), "zh", cp)
			var nb := -1
			for id in w.run.travel.available_moves():
				var p := w.node_at_screen(int(id))
				if w.bar.part_at(p) == "" and w.hit_at(p) == w.view() and root.get_visible_rect().has_point(p):
					nb = int(id)
					break
			t.check(nb >= 0, tag + " 有栏外的可点邻点")
			if nb >= 0:
				var r2 := w.press(w.node_at_screen(nb), "栏外邻点")
				t.check(int(r2["steps"]) == 1 and int(r2["cost"]) == 1, tag + " 栏外邻点正常点击只走一步、扣一次")
			w.close()

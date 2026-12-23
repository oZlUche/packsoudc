## MOD-650：地图按住左键期间镜头变了，松开时原入口按此刻镜头重查按下点；副本（Mod650Gate）只在松开仍命中原目标时提交。
## 真实地图视图放在 1600×1000 的子视口里，鼠标事件经子视口真分发；宿主按 node_pressed 走一步（可走点）、记费用。
## 整局实走（地图屏、实际走步与费用、真实窗口）在 tools/mod_650_release_target.gd
extends RefCounted

const VIEW := preload("res://ui/map/map_view.gd")


class Host:
	extends RefCounted
	var view = null
	var port: SubViewport = null
	var cur := 0
	var steps := 0
	var cost := 0
	var reopened := 0
	var adj := {0: [1, 2], 1: [0, 3], 2: [0, 3], 3: [1, 2]}

	func on_node(id: int, button: int, _shift: bool) -> void:
		if button != MOUSE_BUTTON_LEFT:
			return
		if id == cur:
			reopened += 1
		elif (adj[cur] as Array).has(id):
			cur = id
			steps += 1
			cost += 1
			view.current_id = id

	func calls() -> Dictionary:
		return {"push": func(e: InputEvent) -> void: port.push_input(e, true),
			"resize": func(s: Vector2) -> void: port.size = Vector2i(s.round()),
			"state": func() -> Dictionary: return {"cur": cur, "steps": steps, "cost": cost},
			"walkable": func() -> Array: return adj[cur]}


static func _graph() -> MapGraph:
	var g := MapGraph.new()
	g.layout_kind = &"line"
	var at := {0: [0, 1], 1: [1, 0], 2: [1, 2], 3: [2, 1]}
	for id in at:
		var n := MapNode.new()
		n.id = id
		n.type = &"battle"
		n.layout = {"col": at[id][0], "row": at[id][1]}
		g.add_node(n)
	for e in [[0, 1], [0, 2], [1, 3], [2, 3]]:
		g.connect_nodes(e[0], e[1])
	g.entry_ids.append(0)
	g.goal_ids.append(3)
	return g


static func _host(root: Window) -> Host:
	var h := Host.new()
	h.port = SubViewport.new()
	h.port.size = Vector2i(1600, 1000)
	h.port.gui_disable_input = false
	root.add_child(h.port)
	var v = VIEW.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.port.add_child(v)
	v.size = Vector2(1600, 1000)
	v.graph = _graph()
	v.current_id = 0
	v.zoom_at(v.size * 0.5, 1.6)
	v.node_pressed.connect(h.on_node)
	h.view = v
	return h


## 跑一格：返回 {bench, host, gate, rel（松开那一行）, before（松开前一行）, last（下一次正常点击后）}
static func _case(root: Window, plan: Dictionary, gated: bool) -> Dictionary:
	var h := _host(root)
	var g: Mod650Gate = Mod650Gate.new().attach(h.view) if gated else null
	var b := Mod650Bench.new().setup(h.view, h.calls(), plan, g)
	b.run_all()
	var rel := {}
	var before := {}
	for k in b.rows.size():
		if String(b.rows[k]["step"]) == "左键松开" and rel.is_empty():
			rel = b.rows[k]
			before = b.rows[k - 1]
	var out := {"bench": b, "host": h, "gate": g, "rel": rel, "before": before, "last": b.rows[b.rows.size() - 1], "reopen_at_release": h.reopened}
	return out


static func _done(c: Dictionary) -> void:
	(c["bench"] as Mod650Bench).detach()
	if c["gate"] != null:
		(c["gate"] as Mod650Gate).detach()
	(c["host"] as Host).port.free()


## 原入口：松开按此刻镜头重查；按住时目标被换走就提交了新目标。副本：只认按下时那个目标。
static func frame_matrix(t: TestCase, root: Window) -> void:
	var seen := {"mis_walk": 0, "mis_reopen": 0, "blocked": 0, "same": 0}
	for tg in ["walk", "blank", "current"]:
		for ch in ["same", "out", "other"]:
			for cam in ["pan", "zoom", "wheel", "resize"]:
				var plan := {"target": tg, "change": ch, "cam": cam, "next": true}
				var tag := "%s/%s/%s" % [tg, ch, cam]
				var o := _case(root, plan, false)
				var g := _case(root, plan, true)
				var held := int((o["bench"] as Mod650Bench)._b)
				var under := int(o["rel"]["under"])
				t.check(int(g["rel"]["under"]) == under, tag + " 两边松开时压着的一样")
				var gh := g["host"] as Host
				var oh := o["host"] as Host
				if under == held:
					seen["same"] += 1
					t.check(String(o["rel"]["signals"]) == String(g["rel"]["signals"]), tag + " 目标没换：副本与原入口同一提交")
					t.check(int(o["rel"]["steps"]) == int(g["rel"]["steps"]) and int(o["rel"]["cost"]) == int(g["rel"]["cost"]), tag + " 目标没换：同样走、同样扣")
				else:
					seen["blocked"] += 1
					t.check(String(g["rel"]["signals"]) == "", tag + " 目标换了：副本松开不发任何点击")
					t.check(int(g["rel"]["steps"]) == 0 and int(g["rel"]["cost"]) == 0 and int(g["rel"]["cur"]) == 0, tag + " 副本不走不扣")
					var gr: Dictionary = (g["gate"] as Mod650Gate).rows[0]
					t.check(not bool(gr["pass"]) and int(gr["want"]) == held, tag + " 副本记下按下时的目标并拦下")
					if under > 0:
						seen["mis_walk"] += 1
						t.check(int(o["rel"]["cur"]) == under and int(o["rel"]["steps"]) == 1, tag + " 原入口走到了换上来的点")
					elif under == 0:
						seen["mis_reopen"] += 1
					var orow: Dictionary = o["rel"]
					t.check(int(orow["cost"]) >= int(g["rel"]["cost"]), tag + " 原入口花费不少于副本")
				# 之后一次正常点击：两边都恰好再走一步、扣一次
				# 窗口缩到最小后可能没有可见的可走点，那一下点到空白：两边都不走
				var nx := 1 if int((g["bench"] as Mod650Bench)._next_id) >= 0 else 0
				t.check(int(g["last"]["steps"]) - int(g["rel"]["steps"]) == nx, tag + " 副本之后正常点击只记 %d 次" % nx)
				t.check(int(g["last"]["cost"]) - int(g["rel"]["cost"]) == nx, tag + " 副本之后正常点击只扣 %d 次" % nx)
				if under == held and held == 0:
					t.check(gh.reopened == 1 and oh.reopened == 1, tag + " 按当前点不换：两边都重开一次")
				elif held != 0:
					t.check(gh.reopened == 0, tag + " 副本没有在别处重开")
				_done(o)
				_done(g)
	t.check(seen["mis_walk"] >= 4, "矩阵里原入口误走 %d 格" % seen["mis_walk"])
	t.check(seen["mis_reopen"] >= 2, "矩阵里原入口误开当前点 %d 格" % seen["mis_reopen"])
	t.check(seen["same"] >= 12, "矩阵里目标没换 %d 格" % seen["same"])


## 指针原地滚轮：缩放围着指针，按下点下面的目标不会变（自然输入换不走目标）
static func frame_wheel_stays(t: TestCase, root: Window) -> void:
	for tg in ["walk", "blank", "current"]:
		var c := _case(root, {"target": tg, "change": "other", "cam": "wheel"}, false)
		t.check(int(c["rel"]["under"]) == int((c["bench"] as Mod650Bench)._b), tg + " 原地滚 3 格后仍压着按下时的目标")
		t.check(float(c["rel"]["zoom"]) > float(c["bench"].rows[1]["zoom"]), tg + " 确实缩放了")
		_done(c)


## 拖动阈值两侧：挪 5 像素仍算点击（两边都走一步），挪 7 像素算拖（两边都不走）
static func frame_drag_slop(t: TestCase, root: Window) -> void:
	for gated in [false, true]:
		var tag: String = "副本" if gated else "原入口"
		var a := _case(root, {"target": "walk", "change": "same", "cam": "none", "move": 5, "next": true}, gated)
		t.check(int(a["rel"]["steps"]) == 1 and not bool(a["rel"]["drag"]), tag + " 挪 5 像素仍是点击，走一步")
		t.check(int(a["last"]["steps"]) == 2 and int(a["last"]["cost"]) == 2, tag + " 挪 5 后正常点击再记一次")
		var b := _case(root, {"target": "walk", "change": "same", "cam": "none", "move": 7, "next": true}, gated)
		t.check(bool(b["before"]["drag"]) and int(b["rel"]["steps"]) == 0 and String(b["rel"]["signals"]) == "", tag + " 挪 7 像素成了拖，不提交")
		t.check(int(b["last"]["steps"]) == 1 and int(b["last"]["cost"]) == 1, tag + " 拖完正常点击只记一次")
		_done(a)
		_done(b)


## 按住时右键取消：松开不提交；镜头换了目标也一样；之后正常点击只记一次
static func frame_right_cancel(t: TestCase, root: Window) -> void:
	for gated in [false, true]:
		for cam in ["none", "pan"]:
			var tag: String = ("副本" if gated else "原入口") + " " + cam
			var c := _case(root, {"target": "walk", "change": "other", "cam": cam, "cancel": true, "next": true}, gated)
			t.check(String(c["rel"]["signals"]) == "" and int(c["rel"]["steps"]) == 0, tag + " 右键取消后松开不提交")
			t.check(int(c["last"]["steps"]) == 1 and int(c["last"]["cost"]) == 1, tag + " 取消后正常点击只记一次")
			_done(c)


## 副本按下时记下的是图本身：换图（版本或实例变了）一律拦下
static func frame_graph_swap(t: TestCase, root: Window) -> void:
	var h := _host(root)
	var g: Mod650Gate = Mod650Gate.new().attach(h.view)
	var b := Mod650Bench.new().setup(h.view, h.calls(), {"target": "walk", "change": "same", "cam": "none"}, g)
	# 按下后把同一张图换成新实例（坐标不变）
	b.step()
	b.step()
	h.view.graph = _graph()
	while not b.done():
		b.step()
	t.check(h.steps == 0 and h.cost == 0, "换图后松开不走")
	t.check(not g.rows.is_empty() and String(g.rows[0]["why"]) == "地图换了", "副本记下理由：地图换了")
	b.detach()
	g.detach()
	h.port.free()

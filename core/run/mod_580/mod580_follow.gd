## MOD-580：走图中的镜头。真实游戏屏（自由模式、标准出装），真实走一步 MapScreen.step → flow.step_to → _on_moved（hop_from + follow_current）；
## 按键经 Input.parse_input_event + flush 走窗口 → 地图屏 _unhandled_key_input；拖图经视口 push_input 走 MapView._gui_input。
## 帧由这里推：先 MapView._process（空格锁定每帧摆正、跳的计时），再推镜头补间（引擎里补间在节点 _process 之后处理）。真实帧对照在工具里。
## 只读，不改宿主；界面对象由测试 / 工具经 Callable 造出来，这里只按方法名调用、读字段。
class_name Mod580Follow
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const KIT := &"standard"
const DT := 1.0 / 60.0
## 跟随带：安全区正中的三分之一（与 MapView.FOLLOW_BAND 同值，独立写一份）
const BAND := 1.0 / 3.0
## 拖动门槛（MapView.DRAG_SLOP 同值）
const SLOP := 6.0

var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var map: Object = null
var view: Object = null
var f := 0
var t := 0.0
var rows: Array = []
var events: Array = []
var arrivals := 0
var paid: Array = []


static func look(cfg: Mod580Config) -> Dictionary:
	return {"why": cfg.why()}


#region 开局
## [param animate] 假 = 玩家设置里关掉界面淡入（走一步不播动画，镜头直接到位）；[param zoom] = 开局后围着安全区中心缩放到这一倍（玩家滚轮同一入口）
static func open(make_game: Callable, prefix: String, sd: int, animate: bool = true, zoom: float = 2.0) -> Mod580Follow:
	var p := Mod580Follow.new()
	p.game = make_game.call(prefix)
	p.flow = p.game.get("flow")
	p._director = (p.game as Object).get_script()   # 屏幕主控脚本（静态开关挂在脚本上；逻辑层不写界面类名）
	p._fades_was = bool(p._director.get("fades_allowed"))
	p._director.set("fades_allowed", true)     # 测试夹具把换屏淡入总关掉了（顺带关了走图动画）；这里放回游戏缺省，走不走动画只看玩家设置
	if p.flow.settings != null:
		p.flow.settings.ui_fades = animate
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}
	p.flow.chapters = [ch] as Array[ChapterDef]
	var kit: LoadoutDef = null
	for l in p.flow.loadouts:
		if l.id == KIT:
			kit = l
	p.run = p.flow.begin(ch, kit, sd, [] as Array[int], null)
	if p.run == null:
		return p
	settle(p.flow)
	p.map = p.game.call("base")
	if p.run.phase == RunState.Phase.PICK_SPAWN:
		p.map.call("pick_spawn", p.run.map.entry_ids[0])
	p.view = p.map.get("_view")
	p.dismiss_pick()
	p.run.travel.moved.connect(p._on_moved)
	if zoom > 0.0:
		var c: Vector2 = (p.view.call("safe_rect") as Rect2).get_center()
		p.view.call("zoom_at", c, zoom / float(p.view.get("zoom")))
		p.view.call("focus", int(p.view.get("current_id")))
	return p


var _fades_was := true
var _director: Script = null


func close() -> void:
	if _director != null:
		_director.set("fades_allowed", _fades_was)
	if run != null and run.travel.moved.is_connected(_on_moved):
		run.travel.moved.disconnect(_on_moved)
	if Input.is_key_pressed(KEY_SPACE):
		key_space(false)
	if game != null and is_instance_valid(game):
		game.call("queue_free")


## 看完叠层（同测试夹具：事件选第一项、战前开打、战利品全拿、搜索 / 商店离开）
static func settle(fl: GameFlow) -> void:
	var guard := 0
	while GameFlow.is_overlay(fl.screen) and guard < 30:
		guard += 1
		match fl.screen:
			GameFlow.Screen.PREBATTLE:
				fl.start_battle()
			GameFlow.Screen.LOOT:
				fl.take_all_loot()
			GameFlow.Screen.SEARCH:
				fl.run.events.current_search.leave()
			GameFlow.Screen.SHOP:
				fl.run.events.current_shop.leave()
			GameFlow.Screen.RANSOM:
				fl.refuse_ransom()
			GameFlow.Screen.EVENT:
				if fl.run.events.pending_event() != null:
					fl.choose_event(0)
				else:
					fl.resume()
			_:
				fl.resume()


## 摘掉已 queue_free 的叠层屏（手动推帧时它们留到帧末才真正释放，期间还挡着鼠标）；返回摘了几个
func purge() -> int:
	var n := 0
	for c: Node in (game as Node).get_children():
		if c.is_queued_for_deletion():
			(game as Node).remove_child(c)
			n += 1
	return n


func dismiss_pick() -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	var lp: Variant = map.get("_level_pick")
	if lp != null:
		map.call("_drop_level_pick")
		if is_instance_valid(lp) and (lp as Node).get_parent() != null:
			(lp as Node).get_parent().remove_child(lp)


func _on_moved(_intent: MoveIntent, first_visit: bool) -> void:
	if first_visit:
		arrivals += 1
	paid.append(run.travel.last_cost)
#endregion


#region 读
func band() -> Rect2:
	var safe: Rect2 = view.call("safe_rect")
	return Rect2(safe.position + safe.size * (1.0 - BAND) * 0.5, safe.size * BAND)


func screen_of(id: int) -> Vector2:
	var pos: Dictionary = view.call("positions")
	return Vector2(view.get("pan")) + (pos[id] as Vector2) * float(view.get("zoom"))


func pawn() -> Vector2:
	var pa: Dictionary = view.call("pawn_at")
	return pa.get("at", Vector2.INF)


func following() -> bool:
	return bool(view.call("following"))


func hopping() -> bool:
	return bool(view.call("hopping"))


## 现在「该在」哪：锁住时 = 把棋子（跳的途中按路线上的位置）摆到正中、再按纸边夹；没锁 = 不该动（-1 表示不比）
func lock_want() -> Vector2:
	if hopping() and not bool((view.get("_hop") as Dictionary).get("teleport", false)):
		return view.call("_focus_pan_at", view.call("_hop_canvas"))
	return view.call("focus_pan", int(view.get("current_id")))


func sample(tag: String = "") -> Dictionary:
	var b := band()
	var at := pawn()
	var lock := bool(view.get("lock_on_player"))
	var want := lock_want()
	var pan: Vector2 = view.get("pan")
	var row := {"f": f, "t": snappedf(t, 0.0001), "tag": tag, "pan": pan, "pawn": at, "in_band": b.has_point(at), "lock": lock,
		"space": Input.is_key_pressed(KEY_SPACE), "following": following(), "hopping": hopping(), "settling": bool(view.call("settling")),
		"want": want, "off": pan.distance_to(want), "clock": run.travel.clock.total, "at": run.travel.current_id, "screen": int(flow.screen)}
	rows.append(row)
	return row


func note(kind: String, d: Dictionary = {}) -> void:
	var e := d.duplicate()
	e["f"] = f
	e["kind"] = kind
	events.append(e)
#endregion


#region 动作
## 推一帧：视图 _process，再推补间（与引擎同序：节点 _process 在前，SceneTree 的补间在后）
func frame(tag: String = "") -> Dictionary:
	view.call("_process", DT)
	var tw: Variant = view.get("_follow_tween")
	if tw != null and (tw as Tween).is_valid():
		(tw as Tween).custom_step(DT)
	f += 1
	t += DT
	return sample(tag)


func frames(n: int, tag: String = "") -> void:
	for i in n:
		frame(tag)


## 推到棋子站定（含落地那一下）再推 [param extra] 帧
func until_settled(extra: int = 3, tag: String = "") -> void:
	var guard := 0
	while (bool(view.call("settling")) or following()) and guard < 600:
		guard += 1
		frame(tag)
	if GameFlow.is_overlay(flow.screen):
		var pan0: Vector2 = view.get("pan")
		settle(flow)
		var gone := purge()
		note("看完叠层", {"pan_moved": pan0.distance_to(view.get("pan")), "screen": int(flow.screen), "purged": gone})
	if map.get("_level_pick") != null:
		dismiss_pick()
		note("收起选牌（测试安排）")
	purge()
	frames(extra, tag)


## 空格：真实按键事件（Input 状态与派发都走引擎的那一路）
func key_space(pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = pressed
	Input.parse_input_event(ev)
	Input.flush_buffered_events()
	note("空格" + ("按下" if pressed else "松开"), {"lock": bool(view.get("lock_on_player")), "space": Input.is_key_pressed(KEY_SPACE), "following": following()})


## 走一步（真实 MapScreen.step）。叠层不在这里看：真游戏里进点的界面等棋子站定才开（[method until_settled] 末尾看完）
func step(to_id: int) -> bool:
	var c0 := run.travel.clock.total
	var pan0: Vector2 = view.get("pan")
	var ok := bool(map.call("step", to_id))
	note("走一步", {"to": to_id, "ok": ok, "clock": [c0, run.travel.clock.total], "following": following(), "pan_moved": pan0.distance_to(view.get("pan")),
		"hop": float(view.call("_hop_total")) if hopping() else 0.0})
	return ok


## 拖图：在视图里 [param from]（视图内坐标）按左键，分 [param parts] 段挪 [param delta]，[param release] 真 = 松开。经视口 push_input
func drag(from: Vector2, delta: Vector2, release: bool = true, parts: int = 4) -> Dictionary:
	purge()
	var vp: Viewport = (view as Node).get_viewport()
	var origin: Vector2 = (view as Control).get_global_rect().position
	var c0 := run.travel.clock.total
	var pan0: Vector2 = view.get("pan")
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = origin + from
	down.global_position = down.position
	vp.push_input(down, true)
	var last := from
	for i in parts:
		var to := from + delta * float(i + 1) / float(parts)
		var mm := InputEventMouseMotion.new()
		mm.position = origin + to
		mm.global_position = mm.position
		mm.relative = to - last
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		vp.push_input(mm, true)
		last = to
	if release:
		var up := InputEventMouseButton.new()
		up.button_index = MOUSE_BUTTON_LEFT
		up.pressed = false
		up.position = origin + last
		up.global_position = up.position
		vp.push_input(up, true)
	# 只看拖图本身是否走了一步：结算到达叠层可能推钟，单独记
	var c1 := run.travel.clock.total
	var screen1 := int(flow.screen)
	if not hopping():
		settle(flow)
	var d := {"from": from, "delta": delta, "release": release, "pan_moved": Vector2(view.get("pan")) - pan0, "clock": [c0, c1],
		"stepped": c1 != c0, "settle_clock": run.travel.clock.total, "screen": screen1, "following": following()}
	note("拖图", d)
	return d


## 模拟失焦：只发应用失焦通知（引擎真实失焦时在内部放掉按着的键，脚本里调不到；真实失焦在工具里用真窗口做）
func focus_out() -> void:
	(game as Node).get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	note("模拟失焦", {"lock": bool(view.get("lock_on_player")), "space": Input.is_key_pressed(KEY_SPACE)})


func focus_in() -> void:
	(game as Node).get_tree().root.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	note("回来", {"lock": bool(view.get("lock_on_player")), "space": Input.is_key_pressed(KEY_SPACE)})


## 测试安排：平移镜头（不缩放）让点 [param id] 落在视图内 [param at]；返回实际落点（被纸边夹过就不等）
func place(id: int, at: Vector2) -> Vector2:
	var pos: Dictionary = view.call("positions")
	view.call("stop_follow")
	view.set("pan", at - (pos[id] as Vector2) * float(view.get("zoom")))
	view.call("_clamp_pan")
	var got := screen_of(id)
	note("摆镜头", {"node": id, "want": at, "got": got})
	return got


## 能走的邻点（相邻、非传送），按 id
func moves() -> Array:
	var out: Array = []
	for id in run.travel.available_moves():
		var it := MapNavigator.resolve_step(run.map, run.travel.current_id, id)
		if it != null and it.kind != MoveIntent.TELEPORT:
			out.append(int(id))
	out.sort()
	return out
#endregion


#region 情形
static func scenes() -> Array:
	return ["edge_near", "edge_near_out", "edge_far", "edge_far_in", "out", "paper", "hold", "press_mid", "release_mid", "release_drag", "hold_drag", "focus_sim",
		"interrupt_drag", "interrupt_skip", "no_anim"]


## 视图里离所有点都远（≥ 60 px）的一处（安全区内），拖图从这里起手不会点到东西
func empty_spot() -> Vector2:
	var safe: Rect2 = view.call("safe_rect")
	var pos: Dictionary = view.call("positions")
	var best := safe.get_center()
	var best_d := -1.0
	for gx in range(1, 8):
		for gy in range(1, 8):
			var p := safe.position + safe.size * Vector2(gx / 8.0, gy / 8.0)
			var d := INF
			for id in pos:
				d = minf(d, p.distance_to(screen_of(int(id))))
			if d > best_d:
				best_d = d
				best = p
	return best


## 事件点放后面：事件页要在界面上一页页点，看完叠层的夹具点不完，会一直挡在地图上（打完仗升级弹的选牌由 until_settled 收起）
const LATER := ["event", "random"]


## 能走的邻点：不打仗的优先；[param on_screen] 真 = 只要在安全区里看得见的
func target(on_screen: bool = false) -> int:
	var m := moves()
	var safe: Rect2 = view.call("safe_rect")
	var pool: Array = m.filter(func(id: int) -> bool: return not on_screen or safe.grow(-20.0).has_point(screen_of(id)))
	for id: int in pool:
		if not LATER.has(String(run.map.get_node(id).type)):
			return id
	return int(pool[0]) if not pool.is_empty() else -1


## 把 [param n] 摆在跟随带右边线 + [param dx]（竖向居中）
func place_band(n: int, dx: float) -> Vector2:
	var b := band()
	return place(n, Vector2(b.end.x + dx, b.get_center().y))


## 纸边自然情况：每个点按 focus_pan 摆（纸边夹过）后离安全区中心多远；带半宽、半高；有没有点被夹到带外
func paper_stats() -> Dictionary:
	var pos: Dictionary = view.call("positions")
	var c: Vector2 = (view.call("safe_rect") as Rect2).get_center()
	var b := band()
	var keep: Vector2 = view.get("pan")
	var worst := Vector2.ZERO
	var clamped := 0
	var outside: Array = []
	for id in pos:
		view.set("pan", view.call("focus_pan", int(id)))
		var d := (screen_of(int(id)) - c).abs()
		if d.length() > 0.5:
			clamped += 1
		worst = worst.max(d)
		if not b.has_point(screen_of(int(id))):
			outside.append(int(id))
	view.set("pan", keep)
	return {"nodes": pos.size(), "clamped": clamped, "worst": worst, "half": b.size / 2.0, "outside": outside, "paper": view.get("_paper"), "zoom": view.get("zoom")}


## 构造（缩纸）：把纸的一边收到 [param n] 外 [param margin] 画布像素，让 focus_pan(n) 被夹、n 落在带外（原配置里不出现，单列）
func shrink_paper(n: int, margin: float = 20.0) -> Rect2:
	var pos: Dictionary = view.call("positions")
	var cur := int(view.get("current_id"))
	var paper: Rect2 = view.get("_paper")
	var x := (pos[n] as Vector2).x
	if x >= (pos[cur] as Vector2).x:
		paper.size.x = x + margin - paper.position.x
	else:
		paper.size.x = paper.end.x - (x - margin)
		paper.position.x = x - margin
	view.set("_paper", paper)
	view.call("stop_follow")
	view.set("pan", view.call("focus_pan", n))
	view.call("_clamp_pan")
	note("缩纸（构造）", {"paper": paper, "n_screen": screen_of(n), "in_band": band().has_point(screen_of(n))})
	return paper


static func run_scene(name: String, make_game: Callable, sd: int) -> Dictionary:
	var p := Mod580Follow.open(make_game, "m580_" + name, sd, name != "no_anim")
	var out := {"name": name, "seed": sd, "ok": p.run != null}
	if p.run == null:
		p.close()
		return out
	var n := p.target()
	out["target"] = n
	out["type"] = String(p.run.map.get_node(n).type) if n >= 0 else ""
	match name:
		"edge_near", "edge_near_out":
			var b := p.band()
			out["placed"] = p.place(n, Vector2(b.position.x + (0.01 if name == "edge_near" else -0.5), b.get_center().y))
			p.step(n)
			p.until_settled()
		"edge_far":
			out["placed"] = p.place_band(n, 0.0)
			p.step(n)
			p.until_settled()
		"edge_far_in":
			out["placed"] = p.place_band(n, -0.5)
			p.step(n)
			p.until_settled()
		"out", "no_anim":
			out["placed"] = p.place_band(n, 1.0)
			p.step(n)
			p.until_settled()
		"paper":
			out["kind"] = "构造（缩纸）"
			out["natural"] = p.paper_stats()
			out["paper"] = p.shrink_paper(n)
			out["placed"] = p.screen_of(n)
			out["placed_in_band"] = p.band().has_point(p.screen_of(n))
			out["focus_gap"] = Vector2(p.view.call("focus_pan", n)).distance_to(p.view.get("pan"))
			p.step(n)
			p.until_settled()
		"hold":
			out["placed"] = p.place_band(n, 1.0)
			p.key_space(true)
			p.frames(30, "按住")
			p.step(n)
			p.until_settled(3, "按住")
			p.key_space(false)
			p.frames(10, "松开后")
		"press_mid":
			out["placed"] = p.place_band(n, 1.0)
			p.step(n)
			p.frames(12, "未按")
			p.key_space(true)
			p.until_settled(3, "跳的途中按下")
			p.key_space(false)
			p.frames(10, "松开后")
		"release_mid":
			out["placed"] = p.place_band(n, 1.0)
			p.key_space(true)
			p.frames(30, "按住")
			p.step(n)
			var half := int(float(p.view.call("_hop_total")) / DT / 2.0)
			p.frames(half, "按住")
			p.key_space(false)
			p.until_settled(10, "途中松开后")
		"release_drag":
			p.key_space(true)
			p.frames(30, "按住")
			p.step(n)
			p.until_settled(3, "按住")
			p.key_space(false)
			p.frames(5, "松开后")
			out["drag_empty"] = p.drag(p.empty_spot(), Vector2(40, 0))
			p.frames(5, "拖完")
			var m := p.target(true)
			out["drag_target"] = m
			out["drag_node"] = p.drag(p.screen_of(m), Vector2(40, 0)) if m >= 0 else {}
			p.frames(5, "拖完")
			m = p.target(true)
			out["nudge_target"] = m
			out["nudge_node"] = p.drag(p.screen_of(m), Vector2(SLOP - 2.0, 0)) if m >= 0 else {}
			p.until_settled(3, "小挪之后")
		"hold_drag":
			p.key_space(true)
			p.frames(30, "按住")
			var pan0: Vector2 = p.view.get("pan")
			out["drag_held"] = p.drag(p.empty_spot(), Vector2(40, 0), false)
			out["pan_after_drag"] = Vector2(p.view.get("pan")) - pan0
			p.frame("按住拖着·下一帧")
			out["pan_next_frame"] = Vector2(p.view.get("pan")) - pan0
			out["drag_release"] = p.drag(p.empty_spot(), Vector2.ZERO, true, 1)
			p.key_space(false)
			p.frames(5, "松开后")
		"focus_sim":
			p.key_space(true)
			p.frames(30, "按住")
			p.focus_out()
			p.frames(10, "模拟失焦后")
			out["after_out"] = {"lock": bool(p.view.get("lock_on_player")), "space": Input.is_key_pressed(KEY_SPACE)}
			p.place_band(n, 1.0)
			p.step(n)
			p.until_settled(3, "失焦中走一步")
			p.focus_in()
			p.frames(5, "回来")
			p.key_space(false)
			p.frames(5, "松开后")
		"interrupt_drag":
			out["placed"] = p.place_band(n, 1.0)
			p.step(n)
			p.frames(5, "跟随中")
			out["drag"] = p.drag(p.empty_spot(), Vector2(40, 0))
			p.until_settled(10, "拖断之后")
		"interrupt_skip":
			out["placed"] = p.place_band(n, 1.0)
			p.step(n)
			p.frames(5, "跟随中")
			p.view.call("finish_hop")
			p.note("跳直接到头")
			p.until_settled(10, "跳完之后")
	out["rows"] = p.rows.duplicate(true)
	out["events"] = p.events.duplicate(true)
	out["band"] = p.band()
	out["end"] = p.sample("末")
	out["arrivals"] = p.arrivals
	out["paid"] = p.paid.duplicate()
	p.close()
	return out


## 同一路线开 / 不开动画：每步取 id 最小的能走邻点，走 [param n] 步（每步站定、看完叠层）；比时钟、付步、到达次数与路线
static func route(make_game: Callable, sd: int, animate: bool, n: int = 5) -> Dictionary:
	var p := Mod580Follow.open(make_game, "m580_route_" + ("a" if animate else "b"), sd, animate)
	var path: Array = []
	var clocks: Array = []
	var follows: Array = []
	var frames_per: Array = []
	for i in n:
		var to := p.target()
		if to < 0:
			break
		var f0 := p.f
		p.step(to)
		follows.append(p.following())
		p.until_settled(1)
		frames_per.append(p.f - f0)
		path.append(to)
		clocks.append(p.run.travel.clock.total)
	var out := {"animate": animate, "path": path, "clocks": clocks, "paid": p.paid.duplicate(), "arrivals": p.arrivals, "frames": frames_per, "follows": follows,
		"in_band": p.band().has_point(p.pawn()), "screen": int(p.flow.screen)}
	p.close()
	return out
#endregion


#region 判定小工具
## 锁住且在跳的那些帧：离「该在」（棋子在路线上的位置摆正中）最远多少；分补间在推（空格回正那一下）与没在推
static func lock_stats(rs: Array) -> Dictionary:
	var locked := 0
	var hop := 0
	var with_tween := 0
	var worst_tween := 0.0
	var worst_free := 0.0
	for r: Dictionary in rs:
		if not bool(r["lock"]):
			continue
		locked += 1
		if not bool(r["hopping"]):
			continue
		hop += 1
		if bool(r["following"]):
			with_tween += 1
			worst_tween = maxf(worst_tween, float(r["off"]))
		else:
			worst_free = maxf(worst_free, float(r["off"]))
	return {"locked": locked, "hop": hop, "tween": with_tween, "worst_tween": snappedf(worst_tween, 0.01), "worst_free": snappedf(worst_free, 0.01)}


## 补间起止：第一帧 / 最后一帧 following
static func tween_span(rs: Array) -> Array:
	var a := -1
	var b := -1
	for r: Dictionary in rs:
		if bool(r["following"]):
			if a < 0:
				a = int(r["f"])
			b = int(r["f"])
	return [a, b]


## 跳的起止
static func hop_span(rs: Array) -> Array:
	var a := -1
	var b := -1
	for r: Dictionary in rs:
		if bool(r["hopping"]):
			if a < 0:
				a = int(r["f"])
			b = int(r["f"])
	return [a, b]
#endregion

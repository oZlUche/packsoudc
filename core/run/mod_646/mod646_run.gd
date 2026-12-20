## MOD-646 真实一局的驱动：自由模式按种子 / 起点开局，收掉开场选牌与教程纸条（布置），窗口按给定尺寸（真实窗口 / 逻辑尺寸都记）。
## 每个首步邻点：画布坐标 → 视图 → 视口逻辑坐标，视口送一下鼠标移动看真正落在哪个控件上，按 [Mod646Reach] 分类；
## 实按（移动 + 按下 + 松开，经视口 push_input）节点中心、节点没被挡的边缘、顶栏空处，记命中控件、走没走、走了几步。
## 拖图（左键按住移动）、缩放（视图 zoom_at，滚轮那一路）、存档重开后再测。[member copy] 为真时副本在「全挡」时平移视野（只改视图的 pan）。
## 界面对象由测试 / 工具造，这里只按方法名、属性名调。
class_name Mod646Run
extends RefCounted

const KEY := "mod646"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "ui/map/map_view.gd safe_rect / visible_rect / content_inset", "use": "地图视图扣掉顶栏（上）与底部读数（下）的那块；开图、回正、聚焦都把人摆在这块正中"},
	{"at": "ui/map/map_view.gd to_screen / positions / node_at / _gui_input / press", "use": "节点画布坐标 × 缩放 + 平移 = 视图内坐标；命中半径（NODE_RADIUS + 2）/ 缩放；左键松开没拖过才算点，拖过 = 平移"},
	{"at": "ui/hud/hud_host.gd content_inset / rect_of / top_inset", "use": "读数层自己不接鼠标；顶端栏（hud_bar）本身也不接，只有两头的石块按钮与要开悬浮窗的几件（倒计时、钱包等）接"},
	{"at": "ui/game/map_screen.gd _on_node_pressed / _go_toward / step", "use": "左键点相邻点 = 走一步；点当前点 = 重开；连走途中再点 = 停"},
	{"at": "ui/window_setup.gd apply", "use": "设计视口 1600×1000、canvas_items + expand：换档只换窗口，界面按高度等比缩放（headless 下不动窗口，工具直接设根窗口尺寸）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var copy := false
var cfg := Mod646Config.from({})
var notes: Array[String] = []
var rows: Array[Dictionary] = []
var steps := 0
var plans: Array[Dictionary] = []
var size := Vector2i(1600, 1000)
var lang := "zh"
var sd := 1
## 补发过视图的 resized（headless）
var resized_sent := false
var entry := -1


static func save(c: Mod646Config) -> Dictionary:
	return {KEY: {"cfg": c.to_dict()}}


static func restore(d: Dictionary) -> Mod646Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod646Config.from({})
	return Mod646Config.from(m["cfg"])


static func look(c: Mod646Config, p_rows: Array) -> Dictionary:
	if c.why() != "":
		return {"why": c.why()}
	return {"why": "", "rows": p_rows}


#region 开局
static func open(p_make: Callable, p_prefix: String, p_sd: int, p_entry: int, p_size: Vector2i, p_lang: String, p_copy: bool, p_cfg: Dictionary = {}) -> Mod646Run:
	var r := Mod646Run.new()
	r.copy = p_copy
	r.cfg = Mod646Config.from(p_cfg)
	r.make = p_make
	r.prefix = p_prefix
	r.size = p_size
	r.lang = p_lang
	r.sd = p_sd
	r.entry = p_entry
	r._start()
	return r


## 同一种子 / 起点 / 窗口 / 语言另开一局（前面的记录留着，步数清零）：每个会走一步的按法各自从开局按
func restart() -> void:
	close()
	steps = 0
	_start()


func _start() -> void:
	game = make.call(prefix, false)
	flow = game.get("flow")
	_window()
	game.get_script().set("fades_allowed", false)
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	flow.next_run_seed = sd
	flow.new_run()
	var setup: Object = game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var went: bool = setup.call("depart")
	if went and flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false)):
		flow.close_briefing()
	run = flow.run
	if run == null:
		notes.append("没开成局")
		return
	run.set_module_enabled(&"hunters", false)
	var ms := map()
	if run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if run.map.entry_ids.has(entry) else run.map.entry_ids[0])
	_drop_pick()
	_wire()
	tick(6)
	_settle_view()
	if notes.is_empty():
		notes.append("布置：自由模式种子 %d、起点 %d、关猎手、开场选牌收掉、教程纸条记作看过；窗口 %s、语言 %s" % [sd, here(), window_text(), lang])


## 真窗口下地图视图进树后会收到一次 resized（第一次：没量过尺寸 → 回正到安全区正中，盖掉开局取景）；
## headless 下引擎不送这一下，视图停在开局取景。这里替引擎补发一次，让量到的是玩家真看到的那一幅（xvfb 真渲染对过：种子 39 平移同为 (251, -13)）
func _settle_view() -> void:
	var v := view()
	if v != null and (v.get("_last_size") as Vector2) == Vector2.ZERO and v.size.x > 0.0:
		v.resized.emit()
		tick(2)
		resized_sent = true


func _window() -> void:
	var w := (game as Node).get_window()
	if w != null:
		w.size = size
	if flow.settings != null:
		flow.settings.language = lang
	UiText.lang = lang


func _drop_pick() -> void:
	var lv := LevelModule.of(run)
	var ms := map()
	if ms.get("_level_pick") != null and lv != null and lv.offer_qual:
		ms.call("_drop_level_pick")
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	elif ms.get("_level_pick") != null:
		ms.call("close_level_pick")


func _wire() -> void:
	run.stepped.connect(func(_id: int, _why: StringName) -> void: steps += 1)


## 关掉：先从树上摘下（同一帧再开一局时旧的不会还压在上面接鼠标），再排删除
func close() -> void:
	if game != null and is_instance_valid(game):
		var n := game as Node
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		n.queue_free()
	game = null


## 存档、关掉、另开一个游戏读档（continue_run）
func reopen() -> bool:
	flow.save()
	close()
	game = make.call(prefix, true)
	flow = game.get("flow")
	_window()
	game.get_script().set("fades_allowed", false)
	if flow.settings != null:
		flow.settings.ui_fades = false
		flow.settings.leave_ground_warn = false
	var went := flow.continue_run()
	run = flow.run
	if run == null:
		return false
	run.set_module_enabled(&"hunters", false)
	_drop_pick()
	_wire()
	tick(6)
	_settle_view()
	return went
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func view() -> Control:
	return map().get("_view") as Control if map() != null else null


func hud() -> Control:
	return map().get("_hud_host") as Control if map() != null else null


func viewport() -> Viewport:
	return (game as Node).get_viewport()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func tick(n: int = 3) -> void:
	for i in n:
		game.call("_process", 1.0 / 60.0)
		var h := hud()
		if h != null and h.has_method("arrange"):
			h.call("arrange")
		_flush(game as Node)
		_flush(map() as Node)


## 帧末删除：同步驱动里引擎不走帧，排了删除的屏、罩子（开场选牌的暗罩等）一直留在树上接鼠标 —— 替引擎删掉
static func _flush(n: Node) -> void:
	if n == null:
		return
	for c in n.get_children():
		if c.is_queued_for_deletion():
			c.free()


func window_text() -> String:
	var vp := viewport()
	var logical := vp.get_visible_rect().size if vp != null else Vector2.ZERO
	var w := (game as Node).get_window()
	return "真实 %dx%d / 逻辑 %dx%d" % [w.size.x if w != null else 0, w.size.y if w != null else 0, int(logical.x), int(logical.y)]


## 视图内坐标 → 视口逻辑坐标
func to_vp(local: Vector2) -> Vector2:
	var v := view()
	return v.get_global_transform() * local if v != null else local


func safe_vp() -> Rect2:
	var v := view()
	var s: Rect2 = v.call("safe_rect")
	return Rect2(to_vp(s.position), s.size)


func coach_on() -> bool:
	var c: Variant = map().get("_coach") if map() != null else null
	return c is Object and is_instance_valid(c)


## 鼠标移到 [param at] 时真正落在哪个控件上
func hit_at(at: Vector2) -> Control:
	var mo := InputEventMouseMotion.new()
	mo.position = at
	mo.global_position = at
	viewport().push_input(mo, true)
	return viewport().gui_get_hovered_control()


static func name_of(c: Control) -> String:
	if c == null:
		return "—"
	var s: Script = c.get_script()
	var base := s.resource_path.get_file().get_basename() if s != null and s.resource_path != "" else c.get_class()
	if s != null and s.resource_path != "":
		return base
	var n: Node = c.get_parent()
	while n != null:
		var ns: Script = n.get_script()
		if ns != null and ns.resource_path != "":
			return "%s ∈ %s" % [base, ns.resource_path.get_file().get_basename()]
		n = n.get_parent()
	return base


## 鼠标挪出窗口、收掉还开着的悬浮窗（量邻点前先停到这里：别让上一个邻点上悬停叫出的窗挡下一个）。返回收掉几个
func park() -> int:
	var mo := InputEventMouseMotion.new()
	mo.position = Vector2(-50, -50)
	mo.global_position = mo.position
	viewport().push_input(mo, true)
	var n := _hide_tips(game as Node)
	tick(1)
	return n


static func _hide_tips(n: Node) -> int:
	var k := 0
	if n.has_method("hide_tip") and n is CanvasItem and (n as CanvasItem).is_visible_in_tree():
		n.call("hide_tip")
		k += 1
	for c in n.get_children():
		k += _hide_tips(c)
	return k


## 视口点 [param at] 是否压着「自己在屏外」那枚小棋子（视图先认它：按下 = 回正，不当成点节点）
func on_indicator(at: Vector2) -> bool:
	var v := view()
	var box: Rect2 = v.call("offscreen_rect")
	return box.has_area() and box.has_point(v.get_global_transform().affine_inverse() * at)


## 节点命中半径（视图脚本常量 NODE_RADIUS + 2，屏幕像素；按名字取，不认界面类）
func reach() -> float:
	var v := view()
	var m: Dictionary = v.get_script().get_script_constant_map() if v != null and v.get_script() != null else {}
	return float(m.get("NODE_RADIUS", 0.0)) + 2.0


## 一个邻点一行
func neighbour(id: int) -> Dictionary:
	park()
	var v := view()
	var pos: Dictionary = v.call("positions")
	var local: Vector2 = v.call("to_screen", pos[id]) if pos.has(id) else Vector2(-9999, -9999)
	var at := to_vp(local)
	var hit := hit_at(at)
	var row := {"id": id, "type": String(run.map.get_node(id).type), "at": at, "view": v.get_global_rect(), "safe": safe_vp(),
		"reach": reach(), "hit": name_of(hit), "hit_map": hit == v, "coach": coach_on(), "indicator": on_indicator(at)}
	row["kind"] = Mod646Reach.classify(row)
	return row


## 节点圆盘上一个没被挡住的点（鼠标落在地图上、地图也认它是这个节点）；没有返回 null
func edge_point(id: int) -> Variant:
	var v := view()
	var pos: Dictionary = v.call("positions")
	if not pos.has(id):
		return null
	var c := to_vp(v.call("to_screen", pos[id]))
	var rad := reach() * 0.85
	for k in 12:
		var a := TAU * float(k) / 12.0
		var at := c + Vector2(cos(a), sin(a)) * rad
		if hit_at(at) == v and not on_indicator(at) and int(v.call("node_at", v.call("to_canvas", v.get_global_transform().affine_inverse() * at))) == id:
			return at
	return null


## 节点圆盘上压着屏外小棋子的一点（有的话）
func indicator_point(id: int) -> Variant:
	var v := view()
	var pos: Dictionary = v.call("positions")
	if not pos.has(id):
		return null
	var c := to_vp(v.call("to_screen", pos[id]))
	for k in 13:
		var at := c if k == 12 else c + Vector2(cos(TAU * k / 12.0), sin(TAU * k / 12.0)) * reach() * 0.85
		if on_indicator(at) and hit_at(at) == v:
			return at
	return null


## 顶端栏上一块空处（落点不压任何节点），与它真正落到的控件
func bar_spot() -> Vector2:
	var v := view()
	var bar := float(hud().call("bar_height")) if hud() != null else 40.0
	var w := v.get_global_rect().size.x
	for k in 20:
		var at := Vector2(w * (0.3 + 0.02 * k), to_vp(Vector2.ZERO).y + bar * 0.5)
		var local: Vector2 = v.get_global_transform().affine_inverse() * at
		if int(v.call("node_at", v.call("to_canvas", local))) < 0:
			return at
	return Vector2(w * 0.3, bar * 0.5)


## 安全区里一块空地（落在地图上、不压节点）：拖图从这里起手
func empty_spot() -> Vector2:
	var v := view()
	var c := safe_vp().get_center()
	for k in 25:
		var at := c + Vector2(float(k % 5 - 2), floorf(k / 5.0) - 2.0) * 60.0
		var local: Vector2 = v.get_global_transform().affine_inverse() * at
		if hit_at(at) == v and not on_indicator(at) and int(v.call("node_at", v.call("to_canvas", local))) < 0:
			return at
	return c


func moves() -> Array[int]:
	var out: Array[int] = []
	for id in run.travel.available_moves():
		out.append(int(id))
	out.sort()
	return out


func neighbours() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in moves():
		out.append(neighbour(id))
	return out


func state() -> Dictionary:
	var v := view()
	var nb := neighbours()
	return {"here": here(), "steps": steps, "zoom": snappedf(float(v.get("zoom")), 0.001), "pan": (v.get("pan") as Vector2).round(),
		"bar": hud().call("bar_height") if hud() != null else 0.0, "safe": safe_vp(), "rows": nb, "tally": Mod646Reach.tally(nb),
		"window": window_text(), "lang": UiText.lang}
#endregion


#region 动作（经视口实按）
func _mouse(at: Vector2, down: bool, button: int = MOUSE_BUTTON_LEFT) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = button as MouseButton
	e.pressed = down
	e.position = at
	e.global_position = at
	viewport().push_input(e, true)


func _row(label: String, kind: String, b: Dictionary, extra: Dictionary = {}) -> Dictionary:
	var row := {"label": label, "kind": kind, "before": b, "after": state()}
	row.merge(extra)
	rows.append(row)
	return row


## 实按一点：移动 + 按下 + 松开
func click(at: Vector2, label: String, target: int = -1) -> Dictionary:
	var b := state()
	var hit := hit_at(at)
	var ind := on_indicator(at)
	_mouse(at, true)
	_mouse(at, false)
	tick()
	return _row(label, "click", b, {"at": at, "hit": name_of(hit) + ("（屏外小棋子）" if ind else ""), "hit_map": hit == view(), "indicator": ind, "target": target})


## 拖图：左键按下、分几下挪 [param delta]、松开
func drag(from: Vector2, delta: Vector2, label: String, target: int = -1) -> Dictionary:
	var b := state()
	hit_at(from)
	_mouse(from, true)
	for i in 4:
		var mo := InputEventMouseMotion.new()
		mo.position = from + delta * float(i + 1) / 4.0
		mo.global_position = mo.position
		mo.relative = delta / 4.0
		mo.button_mask = MOUSE_BUTTON_MASK_LEFT
		viewport().push_input(mo, true)
	_mouse(from + delta, false)
	tick()
	return _row(label, "drag", b, {"at": from, "delta": delta, "target": target})


## 缩放：视图正中 zoom_at（滚轮那一路，直接调）
func zoom(factor: float, label: String) -> Dictionary:
	var b := state()
	var v := view()
	v.call("zoom_at", v.size / 2.0, factor)
	tick()
	return _row(label, "zoom", b)


func do_reopen(label: String) -> Dictionary:
	var b := state()
	var ok := reopen()
	return _row(label, "reopen", b, {"ret": ok})


## 副本：全挡时平移视野（只改视图 pan）
func copy_adjust(label: String) -> Dictionary:
	var b := state()
	var p := Mod646Reach.plan(b["rows"])
	if copy and cfg.why() == "" and bool(p.get("need", false)):
		var v := view()
		v.set("pan", (v.get("pan") as Vector2) + (p["delta"] as Vector2))
		v.call("queue_redraw")
		tick()
	plans.append(p)
	return _row(label, "copy", b, {"plan": p})
#endregion

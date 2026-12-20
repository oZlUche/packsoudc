## MOD-643 真实一局的驱动：自由模式，种子 1（进攻出装，起点 2 → 1 → 8 → 21 商店）、种子 12（默认出装，起点 1 → 11 商店）两条真实进店路径，
## 另有种子 9 起点 1 的休息点（没用完离开 = 留着可重开）与「这个点没什么可重开」的对照。
## 经视口 push_input 实按 N、1（按下 / 长按重复 / 松开分开推），每一下前后记：屏、顶层叠层（脚本名 + 实例）、藏着的叠层、游戏根下几块店屏、
## 店里会话（实例、开没开、秤、余额、钱袋）、地图镜头（缩放、平移、聚焦点）与设置里记的缩放、地图提示行、焦点、这个点的待办（revisit_event 等）。
## [member copy] 为真时把隔离副本（Mod643Guard）挂在地图屏后面；为假 = 原样。界面对象由测试 / 工具造，这里只按方法名、属性名调。
class_name Mod643Run
extends RefCounted

const KEY := "mod643"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd _unhandled_key_input", "use": "N = reopen()；1 = 镜头缩放 1 倍 + focus(current_id) + _remember_zoom(1.0)。只问地图自己的确认 / 暂停 / 规则 / 询问窗（1 连这些都不问），不问上面有没有叠层；按下且非长按重复才响应"},
	{"at": "ui/game/map_screen.gd reopen", "use": "地图自己的弹层开着就不做；否则 flow.reopen_node()，返回假就在提示行说「没什么可重开」（关了的撤离点说已关闭）"},
	{"at": "ui/game/map_screen.gd _remember_zoom", "use": "缩放记进设置（settings.map_zoom）并存盘；下次开地图 open_at 用它"},
	{"at": "core/run/game_flow.gd reopen_node / _reopen_entry", "use": "按 等着的事件 → 等着的一场 → 开着的搜索 → 开着的商店 → 没拿完的战利品 → 「先回地图」的点 / 没撤的撤离点 → 没开的宝箱 … 找这个点最后一个界面；休息类（rest）当场 events.handle 重发；其余 _go(屏, restore)"},
	{"at": "ui/game/game_director.gd _switch_screen", "use": "叠层换叠层：先撤掉当前叠层；载荷带 restore 且藏着的正是这一屏就原样放回，否则按会话新造一块"},
	{"at": "ui/game/rest_camp_screen.gd _unhandled_key_input", "use": "营地自己收数字键（没用完、背包没开、非长按重复）选第 n 项并吃掉；用完了 / 长按重复就不收，往下漏"},
	{"at": "ui/game/shop_screen.gd escape / to_map", "use": "店屏没有按键处理；Esc = 离开（会话 leave，桌上的各回各家）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var copy := false
var cfg := Mod643Config.from({})
var guard: Mod643Guard = null
var notes: Array[String] = []
var rows: Array[Dictionary] = []
var counts := {"table": 0, "dealt": 0, "closed": 0, "enter": 0, "made": 0, "say": 0, "zoom_saved": 0}
var shop_id := -1
var _seen_overlays: Dictionary = {}
var _last_say := ""


static func save(c: Mod643Config) -> Dictionary:
	return {KEY: {"cfg": c.to_dict()}}


static func restore(d: Dictionary) -> Mod643Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod643Config.from({})
	return Mod643Config.from(m["cfg"])


## 只读看一眼：关了 / 非布尔只回原因
static func look(c: Mod643Config, p_rows: Array) -> Dictionary:
	if c.why() != "":
		return {"why": c.why()}
	return {"why": "", "rows": p_rows}


#region 开局
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, preset: String, p_copy: bool, p_cfg: Dictionary = {}) -> Mod643Run:
	var r := Mod643Run.new()
	r.copy = p_copy
	r.cfg = Mod643Config.from(p_cfg)
	r.make = p_make
	r.prefix = p_prefix
	r.game = p_make.call(p_prefix, false)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	if preset != "":
		var sets: Array = setup.call("_preset_list")
		for k in sets.size():
			if String((sets[k] as LoadoutDef).id) == preset:
				setup.call("choose_preset", k)
	var went: bool = setup.call("depart")
	if went and r.flow.screen == GameFlow.Screen.EVENT and bool(r.flow.last_payload.get("briefing", false)):
		r.flow.close_briefing()
	r.run = r.flow.run
	if r.run == null:
		r.notes.append("没开成局")
		return r
	var lv := LevelModule.of(r.run)
	r.run.set_module_enabled(&"hunters", false)
	if r.run.vitality != null:
		r.run.vitality.maximum = maxi(r.run.vitality.maximum, 9999)
		r.run.vitality.current = r.run.vitality.maximum
	var ms := r.map()
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", entry if r.run.map.entry_ids.has(entry) else r.run.map.entry_ids[0])
	if ms.get("_level_pick") != null and lv != null and lv.offer_qual:
		ms.call("_drop_level_pick")
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if r.copy and r.cfg.why() == "":
		r.guard = Mod643Guard.make(r.owner)
		(r.game as Node).add_child(r.guard)
	(r.game as Node).child_entered_tree.connect(r._on_child)
	r.tick()
	r.notes.append("布置：自由模式种子 %d、起点 %d、出装 %s、关猎手、体力抬满 9999%s" % [sd, r.here(), preset if preset != "" else "默认",
		"；隔离副本挂上（顶层归叠层时拦 N / 1 的按下）" if r.guard != null else ("；隔离副本因开关 %s 没挂" % r.cfg.why() if r.copy else "")])
	return r


func close() -> void:
	if guard != null and is_instance_valid(guard):
		guard.owner_of = Callable()
	guard = null
	if game != null and is_instance_valid(game):
		(game as Node).child_entered_tree.disconnect(_on_child)
		game.call("queue_free")
	game = null


## 这一刻顶层归谁（副本问这个）："map" = 地图；"-" = 地图被盖死（藏起、停掉，本来就收不到）；否则叠层的脚本名
func owner() -> String:
	var m := map() as CanvasItem
	if m == null or not m.is_visible_in_tree() or not (m as Node).can_process():
		return "-"
	var ov := overlay()
	if GameFlow.is_overlay(int(flow.screen)) and ov != null and is_instance_valid(ov) and (ov as CanvasItem).visible:
		return _class_of(ov)
	return "map"
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func hidden() -> Object:
	return game.call("minimized") if game.has_method("minimized") else null


func viewport() -> Viewport:
	return (game as Node).get_viewport()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower()


func view() -> Object:
	return map().get("_view") if map() != null else null


func tick(n: int = 3) -> void:
	for i in n:
		_place_guard()
		game.call("_process", 1.0 / 60.0)
		flush()
		_watch()


## 副本紧跟在地图屏后面（未处理按键从后往前派：后挂的叠层先收，地图最后）
func _place_guard() -> void:
	if guard == null or not is_instance_valid(guard):
		return
	var m := map() as Node
	if m == null or m.get_parent() != game:
		return
	var at := m.get_index() + 1
	if guard.get_index() != at:
		(game as Node).move_child(guard, at if guard.get_index() > at else at - 1)


## 帧末删除：同步驱动里引擎不走帧，导演 queue_free 掉的屏会一直留在树上、照收按键 —— 替引擎做帧末那一步
func flush() -> int:
	var n := 0
	for c in (game as Node).get_children():
		if c.is_queued_for_deletion():
			c.free()
			n += 1
	return n


## 游戏根下新挂上的屏（同一帧里造了又撤的也算上）
func _on_child(n: Node) -> void:
	if n != map() and n.has_method("escape") and n.get_script() != null:
		counts["made"] = int(counts["made"]) + 1


func _watch() -> void:
	var ov := overlay()
	if ov != null and is_instance_valid(ov) and not _seen_overlays.has(ov.get_instance_id()):
		_seen_overlays[ov.get_instance_id()] = _class_of(ov)
		_hook_session(ov)
	var t := status()
	if t != _last_say:
		if t != "":
			counts["say"] = int(counts["say"]) + 1
		_last_say = t


var _hooked: Dictionary = {}


func _hook_session(ov: Object) -> void:
	var ses: Object = ov.get("_session") if ov.has_method("merchant_view") else null
	if ses == null or _hooked.has(ses.get_instance_id()):
		return
	_hooked[ses.get_instance_id()] = true
	ses.connect("table_changed", func() -> void: counts["table"] = int(counts["table"]) + 1)
	ses.connect("dealt", func(_g: Array, _v: Array, _p: int, _c: int) -> void: counts["dealt"] = int(counts["dealt"]) + 1)
	ses.connect("closed", func() -> void: counts["closed"] = int(counts["closed"]) + 1)


static func _class_of(c: Object) -> String:
	if c == null or not is_instance_valid(c):
		return ""
	var s: Script = c.get_script()
	if s != null and s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	return c.get_class()


## 地图提示行（地图 say 写在这里）
func status() -> String:
	var m := map()
	var lb: Variant = m.get("_status") if m != null else null
	return (lb as Label).text if lb is Label and is_instance_valid(lb) else ""


## 游戏根下挂着的屏（脚本名 + 实例尾号；藏着的标 ~）
func screens() -> Array[String]:
	var out: Array[String] = []
	for c in (game as Node).get_children():
		var sc: Script = c.get_script()
		if sc != null and c.has_method("escape"):
			var tag := sc.resource_path.get_file().get_basename()
			out.append("%s#%d%s" % [tag, absi(c.get_instance_id()) % 10000, "" if (c as CanvasItem).visible else "~"])
	return out


func shop_screens() -> int:
	var n := 0
	for c in (game as Node).get_children():
		if c.has_method("merchant_view"):
			n += 1
	return n


static func _scale_of(ses: Object) -> String:
	if ses == null:
		return ""
	var t: Array = (ses.get("taken") as Dictionary).keys()
	var g: Array = (ses.get("given") as Dictionary).keys()
	t.sort()
	g.sort()
	return "买 %s / 给 %s" % [",".join(t.map(func(x): return str(x))), ",".join(g.map(func(x): return str(x)))]


## 这个点的待办
func todo() -> String:
	var n := run.current_node() if run != null else null
	if n == null:
		return ""
	var out: Array[String] = []
	for k in ["revisit_event", "used_rest", "used_altar"]:
		if bool(n.content.get(k, false)):
			out.append(k)
	if run.events.current_shop != null:
		out.append("shop")
	if run.events.pending_event() != null:
		out.append("event")
	if not run.events.pending_battle.is_empty():
		out.append("battle")
	if n.is_visited():
		out.append("visited")
	return ",".join(out)


func state() -> Dictionary:
	var ov := overlay()
	var vp := viewport()
	var fo := vp.gui_get_focus_owner() if vp != null else null
	var ses: Object = run.events.current_shop if run != null else null
	var mv := view()
	return {"screen": screen_name(), "owner": owner(), "overlay": "%s#%d" % [_class_of(ov), absi(ov.get_instance_id()) % 10000] if ov != null and is_instance_valid(ov) else "",
		"hidden": _class_of(hidden()), "screens": screens(), "shops": shop_screens(),
		"session": absi(ses.get_instance_id()) % 10000 if ses != null else 0, "scale": _scale_of(ses), "purse": int(ses.get("purse")) if ses != null else 0,
		"wallet": run.wallet.balance if run.wallet != null else 0,
		"zoom": snappedf(float(mv.get("zoom")), 0.001) if mv != null else 0.0, "pan": str((mv.get("pan") as Vector2).round()) if mv != null else "",
		"saved_zoom": snappedf(flow.settings.map_zoom, 0.001) if flow.settings != null else -1.0,
		"say": status(), "focus": str(fo.name) if fo != null and fo.is_inside_tree() else "", "at": here(), "todo": todo(),
		"counts": counts.duplicate(), "blocked": guard.blocked.size() if guard != null else 0}
#endregion
#region 走
func route_to(want: StringName) -> Array[int]:
	var avoid := [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"]
	var from := here()
	var prev := {from: -1}
	var queue: Array[int] = [from]
	while not queue.is_empty():
		var at: int = queue.pop_front()
		for nb in run.map.neighbors(at):
			if prev.has(nb):
				continue
			var n: MapNode = run.map.get_node(nb)
			if n == null:
				continue
			prev[nb] = at
			if n.type == want and not n.is_visited():
				var out: Array[int] = [nb]
				var c: int = at
				while c != from:
					out.push_front(c)
					c = prev[c]
				return out
			if not avoid.has(n.type):
				queue.append(nb)
	return []


func settle() -> void:
	for i in 16:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		if int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()
		elif run.events.pending_event() != null:
			flow.choose_event(maxi(0, run.events.pending_event().options.size() - 1))
		elif not flow.hide_overlay():
			flow.resume()
		tick()


func go(to_id: int) -> bool:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")
	var ok: bool = map().call("step", to_id)
	tick()
	return ok


## 走到最近的商店门口再踏进去（停在店屏），接上店里的信号
func enter_shop() -> bool:
	var way: Array[int] = []
	if shop_id < 0:
		way = route_to(&"shop")
	else:
		way.append(shop_id)
	if way.is_empty():
		return false
	for i in way.size() - 1:
		go(way[i])
		settle()
	shop_id = way[-1]
	go(shop_id)
	counts["enter"] = int(counts["enter"]) + 1
	tick()
	return owner() == "shop_screen"


## 离店后走到一个邻点再回到同一家店（重入）
func reenter() -> bool:
	settle()
	var nb := -1
	for id in run.map.neighbors(here()):
		var n: MapNode = run.map.get_node(id)
		if n != null and not [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"].has(n.type):
			nb = id
			break
	if nb < 0:
		return false
	go(nb)
	settle()
	return enter_shop()
#endregion


## 走到最近的 [param kind] 点门口再踏进去（停在那一屏）
func enter(kind: StringName) -> bool:
	var way := route_to(kind)
	if way.is_empty():
		return false
	for i in way.size() - 1:
		go(way[i])
		settle()
	go(way[-1])
	tick()
	return true


#region 输入（真实按键，经视口 push_input）
func _key(code: int, down: bool, echo: bool = false) -> void:
	var k := InputEventKey.new()
	k.keycode = code as Key
	k.physical_keycode = code as Key
	k.pressed = down
	k.echo = echo
	viewport().push_input(k)


func _row(label: String, kind: String, b: Dictionary) -> Dictionary:
	var row := {"label": label, "kind": kind, "before": b, "after": state()}
	rows.append(row)
	return row


## 按一下（按下 + 松开）
func press(code: int, label: String) -> Dictionary:
	var b := state()
	_key(code, true)
	_key(code, false)
	tick()
	return _row(label, "press", b)


## 按下后跟 [param repeats] 次长按重复，最后松开
func hold(code: int, repeats: int, label: String) -> Dictionary:
	var b := state()
	_key(code, true)
	for i in repeats:
		_key(code, true, true)
	_key(code, false)
	tick()
	return _row(label, "hold", b)


## 只松开（没按下过）
func release(code: int, label: String) -> Dictionary:
	var b := state()
	_key(code, false)
	tick()
	return _row(label, "release", b)


## 同一帧：先 Esc（离开顶层）再按 [param code]
func esc_then(code: int, label: String) -> Dictionary:
	var b := state()
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_key(code, true)
	_key(code, false)
	tick()
	return _row(label, "esc_then", b)


## 同一帧反序：先按 [param code] 再 Esc
func then_esc(code: int, label: String) -> Dictionary:
	var b := state()
	_key(code, true)
	_key(code, false)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	tick()
	return _row(label, "then_esc", b)


## 手动缩放：走地图视图的 zoom_at（滚轮那一路，放大一格 1.15 倍；同步驱动里鼠标滚轮到不了视图，这里直接调，记为直接调用）
func zoom_step(label: String) -> Dictionary:
	var b := state()
	var mv := view() as Control
	if mv != null:
		mv.call("zoom_at", mv.size / 2.0, 1.15)
	tick()
	return _row(label, "direct", b)


## 直接调用（不经按键）：地图屏 reopen()
func direct_reopen(label: String) -> Dictionary:
	var b := state()
	var ret: Variant = map().call("reopen")
	tick()
	var row := _row(label, "direct", b)
	row["ret"] = ret
	return row


## 直接调用：流程 reopen_node()
func direct_flow_reopen(label: String) -> Dictionary:
	var b := state()
	var ret: Variant = flow.reopen_node()
	tick()
	var row := _row(label, "direct", b)
	row["ret"] = ret
	return row


## 店里合法操作：双击店家第一件货（店家棋盘 item_double_clicked），上秤
func good_to_scale(label: String) -> Dictionary:
	var b := state()
	var ov := overlay()
	var v: Object = ov.call("merchant_view") if ov != null and ov.has_method("merchant_view") else null
	var inv: Object = v.get("inventory") if v != null else null
	var best: ItemInstance = null
	if inv != null:
		for it: ItemInstance in inv.call("items"):
			if best == null or it.uid < best.uid:
				best = it
	if v != null and best != null:
		v.emit_signal("item_double_clicked", v, best.uid)
	tick()
	return _row(label, "scale", b)


## 把镜头先摆歪：缩放 [param z]、平移 [param off]（布置，不记设置）
func skew_view(z: float, off: Vector2) -> void:
	var mv := view()
	if mv == null:
		return
	mv.set("zoom", z)
	mv.set("pan", (mv.get("pan") as Vector2) + off)
	tick()
#endregion

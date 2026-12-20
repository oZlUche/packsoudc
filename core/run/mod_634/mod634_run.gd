## MOD-634 真实一局的驱动：自由模式，种子 1（进攻出装，起点 2 → 1 → 8 → 21 商店）、种子 12（默认出装，起点 1 → 11 商店）两条真实进店路径，
## 店里经视口 push_input 实按 B、空格、全图键（F）与 Esc（按下 / 长按重复 / 松开分开推），每一下前后记：屏、顶层叠层、焦点、地图与店屏谁开着背包、
## 背包窗的实例与它连的是哪块背包、镜头（缩放、平移、锁定跟随）、秤盘、余额、店里的信号次数（table_changed / dealt / closed）。
## [member copy] 为真时把隔离副本（Mod634Guard）挂在游戏根最后，只拦漏到地图的按下；为假 = 原样。界面对象由测试 / 工具造，这里只按方法名、属性名调。
class_name Mod634Run
extends RefCounted

const KEY := "mod634"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "ui/game/map_screen.gd _unhandled_key_input", "use": "B = 地图自己的背包窗（toggle_bag）；空格按下 = 镜头回正并锁定跟随、松开解锁；全图键（改键表 map_fit，缺省 F）= 看全图；N / 1 另有用。只问地图自己的确认 / 暂停 / 规则 / 询问窗，不问上面有没有叠层"},
	{"at": "ui/game/game_director.gd _sync_base", "use": "叠层盖死底屏（covers_base）才把地图藏起来、停掉；店屏不盖死，地图照常收按键"},
	{"at": "ui/game/game_director.gd _shortcut_input / _unhandled_key_input / escape", "use": "确认键先问顶层 confirm_key（店屏不接）；Esc 问顶层 escape（店屏 = 离开）；F11 全屏"},
	{"at": "ui/game/shop_screen.gd", "use": "店屏没有按键处理（只有首访提示的鼠标 _input）；自己左边嵌着一块背包（_mount_bag，连 run.board）；escape = to_map = session.leave"},
	{"at": "ui/game/game_screen.gd _open_bag / _close_bag", "use": "背包窗挂在那一屏自己的 _bag 上（暗罩 + 背包浮窗，连 run.board）"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var copy := false
var cfg := Mod634Config.from({})
var guard: Mod634Guard = null
var notes: Array[String] = []
var rows: Array[Dictionary] = []
var counts := {"table": 0, "dealt": 0, "closed": 0, "enter": 0, "bag_open": 0, "bag_close": 0}
var shop_id := -1
var _last_bag: int = 0


static func save(c: Mod634Config) -> Dictionary:
	return {KEY: {"cfg": c.to_dict()}}


static func restore(d: Dictionary) -> Mod634Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod634Config.from({})
	return Mod634Config.from(m["cfg"])


#region 开局
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, preset: String, p_copy: bool, fit_key: int, p_cfg: Dictionary = {}) -> Mod634Run:
	var r := Mod634Run.new()
	r.copy = p_copy
	r.cfg = Mod634Config.from(p_cfg)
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
		r.guard = Mod634Guard.make(r.shop_on_top, [KEY_B, KEY_SPACE, fit_key, KEY_N, KEY_1])
		(r.game as Node).add_child(r.guard)
	r.notes.append("布置：自由模式种子 %d、起点 %d、出装 %s、关猎手、体力抬满 9999%s" % [sd, r.here(), preset if preset != "" else "默认",
		"；隔离副本挂上（拦 B / 空格 / 全图键 / N / 1 的按下）" if r.guard != null else ("；隔离副本因开关 %s 没挂" % r.cfg.why() if r.copy else "")])
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


## 顶层是不是店屏（副本问这个）
func shop_on_top() -> bool:
	var ov := overlay()
	return int(flow.screen) == GameFlow.Screen.SHOP and ov != null and is_instance_valid(ov) and ov.has_method("merchant_view")
#endregion


#region 读数
func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func viewport() -> Viewport:
	return (game as Node).get_viewport()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower()


func tick(n: int = 3) -> void:
	for i in n:
		if guard != null and is_instance_valid(guard):
			(game as Node).move_child(guard, -1)     # 导演后来挂上的屏都排在它前面
		game.call("_process", 1.0 / 60.0)
		if auto_flush:
			flush()
		_count_bag()


## 帧末删除：同步驱动里引擎不走帧，导演 queue_free 掉的旧屏（开局屏、途中事件屏）会一直留在树上、照收按键。
## 这里替引擎做帧末那一步：游戏根下已经排了删除的直接子节点当场删掉（真实游戏里它们这一帧末就没了）。返回删了几个
var flushed := 0
## 关掉 = 不替引擎删（复现旧屏留在树上那种同步驱动的假象，或交给真实帧删）
var auto_flush := true


func flush() -> int:
	var n := 0
	for c in (game as Node).get_children():
		if c.is_queued_for_deletion():
			c.free()
			n += 1
	flushed += n
	return n


func _count_bag() -> void:
	var m := map()
	var b: Variant = m.get("_bag") if m != null else null
	var id := (b as Object).get_instance_id() if b is Object and is_instance_valid(b) else 0
	if id != _last_bag:
		if id != 0:
			counts["bag_open"] = int(counts["bag_open"]) + 1
		else:
			counts["bag_close"] = int(counts["bag_close"]) + 1
		_last_bag = id


static func _class_of(c: Object) -> String:
	if c == null:
		return ""
	var s: Script = c.get_script()
	if s != null and s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	return c.get_class()


static func _uids(c: Object) -> String:
	if c == null:
		return ""
	var parts: Array[String] = []
	for it: ItemInstance in c.call("items"):
		parts.append("%d@%s" % [it.uid, str(it.origin)])
	parts.sort()
	return ",".join(parts)


## 背包窗：谁开着、实例、连的哪块（run.board 就写 board）
func _bag_of(screen: Object) -> Dictionary:
	if screen == null or not is_instance_valid(screen):
		return {"open": false}
	var b: Variant = screen.get("_bag")
	if not (b is Control) or not is_instance_valid(b):
		return {"open": false}
	var panel: Variant = screen.get("_bag_panel")
	var inv: Variant = (panel as Object).get("board_view") if panel is Object and is_instance_valid(panel) else null
	var board: Variant = (inv as Object).get("inventory") if inv is Object else null
	return {"open": true, "id": (b as Object).get_instance_id(), "visible": (b as Control).is_visible_in_tree(), "board": "board" if board == run.board else ("other" if board != null else "")}


## 秤上：买的（taken）/ 给的（given）uid
static func _scale_of(ses: Object) -> String:
	if ses == null:
		return ""
	var t: Array = (ses.get("taken") as Dictionary).keys()
	var g: Array = (ses.get("given") as Dictionary).keys()
	t.sort()
	g.sort()
	return "买 %s / 给 %s" % [",".join(t.map(func(x): return str(x))), ",".join(g.map(func(x): return str(x)))]


## 地图上开着的自家弹层（确认 / 暂停 / 规则 / 询问 / 选牌）：地图收 B 前先问这几样
func map_pops() -> String:
	var m := map()
	if m == null:
		return ""
	var out: Array[String] = []
	for k in ["_confirm", "_pause", "_rules", "_ask", "_level_pick"]:
		var v: Variant = m.get(k)
		if v is Object and is_instance_valid(v):
			out.append(k.trim_prefix("_"))
	return ",".join(out)


## 游戏根下还挂着的屏（脚本文件名；排了删除的标 *）
func screens() -> Array[String]:
	var out: Array[String] = []
	for c in (game as Node).get_children():
		var sc: Script = c.get_script()
		if sc != null and c.has_method("escape"):
			out.append(sc.resource_path.get_file().get_basename() + ("*" if c.is_queued_for_deletion() else ""))
	return out


## 这一刻
func state() -> Dictionary:
	var ov := overlay()
	var vp := viewport()
	var fo := vp.gui_get_focus_owner() if vp != null else null
	var ses: Object = ov.get("_session") if ov != null and ov.has_method("merchant_view") else null
	var mv: Object = map().get("_view") if map() != null else null
	var shop_inv: Variant = ov.get("_inv") if ses != null else null
	var shop_board: Variant = (shop_inv as Object).get("board_view").get("inventory") if shop_inv is Object and is_instance_valid(shop_inv) else null
	return {"screen": screen_name(), "overlay": _class_of(ov), "map_visible": (map() as CanvasItem).is_visible_in_tree() if map() is CanvasItem else false,
		"focus": str(fo.get_path()).get_file() if fo != null and fo.is_inside_tree() else "", "map_bag": _bag_of(map()), "shop_bag": _bag_of(ov) if ses != null else {"open": false},
		"shop_inv": {"id": (shop_inv as Object).get_instance_id(), "board": "board" if shop_board == run.board else "other"} if shop_inv is Object and is_instance_valid(shop_inv) else {},
		"cam": {"zoom": snappedf(float(mv.get("zoom")), 0.001), "pan": str(mv.get("pan")), "lock": bool(mv.get("lock_on_player"))} if mv != null else {},
		"scale": _scale_of(ses), "goods": _uids(ses.get("board")) if ses != null else "", "map_pop": map_pops(), "wallet": run.wallet.balance if run.wallet != null else 0, "purse": int(ses.get("purse")) if ses != null else 0,
		"counts": counts.duplicate(), "blocked": guard.blocked.size() if guard != null else 0, "at": here()}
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
	var ov := overlay()
	var ses: Object = ov.get("_session") if ov != null and ov.has_method("merchant_view") else null
	if ses != null:
		ses.connect("table_changed", func() -> void: counts["table"] = int(counts["table"]) + 1)
		ses.connect("dealt", func(_g: Array, _v: Array, _p: int, _c: int) -> void: counts["dealt"] = int(counts["dealt"]) + 1)
		ses.connect("closed", func() -> void: counts["closed"] = int(counts["closed"]) + 1)
	tick()
	return shop_on_top()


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


#region 输入
func _key(code: int, down: bool, echo: bool = false) -> void:
	var k := InputEventKey.new()
	k.keycode = code as Key
	k.physical_keycode = code as Key
	k.pressed = down
	k.echo = echo
	viewport().push_input(k)


## 一行：前后 + 这一下
func _row(label: String, b: Dictionary) -> Dictionary:
	var a := state()
	var row := {"label": label, "before": b, "after": a}
	rows.append(row)
	return row


## 按一下（按下 + 松开）
func press(code: int, label: String) -> Dictionary:
	var b := state()
	_key(code, true)
	_key(code, false)
	tick()
	return _row(label, b)


## 只按下（[param repeats] 次长按重复跟在后面），不松开
func hold(code: int, repeats: int, label: String) -> Dictionary:
	var b := state()
	_key(code, true)
	for i in repeats:
		_key(code, true, true)
	tick()
	return _row(label, b)


func release(code: int, label: String) -> Dictionary:
	var b := state()
	_key(code, false)
	tick()
	return _row(label, b)


## 同一帧里先 Esc 再按 [param code]（离店当帧）
func esc_then(code: int, label: String) -> Dictionary:
	var b := state()
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	_key(code, true)
	_key(code, false)
	tick()
	return _row(label, b)


## 店里合法操作：双击店家第一件货（店家棋盘 item_double_clicked 那一路），上秤
func good_to_scale(label: String) -> Dictionary:
	var b := state()
	var ov := overlay()
	var v: Object = ov.call("merchant_view") if ov != null else null
	var inv: Object = v.get("inventory") if v != null else null
	var best: ItemInstance = null
	if inv != null:
		for it: ItemInstance in inv.call("items"):
			if best == null or it.uid < best.uid:
				best = it
	if v != null and best != null:
		v.emit_signal("item_double_clicked", v, best.uid)
	tick()
	return _row(label, b)


## 灰着的【成交】：按下去（鼠标落在按钮上的同一入口是 pressed；灰着时引擎不发，这里也不发），记灰没灰、焦点去哪
func grey_deal(label: String) -> Dictionary:
	var b := state()
	var ov := overlay()
	var btn: Variant = ov.call("deal_key") if ov != null and ov.has_method("deal_key") else null
	var grey := btn is BaseButton and (btn as BaseButton).disabled
	if btn is Control:
		(btn as Control).grab_focus()
		if not grey:
			(btn as BaseButton).pressed.emit()
	tick()
	var row := _row(label, b)
	row["grey"] = grey
	return row


## 收起地图上开着的背包（复位用，不算按键）
func close_map_bag() -> void:
	var m := map()
	if m != null and m.get("_bag") != null:
		m.call("toggle_bag")
		tick()
#endregion

## MOD-612 真实一局的驱动：自由模式（可挑开局出装），走到商店进店，在店里用真实引擎输入（鼠标、键盘经视口 push_input）
## 做本卡要比的几件事（只进店 Esc 走、点 × 走、成交、放上又拿回、开包、干等），回地图后接着走 / 升级，
## 每一刻记屏幕、告示层快照（商店头一回提示那一卷还剩几秒、挂在哪、矩形）、店屏的提示标记、等级格 / 倒计时 / 选牌窗的矩形与交叠、输入落到哪个控件。
## 界面对象由测试 / 工具给的 make_game 造，这里只按方法名、属性名调；不清全局告示、不改文本。
class_name Mod612Run
extends RefCounted

const KEY := "mod612"
const HINT := "shop.first_visit"
const SEEN := "shop_first_visit"
const CHAPTER := &"free_mode"

const HOST_POINTS := [
	{"at": "ui/game/shop_screen.gd open → _first_visit_hint", "use": "存档位头一回进店：coach_seen 记上 shop_first_visit，往告示层推一句、停 60 秒（VISIT_HINT_SEC），_visit_hint_up = 真"},
	{"at": "ui/game/game_screen.gd notice_layer", "use": "有导演时是导演那层（盖在所有屏之上，换屏不换层）；没有才在屏上自己挂一层"},
	{"at": "ui/game/shop_screen.gd _input", "use": "店屏在树上、提示挂着时，任一鼠标按下 → dismiss 这一句；键盘不收"},
	{"at": "ui/game/shop_screen.gd escape / leave", "use": "Esc = 离开（session.leave），店屏关掉，告示层不动"},
	{"at": "ui/widgets/notice_layer.gd step / _pump", "use": "按真实帧减时，到 0 收卷；卷满（地图 2 卷）再来新句时最老那卷挂满 1 秒就收"},
	{"at": "ui/game/map_screen.gd open → set_top(notice_top())", "use": "地图屏开时把卷顶挪到日晷下凸下面；从叠层回地图不重开，卷顶不动"},
	{"at": "ui/game/map_screen.gd toggle_pause", "use": "开暂停窗清掉全部告示"},
	{"at": "ui/game/map_screen.gd show_level_pick", "use": "普通升级的选牌窗（遮罩 + 面板），告示层在它上面"},
]

var make: Callable
var prefix := ""
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var rows: Array[Dictionary] = []
var notes: Array[String] = []
var path: Array[int] = []
## 途中收起过几次普通选牌（走路前；Esc 同一入口 close_level_pick）
var collapsed := 0
var _t0 := 0


static func save(cfg: Mod612Config) -> Dictionary:
	return {KEY: {"cfg": cfg.to_dict()}}


static func restore(d: Dictionary) -> Mod612Config:
	var m: Variant = d.get(KEY)
	if not (m is Dictionary) or not ((m as Dictionary).get("cfg") is Dictionary):
		return Mod612Config.from({})
	return Mod612Config.from(m["cfg"])


## 开关关了 / 坏值：只回原因，不读告示层；开着：告示层快照
static func look(cfg: Mod612Config, lay: Object) -> Dictionary:
	if cfg.why() != "":
		return {"why": cfg.why()}
	var s := Mod612Notice.snap(lay)
	s["why"] = ""
	return s


#region 开局
## [param preset]：开局屏挑的出装 id（"" = 默认）
static func open(p_make: Callable, p_prefix: String, sd: int, entry: int, preset: String = "") -> Mod612Run:
	var r := Mod612Run.new()
	r.make = p_make
	r.prefix = p_prefix
	r.game = p_make.call(p_prefix, false)
	r.flow = r.game.get("flow")
	r.game.get_script().set("fades_allowed", false)
	if r.flow.settings != null:
		r.flow.settings.ui_fades = false
		r.flow.settings.leave_ground_warn = false
	r.flow.meta.coach_seen.erase(SEEN)
	r.flow.next_run_seed = sd
	r.flow.new_run()
	var setup: Object = r.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var chose := ""
	if preset != "":
		var sets: Array = setup.call("_preset_list")
		for k in sets.size():
			if String((sets[k] as LoadoutDef).id) == preset:
				setup.call("choose_preset", k)
				chose = preset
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
	r.path.append(r.here())
	if ms.get("_level_pick") != null and lv != null and lv.offer_qual:
		ms.call("_drop_level_pick")     # 开局那次质变选牌（不是本卡的普通升级）
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	r._t0 = Time.get_ticks_msec()
	r.notes.append("布置：自由模式种子 %d、起点 %d、出装 %s、关猎手、体力抬满 9999、头一回进店的记号清掉（存档位当作没进过店）；同步驱动时每帧喂告示层 1/60 秒、每走一步补 %.0f 秒" % [sd, r.here(), chose if chose != "" else "默认", STEP_SEC])
	return r


func close() -> void:
	if game != null and is_instance_valid(game):
		game.call("queue_free")


func map() -> Object:
	return game.call("base")


func overlay() -> Object:
	return game.call("overlay")


func layer() -> Object:
	return game.get("notices")


func viewport() -> Viewport:
	return (game as Node).get_viewport()


func here() -> int:
	return run.current_node().id if run != null and run.current_node() != null else -1


func screen_name() -> String:
	return String(GameFlow.Screen.keys()[int(flow.screen)]).to_lower()


## 走 [param n] 帧（1/60 秒）：导演与告示层各走一帧（headless 里引擎不自己走帧，告示层的时间也由这里喂；工具真实等待段不经这里）
func tick(n: int = 3) -> void:
	var lay := layer()
	for i in n:
		game.call("_process", 1.0 / 60.0)
		if lay != null and is_instance_valid(lay):
			lay.call("step", 1.0 / 60.0)


## 走一步的动画时长（地图棋子 0.6–1.6 秒一步，取 1 秒）：同步驱动里每走一步告示层补走这么久
const STEP_SEC := 1.0
#endregion


#region 走
## 从这里到最近一个 [param want] 类型、没去过的点的路（不经商店 / 战斗 / 精英 / 核心 / 撤离，目标除外）；没有空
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


## 地图屏走一步（地图屏 step，同点节点的入口）；不是 [param stop_at] 的屏就用方法收回地图（途中屏，记一笔）
func go(to_id: int, stop_at: int = -1) -> Dictionary:
	if map().get("_level_pick") != null:
		map().call("close_level_pick")     # 途中升级弹的选牌：玩家得先收起（Esc 同一入口）才能走
		collapsed += 1
	var ok: bool = map().call("step", to_id)
	tick()
	var lay := layer()
	if lay != null:
		lay.call("step", STEP_SEC)
	path.append(to_id)
	var sc := screen_name()
	var settled: Array[String] = []
	if int(flow.screen) != stop_at:
		settled = settle()
	return {"to": to_id, "ok": ok, "screen": sc, "settled": settled}


## 把停着的屏收回地图（方法调用，只用在途中屏）：事件选最后一项、别的叠层收起；回地图后普通选牌不动
func settle() -> Array[String]:
	var did: Array[String] = []
	for i in 16:
		if int(flow.screen) == GameFlow.Screen.MAP:
			break
		did.append(screen_name())
		if int(flow.screen) == GameFlow.Screen.RANSOM:
			flow.refuse_ransom()
		elif run.events.pending_event() != null:
			var def := run.events.pending_event()
			flow.choose_event(maxi(0, def.options.size() - 1))
		elif not flow.hide_overlay():
			flow.resume()
		tick()
	return did


## 走到最近的商店门口再踏进去（停在店屏）
func enter_shop() -> Dictionary:
	var way := route_to(&"shop")
	if way.is_empty():
		return {"ok": false, "why": "no_shop"}
	for i in way.size() - 1:
		go(way[i])
	var last := go(way[-1], GameFlow.Screen.SHOP)
	return {"ok": int(flow.screen) == GameFlow.Screen.SHOP, "way": way, "last": last}


## 再往前走 [param n] 步（挑没去过的非商店、非战斗点；没有就停）
func wander(n: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in n:
		var to := -1
		for nb in run.map.neighbors(here()):
			var nd: MapNode = run.map.get_node(nb)
			if nd != null and not nd.is_visited() and not [&"shop", &"battle", &"elite", &"core", &"extract", &"boss"].has(nd.type):
				to = nb
				break
		if to < 0:
			break
		out.append(go(to))
	return out


## 普通升级：差多少经验补多少（构造：经验来源记 mod612），回地图该弹就弹
func level_up() -> Dictionary:
	var lv := LevelModule.of(run)
	if lv == null:
		return {"ok": false}
	var lv0 := lv.level()
	var guard := 0
	while lv.level() == lv0 and guard < 50:
		guard += 1
		lv.gain(10.0, &"mod612")
	tick()
	map().call("_maybe_level_pick")
	tick()
	return {"ok": map().get("_level_pick") != null, "level": lv.level(), "qual": lv.offer_qual}
#endregion


#region 真实输入（视口 push_input，位置按窗口坐标换算）
func _to_window(p: Vector2) -> Vector2:
	return viewport().get_final_transform() * p


func _push(ev: InputEvent) -> void:
	viewport().push_input(ev)


## 鼠标点 [param p]（画布坐标）；[param double] = 再按一下双击。返回按下前悬停的控件（输入去向）
func click(p: Vector2, label: String, double: bool = false) -> Dictionary:
	var w := _to_window(p)
	var mv := InputEventMouseMotion.new()
	mv.position = w
	mv.global_position = w
	_push(mv)
	var hov := viewport().gui_get_hovered_control()
	var before := sample("按下前 · " + label)
	for k in (2 if double else 1):
		for down in [true, false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = down
			b.double_click = down and k == 1
			b.position = w
			b.global_position = w
			if down:
				b.button_mask = MOUSE_BUTTON_MASK_LEFT
			_push(b)
	tick()
	var after := sample(label)
	after["input"] = {"kind": "double" if double else "click", "at": p, "to": str(hov.get_path()) if hov != null and hov.is_inside_tree() else "", "to_class": _class_of(hov),
		"screen_before": before["screen"], "hint_before": before["hint"], "up_before": before["hint_up"]}
	return after


func key(code: Key, label: String) -> Dictionary:
	var before := sample("按下前 · " + label)
	for down in [true, false]:
		var k := InputEventKey.new()
		k.keycode = code
		k.physical_keycode = code
		k.pressed = down
		_push(k)
	tick()
	var after := sample(label)
	after["input"] = {"kind": "key", "key": OS.get_keycode_string(code), "screen_before": before["screen"], "hint_before": before["hint"], "up_before": before["hint_up"]}
	return after


static func _class_of(c: Object) -> String:
	if c == null:
		return ""
	var s: Script = c.get_script()
	if s != null and s.resource_path != "":
		return s.resource_path.get_file().get_basename()
	return c.get_class()


## 店屏右上角 × 的中心；不在店里返回 (-1,-1)
func close_pos() -> Vector2:
	var ov := overlay()
	var b: Variant = ov.get("close_key") if ov != null else null
	return (b as Control).get_global_rect().get_center() if b is Control and (b as Control).is_inside_tree() else Vector2(-1, -1)


## 店家那块棋盘上第一件货（按 uid 小的先）占着的一格中心
func good_pos() -> Dictionary:
	var ov := overlay()
	if ov == null or not ov.has_method("merchant_view"):
		return {}
	var v: Control = ov.call("merchant_view")
	var inv: Object = v.get("inventory")
	var best: ItemInstance = null
	for it: ItemInstance in inv.call("items"):
		if best == null or it.uid < best.uid:
			best = it
	if best == null:
		return {}
	var c: Vector2i = best.cells()[0]
	var px: float = v.get("cell_px")
	var local: Vector2 = v.call("cell_origin_px", best.origin + c) + Vector2.ONE * px * 0.5
	return {"uid": best.uid, "id": String(best.def.id) if best.def != null else "", "pos": v.get_global_transform_with_canvas() * local}


## 玩家这边（店屏左边的背包棋盘）某件占着的一格中心
func own_pos(uid: int) -> Vector2:
	var ov := overlay()
	var v: Variant = ov.get("_view") if ov != null else null
	if not (v is Control):
		return Vector2(-1, -1)
	var inv: Object = (v as Control).get("inventory")
	var it: ItemInstance = inv.call("get_item", uid)
	if it == null:
		return Vector2(-1, -1)
	var c: Vector2i = it.cells()[0]
	var px: float = (v as Control).get("cell_px")
	return (v as Control).get_global_transform_with_canvas() * ((v as Control).call("cell_origin_px", it.origin + c) + Vector2.ONE * px * 0.5)


func deal_pos() -> Vector2:
	var ov := overlay()
	var b: Variant = ov.call("deal_key") if ov != null and ov.has_method("deal_key") else null
	return (b as Control).get_global_rect().get_center() if b is Control and (b as Control).is_inside_tree() else Vector2(-1, -1)


## 等级格中心（地图顶端栏）
func level_pos() -> Vector2:
	var hh: Object = map().get("_hud_host")
	var r: Rect2 = hh.call("rect_of", &"level") if hh != null else Rect2()
	return r.get_center() if r.size.x > 0.0 else Vector2(-1, -1)
#endregion


#region 记
## 这一刻：屏、叠层、告示层快照、提示那一卷、店屏标记、记号、顶端栏几块与选牌窗的矩形及与提示卷的交叠
func sample(label: String) -> Dictionary:
	var s := Mod612Notice.snap(layer())
	var hl := Mod612Notice.line_of(s, HINT)
	var ov := overlay()
	var row := {"label": label, "t": (Time.get_ticks_msec() - _t0) / 1000.0, "screen": screen_name(), "overlay": _class_of(ov),
		"lines": s["lines"], "pending": s["pending"], "top": s["top"], "layer": s["path"],
		"hint": not hl.is_empty() or Mod612Notice.has_key(s, HINT), "hint_left": float(hl.get("left", -1.0)), "hint_age": float(hl.get("age", -1.0)), "hint_rect": hl.get("rect", Rect2()),
		"hint_up": bool(ov.get("_visit_hint_up")) if ov != null and ov.get("_visit_hint_up") != null else false,
		"seen": flow.meta.coach_seen.has(SEEN), "node": here()}
	var hh: Object = map().get("_hud_host") if map() != null else null
	var boxes := {}
	if hh != null and int(flow.screen) == GameFlow.Screen.MAP:
		for id in [&"level", &"countdown", &"xp_bar", &"vitality"]:
			boxes[String(id)] = hh.call("rect_of", id)
		boxes["dial_bottom"] = Rect2(0, 0, 0, float(hh.call("overhang")))
	var lp: Variant = map().get("_level_pick_panel") if map() != null else null
	if lp is Control and (lp as Control).is_inside_tree():
		boxes["level_pick"] = (lp as Control).get_global_rect()
	row["boxes"] = boxes
	var cover := {}
	var hr: Rect2 = row["hint_rect"]
	for k in boxes:
		if k != "dial_bottom":
			cover[k] = Mod612Notice.overlap(hr, boxes[k])
	row["cover"] = cover
	row["level_pick"] = boxes.has("level_pick")
	rows.append(row)
	return row


## 告示层往前走 [param sec] 秒（测试用：直接喂 step，不等真实时间）；每 [param every] 秒记一笔，提示收了就停
func fast_forward(sec: float, every: float = 1.0, label: String = "快进") -> Dictionary:
	var lay := layer()
	var went := 0.0
	var gone_at := -1.0
	while went < sec:
		var d := minf(every, sec - went)
		lay.call("step", d)
		went += d
		var s := sample("%s %.1f 秒" % [label, went])
		if not bool(s["hint"]) and gone_at < 0.0:
			gone_at = went
			break
	return {"went": went, "gone_at": gone_at}


## 一卷提示从现在起真实时间里还挂多久（只等，不喂时间）：每 [param every] 秒记一笔，收了或到 [param budget] 秒就停
func watch_real(budget: float, every: float = 0.5, label: String = "真实等待") -> Dictionary:
	var tree := (game as Node).get_tree()
	var start := Time.get_ticks_msec()
	var next := 0.0
	var gone_at := -1.0
	var first := sample(label + " 起")
	if not bool(first["hint"]):
		return {"went": 0.0, "gone_at": 0.0, "start_left": -1.0}
	var start_left := float(first["hint_left"])
	while true:
		await tree.process_frame
		var el := (Time.get_ticks_msec() - start) / 1000.0
		if el >= next:
			next += every
			var s := sample("%s %.1f 秒" % [label, el])
			if not bool(s["hint"]):
				gone_at = el
				break
		if el >= budget:
			break
	return {"went": (Time.get_ticks_msec() - start) / 1000.0, "gone_at": gone_at, "start_left": start_left}
#endregion

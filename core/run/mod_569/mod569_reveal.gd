## MOD-569：开局第三页预览 → 地图屏入局转场 → 释放，逐帧记录。
## 游戏（导演）、开局屏、地图屏由测试 / 工具建好或经 Callable 造出来传进来；这里只按方法名驱动、读字段、连信号记数。
## 帧由这里手动推（补间 custom_step 固定 1/60 s），不等真实帧，结果可复现。只读宿主，不改转场。
class_name Mod569Reveal
extends RefCounted

## 同 ui/map/map_preview.gd 的 SOFTNESS / FRAME_CORNER（测试核对两边相等）
const SOFTNESS := 24.0
const FRAME_CORNER := 18.0
## 同 ui/map/ring_layout_base.gd 的环距 RING_STEP（测试核对）
const RING_STEP := 145.0
## 同 ui/game/map_screen.gd 的 REVEAL_SEC 与读数出现的起止（测试核对）
const REVEAL_SEC := 1.4
const HUD_FROM := 1.2
const DT := 1.0 / 60.0
const HOURGLASS := &"clockwork_hourglass"
## 地图屏上会压住地图的叠层字段
const OVERLAYS := ["_rules", "_ask", "_coach", "_level_pick", "_pause", "_confirm"]
const PATHS := {"natural": "自然结束", "skip_head": "开头跳过", "skip_tail": "末帧跳过", "key_skip": "按键跳过", "off": "关闭动画", "repeat": "重复结束"}

var root: Window = null
var game: Object = null
var flow: GameFlow = null
var map: Object = null
var view: Object = null
var spawn := -1
## 逐帧：第 f 帧 = 推完第 f 次补间之后（0 = 刚开）
var frames: Array = []
var f := 0
var node_presses := 0
var trace: Array = []


static func look(cfg: Mod569Config) -> Dictionary:
	return {"why": cfg.why()}


#region 独立复算首帧
## 只用载荷与视图的变换、尺寸、画布中心算第一帧：缩放 = 圈距 ÷ 环距；画布中心落在预览圆心；纸的洞在墨化中心，
## 半径从预览半径起，终点 = 洞到视图最远角 × 1.3 + 两倍墨边（矩形框：按短边比例放大）
static func expect_first(want: Dictionary, inv: Transform2D, view_size: Vector2, canvas_center: Vector2) -> Dictionary:
	var dflt := view_size * 0.5
	var center: Vector2 = inv * (want.get("center", dflt) as Vector2)
	var hole: Vector2 = inv * (want.get("mask_center", want.get("center", dflt)) as Vector2)
	var zoom0 := float(want.get("ring_gap", 0.0)) / RING_STEP
	var far := 0.0
	for corner: Vector2 in [Vector2.ZERO, Vector2(view_size.x, 0.0), Vector2(0.0, view_size.y), view_size]:
		far = maxf(far, hole.distance_to(corner))
	var r0 := maxf(0.0, float(want.get("radius", 0.0)))
	var reach := far * 1.3 + SOFTNESS * 2.0
	var half: Vector2 = want.get("rect_half", Vector2.ZERO)
	var rect := half.x > 0.0 and half.y > 0.0 and r0 > 0.0
	return {"zoom0": zoom0, "pan0": center - canvas_center * zoom0, "center": center, "hole": hole, "r0": r0,
		"r1": r0 * reach / minf(half.x, half.y) if rect else reach, "rect": rect, "half": half, "far": far,
		"split": center.distance_to(hole)}


## 首帧对照：复算 vs 地图屏记下的起点、视图此刻的缩放 / 平移、纸的着色器参数；另按几何意义核：
## 第一环在屏上的半径 = 圈距、画布中心在屏上 = 预览圆心、出生点在屏上 = 纸上它的印记
func check_first(mine: Dictionary, want: Dictionary) -> Array:
	var bad: Array = []
	var rev: Dictionary = map.get("_reveal")
	if rev.is_empty():
		return ["没在转场"]
	for k in ["zoom0", "r0", "r1"]:
		if absf(float(rev[k]) - float(mine[k])) > 0.001 * maxf(1.0, absf(float(mine[k]))):
			bad.append("%s 宿主 %.4f / 复算 %.4f" % [k, float(rev[k]), float(mine[k])])
	for k in ["pan0", "center", "hole"]:
		if (rev[k] as Vector2).distance_to(mine[k]) > 0.01:
			bad.append("%s 宿主 %s / 复算 %s" % [k, rev[k], mine[k]])
	if absf(float(view.get("zoom")) - float(mine["zoom0"])) > 0.0001:
		bad.append("视图缩放 %.4f" % float(view.get("zoom")))
	if (view.get("pan") as Vector2).distance_to(mine["pan0"]) > 0.01:
		bad.append("视图平移 %s" % view.get("pan"))
	var cc: Vector2 = (view.call("canvas_rect") as Rect2).get_center()
	if (view.call("to_screen", cc) as Vector2).distance_to(mine["center"]) > 0.5:
		bad.append("画布中心不在预览圆心")
	if absf(RING_STEP * float(view.get("zoom")) - float(want.get("ring_gap", 0.0))) > 0.01:
		bad.append("第一环屏上半径 != 圈距")
	if want.has("spawn_at") and spawn >= 0:
		var inv: Transform2D = (view.call("get_global_transform") as Transform2D).affine_inverse()
		var at: Vector2 = inv * (want["spawn_at"] as Vector2)
		var pos: Dictionary = view.call("positions")
		if (view.call("to_screen", pos[spawn]) as Vector2).distance_to(at) > 1.0:
			bad.append("出生点不在纸上印记处")
	var paper: Object = map.call("reveal_paper")
	if paper == null:
		bad.append("没有纸")
	else:
		var m := paper.get("material") as ShaderMaterial
		if absf(float(m.get_shader_parameter(&"radius")) - float(mine["r0"])) > 0.01:
			bad.append("纸半径 %.3f" % float(m.get_shader_parameter(&"radius")))
		if (m.get_shader_parameter(&"center") as Vector2).distance_to(mine["hole"]) > 0.01:
			bad.append("纸的洞不在墨化中心")
		var rh: Variant = m.get_shader_parameter(&"rect_half")
		var has_rect := rh is Vector2 and (rh as Vector2).x > 0.0
		if has_rect != bool(mine["rect"]):
			bad.append("矩形洞 宿主 %s / 复算 %s" % [has_rect, mine["rect"]])
	return bad
#endregion


#region 逐帧
func attach(p_root: Window, p_game: Object, p_map: Object, p_spawn: int) -> void:
	root = p_root
	game = p_game
	flow = p_game.get("flow")
	map = p_map
	view = p_map.get("_view")
	spawn = p_spawn
	(view.get("node_pressed") as Signal).connect(_on_node_pressed)


func detach() -> void:
	if view != null and is_instance_valid(view):
		var s: Signal = view.get("node_pressed")
		if s.is_connected(_on_node_pressed):
			s.disconnect(_on_node_pressed)


func _on_node_pressed(id: int, _button: int, _shift: bool) -> void:
	node_presses += 1
	trace.append({"f": f, "kind": "node_pressed", "id": id})


func overlays() -> Array:
	var out: Array = []
	for k: String in OVERLAYS:
		if map.get(k) != null:
			out.append(k.trim_prefix("_"))
	return out


func sample() -> Dictionary:
	var paper: Object = map.call("reveal_paper")
	var pr := -1.0
	if paper != null and is_instance_valid(paper):
		pr = float((paper.get("material") as ShaderMaterial).get_shader_parameter(&"radius"))
	var hud := 1.0
	for c in map.get("_floating"):
		if is_instance_valid(c):
			hud = minf(hud, (c as Control).modulate.a)
	var tw: Variant = map.get("_reveal_tween")
	return {"f": f, "revealing": bool(map.call("revealing")), "tween": tw != null and (tw as Tween).is_valid(),
		"zoom": float(view.get("zoom")), "pan": view.get("pan"), "front": float(view.get("node_front")), "deco": float(view.get("deco_alpha")),
		"paper": pr, "hud": hud, "over": overlays(), "after": int(map.get("after_n")) if map.get("after_n") != null else -1,
		"at": int(view.get("current_id")), "size": view.get("size")}


func step(n: int = 1) -> void:
	for i in n:
		var tw: Variant = map.get("_reveal_tween")
		if tw != null and (tw as Tween).is_valid():
			(tw as Tween).custom_step(DT)
		f += 1
		if not bool(map.call("revealing")):
			purge()
		frames.append(sample())


## 手动推帧不走帧末的删除：已 queue_free 的叠层先从树上摘下（真实帧末就没了），免得还挡着点击
func purge() -> void:
	for n in (map as Node).find_children("*", "", true, false):
		if n.is_queued_for_deletion() and n.get_parent() != null:
			n.get_parent().remove_child(n)


## 释放后把压着的叠层收掉：规则卡按「知道了」（close_rules），开局选牌按测试夹具的做法；返回收掉了哪些
func clear_overlays(run: RunState) -> Array:
	var done: Array = []
	for i in 4:
		var over := overlays()
		if over.is_empty():
			break
		if over.has("rules"):
			map.call("close_rules")
			done.append("rules")
		elif over.has("level_pick"):
			dismiss_opening(map, run)
			done.append("level_pick")
		else:
			break
		purge()
	return done


## 往视口推一次按下（鼠标在 [param at]（视图本地）/ 键 [param key]）再推松开，记前后
func press(at: Vector2, key: Key = KEY_NONE) -> Dictionary:
	var before := sample()
	var np := node_presses
	var where: Vector2 = (view.call("get_global_transform") as Transform2D) * at
	var down: InputEvent
	var up: InputEvent
	if key != KEY_NONE:
		var k1 := InputEventKey.new()
		k1.keycode = key
		k1.physical_keycode = key
		k1.pressed = true
		var k2 := k1.duplicate() as InputEventKey
		k2.pressed = false
		down = k1
		up = k2
	else:
		var m0 := InputEventMouseMotion.new()
		m0.position = where
		m0.global_position = where
		root.push_input(m0)
		var m1 := InputEventMouseButton.new()
		m1.button_index = MOUSE_BUTTON_LEFT
		m1.position = where
		m1.global_position = where
		m1.pressed = true
		var m2 := m1.duplicate() as InputEventMouseButton
		m2.pressed = false
		down = m1
		up = m2
	root.push_input(down)
	var mid := sample()
	root.push_input(up)
	var after := sample()
	var hov: Control = root.gui_get_hovered_control()
	var row := {"f": f, "key": key != KEY_NONE, "revealing_before": before["revealing"], "revealing_after_down": mid["revealing"],
		"through": node_presses - np, "receiver": receiver_name(hov), "after_n": after["after"], "over": after["over"],
		"bag": map.get("_bag") != null}
	trace.append({"f": f, "kind": "press"}.merged(row))
	return row


func receiver_name(c: Control) -> String:
	if c == null:
		return "（无）"
	if c == view:
		return "地图视图"
	if c == map:
		return "地图屏"
	return String(c.name)


## 出生点相邻、在安全区里、离屏幕中心最近的一个点（视图本地坐标）；没有返回 {}
func neighbor_target() -> Dictionary:
	var g: MapGraph = view.get("graph")
	var pos: Dictionary = view.call("positions")
	var sr: Rect2 = view.call("safe_rect")
	var best := {}
	for nid in g.neighbors(spawn):
		var at: Vector2 = view.call("to_screen", pos[nid])
		if not sr.grow(-24.0).has_point(at):
			continue
		var d := at.distance_to(sr.get_center())
		if best.is_empty() or d < float(best["d"]):
			best = {"id": nid, "at": at, "d": d}
	return best
#endregion


#region 一个情形
## [param sc]：{name, map: "ring"/"lattice", path: PATHS 键, zoom_in: 中心分离（第三页先微放大到出生点）, wait: 视图先没尺寸}；
## [param make_game]：(prefix) → 导演；[param make_probe]：(导演, 载荷, wait) → 记 _after_open 次数的地图屏（同一脚本的子类，换下导演造的那块）；
## [param set_size]：(地图屏) → 让等尺寸的视图拿到尺寸
static func run_scene(sc: Dictionary, p_root: Window, make_game: Callable, make_probe: Callable, set_size: Callable) -> Dictionary:
	var path := String(sc.get("path", "natural"))
	var out_seed := 7
	var g: Object = make_game.call("m569_" + String(sc["name"]))
	var fl: GameFlow = g.get("flow")
	fl.settings.ui_fades = path != "off"
	var setup: Object = g.call("base")
	setup.call("show_page", 2)
	if String(sc.get("map", "ring")) == "lattice":
		var chs: Array = setup.get("_chapters")
		for i in chs.size():
			if (chs[i] as ChapterDef).id == HOURGLASS:
				setup.call("choose_chapter", i)
				setup.call("choose_scale", &"medium")
	setup.call("set_run_seed", int(sc.get("seed", 7)))
	out_seed = int(sc.get("seed", 7))
	var pv: Control = setup.call("preview")
	pv.size = Vector2(640, 600)
	pv.call("finish")
	var ids: Array = pv.call("entry_ids")
	var out := {"name": sc["name"], "map": sc.get("map", "ring"), "path": PATHS.get(path, path), "zoom_in": bool(sc.get("zoom_in", false)),
		"wait": bool(sc.get("wait", false)), "rendered": DisplayServer.get_name() != "headless", "seed": out_seed}
	if ids.is_empty():
		out["error"] = "预览没有入口"
		g.call("queue_free")
		return out
	var sp := int(ids[-1])
	setup.call("pick_spawn", sp)
	pv.call("finish")
	if setup.has_method("close_hint"):
		setup.call("close_hint")
	if bool(sc.get("zoom_in", false)):
		pv.call("zoom_to", sp, false)
	var want: Dictionary = setup.call("reveal_payload")
	out["payload"] = want.duplicate()
	var went: bool = setup.call("depart")
	if went and fl.screen == GameFlow.Screen.EVENT and bool(fl.last_payload.get("briefing", false)):
		fl.close_briefing()
	out["went"] = went and fl.run != null
	if not bool(out["went"]):
		g.call("queue_free")
		return out
	var m0: Object = g.call("base")
	out["host_revealing"] = bool(m0.call("revealing"))
	out["host_over0"] = []
	for k: String in OVERLAYS:
		if m0.get(k) != null:
			(out["host_over0"] as Array).append(k.trim_prefix("_"))
	var host_rev: Dictionary = (m0.get("_reveal") as Dictionary).duplicate()
	var hv: Object = m0.get("_view")
	out["host_view"] = {"zoom": float(hv.get("zoom")), "pan": hv.get("pan"), "safe": hv.call("safe_rect")}
	var p: Object = make_probe.call(g, want, bool(sc.get("wait", false)))
	var d := Mod569Reveal.new()
	d.attach(p_root, g, p, fl.run.map.entry_ids[0] if not fl.run.map.entry_ids.is_empty() else sp)
	out["spawn_kept"] = d.spawn == sp
	d.frames.append(d.sample())
	if bool(sc.get("wait", false)):
		# 视图还没尺寸：等几帧（补间还没建），再给尺寸
		out["wait_rows"] = []
		for i in 3:
			d.f += 1
			var s := d.sample()
			d.frames.append(s)
			(out["wait_rows"] as Array).append(s)
		out["wait_press"] = d.press(Vector2(10, 10))
		set_size.call(p)
		d.frames.append(d.sample())
	var rev: Dictionary = p.get("_reveal")
	var target: Dictionary = p.call("reveal_target") if not rev.is_empty() else {}
	out["revealing0"] = not rev.is_empty()
	out["host_same"] = host_rev.is_empty() == rev.is_empty() and (rev.is_empty() or (absf(float(host_rev["zoom0"]) - float(rev["zoom0"])) < 0.0001 and (host_rev["pan0"] as Vector2).distance_to(rev["pan0"]) < 0.01 and absf(float(host_rev["r1"]) - float(rev["r1"])) < 0.01))
	if not rev.is_empty():
		var vt: Transform2D = d.view.call("get_global_transform")
		var mine := expect_first(want, vt.affine_inverse(), d.view.get("size"), (d.view.call("canvas_rect") as Rect2).get_center())
		out["mine"] = mine
		out["first_bad"] = d.check_first(mine, want)
		out["first"] = d.frames[-1]
	var nb := {}
	match path:
		"natural", "repeat":
			while bool(p.call("revealing")) and d.f < 400:
				d.step()
		"skip_head":
			nb = d.neighbor_target()
			out["skip"] = d.press(nb["at"] if not nb.is_empty() else Vector2(200, 200))
		"key_skip":
			out["skip"] = d.press(Vector2.ZERO, KEY_B)
		"skip_tail":
			var last := int(ceil(REVEAL_SEC / DT)) - 1
			while bool(p.call("revealing")) and d.f < last:
				d.step()
			nb = d.neighbor_target()
			out["skip_at"] = d.f
			out["skip"] = d.press(nb["at"] if not nb.is_empty() else Vector2(200, 200))
	var rel := -1
	for row: Dictionary in d.frames:
		if not bool(row["revealing"]) and int(row["after"]) >= 1:
			rel = int(row["f"])
			break
	if rel < 0 and int(d.sample()["after"]) >= 1:
		rel = d.f
	out["release_f"] = rel
	out["after_n"] = int(d.sample()["after"])
	if path == "repeat":
		p.call("finish_reveal")
		out["repeat_press"] = d.press(Vector2(10, 10))
		out["after_n_repeat"] = int(d.sample()["after"])
	d.purge()
	d.step(2)     # 释放后再推两帧：补间不再动、视角不再变
	var end := d.sample()
	out["end"] = end
	out["still"] = d.frames.size() < 3 or ((d.frames[-1]["pan"] as Vector2).distance_to(d.frames[-3]["pan"]) < 0.001 and is_equal_approx(float(d.frames[-1]["zoom"]), float(d.frames[-3]["zoom"])))
	if not target.is_empty():
		out["target_ok"] = absf(float(end["zoom"]) - float(target["zoom"])) < 0.0001 and (end["pan"] as Vector2).distance_to(target["pan"]) < 0.5
	var fp: Vector2 = d.view.call("focus_pan", d.spawn)
	out["focus_ok"] = (end["pan"] as Vector2).distance_to(fp) < 0.5
	out["focus_gap"] = (end["pan"] as Vector2).distance_to(fp)
	out["focus_pan"] = fp
	var tgt: Dictionary = p.call("reveal_target")
	out["end_is_open_view"] = absf(float(end["zoom"]) - float(tgt["zoom"])) < 0.0001 and (end["pan"] as Vector2).distance_to(tgt["pan"]) < 0.5
	out["open_view"] = tgt
	out["end_safe"] = d.view.call("safe_rect")
	var pos: Dictionary = d.view.call("positions")
	out["spawn_on_screen"] = (d.view.call("safe_rect") as Rect2).has_point(d.view.call("to_screen", pos[d.spawn]))
	out["at_spawn"] = int(end["at"]) == d.spawn
	out["drawn"] = is_inf(float(end["front"])) and is_equal_approx(float(end["deco"]), 1.0) and is_equal_approx(float(end["hud"]), 1.0) and float(end["paper"]) < 0.0
	# 释放后首个可操作帧：先在释放后这一帧点相邻点（叠层压着就进不了视图），再收掉开局选牌（同测试夹具 skip_opening_pick），下一帧再点
	nb = d.neighbor_target()
	out["over_at_release"] = end["over"]
	out["no_neighbor"] = nb.is_empty()
	if not nb.is_empty():
		out["click_at_release"] = d.press(nb["at"])
		out["cleared"] = d.clear_overlays(fl.run)
		if not (out["cleared"] as Array).is_empty():
			d.step()
		out["over_cleared"] = (d.sample()["over"] as Array).is_empty()
		var before_at := fl.run.travel.current_id if fl.run != null else -1
		var click := d.press(nb["at"])
		out["operable"] = click
		out["operable_f"] = d.f if int(click["through"]) > 0 else -1
		out["moved"] = fl.run != null and fl.run.travel.current_id != before_at
	out["frames"] = d.frames
	out["trace"] = d.trace
	d.detach()
	g.call("queue_free")
	return out


## 收掉开局那一次质变选牌（测试夹具 flow_support.skip_opening_pick 的同一做法）
static func dismiss_opening(m: Object, run: RunState) -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	var lp: Variant = m.get("_level_pick")
	if lp != null:
		m.call("_drop_level_pick")
		if is_instance_valid(lp) and (lp as Node).get_parent() != null:
			(lp as Node).get_parent().remove_child(lp)     # queue_free 要到帧末才走：先摘下，免得还挡着点击


static func scenes() -> Array:
	return [
		{"name": "ring_natural", "map": "ring", "path": "natural"},
		{"name": "ring_skip_head", "map": "ring", "path": "skip_head"},
		{"name": "ring_skip_tail", "map": "ring", "path": "skip_tail"},
		{"name": "ring_key_skip", "map": "ring", "path": "key_skip"},
		{"name": "ring_off", "map": "ring", "path": "off"},
		{"name": "ring_repeat", "map": "ring", "path": "repeat"},
		{"name": "ring_split", "map": "ring", "path": "natural", "zoom_in": true},
		{"name": "ring_wait", "map": "ring", "path": "natural", "wait": true},
		{"name": "lattice_natural", "map": "lattice", "path": "natural"},
		{"name": "lattice_skip_head", "map": "lattice", "path": "skip_head"},
		{"name": "lattice_skip_tail", "map": "lattice", "path": "skip_tail"},
		{"name": "lattice_off", "map": "lattice", "path": "off"},
		{"name": "lattice_split", "map": "lattice", "path": "skip_tail", "zoom_in": true},
		{"name": "lattice_wait", "map": "lattice", "path": "natural", "wait": true},
	]
#endregion


#region 汇总
## 一个情形的判定：首帧复算一致、启动回调恰好一次、释放后视角落到终点、站在出生点、画全、跳过的按下不穿透、释放后能点
static func verdict(r: Dictionary) -> Dictionary:
	var bad: Array = []
	if not bool(r.get("went", false)):
		return {"ok": false, "bad": ["没出发"]}
	var off := String(r["path"]) == PATHS["off"]
	if off:
		if bool(r.get("revealing0", true)):
			bad.append("关了动画还在转场")
	else:
		if not bool(r.get("revealing0", false)):
			bad.append("没进转场")
		if not (r.get("first_bad", []) as Array).is_empty():
			bad.append("首帧：" + ", ".join(r["first_bad"]))
		if not bool(r.get("host_same", false)):
			bad.append("导演造的地图屏首帧与记数屏不同")
		if not bool(r.get("target_ok", false)):
			bad.append("释放后视角不在终点")
	if int(r.get("after_n", 0)) != 1:
		bad.append("_after_open %d 次" % int(r.get("after_n", 0)))
	if r.has("after_n_repeat") and int(r["after_n_repeat"]) != 1:
		bad.append("重复结束后 _after_open %d 次" % int(r["after_n_repeat"]))
	if not bool(r.get("at_spawn", false)) or not bool(r.get("spawn_on_screen", false)):
		bad.append("出生点")
	if not off and not bool(r.get("focus_ok", false)):
		bad.append("视角没对准出生点")
	if not bool(r.get("drawn", false)):
		bad.append("没画全")
	if r.has("skip"):
		var s: Dictionary = r["skip"]
		if bool(s["revealing_after_down"]) or int(s["through"]) > 0:
			bad.append("跳过：按下后仍在转场或穿透 %d" % int(s["through"]))
	if r.has("repeat_press") and int((r["repeat_press"] as Dictionary)["through"]) > 1:
		bad.append("重复结束后点空处")
	var notes: Array = []
	if not r.has("operable") and off and bool(r.get("no_neighbor", false)):
		notes.append("安全区里看不到相邻点（关闭动画的视角偏 %.0f px）" % float(r.get("focus_gap", 0.0)))
	elif not r.has("operable") or int((r["operable"] as Dictionary)["through"]) != 1:
		bad.append("释放后点相邻点没进视图")
	return {"ok": bad.is_empty(), "bad": bad, "notes": notes}


static func summary(rows: Array) -> Dictionary:
	var ok := 0
	var bad: Array = []
	for r: Dictionary in rows:
		var v := verdict(r)
		if bool(v["ok"]):
			ok += 1
		else:
			bad.append("%s：%s" % [r["name"], "；".join(v["bad"])])
	return {"n": rows.size(), "ok": ok, "bad": bad}


## 可见性只按数值核：没渲染（无头）不报视觉通过
static func visual_note(rendered: bool) -> String:
	return "已渲染，可截图核对" if rendered else "未渲染（无头运行），只做数值核对，不报视觉通过"
#endregion

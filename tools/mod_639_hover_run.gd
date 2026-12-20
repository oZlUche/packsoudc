## MOD-639 真实地图屏驱动（测试与工具共用）：自由模式、进阶九、种子 7、出生点 1，关猎手。
## 隔壁一个点的侵蚀档拨到「走进去深度 2」（进阶九侵蚀道具那一档），下一次推进挪远；背包只留一件合格道具（或一件都不留、放地上）。
## 真实鼠标（root.push_input）：悬停那个点 → 按 B 开背包 → 在背包里双击放地上 / 双击地上进包 / 拖到别的空格 / 拖起来右键取消 → 再按 B 收包 →
## 鼠标不动看几帧、同一个点上挪 3 px、移出再移回；每一帧记遮罩、悬停点、路线、浮窗文字、原提示与按现在背包重算的副本。
## 人工调整一项一项记在 adjust 里（【直接置位】）；悬停、开收包、背包里的变化、点击走路都走真实输入。
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const CHAPTER := &"free_mode"
const DIFFICULTY := &"ascension_9"
const SEED := 7
const ENTRY := 1

var root: Window = null
var game: Object = null
var flow: GameFlow = null
var run: RunState = null
var target := -1
var adjust: Array[String] = []
var notes: Array[String] = []
var item_uid := -1
var _fades_before := true
var _size_before := Vector2i.ZERO
## 截图目录（空 = 不截）；只在有显示服务时有画面
var shot_dir := ""
var shot_tag := ""


static func make_game(r: Window, prefix: String) -> Object:
	r.size = Vector2i(1600, 900)
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var g = load(GAME).instantiate()
	g.save_path = p["run"]
	g.meta_path = p["meta"]
	g.settings_path = p["settings"]
	r.add_child(g)
	Support.pass_tutorials(g.flow)
	var dir := DirAccess.open(CoachOverlay.DIR)
	if dir != null:
		for f in dir.get_files():
			if f.ends_with(".json") and not g.flow.meta.coach_seen.has(f.get_basename()):
				g.flow.meta.coach_seen.append(f.get_basename())
	return g


## [param lang] zh / en；[param with_item] 真 = 背包里一件合格道具，假 = 那件放在地上、背包里一件都没有
static func open(r: Window, prefix: String, lang: String, with_item: bool) -> Object:
	var d = new()
	d.root = r
	d._size_before = r.size
	d.game = make_game(r, prefix)
	d.flow = d.game.get("flow")
	if d.flow.settings != null:
		d.flow.settings.language = lang
		d.flow.settings.ui_fades = false
	UiText.lang = lang
	var gs: Object = d.game.get_script()
	d._fades_before = bool(gs.get("fades_allowed"))
	gs.set("fades_allowed", false)
	for gch in d.flow.chapters:
		if gch.grants_unlock != &"":
			d.flow.meta.grant_unlock(gch.grants_unlock)
	for i in range(1, 10):
		d.flow.meta.grant_unlock(StringName("ascension_%d" % i))
	d.flow.next_run_seed = SEED
	d.flow.new_run()
	var setup: Object = d.game.call("base")
	var chs: Array = setup.get("_chapters")
	for gi in chs.size():
		if (chs[gi] as ChapterDef).id == CHAPTER:
			setup.call("choose_chapter", gi)
	var avail: Array = d.flow.available_difficulties()
	for i in avail.size():
		if avail[i].id == DIFFICULTY:
			setup.call("choose_difficulty", i)
	var went: bool = setup.call("depart")
	if went and d.flow.screen == GameFlow.Screen.EVENT and bool(d.flow.last_payload.get("briefing", false)):
		d.flow.close_briefing()
	d.run = d.flow.run
	if d.run == null:
		d.notes.append("没开出局")
		return d
	var ms: Object = d.map()
	if d.run.phase == RunState.Phase.PICK_SPAWN:
		ms.call("pick_spawn", ENTRY)
	var lv := LevelModule.of(d.run)
	if lv != null:
		lv.qual_done = maxi(lv.qual_done, lv.rules().qual_slots_at(1) - (1 if lv.opening_skipped() else 0))
		lv.offer_ids.clear()
		lv.offer_qual = false
	if ms.get("_level_pick") != null:
		ms.call("_drop_level_pick")
	for n in (ms as Node).find_children("LevelPick", "", true, false):
		if n.is_queued_for_deletion() and n.get_parent() != null:
			n.get_parent().remove_child(n)     # 已排队释放的选牌窗：同一帧里先摘出树，别挡鼠标（测试不等帧）
	d.run.set_module_enabled(&"hunters", false)
	d.run.vitality.maximum = maxi(d.run.vitality.maximum, 9999)
	d.run.vitality.current = 9999
	d.adjust.append("【直接置位】自由模式、进阶九、种子 %d、出生点 %d；关猎手；体力抬到 9999" % [SEED, ENTRY])
	d._lay_erosion()
	d._lay_bag(with_item)
	return d


func close() -> void:
	if _size_before != Vector2i.ZERO:
		root.size = _size_before     # 别把窗口尺寸留给后面的套件
	if game != null and is_instance_valid(game):
		game.get_script().set("fades_allowed", _fades_before)
		game.call("queue_free")
	UiText.lang = "zh"


func map() -> Object:
	return game.call("base")


func view() -> Control:
	return map().get("_view")


## 隔壁里挑一个能拨到深度 2 的点：侵蚀档 = 它的侵蚀带 + 2，下一次推进挪远
func _lay_erosion() -> void:
	var f := run.travel.erosion
	if f == null or f.mechanic == null:
		notes.append("这一局没有侵蚀")
		return
	var moves: Array = run.travel.available_moves()
	moves.sort()
	for id in moves:
		var b := run.map.get_node(int(id)).erosion_band
		if b + 2 <= f.max_band:
			target = int(id)
			f.eroded_bands = b + 2
			break
	f.next_at_action = run.module_actions(&"erosion", run.travel.clock.total) + 100000
	adjust.append("【直接置位】目标点 %d（侵蚀带 %d）；侵蚀档拨到 %d（走进去深度 2）；下一次推进挪远" % [target, run.map.get_node(target).erosion_band if target >= 0 else -1, f.eroded_bands])


## 背包里原有的合格道具全部拿掉；放一件合格道具（按 id 排第一件）进背包或地上
func _lay_bag(with_item: bool) -> void:
	var gone := 0
	for inst in Mod639HoverCheck.candidates(run):
		run.board.remove(inst.uid)
		gone += 1
	var ids: Array = flow.items.all_ids()
	ids.sort()
	for id in ids:
		var def := flow.items.get_def(id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		if with_item:
			var placed := false
			for y in 12:
				for x in 12:
					if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
						placed = run.board.place(inst, Vector2i(x, y), 0)
			if not placed:
				continue
		else:
			run.storage.insert(inst)
		item_uid = inst.uid
		adjust.append("【直接置位】背包原有合格道具拿掉 %d 件；放一件合格道具 %s（uid %d）到%s" % [gone, String(def.id), inst.uid, "背包" if with_item else "地上"])
		return
	notes.append("找不到合格道具")


#region 真实输入
func _push(ev: InputEvent) -> void:
	root.push_input(ev)


func _screen(global: Vector2) -> Vector2:
	return root.get_final_transform() * global


func move_to(global: Vector2) -> void:
	# 拖拽层按系统鼠标位置放手：要有显示服务（xvfb）。窗口与画面比例按读回的位置校一次
	root.warp_mouse(global)
	var got := view().get_global_mouse_position()
	if got.x > 0.0 and got.y > 0.0 and got.distance_to(global) > 0.5:
		root.warp_mouse(global * global / got)
	var mm := InputEventMouseMotion.new()
	mm.position = _screen(global)
	mm.global_position = mm.position
	_push(mm)


func click(global: Vector2, button: MouseButton = MOUSE_BUTTON_LEFT, double: bool = false) -> void:
	for pressed in [true, false]:
		var mb := InputEventMouseButton.new()
		mb.position = _screen(global)
		mb.global_position = mb.position
		mb.button_index = button
		mb.pressed = pressed
		mb.double_click = double and pressed
		_push(mb)


func press(global: Vector2, pressed: bool, button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var mb := InputEventMouseButton.new()
	mb.position = _screen(global)
	mb.global_position = mb.position
	mb.button_index = button
	mb.pressed = pressed
	_push(mb)


func key_b() -> void:
	for pressed in [true, false]:
		var k := InputEventKey.new()
		k.keycode = KEY_B
		k.physical_keycode = KEY_B
		k.pressed = pressed
		_push(k)


## 地图上点 [param id] 的全局坐标
func node_global(id: int) -> Vector2:
	var v := view()
	var pos: Dictionary = v.call("positions")
	return v.get_global_transform() * (v.call("to_screen", pos[id]) as Vector2)


## 离所有点都远的一处空地（地图内）
func empty_global() -> Vector2:
	var v := view()
	var r := v.get_global_rect()
	var pos: Dictionary = v.call("positions")
	var best := r.get_center()
	var best_d := -1.0
	for gx in range(1, 10):
		for gy in range(1, 6):
			var p := r.position + r.size * Vector2(gx / 10.0, gy / 6.0)
			var near := INF
			for id in pos:
				near = minf(near, (v.get_global_transform() * (v.call("to_screen", pos[id]) as Vector2)).distance_to(p))
			if near > best_d:
				best_d = near
				best = p
	return best


func panel() -> Object:
	return map().call("bag_panel")


func board_item_global(uid: int) -> Vector2:
	var bv: Control = panel().get("board_view")
	return bv.get_global_transform() * (bv.call("item_rect", uid) as Rect2).get_center()


func ground_item_global(uid: int) -> Vector2:
	var g: Control = panel().get("ground")
	if g == null:
		return Vector2(-1, -1)
	return g.get_global_transform() * (g.call("item_rect", uid) as Rect2).get_center()


## 棋盘上一块能放下这件的空格（不是原位）中心
func board_free_global(uid: int) -> Vector2:
	var bv: Control = panel().get("board_view")
	var inst := run.board.get_item(uid)
	var at := inst.origin
	var cell: float = float(bv.get("cell_px"))
	for y in range(run.board.size.y - 1, -1, -1):
		for x in range(run.board.size.x - 1, -1, -1):
			var o := Vector2i(x, y)
			if o != at and run.board.can_place_def(inst.def, o, inst.rotation, inst.uid):
				var here: Rect2 = bv.call("item_rect", uid)
				return bv.get_global_transform() * (here.get_center() + Vector2(o - at) * cell)
	return Vector2(-1, -1)
#endregion


#region 一帧的样子
func look() -> Dictionary:
	var ms := map()
	var v := view()
	var path: Array[int] = []
	if target >= 0:
		path = ms.call("preview_path", target)
	var c := Mod639HoverCheck.copy(run, path)
	var tip: String = ms.call("tooltip_text")
	var item_word := UiText.t("erosion.entry_warning").trim_suffix("。").trim_suffix(".")
	var loss_word := UiText.t("preview.item_loss")
	return {
		"bag": bool(ms.call("bag_open")),
		"hover": int(v.get("_hover_id")),
		"trail": str(v.get("hover_trail")),
		"tip_on": tip != "",
		"tip_item": tip.contains(item_word),
		"tip_loss": tip.contains(loss_word),
		"raw_item": int(c["raw"].get(ActionPreview.ITEM_LAYER, 0)),
		"bag_item": int(c["bag"].get(ActionPreview.ITEM_LAYER, 0)),
		"bag_loss": int(c["bag"].get(ActionPreview.ITEM_LOSS, 0)),
		"eligible": int(c["fact"]["eligible"]),
		"same": bool(c["same"]),
		"diff": ", ".join(Mod639HoverCheck.diff(c)),
		"tip": tip,
	}
#endregion


#region 场景
const KINDS := ["empty", "fill", "shift", "cancel", "still"]
const ABOUT := {
	"empty": "有件变无件：背包里唯一一件合格道具双击放到地上",
	"fill": "无件变有件：地上那件合格道具双击进背包",
	"shift": "只调位置：那件拖到棋盘另一块空格",
	"cancel": "取消拖动：拿起那件、挪开、右键取消",
	"still": "开包不碰：B 开包、什么都不动、B 收包，鼠标一直停在点上",
}


func shot(name: String) -> void:
	if shot_dir == "" or DisplayServer.get_name() == "headless":
		return
	var img := root.get_texture().get_image()     # 上一帧画好的画面，不多等一帧
	if img == null:
		return
	img.resize(int(img.get_width() * 0.5), int(img.get_height() * 0.5))
	img.save_jpg("%s/%s_%s.jpg" % [shot_dir, shot_tag, name], 0.85)


func frames(n: int) -> void:
	for i in n:
		await root.get_tree().process_frame


## 一个场景：悬停 → 开包 → 包里变化 → 收包 → 静止 → 同点挪 3 px → 移出 → 移回 → 点击走过去
static func scenario(r: Window, kind: String, lang: String, hover: bool = true, shots: String = "") -> Dictionary:
	var d = open(r, "mod639_%s_%s_%s" % [kind, lang, "h" if hover else "n"], lang, kind != "fill")
	d.shot_dir = shots
	d.shot_tag = "%s_%s" % [kind, lang]
	var res := {"kind": kind, "lang": lang, "rows": [], "adjust": [], "notes": [], "walk": {}}
	await d.frames(3)
	if d.target < 0 or d.item_uid < 0:
		res["notes"] = d.notes
		d.close()
		return res
	var at: Vector2 = d.node_global(d.target)
	var fp0 := Mod639HoverCheck.fingerprint(d.run)
	if hover:
		d.move_to(at)
		await d.frames(2)
		res["rows"].append(["悬停", d.look()])
		d.shot("1_hover")
		res["fp_hover_same"] = Mod639HoverCheck.fingerprint(d.run) == fp0
		d.key_b()
		await d.frames(3)
		res["rows"].append(["开包", d.look()])
		await d._bag_op(kind, res)
		await d.frames(4)
		res["rows"].append(["包里变化后", d.look()])
		d.shot("2_bag_changed")
		var fp1 := Mod639HoverCheck.fingerprint(d.run)
		d.key_b()
		await d.frames(1)
		res["rows"].append(["收包后 1 帧（鼠标不动）", d.look()])
		d.shot("3_closed_still")
		await d.frames(10)
		res["rows"].append(["鼠标不动 10 帧", d.look()])
		d.move_to(at + Vector2(3, 0))
		await d.frames(2)
		res["rows"].append(["同一点上挪 3 px", d.look()])
		d.move_to(d.empty_global())
		await d.frames(2)
		res["rows"].append(["移出", d.look()])
		d.move_to(at)
		await d.frames(2)
		res["rows"].append(["移回", d.look()])
		d.shot("4_back_in")
		res["fp_look_same"] = Mod639HoverCheck.fingerprint(d.run) == fp1
	else:
		d._direct_op(kind, res)
	res["fp_same_before_walk"] = Mod639HoverCheck.fingerprint(d.run)
	res["fp0"] = fp0
	res["walk"] = await d._walk(at, hover)
	res["adjust"] = d.adjust
	res["notes"] = d.notes
	d.close()
	return res


func _bag_op(kind: String, res: Dictionary) -> void:
	match kind:
		"still":
			pass
		"empty":
			var p := board_item_global(item_uid)
			move_to(p)
			click(p, MOUSE_BUTTON_LEFT, false)
			click(p, MOUSE_BUTTON_LEFT, true)
		"fill":
			await frames(90)     # 地上那件落地
			var p := ground_item_global(item_uid)
			if p.x < 0:
				notes.append("背包里没接上地面层：改【直接置位】放进背包")
				_direct_op(kind, res)
				return
			move_to(p)
			click(p, MOUSE_BUTTON_LEFT, false)
			click(p, MOUSE_BUTTON_LEFT, true)
		"shift", "cancel":
			var p := board_item_global(item_uid)
			var to := board_free_global(item_uid)
			if to.x < 0:
				notes.append("棋盘上没有别的空格")
				return
			move_to(p)
			await frames(1)
			press(p, true)
			await frames(1)
			move_to(p.lerp(to, 0.5))
			await frames(1)
			move_to(to)
			await frames(1)
			if kind == "cancel":
				press(to, true, MOUSE_BUTTON_RIGHT)
				press(to, false, MOUSE_BUTTON_RIGHT)
				await frames(1)
			press(to, false)
	await frames(1)
	var inst := run.board.get_item(item_uid)
	notes.append("%s：背包里%s（格 %s）；合格道具 %d 件" % [kind, "有" if inst != null else "没有", str(inst.origin) if inst != null else "-", Mod639HoverCheck.candidates(run).size()])


## 对照局（不悬停、不开包）：同样的背包结果用【直接置位】摆出来
func _direct_op(kind: String, _res: Dictionary) -> void:
	match kind:
		"still":
			pass
		"empty":
			var inst := run.board.remove(item_uid)
			if inst != null:
				run.storage.insert(inst)
		"fill":
			var inst := run.storage.remove(item_uid)
			if inst != null:
				var placed := false
				for y in run.board.size.y:
					for x in run.board.size.x:
						if not placed and run.board.can_place_item(inst, Vector2i(x, y), 0):
							placed = run.board.place(inst, Vector2i(x, y), 0)
		"shift":
			var inst := run.board.get_item(item_uid)
			var at := inst.origin
			run.board.remove(item_uid)
			var placed := false
			for y in run.board.size.y:
				for x in run.board.size.x:
					if not placed and Vector2i(x, y) != at and run.board.can_place_item(inst, Vector2i(x, y), 0):
						placed = run.board.place(inst, Vector2i(x, y), 0)
	adjust.append("【直接置位】对照局：%s 的背包结果直接摆出" % kind)


## 点击目标点走过去，等站定；记侵蚀道具结果
func _walk(at: Vector2, hovered: bool) -> Dictionary:
	if not hovered:
		move_to(at)
		await frames(2)
	var before := run.travel.current_id
	var eligible_before := Mod639HoverCheck.candidates(run).size()
	click(at)
	var warned := false
	for i in 240:
		await frames(1)
		var cf: Variant = map().get("_confirm")
		if cf != null and is_instance_valid(cf) and String((cf as Node).name) == "GroundWarn" and not warned:
			warned = true
			notes.append("点击后弹地上警告（地上有东西）：按「走」的回调 ground_go")
			map().call("ground_go", target, false)
		if run.travel.current_id == target and not bool(map().call("hopping")):
			break
	var layers: Array = []
	for inst in Mod639HoverCheck.candidates(run):
		layers.append(ItemErosion.count(inst))
	var inst := run.board.get_item(item_uid)
	return {"warned": warned, "from": before, "to": run.travel.current_id, "arrived": run.travel.current_id == target,
		"eligible_before": eligible_before, "layer_after": ItemErosion.count(inst) if inst != null else -1,
		"layers": layers, "rng": str(run.rng.to_dict()).sha256_text().left(10)}
#endregion

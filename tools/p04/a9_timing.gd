extends SceneTree
## P04-5 返修（Codex c3d54b121 第 4 条；Codex 53a00f7a5 复验后按规划 05 重做）· A9 自动化计时 —— 程序发信号、直接调用，不是真人、不是真鼠标。
## 真游戏场景、正式出发（tests/run/p04_formal.gd），转场和淡入照常开着（不关，必要等待算在里面）。
##
## 一、操作节奏（规划 05 第 2 条）：从「结算屏可操作」到「下一局地图可操作」，两条路线各至少 10 个有效单次样本，交替跑：
##   快速重开：结算【继续】→ 基地 → 全部收进仓库 → 【出战】→ 出发页不动默认、只定种子 → 【出发】→ 地图
##   常规准备：结算【继续】→ 基地 → 全部收进仓库 → 【出战】→ 出发页选魔法废墟、默认规模、定种子、把仓库里的装备一件件拖进包 → 【出发】→ 地图
##   「可操作」= 该屏是最上面那一屏、显示着、淡入走完；地图另要入局转场走完、没有叠层。每一段等到可操作才做下一步（玩家也得等）。
##   中途弹出的出发简报、基地上的叠层等记为中断原因（照实关掉，算在耗时里）。等不到（默认 30 秒）记失败样本和原因，不计入统计。
##   每个样本之后不计时地选出生点、走到最近的免费撤离点撤离（或打输），回到结算屏，作为下一个样本的起点。
## 二、大背包拖动：在第一局地图上，用最大的几只包铺满棋盘、再塞满东西（场景布置直接放置，不计时），记格数、包格数、占用；
##   界面自己的拖拽层（[DragLayer]）抓起最大的一件，每次核：抓起后 is_dragging、预览落点随路径变化、drop_at 返回值、放回后布局逐字段不变；
##   比拖动前、拖动中、拖动后的帧耗。另把鼠标移到每一件上（悬停出悬浮窗），确认战斗模拟计数（[member BattleSim.started]）不变。
## 有效样本不足、拖动核对不过、悬停跑了模拟、证据写不出去：非零退出。
##
## xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p04/a9_timing.gd -- <out.tsv> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。结果写到 out.tsv（覆盖）：每个样本一行 + 每条路线汇总一行 + 拖动 / 帧耗 / 悬停各一行
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const FormalLoop := preload("res://tests/run/test_p04_formal_loop.gd")
const PREFIX := "p04a9"
const NEED := 10
const MAX_TRIES := 14
const DRAGS := 10
const IDLE_FRAMES := 60
const ROUTES := ["quick", "regular"]
const ROUTE_NAMES := {"quick": "快速重开", "regular": "常规准备"}
const HEAD := "lang\tsize\tkind\troute\ti\tok\tms\tstart\tend\treason\tdetail"
var out := ""
var lang := "zh"
var tier := "medium"
var g: Node = null
var flow: GameFlow = null
var rows: Array[String] = []
var bad: Array[String] = []
var seed_next := 16
## 不计时的走路里打输回到地图时放的劈心动画，像玩家那样点一下跳过的次数（Codex be0f3937b：动画还在飞时地图被换掉会报三角化失败，
## 见 tools/p04/heart_break_repro.gd；这里不再推着流程从动画底下走过去，跳过的次数照记）
var heart_skips := 0
## PACKSDC_A9_HEART_SKIP=0：不点跳过，照旧从动画底下走过去（复现 be0f3937b 的原条件；报错由 tools/p04/a9_run.sh 判失败）
var heart_skip_on := OS.get_environment("PACKSDC_A9_HEART_SKIP") != "0"
## 计时样本里等「可操作」最多多久；PACKSDC_A9_WAIT_MS 可改（注入失败用：设成 1 毫秒，样本全部超时 → 记失败原因、不计入、非零退出）。不计时的准备步骤固定等 30 秒
var wait_ms := 30000


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://a9_timing.tsv"
	if a.size() > 1:
		lang = a[1]
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	if OS.get_environment("PACKSDC_A9_WAIT_MS") != "":
		wait_ms = maxi(1, int(OS.get_environment("PACKSDC_A9_WAIT_MS")))
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))
	_main.call_deferred()


#region 记录
func _row(kind: String, route: String, i: int, ok: bool, ms: float, start: String, end: String, reason: String, detail: String) -> void:
	var line := "%s\t%s\t%s\t%s\t%d\t%s\t%.1f\t%s\t%s\t%s\t%s" % [lang, tier, kind, route, i, "1" if ok else "0", ms, start, end, reason, detail]
	rows.append(line)
	print("A9 " + line)


func _write() -> bool:
	var f := FileAccess.open(out, FileAccess.WRITE)
	if f == null:
		printerr("A9 证据写不出去：%s（%s）" % [out, error_string(FileAccess.get_open_error())])
		return false
	f.store_line(HEAD)
	for line in rows:
		f.store_line(line)
	var err := f.get_error()
	f.close()
	return err == OK and FileAccess.file_exists(out)


static func _median(xs: Array) -> float:
	var s := xs.duplicate()
	s.sort()
	var n := s.size()
	if n == 0:
		return -1.0
	var mid := floori(n * 0.5)
	return float(s[mid]) if n % 2 == 1 else (float(s[mid - 1]) + float(s[mid])) * 0.5


static func _mean(xs: Array) -> float:
	var sum := 0.0
	for x in xs:
		sum += float(x)
	return sum / maxf(1.0, xs.size())


static func _max(xs: Array) -> float:
	var m := -1.0
	for x in xs:
		m = maxf(m, float(x))
	return m


static func _min(xs: Array) -> float:
	var m := INF
	for x in xs:
		m = minf(m, float(x))
	return m if not xs.is_empty() else -1.0


func _frame_ms() -> float:
	var t0 := Time.get_ticks_usec()
	await process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0


func _frames(n: int) -> void:
	for _i in n:
		await process_frame
#endregion


#region 屏和「可操作」
func _top() -> GameScreen:
	return g.overlay() if g.overlay() != null else g.base()


static func _screen_name(s: int) -> String:
	return String(GameFlow.Screen.keys()[s]) if s >= 0 and s < GameFlow.Screen.size() else str(s)


static func _script_name(n: Node) -> String:
	return n.get_script().resource_path.get_file().get_basename() if n != null and n.get_script() != null else "-"


func _state() -> String:
	var top := _top()
	var extra := ""
	var map = g.base()
	if flow.screen == GameFlow.Screen.MAP and map != null and map.has_method("revealing"):
		extra = "%s%s%s" % [" 转场" if map.revealing() else "", " 规则说明" if map.has_method("rules_open") and map.rules_open() else "",
			" 开局选牌" if map.get("_level_pick") != null else ""]
	return "%s/%s a=%.2f%s" % [_screen_name(flow.screen), _script_name(top), top.modulate.a if top != null else -1.0, extra]


## 想要的那一屏现在能不能操作；能返回空串，不能返回原因
func _blocked(want: int) -> String:
	if flow.screen != want:
		return "还在 %s" % _screen_name(flow.screen)
	var top := _top()
	if top == null or not top.is_inside_tree() or not top.is_visible_in_tree():
		return "屏还没显示"
	if top.modulate.a < 0.999:
		return "淡入中"
	if want == GameFlow.Screen.MAP:
		if g.overlay() != null:
			return "地图上有叠层"
		var map = g.base()
		if map.has_method("revealing") and map.revealing():
			return "入局转场"
	elif want == GameFlow.Screen.META and g.overlay() != null:
		return "基地上有叠层"
	return ""


## 一帧一帧等到 [param want] 可操作；基地上冒出叠层（到来、奖励之类）停够 20 帧就按返回关掉，记中断。返回空串 = 等到了，否则是原因
func _wait(want: int, notes: Array, limit_ms: int = 30000) -> String:
	var t0 := Time.get_ticks_msec()
	var stuck := 0
	while true:
		var why := _blocked(want)
		if why == "":
			return ""
		if why == "基地上有叠层":
			stuck += 1
			if stuck >= 20:
				notes.append("基地叠层 %s" % _script_name(_top()))
				g.escape()
				stuck = 0
		if Time.get_ticks_msec() - t0 > limit_ms:
			return "等 %s 超时（%s）" % [_screen_name(want), why]
		await process_frame
	return ""
#endregion


#region 不计时：打到结算屏
func _calm_map() -> void:
	var map = g.base()
	if map != null and map.has_method("rules_open") and map.rules_open():
		map.close_rules()
	if flow.run != null:
		Support.skip_opening_pick(map, flow.run)


## 选出生点，走到最近的免费撤离点撤离（打输也行），等结算屏可操作。返回空串 = 到了
func _to_result() -> String:
	var run := flow.run
	if run == null:
		return "没有这一局"
	if flow.screen == GameFlow.Screen.META or flow.screen == GameFlow.Screen.SETUP or flow.screen == GameFlow.Screen.MAIN_MENU:
		return "不在局里（%s）" % _screen_name(flow.screen)
	_calm_map()
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
	if flow.screen != GameFlow.Screen.RESULT:
		FormalLoop._walk_extract(flow, run)
		Support.settle(flow)
	var notes: Array = []
	var why := await _wait(GameFlow.Screen.RESULT, notes)
	await _skip_heart()
	return why


## 劈心动画还在放：像玩家那样在它上面点一下（[method HeartBreak._gui_input] = 跳到结尾）
func _skip_heart() -> void:
	if not heart_skip_on:
		return
	var hb = g.get("_heart_break")
	if hb != null and is_instance_valid(hb):
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		mb.pressed = true
		hb._gui_input(mb)
		heart_skips += 1
		await process_frame
#endregion


#region 计时：结算可操作 → 下一局地图可操作
func _sample(route: String) -> Dictionary:
	var rec := {"ok": false, "ms": -1.0, "start": _state(), "end": "", "reason": "", "segments": [], "notes": [], "detail": ""}
	var notes: Array = rec["notes"]
	var t0 := Time.get_ticks_usec()
	var marks: Array[int] = [t0]
	var segs: Array = rec["segments"]
	flow.finish_result()
	var why := await _wait(GameFlow.Screen.META, notes, wait_ms)
	if why != "":
		rec["reason"] = why
		return rec
	marks.append(Time.get_ticks_usec())
	segs.append("结算→基地 %.0f" % ((marks[-1] - marks[-2]) / 1000.0))
	var before := flow.meta.warehouse.item_count()
	flow.store_all()
	var stored := flow.meta.warehouse.item_count() - before
	flow.new_run()
	why = await _wait(GameFlow.Screen.SETUP, notes, wait_ms)
	if why != "":
		rec["reason"] = why
		return rec
	marks.append(Time.get_ticks_usec())
	segs.append("基地→出发页 %.0f" % ((marks[-1] - marks[-2]) / 1000.0))
	var setup = g.base()
	var carried := 0
	seed_next += 1
	if route == "regular":
		for k in setup._chapters.size():
			if setup._chapters[k].id == &"free_mode":
				setup.choose_chapter(k)
		setup.choose_scale(&"")
		setup.set_run_seed(seed_next)
		var stock: Array = flow.meta.warehouse.items().duplicate()
		stock.sort_custom(func(x: ItemInstance, y: ItemInstance) -> bool: return x.uid < y.uid)
		for raw in stock:
			var inst := raw as ItemInstance
			if inst.def.is_bag or inst.def.is_bullion():
				continue
			if setup.carry_in(inst.uid):
				carried += 1
			await process_frame     # 一件一件拖：每拖一件界面刷一次
	else:
		setup.set_run_seed(seed_next)
	var chapter: ChapterDef = setup.chapter()
	if not setup.depart():
		rec["reason"] = "出发页不让出发"
		return rec
	if flow.screen == GameFlow.Screen.EVENT and bool(flow.last_payload.get("briefing", false)):
		notes.append("出发简报")
		flow.close_briefing()
	why = await _wait(GameFlow.Screen.MAP, notes, wait_ms)
	if why != "":
		rec["reason"] = why
		return rec
	marks.append(Time.get_ticks_usec())
	segs.append("出发页→地图可操作 %.0f" % ((marks[-1] - marks[-2]) / 1000.0))
	rec["ms"] = (marks[-1] - t0) / 1000.0
	rec["ok"] = true
	rec["end"] = _state()
	rec["detail"] = "章节 %s 种子 %d 收进仓库 %d 件 带进包 %d 件 · 分段 %s" % [chapter.id if chapter != null else &"?", seed_next, stored, carried, ", ".join(segs)]
	return rec
#endregion


#region 大背包拖动 + 悬停
## 用最大的几只包从左上往右下铺满棋盘，再按固定顺序塞东西，直到塞不进。返回 {cells, bag_cells, used, items, bags}
func _big_bag(run: RunState) -> Dictionary:
	var board := run.board
	for raw in board.items().duplicate():
		InventoryService.transfer_auto(board, (raw as ItemInstance).uid, run.storage)
	var bags: Array[ItemDef] = []
	var stuff: Array[ItemDef] = []
	for raw_id in run.items.all_ids():
		var def := run.items.get_def(StringName(String(raw_id)))
		if def == null or def.is_unique() or def.has_faith() or def.is_blessed():
			continue
		if def.is_bag and def.bag_solo.is_empty():
			bags.append(def)
		elif not def.is_bag and def.cell_count() <= 4 and BattleCompiler.profile_of(def, false) != null:
			stuff.append(def)
	var order := func(x: ItemDef, y: ItemDef) -> bool: return x.cell_count() > y.cell_count() or (x.cell_count() == y.cell_count() and String(x.id) < String(y.id))
	bags.sort_custom(order)
	stuff.sort_custom(order)
	for y in board.size.y:
		for x in board.size.x:
			var done := false
			for def in bags:
				for rot in 2:
					if board.can_place_def(def, Vector2i(x, y), rot, -1) and board.place(ItemInstance.create(def, rot), Vector2i(x, y), rot):
						done = true
						break
				if done:
					break
	var bag_cells := 0
	for raw in board.bags():
		bag_cells += (raw as ItemInstance).def.cell_count()
	for def in stuff:
		for _k in 3:
			if not board.try_add(ItemInstance.create(def), true):
				break
	var free := 0
	for raw in board.bags():
		free += BuildLayers.free_cells(board, (raw as ItemInstance).uid)
	return {"cells": board.size.x * board.size.y, "bag_cells": bag_cells, "used": bag_cells - free, "items": board.item_count() - board.bags().size(),
		"bags": board.bags().map(func(b: ItemInstance) -> String: return String(b.def.id))}


func _drag_and_hover(run: RunState) -> void:
	var map = g.base()
	_calm_map()
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
	await _frames(5)
	var scene := _big_bag(run)
	map.toggle_bag()
	await _frames(10)
	var panel = map.bag_panel()
	if panel == null:
		bad.append("背包浮窗没开")
		return
	var drag: DragLayer = panel.drag_layer()
	var view: InventoryView = panel.board_view
	var pick: ItemInstance = null
	for raw in run.board.items():
		var it := raw as ItemInstance
		if not run.board.acts_as_bag(it.def) and (pick == null or it.def.cell_count() > pick.def.cell_count()):
			pick = it
	_row("scene", "", 0, pick != null, 0.0, "", "", "", "棋盘 %d 格，包 %s 共 %d 格，占用 %d 格（%.0f%%），东西 %d 件；拖的是 %s（%d 格）" % [int(scene["cells"]), scene["bags"],
		int(scene["bag_cells"]), int(scene["used"]), 100.0 * float(scene["used"]) / maxf(1.0, float(scene["bag_cells"])), int(scene["items"]),
		pick.def.id if pick != null else &"-", pick.def.cell_count() if pick != null else 0])
	if pick == null:
		bad.append("大背包里没有能拖的东西")
		return
	# 悬停：鼠标移到每一件上（真指针也挪过去，悬浮窗每帧看鼠标在不在源上），等 3 帧；战斗模拟计数不变，悬浮窗出来、说的是这一件、3 帧后还在。
	# Codex 9804293c0：原来指在外接矩形中心，异形件（L 形等）的中心可能是空格或别的件，3 帧后跟着真指针换成别的。
	# 现在每件先照旧指外接矩形中心（只记诊断），再指这件自己占着的第一格中心（判定用）；每件记编号、占格、指针格、3 帧后指针下和悬浮窗说的是谁
	var tip: HoverTip = panel.tip     # 背包浮窗自己的悬浮窗（[member InventoryPanel.tip] 登记了这块棋盘视图）
	var sims0 := BattleSim.started
	var shown := 0
	var stayed := 0
	var hovered := 0
	var rect_stayed := 0
	for raw in run.board.items():
		var it := raw as ItemInstance
		if run.board.acts_as_bag(it.def):
			continue
		var r := view.item_rect(it.uid)
		var own: Array[Vector2i] = []
		for local in it.cells():
			own.append(it.origin + local)
		var probes := {"外接中心": r.position + r.size * 0.5, "自己的格": (Vector2(own[0]) + Vector2(0.5, 0.5)) * view.cell_px}
		var notes: Array[String] = []
		for label in probes:
			var at: Vector2 = probes[label]
			if tip != null:
				tip.hide_tip()
			await process_frame
			var mm := InputEventMouseMotion.new()
			mm.position = at
			view.get_viewport().warp_mouse(view.get_global_transform_with_canvas() * at)     # 视口坐标（含画布层、拉伸），Input.warp_mouse 用的是窗口像素，会差一格
			view.gui_input.emit(mm)
			var now_ok := tip != null and tip.is_showing() and tip.showing_for() == view and tip._uid == it.uid
			await _frames(3)
			var under := view.uid_at_cell(view.cell_at_local(view.get_local_mouse_position()))
			var later := tip._uid if tip != null and tip.is_showing() else -1
			var kept := later == it.uid
			notes.append("%s 格%s 指针下 %d 当场%s 3帧后 %s" % [label, view.cell_at_local(at), under, "对" if now_ok else "错", ("还是这件" if kept else ("换成 %d" % later if later >= 0 else "收了"))])
			if label == "外接中心":
				rect_stayed += 1 if kept else 0
			else:
				hovered += 1
				shown += 1 if now_ok else 0
				stayed += 1 if kept else 0
		var center_cell := view.cell_at_local(r.position + r.size * 0.5)
		_row("hover_item", "", it.uid, notes[1].contains("还是这件"), 0.0, "", "", "" if own.has(center_cell) else "外接中心不是自己的格",
			"%s#%d 占 %d 格 %s · %s" % [it.def.id, it.uid, own.size(), own, " · ".join(notes)])
	var sims := BattleSim.started - sims0
	_row("hover", "", hovered, sims == 0 and shown == hovered and stayed == hovered, 0.0, "", "", "" if sims == 0 else "悬停跑了 %d 场模拟" % sims,
		"指自己的格：悬停 %d 件，悬浮窗当场出来、说的是这一件 %d 次，3 帧后还是这一件 %d 次；对照指外接中心 3 帧后还是这一件 %d 次；战斗模拟 %d 场" % [hovered, shown, stayed, rect_stayed, sims])
	if sims != 0:
		bad.append("悬停跑了战斗模拟")
	if shown < hovered or stayed < hovered:
		bad.append("悬停 %d 件：当场对 %d 次，3 帧后还是这件 %d 次" % [hovered, shown, stayed])
	if tip != null:
		tip.hide_tip()
	await _frames(3)
	# 帧耗对照：拖动前空转
	var idle0: Array = []
	for _k in IDLE_FRAMES:
		idle0.append(await _frame_ms())
	# 拖动：抓起 → 沿蛇形路径扫过整块棋盘（每帧换一格，压着别人的位置也画顶替预览）→ 回到原处放下
	var frames: Array = []
	var fails: Array[String] = []
	var sims1 := BattleSim.started
	var path: Array[Vector2] = []
	var cell: float = view.cell_px
	var base_pos := view.get_global_rect().position
	for y in run.board.size.y:
		for x in run.board.size.x:
			var cx := x if y % 2 == 0 else run.board.size.x - 1 - x
			path.append(base_pos + Vector2(cx + 0.5, y + 0.5) * cell)
	for i in DRAGS:
		var before := run.board.to_dict()
		var r := view.item_rect(pick.uid)
		var grip := r.position + Vector2(cell * 0.5, cell * 0.5)
		var from := base_pos + grip
		view.grab_requested.emit(view, pick.uid, grip)
		var grabbed := drag.is_dragging() and drag.source() == run.board
		var origins := {}
		var ghosts := {}
		var mine: Array = []
		for p in path:
			drag.update_preview(p)
			origins[view._preview_origin] = true
			ghosts[drag.ghost_anchor(p)] = true
			mine.append(await _frame_ms())
		drag.update_preview(from)
		var dropped := drag.drop_at(from)
		mine.append(await _frame_ms())
		var same := run.board.to_dict() == before
		frames.append_array(mine)
		var why := ""
		if not grabbed:
			why = "抓起后没在拖"
		elif origins.size() < 2 or ghosts.size() < 2:
			why = "预览没跟着动（落点 %d 种，残影 %d 种）" % [origins.size(), ghosts.size()]
		elif not dropped:
			why = "drop_at 返回 false"
		elif not same:
			why = "放回后布局变了"
		_row("drag", "", i + 1, why == "", _max(mine), "", "", why, "抓起 %s · 路径 %d 帧 · 落点预览 %d 种 · 残影 %d 种 · drop_at %s · 布局%s · 本次均值 %.1f 最慢 %.1f ms" % [
			grabbed, path.size(), origins.size(), ghosts.size(), dropped, "不变" if same else "变了", _mean(mine), _max(mine)])
		if why != "":
			fails.append("第 %d 次：%s" % [i + 1, why])
		if drag.is_dragging():
			drag.cancel()
		await _frames(2)
	var drag_sims := BattleSim.started - sims1
	var idle1: Array = []
	for _k in IDLE_FRAMES:
		idle1.append(await _frame_ms())
	_row("frames", "", frames.size(), drag_sims == 0, _median(frames), "", "", "", "大背包：拖动前空转 %d 帧 中位 %.1f 最慢 %.1f；拖动中 %d 帧 中位 %.1f 最慢 %.1f；拖动后空转 %d 帧 中位 %.1f 最慢 %.1f（ms，软件渲染）；拖动时战斗模拟 %d 场" % [
		idle0.size(), _median(idle0), _max(idle0), frames.size(), _median(frames), _max(frames), idle1.size(), _median(idle1), _max(idle1), drag_sims])
	if not fails.is_empty():
		bad.append("拖动核对没过：%s" % "；".join(fails))
	if drag_sims != 0:
		bad.append("拖动跑了战斗模拟")
	map.toggle_bag()
	await _frames(3)
#endregion


func _main() -> void:
	if not _write():     # 先试写一次（只写表头）：写不出去当场退出 2，不白跑
		quit(2)
		return
	g = Formal.game(root, PREFIX)
	UiText.lang = lang
	flow = g.flow
	var fades := GameDirector.fades_allowed and flow.settings != null and flow.settings.ui_fades
	var run := Formal.depart(g, seed_next)
	if run == null:
		printerr("A9 出发失败")
		quit(1)
		return
	await _frames(5)
	await _drag_and_hover(run)
	var first := await _to_result()
	if first != "":
		printerr("A9 第一局到不了结算屏：%s" % first)
		_write()
		quit(1)
		return
	var good := {"quick": [], "regular": []}
	var tries := {"quick": 0, "regular": 0}
	var k := 0
	while ((good["quick"] as Array).size() < NEED or (good["regular"] as Array).size() < NEED) and k < MAX_TRIES * 2:
		var route: String = ROUTES[k % 2]
		k += 1
		if (good[route] as Array).size() >= NEED or int(tries[route]) >= MAX_TRIES:
			continue
		tries[route] = int(tries[route]) + 1
		var rec := await _sample(route)
		var reason := String(rec["reason"])
		if not (rec["notes"] as Array).is_empty():
			reason = ("中断：%s" % "、".join(rec["notes"])) + ("；" + reason if reason != "" else "")
		_row("sample", route, int(tries[route]), bool(rec["ok"]), float(rec["ms"]), String(rec["start"]), String(rec["end"]), reason, String(rec["detail"]))
		if bool(rec["ok"]):
			(good[route] as Array).append(float(rec["ms"]))
		# 下一个样本的起点：不计时地打到结算屏；起不来就回主菜单、从出发页重新开一局再打
		var next := await _to_result()
		if next != "":
			print("A9 回不到结算屏（%s），重新出发一局" % next)
			flow.to_main_menu()
			var again := Formal.depart(g, seed_next + 100)
			var fixed := await _to_result() if again != null else "出发失败"
			if fixed != "":
				bad.append("样本之间回不到结算屏：%s / %s" % [next, fixed])
				break
	for route in ROUTES:
		var xs: Array = good[route]
		var ok := xs.size() >= NEED
		var limit := 20000.0 if route == "quick" else 90000.0
		_row("summary", route, xs.size(), ok, _median(xs), "", "", "" if ok else "有效样本 %d < %d" % [xs.size(), NEED],
			"%s：有效 %d / 试 %d；中位 %.0f ms，最慢 %.0f ms，最快 %.0f ms；规划目标中位 ≤ %d 秒：%s；淡入转场 %s" % [ROUTE_NAMES[route], xs.size(), int(tries[route]),
				_median(xs), _max(xs), _min(xs), int(limit / 1000.0), ("达标" if _median(xs) <= limit else "未达标") if ok else "样本不足不判", "开" if fades else "关"])
		if not ok:
			bad.append("%s 有效样本 %d < %d" % [ROUTE_NAMES[route], xs.size(), NEED])
	_row("heart_skip", "", heart_skips, true, 0.0, "", "", "", ("不计时的走路里打输后，劈心动画还在放时像玩家那样点击跳过 %d 次" % heart_skips) if heart_skip_on else "不点跳过（PACKSDC_A9_HEART_SKIP=0）")
	var wrote := _write()
	g.free()
	Support.cleanup(PREFIX)
	if not wrote:
		quit(2)
		return
	if not bad.is_empty():
		printerr("A9 不通过：%s" % "；".join(bad))
		quit(1)
		return
	print("A9 完成：%s" % out)
	quit(0)

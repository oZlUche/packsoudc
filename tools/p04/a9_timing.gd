extends SceneTree
## P04-5 返修（Codex c3d54b121 第 4 条）· A9 自动化计时（不是真人、不是真鼠标）：真游戏场景、正式出发（tests/run/p04_formal.gd），
## 开地图上的背包浮窗，用界面自己的拖拽层（[DragLayer]：抓起 → 每帧跟手预览 → 放下）拖背包里的一件 10 次，记每帧耗时；
## 再记「回主菜单 → 新一局 → 出发页 → 出发到地图」的重开 10 次、「新一局 → 出发页建好」的准备 10 次。
## xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p04/a9_timing.gd -- <out.tsv> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。结果追加到 out.tsv：lang size kind n mean_ms p95_ms max_ms detail
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "p04a9"
const DRAGS := 10
const DRAG_FRAMES := 30
const REPEATS := 10
var out := ""
var lang := "zh"
var tier := "medium"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://a9_timing.tsv"
	if a.size() > 1:
		lang = a[1]
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))
	_main.call_deferred()


func _frame_ms() -> float:
	var t0 := Time.get_ticks_usec()
	await process_frame
	return (Time.get_ticks_usec() - t0) / 1000.0


static func _stats(xs: Array) -> Dictionary:
	var s := xs.duplicate()
	s.sort()
	var sum := 0.0
	for x in s:
		sum += float(x)
	var n := s.size()
	return {"n": n, "mean": sum / maxf(1.0, n), "p95": float(s[mini(n - 1, int(ceil(n * 0.95)) - 1)]) if n > 0 else 0.0, "max": float(s[-1]) if n > 0 else 0.0}


func _row(kind: String, xs: Array, detail: String) -> void:
	var st := _stats(xs)
	var line := "%s\t%s\t%s\t%d\t%.2f\t%.2f\t%.2f\t%s" % [lang, tier, kind, int(st["n"]), st["mean"], st["p95"], st["max"], detail]
	print("A9 " + line)
	var exists := FileAccess.file_exists(out)
	var f := FileAccess.open(out, FileAccess.READ_WRITE if exists else FileAccess.WRITE)
	if f == null:
		return
	if not exists:
		f.store_line("lang\tsize\tkind\tn\tmean_ms\tp95_ms\tmax_ms\tdetail")
	f.seek_end()
	f.store_line(line)
	f.close()


func _settle_frames(n: int) -> void:
	for _i in n:
		await process_frame


func _main() -> void:
	var g := Formal.game(root, PREFIX)
	UiText.lang = lang
	var flow: GameFlow = g.flow
	flow.settings.ui_fades = false
	var run := Formal.depart(g, 16)
	if run == null:
		print("A9 出发失败")
		quit(1)
		return
	flow.pick_spawn(7)
	await _settle_frames(5)
	var map = g.base()
	var co = map.coach() if map.has_method("coach") else null
	if co != null:
		co.queue_free()
	map.toggle_bag()
	await _settle_frames(10)
	var panel = map.bag_panel()
	if panel == null:
		print("A9 背包浮窗没开")
		quit(1)
		return
	var drag: DragLayer = panel.drag_layer()
	var view: InventoryView = panel.board_view
	var pick: ItemInstance = null
	for raw in run.board.items():
		if not run.board.acts_as_bag((raw as ItemInstance).def):
			pick = raw
			break
	# 0. 对照：背包开着、不拖，空转 60 帧（软件渲染下每帧本来就要这么久，拖拽那一行要和它比）
	var idle: Array = []
	for k in 60:
		idle.append(await _frame_ms())
	_row("idle_frame", idle, "背包浮窗开着、不动，60 帧")
	# 1. 拖拽：抓起背包里第一件非包的东西，每帧往右下挪一点（跟手预览），最后放回原处（不改布局），一共 10 次
	var frames: Array = []
	var worst: Array = []
	for i in DRAGS:
		var r := view.item_rect(pick.uid)
		var from := view.get_global_rect().position + r.position + Vector2(10, 10)
		view.grab_requested.emit(view, pick.uid, r.position + Vector2(10, 10))
		var mine: Array = []
		for k in DRAG_FRAMES:
			drag.update_preview(from + Vector2(k * 6, k * 3))
			mine.append(await _frame_ms())
		drag.update_preview(from)
		drag.drop_at(from)
		mine.append(await _frame_ms())
		frames.append_array(mine)
		worst.append(_stats(mine)["max"])
	_row("drag_frame", frames, "%d 次拖拽 × %d 帧；每次最慢 %s ms；拖的是 %s" % [DRAGS, DRAG_FRAMES + 1, worst.map(func(x) -> String: return "%.1f" % float(x)), pick.def.id])
	map.toggle_bag()
	await _settle_frames(3)
	# 2. 重开：回主菜单 → 新一局 → 出发页 → 出发到地图，到地图画出第一帧为止
	var restart: Array = []
	for i in REPEATS:
		var t0 := Time.get_ticks_usec()
		flow.to_main_menu()
		var r2 := Formal.depart(g, 16 + i)
		await process_frame
		restart.append((Time.get_ticks_usec() - t0) / 1000.0)
		if r2 == null:
			print("A9 第 %d 次重开失败" % i)
	_row("restart", restart, "回主菜单 → 新一局 → 出发页选章节 / 种子 / 带装备 → 出发 → 地图第一帧")
	# 3. 准备：新一局 → 出发页建好、画出第一帧
	var prep: Array = []
	for i in REPEATS:
		flow.to_main_menu()
		await process_frame
		var t0 := Time.get_ticks_usec()
		flow.new_run()
		await process_frame
		prep.append((Time.get_ticks_usec() - t0) / 1000.0)
	_row("prep", prep, "新一局 → 出发页第一帧")
	g.free()
	Support.cleanup(PREFIX)
	quit(0)

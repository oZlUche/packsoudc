## 确认处 203（作者选 A）：主菜单亮起来后在后台预读各屏脚本，选定地图时在后台读它的底图 ——
## 测试默认关着；开着时脚本挨个读完留在手里、读到一半主线程要同一份不卡死；底图读好了进图直接拿，换了别的图 / 退出时收掉
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "preload_203"
## 后台读一份最多等这么久（毫秒）
const WAIT_MS := 60000


static func run_paths(t: TestCase) -> void:
	t.begin("203 · 预读清单：地图屏打头，各屏、顶栏小件、地图布局、营地屏都在，没有重复")
	var paths := GameDirector.preload_paths()
	t.eq(paths[0], String(GameDirector.SCREEN_SCRIPTS[GameFlow.Screen.MAP]), "先读地图屏")
	var want := GameDirector.SCREEN_SCRIPTS.values() + HudWidgets.KINDS.values() + MapLayout.LAYOUTS.values() + [GameDirector.CAMP_SCRIPT]
	var missing := want.filter(func(p: String) -> bool: return not paths.has(p))
	t.eq(missing, [], "该读的都在清单上")
	var seen := {}
	for p in paths:
		seen[p] = true
	t.eq(seen.size(), paths.size(), "没有重复")
	t.check(paths.find(String(GameDirector.SCREEN_SCRIPTS[GameFlow.Screen.META])) < paths.find(String(GameDirector.SCREEN_SCRIPTS[GameFlow.Screen.SETTINGS])),
		"开新局、回基地要的排在别的屏前面")


static func run_backdrop(t: TestCase) -> void:
	t.begin("203 · 底图后台读：读好了进图直接拿；换一张 / 给空 id，先前那张不留；没导入的图照旧当场读；测试默认关着")
	var path := MapSkin.root + "ruins.png"
	GameDirector.warm_backdrop(_chapter(&"ruins"))
	t.eq(MapSkin._warming.size(), 0, "测试默认关着：不起后台读取")
	GameDirector.preloads_allowed = true
	var held := ResourceLoader.has_cached(path)     # 别的套件还拿着这张图：不用再读
	GameDirector.warm_backdrop(_chapter(&"ruins"))
	t.eq(MapSkin._warming.has(path), not held, "选定了遗迹：底图在后台读起来")
	GameDirector.warm_backdrop(_chapter(&"ruins"))
	t.check(MapSkin._warming.count(path) <= 1, "同一张再选一次：不重复读")
	var tex := MapSkin.texture(&"ruins")
	t.not_null(tex, "进图：拿到底图（没读完就等它读完）")
	t.check(not MapSkin._warming.has(path), "拿走了：单子上没有它了")
	t.eq(MapSkin.texture(&"ruins"), tex, "再要一次：还是这一张")
	tex = null
	GameDirector.warm_backdrop(_chapter(&"ruins"))
	GameDirector.warm_backdrop(_chapter(&"north_woods"))
	t.check(MapSkin._warming.has(MapSkin.root + "north_woods.png"), "改选北境林地：读它的")
	_wait(func() -> bool: return not MapSkin.warming())
	GameDirector.warm_backdrop(null)
	t.eq(MapSkin._warming.size(), 0, "不知道下一张图了：读好没人拿的都放掉")
	GameDirector.warm_backdrop(_chapter(&"ruins"))
	MapSkin.drop_warm()
	t.eq(MapSkin._warming.size(), 0, "退出前收掉：读着的等它读完")
	t.check(not MapSkin.warming(), "后台没有还在读的底图")
	# 没导入的图（编辑器刚复制进来的）：后台读不了，进图时照旧按原始文件读
	var keep := MapSkin.root
	var dir := "user://test_preload_203/"
	DirAccess.make_dir_recursive_absolute(dir)
	var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	img.save_png(dir + "raw203.png")
	MapSkin.root = dir
	MapSkin.warm(&"raw203")
	t.eq(MapSkin._warming.size(), 0, "没导入的图：不起后台读取")
	t.not_null(MapSkin.texture(&"raw203"), "进图照旧读得到")
	MapSkin.root = keep
	DirAccess.remove_absolute(dir + "raw203.png")
	GameDirector.preloads_allowed = false


static func frame_director(t: TestCase, root: Window) -> void:
	t.begin("203 · 导演：新存档的主菜单先读第一张教程图的底图；脚本一份一份在后台读完留在手里，读到一半主线程要同一份不卡死；开局后底图被地图拿走")
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	game.warm_now()
	t.check(not game.preloading() and MapSkin._warming.is_empty(), "测试默认关着：导演什么也不预读")
	var flow: GameFlow = game.flow
	var first := flow.new_run_target()
	t.not_null(first, "新存档点「新的游戏」直接进第一张教程图")
	if first == null:
		game.queue_free()
		return
	var backdrop := MapSkin.root + String(first.map_skin) + ".png"
	GameDirector.preloads_allowed = true
	var held := ResourceLoader.has_cached(backdrop)
	flow.to_main_menu()
	t.eq(MapSkin._warming.has(backdrop), not held, "主菜单亮出来：第一张教程图的底图在后台读起来")
	game.preload_scripts()
	t.check(game.preloading(), "脚本开始预读")
	game._preload_step()
	var map_script := String(GameDirector.SCREEN_SCRIPTS[GameFlow.Screen.MAP])
	t.eq(game._preloading, map_script, "第一份：地图屏")
	t.not_null(load(map_script), "后台正读着，主线程也要这一份：等它读完拿到，不卡死")
	_wait(func() -> bool:
		game._preload_step()
		return not game.preloading())
	t.check(not game.preloading(), "都读完了")
	t.eq(game._preloaded.size(), GameDirector.preload_paths().size(), "读好的每一份都留在手里")
	t.check(not game._preloaded.has(null), "没有读不出来的")
	flow.start_new_game()
	t.check(game.base() != null and game.base().screen == GameFlow.Screen.MAP, "开了局：底屏是地图")
	t.check(not MapSkin._warming.has(backdrop), "底图被地图拿走了")
	MapSkin.warm(&"north_woods")
	root.remove_child(game)
	t.check(MapSkin._warming.is_empty(), "导演退场：后台读的都收掉")
	game.queue_free()
	GameDirector.preloads_allowed = false
	Support.cleanup(PREFIX)


static func _chapter(skin: StringName) -> ChapterDef:
	var ch := ChapterDef.new()
	ch.map_skin = skin
	return ch


## 等后台线程：[param done] 返回真或超时
static func _wait(done: Callable) -> void:
	var t0 := Time.get_ticks_msec()
	while not bool(done.call()) and Time.get_ticks_msec() - t0 < WAIT_MS:
		OS.delay_msec(2)

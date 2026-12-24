extends RefCounted
## FIRST-HOUR-01：新存档头一个小时走下来改掉的几处 —— 说的和画的对得上、提示不压住要看的东西、离店的提示跟着收、序章的商店不摆押台

const PaceUi := preload("res://tests/ui/test_pace_01_ui.gd")
const Support := preload("res://tests/run/flow_support.gd")
const ShopKeys := preload("res://tests/ui/test_shop_keys.gd")


static func _step(id: StringName, target: String) -> String:
	for st: Dictionary in CoachOverlay.load_steps(id):
		if st["target"] == target:
			return st["text"]
	return ""


static func run_texts(t: TestCase) -> void:
	t.begin("字：讲快慢的那步指着快慢键；包已经在棋盘上就不说「先放上去」；点一下就走；序章二不再说还有祭坛")
	t.check(_step(&"prologue_battle", "speed_button").contains("快慢") and _step(&"prologue_battle", "play_button") == "", "指着快慢键")
	t.check(not _step(&"prologue_bag", "board").contains("先把包放到"), "包")
	t.check(_step(&"prologue_map", "screen").contains("走过去"), "走")
	var end: EventDef = load("res://data/events/tut2_extract.tres")
	t.check(not end.text.contains("祭坛") and not String(end.texts["en"]).contains("Altar"), "序章二")
	var fight: EventDef = load("res://data/events/tut_battle.tres")
	t.check(not fight.text.contains("地上"), "打到的东西不跟着换地方，战前屏左边没有地上那一堆")


static func frame_prologue(t: TestCase, root: Window) -> void:
	t.begin("序章：章节名只写一遍；说整屏的纸条不压住中间那条路；新存档的序章商店没有押台，老存档照旧")
	var game := PaceUi._open(root)
	var f: GameFlow = game.flow
	f.meta.unlocks.clear()
	f.meta.pace = {"runs": 0, "at": 0, "lit": []}
	for closed in [true, false]:
		if not closed:
			f.meta.pace = {}
		var ch: ChapterDef = f.tutorial_gate()
		t.not_null(f.begin_direct(ch, 5), "序章开局")
		t.eq(Pace.on(f.run, "pawn_board"), not closed, "押台：%s" % ("新存档" if closed else "老存档"))
	t.eq(f.screen, GameFlow.Screen.EVENT, "开场那一段")
	var page = game.overlay()
	var book: Control = page.find_child("Page", true, false)
	t.is_null(book.find_child("Heading", true, false), "不另起一行章节名")
	t.eq((book.get_child(0) as Label).text, Names.of(f.run.chapter), "写在书页顶上")
	var o := CoachOverlay.new()
	root.add_child(o)
	o.size = Vector2(1920, 1080)
	o.target_rect = func(_id: StringName) -> Rect2: return Rect2()
	o.start(CoachOverlay.load_steps(&"prologue_map"))
	t.check(o._paper.position.y > 540.0 + 40.0, "纸条在中线下面（%d）" % o._paper.position.y)
	o.free()
	game.queue_free()
	Support.cleanup(PaceUi.PREFIX)


static func frame_shop(t: TestCase, root: Window) -> void:
	t.begin("商店头一回的那句：没点过鼠标就离店，也跟着收")
	var o := ShopKeys._open(root)
	var screen = o["screen"]
	var layer := NoticeLayer.new()
	root.add_child(layer)
	var before := NoticeLayer.current()
	NoticeLayer.set_current(layer)
	screen.notice_layer().push(screen._visit_hint(), false, 1, 0.0, 0.0, 60.0)
	screen._visit_hint_up = true
	t.eq(layer.lines().size(), 1, "挂着")
	screen.free()
	t.eq(layer.lines().size(), 0, "离店就收")
	NoticeLayer.set_current(before)
	layer.free()
	Support.cleanup(ShopKeys.PREFIX)


static func frame_slip(t: TestCase, root: Window) -> void:
	t.begin("头一回用的纸签挂在屏底，不压住各页的标题；营地导览第一步的纸条不压住带回来的东西")
	var game := PaceUi._open(root)
	var f: GameFlow = game.flow
	f.show_meta()
	var camp = game.base()
	camp.close_guide()
	camp.say_once(&"test_slip", "试一句", "")
	t.check(camp._guide != null, "说了")
	if camp._guide != null:
		var r: Rect2 = camp._guide.get_global_rect()
		t.check(r.position.y > camp.size.y * 0.5 and r.end.y <= camp.size.y, "在下半屏里（%s）" % r)
	game.queue_free()
	Support.cleanup(PaceUi.PREFIX)

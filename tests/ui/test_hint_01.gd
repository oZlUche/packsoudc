## HINT-01：第一次遇到新东西时旁边的一句话（[FirstMetNote]）
extends RefCounted

const PAGES := {&"smoke": CodexMet.WAYS_OUT, &"odd_shop_weigh": CodexMet.ODD_SHOP, &"odd_shop_slab": CodexMet.ODD_SHOP, &"odd_shop_guess": CodexMet.ODD_SHOP,
	&"spot_shelf": CodexMet.SPOT, &"spot_dry_well": CodexMet.SPOT, &"spot_den": CodexMet.SPOT,
	&"chest_bell": CodexMet.CHEST, &"chest_twin": CodexMet.CHEST, &"chest_scale": CodexMet.CHEST}


static func run_lines(t: TestCase) -> void:
	t.begin("HINT-01 · 每样都有一句，不超过二十个字，中英文都有")
	var lines := FirstMetNote.lines()
	var covered := {}
	for id: StringName in lines:
		var step: Dictionary = lines[id]
		var zh := FirstMetNote.text_of(step)
		t.check(zh != "" and zh.length() <= 20 and not zh.contains("{"), "%s：「%s」%d 个字" % [id, zh, zh.length()])
		t.check(String((step["texts"] as Dictionary).get("en", "")) != "" and String(step.get("target", "")) != "", "%s：有英文，写了指哪里" % id)
		covered[PAGES.get(id, id)] = true
	for id in CodexMet.ALL:
		t.check(covered.has(id), "%s 有一句" % id)
	for kind in OddShop.ALL:
		t.check(lines.has(StringName("odd_shop_" + String(kind))), "怪店 %s 有一句" % kind)
	for kind in [PuzzleSpot.SHELF, PuzzleSpot.WELL, PuzzleSpot.DEN]:
		t.check(lines.has(StringName("spot_" + String(kind))), "搜索点 %s 有一句" % kind)


static func _flow() -> GameFlow:
	var f := GameFlow.new()
	f.meta = MetaState.new()
	f.settings = GameSettings.new()
	return f


static func _click(note: Control) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	note._gui_input(e)


static func frame_note(t: TestCase, root: Window) -> void:
	t.begin("HINT-01 · 一次一句，点一下就没，以后不再出")
	var f := _flow()
	var host := Control.new()
	host.size = Vector2(800, 600)
	root.add_child(host)
	var spot := func() -> Rect2: return Rect2(300, 300, 40, 40)
	var things := [[CodexMet.WEATHER, func() -> Rect2: return Rect2()], [CodexMet.NIGHT, spot], [CodexMet.PAWN, spot]]
	var note := FirstMetNote.offer(host, f, things)
	t.check(note != null and not note.visible and not FirstMetNote.showing(), "先等排版，还没开口")
	t.check(FirstMetNote.offer(host, f, things) == null, "同一时刻最多一句")
	t.check(note.speak() and note.id == CodexMet.NIGHT and note.visible and FirstMetNote.showing(), "指不着的跳过，说下一样")
	t.check(not note.get_global_rect().intersects(spot.call()), "不压住说的那样东西")
	t.check(note.mouse_filter == Control.MOUSE_FILTER_STOP and note.focus_mode == Control.FOCUS_NONE and note.size.x < 400.0, "只有纸条自己接鼠标，不抢焦点")
	t.eq(f.meta.coach_seen, ["met_night"] as Array[String], "记在局外，没说的不记")
	_click(note)
	t.check(not FirstMetNote.showing(), "点一下就没")
	note = FirstMetNote.offer(host, f, things)
	t.check(note != null and note.speak() and note.id == CodexMet.PAWN, "下一次遇到才说下一样")
	note.close()
	var again := MetaState.from_dict(f.meta.to_dict(), null)
	f.meta = again
	t.check(not FirstMetNote.due(f, CodexMet.NIGHT) and not FirstMetNote.due(f, CodexMet.PAWN) and FirstMetNote.due(f, CodexMet.WEATHER), "读档以后也不重来")
	t.begin("HINT-01 · 关掉以后不出")
	f.settings.first_hints = false
	t.check(FirstMetNote.offer(host, f, things) == null, "不出")
	t.check(not GameSettings.from_dict(f.settings.to_dict()).first_hints and GameSettings.new().first_hints, "开关存得住，默认开")
	host.queue_free()


## 试用台直接站到那个点，看那一屏说的是哪一句
static func frame_screens(t: TestCase, root: Window) -> void:
	t.begin("HINT-01 · 商店、搜索点、宝箱、战前各说自己那一句")
	var specs := {
		{"kind": "shop", "shop": "weigh"}: &"odd_shop_weigh", {"kind": "shop", "shop": "slab"}: &"odd_shop_slab", {"kind": "shop", "shop": "guess"}: &"odd_shop_guess",
		{"kind": "shop"}: &"pawn_board",
		{"kind": "search", "spot": "shelf"}: &"spot_shelf", {"kind": "search", "spot": "dry_well"}: &"spot_dry_well", {"kind": "search", "spot": "den"}: &"spot_den",
		{"kind": "chest", "temper": "bell_chest"}: &"chest_bell", {"kind": "chest", "temper": "twin_chest"}: &"chest_twin", {"kind": "chest", "temper": "scale_chest"}: &"chest_scale",
		{"kind": "elite", "origin": "stubborn"}: &"elite_origins",
		{"kind": "chest"}: &"", {"kind": "search"}: &"",
	}
	var game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	for part in ["run", "meta", "settings"]:
		game.set(part + "_path" if part != "run" else "save_path", "user://hint_01_%s.json" % part)
	root.add_child(game)
	for spec: Dictionary in specs:
		game.flow.meta.coach_seen.clear()
		t.eq(NodeTrial.enter(game.flow, spec), "", "站上去 %s" % [spec])
		var screen: GameScreen = game.overlay()
		var things: Array = screen.first_things() if screen != null else []
		t.eq(things[0][0] if not things.is_empty() else &"", specs[spec], "%s" % [spec])
		var note := screen.find_child("FirstMetNote", true, false) if screen != null else null
		t.eq(note != null, specs[spec] != &"", "一开那一屏就准备说")
	NodeTrial.leave(game.flow)
	NodeTrial.remove_saves(game.flow)
	game.queue_free()

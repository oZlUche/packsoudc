extends RefCounted
## PACE-01 界面：新建的存档，营地左列、出征页、食堂、委托板、主界面院子上没到时的入口一样也没有；到了就有，回来各亮一下、最多两样；老存档全有

const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "pace_01_ui"
const SLOTS := "user://test_pace_01_slots"


static func _open(root: Window) -> Node:
	UiText.lang = "zh"
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	var game = load("res://ui/game/game.tscn").instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	game.flow.slots = SaveSlots.new(SLOTS)
	game.flow.slots.remove(1)
	game.flow.use_slot(1)
	game.flow.skip_prologue()
	return game


## 营地里看得见哪几样入口
static func _seen(game: Node, runs: int) -> Dictionary:
	var f: GameFlow = game.flow
	f.meta.pace = {"runs": runs, "at": 0, "lit": []} if runs >= 0 else {}
	Pace.sync(f.meta)
	f.to_main_menu()     # 营地重新建一遍，和走完一趟回来一样
	f.show_meta()
	var camp = game.base()
	camp.show_tab("commissions")
	return {"cargo": camp.sub_tab_buttons("commissions").has("commission_cargo") and camp._commissions.find_child("Sub_cargo", true, false) != null,
		"puzzles": camp.sub_tab_buttons().has("puzzles"),
		"again": camp.expedition_board().quick_btn != null,
		"news": camp.news_keys.size()}


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("PACE-01 · 营地：没到时的入口都没有，到了才有；回来最多亮两样；老存档全有、不亮")
	var game := _open(root)
	var f: GameFlow = game.flow
	f.meta.last_character = f.characters[0].id
	f.meta.last_trip = {"character": String(f.characters[0].id)}
	f.meta.history = [{"outcome": "defeated", "character": String(f.characters[0].id), "chapter": "free_mode", "scale": "small", "difficulty": "a0"}] as Array[Dictionary]
	t.eq(_seen(game, 0), {"cargo": false, "puzzles": false, "again": false, "news": 0}, "刚开始")
	var two := _seen(game, 2)
	t.eq([two["cargo"], two["puzzles"], two["again"]], [true, false, false], "走完两趟")
	t.check(two["news"] >= 1 and two["news"] <= 2, "亮了 %d 样" % two["news"])
	var three := _seen(game, 3)
	t.eq([three["cargo"], three["puzzles"], three["again"]], [true, true, false], "走完三趟")
	var four := _seen(game, 4)
	t.eq([four["again"], four["news"] <= 2], [true, true], "走完四趟")
	t.eq(_seen(game, -1), {"cargo": true, "puzzles": true, "again": true, "news": 0}, "老存档")
	game.queue_free()
	Support.cleanup(PREFIX)


static func frame_yard(t: TestCase, root: Window) -> void:
	t.begin("PACE-01 · 主界面：走完一趟才有院子")
	var game := _open(root)
	var f: GameFlow = game.flow
	f.save_meta()
	for runs in [0, 1]:
		f.meta.pace = {"runs": runs, "at": 0, "lit": []}
		f.show_meta()
		f.to_main_menu()
		t.eq(game.base().yard != null, runs == 1, "走完 %d 趟" % runs)
	game.queue_free()
	Support.cleanup(PREFIX)

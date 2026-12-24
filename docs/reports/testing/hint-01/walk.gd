## HINT-01 走查：每样新东西第一次遇到时旁边的那句话。复制到 tools/_walkh.gd 再跑：
##     xvfb-run -a -s "-screen 0 1280x720x24" godot --path . -s res://tools/_walkh.gd -- <输出目录> [en] [large]
extends SceneTree

const SPECS := [
	{"kind": "shop", "shop": "weigh"}, {"kind": "shop", "shop": "slab"}, {"kind": "shop", "shop": "guess"}, {"kind": "shop"},
	{"kind": "search", "spot": "shelf"}, {"kind": "search", "spot": "dry_well"}, {"kind": "search", "spot": "den"},
	{"kind": "chest", "temper": "bell_chest", "items": "linen_bolt"}, {"kind": "chest", "temper": "twin_chest"}, {"kind": "chest", "temper": "scale_chest"},
	{"kind": "elite", "origin": "stubborn"},
	{"run": "weather"}, {"run": "night"}, {"run": "wagon"}, {"run": "smoke"}, {"run": "side"}, {"run": "bag"}, {"run": "link"},
	{"camp": "board_stack"}, {"camp": "bag_strap"}, {"camp": "stagger"},
	{"run": "trophy"}, {"run": "relic"}, {"camp": "rule"}, {"camp": "cargo"},
]
## 只看第几张到第几张（环境变量 FROM、TO），分两份一起跑
var _from := int(OS.get_environment("FROM"))
var _to := int(OS.get_environment("TO")) if OS.get_environment("TO") != "" else SPECS.size()
const L := preload("res://tests/run/test_link_01.gd")
const S := preload("res://tests/run/flow_support.gd")
const Star := preload("res://tests/ui/test_live_star_09.gd")
var _game: Node
var _f := 0
var _i := -1
var _args := OS.get_cmdline_user_args()


func _initialize() -> void:
	GameDirector.preloads_allowed = false
	GameDirector.fades_allowed = false
	UiText.lang = "en" if _args.has("en") else "zh"


func _start(spec: Dictionary) -> void:
	if _game != null:
		FirstMetNote._current = null
		_game.free()
	_game = Star._game(root)
	var flow: GameFlow = _game.flow
	UiText.lang = "en" if _args.has("en") else "zh"
	flow.settings.language = UiText.lang
	if _args.has("large"):
		flow.settings.set("text_size", "large")
	flow.meta.coach_seen.append_array(["free_mode_map", "level_pick", "god_pick"])
	var nav := root.get_node_or_null("DevNav")
	if nav != null:
		nav.set("visible", false)
	if spec.get("camp", "") == "rule":
		flow.meta.core_clears.append(&"free_mode")
		var kit = Star._kit_page(_game)
		kit.close_guide()
		kit.show_page(0)
		kit.close_guide()
		kit.show_page(0)
		return
	if spec.get("camp", "") == "cargo":
		preload("res://tests/ui/test_cargo_01_ui.gd")._open(flow)
		flow._go(GameFlow.Screen.META)
		_game.base().show_tab("commissions")
		_game.base().close_guide()
		_game.base().commission_panel().show_sub("cargo")
		return
	if spec.has("camp"):
		flow.meta.tech_levels[spec["camp"]] = 1
		flow.meta.set({"board_stack": "stack_level", "bag_strap": "strap_level"}.get(spec["camp"], "stack_level"), 1 if spec["camp"] != "stagger" else 0)
		var s = Star._kit_page(_game)
		s.close_guide()
		if spec["camp"] != "bag_strap":
			for id: StringName in [&"shortsword", &"round_shield"]:
				s.board.try_add(flow.items.create(id) if flow.items.has_method("create") else ItemInstance.create(flow.items.get_def(id)), true)
		s.show_page(2)
		s.close_guide()
		s.show_page(1)
		s.close_guide()
		s.show_page(1)
		return
	if spec.has("run"):
		_on_map(flow, spec["run"])
		return
	var why := NodeTrial.enter(flow, spec)
	if why != "":
		print("SCRIPT ERROR: ", spec, why)


## 真地图上的几样
func _on_map(flow: GameFlow, what: String) -> void:
	S.pass_tutorials(flow)
	for ch: ChapterDef in flow.chapters:
		flow.meta.grant_unlock(StringName("main:" + String(ch.id)))
	flow.meta.core_clears.append(&"sunken_mine")
	flow.next_weather = &"fog" if what == "weather" else &""
	flow.next_night = what == "night"
	var run := flow.begin(flow.chapter_of(&"moving_day" if what == "side" else &"free_mode"), null, 5, [] as Array[int], null, [], flow.difficulties[0] if what == "trophy" else null, &"small")
	run.ways_out = true
	flow.pick_spawn(run.map.entry_ids[0])
	S.settle(flow)
	var lv := LevelModule.of(run)
	while lv != null and lv.pending() > 0:
		lv.pick(0)
	run.board.try_add(ItemInstance.create(flow.items.get_def(&"bag_leather")), true)
	match what:
		"wagon":
			run.wagon = {"node": run.travel.available_moves()[0], "until": 20, "seen": true}
		"smoke":
			run.board.try_add(ItemInstance.create(flow.items.get_def(SignalSmoke.ITEM)), true)
		"bag":
			run.board.try_add(ItemInstance.create(flow.items.get_def(&"hand_bell")), true)
			_game.base().toggle_bag()
		"trophy":
			run.boss_cleared = true
			run.tally["boss_won"] = 1
			flow._flush()
		"relic":
			S.activate(run, &"war_pack")
			run.board.try_add(ItemInstance.create(flow.items.get_def(&"relic_plate_1")), true)
			_game.base().toggle_bag()
		"link":
			L._win(flow)


func _process(_d: float) -> bool:
	_f += 1
	if _f % 45 == 25 and _i >= 0 and SPECS[_i].has("run") and _game.base().has_method("_after_move"):
		_game.base().close_level_pick()
		_game.base()._after_move()     # 等人落定、转场走完
	if _f % 45 != 0:
		return false
	if _i >= 0:
		var note := FirstMetNote._current if is_instance_valid(FirstMetNote._current) else null
		print(_i, " ", SPECS[_i], " → ", note.id if note != null else &"-", " ", note.get_global_rect() if note != null else Rect2())
		root.get_texture().get_image().save_png("%s/%s_%02d.png" % [_args[0], "_".join(_args.slice(1)) if _args.size() > 1 else "zh", _i])
	_i = maxi(_i + 1, _from)
	if _i >= _to:
		quit()
		return true
	_start(SPECS[_i])
	return false

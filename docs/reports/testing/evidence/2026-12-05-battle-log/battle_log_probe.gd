extends SceneTree
## 443: battle log panel rows. Args: <outdir>
## Walks a fresh run to the first fight, shoots the log panel mid-fight and at the end.
const GF := preload("res://tests/run/test_game_flow.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "battle_log_probe"
var out := ""
var speaker := "ordinary"
var _game: Node
var _f := 0
var _screen = null
var _shots := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")     # small / medium / large
	if tier != "":
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	var p := Support.paths(PREFIX)
	Support.cleanup(PREFIX)
	_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
	_game.save_path = p["run"]
	_game.meta_path = p["meta"]
	_game.settings_path = p["settings"]
	root.add_child(_game)
	current_scene = _game


func _walk() -> void:
	var c := GF._content()
	var kit := GF._loadout(c, &"standard")
	var found := GF._seed_with(c, &"battle", kit.items)
	var flow: GameFlow = _game.flow
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	flow.chapters = [c.chapter] as Array[ChapterDef]
	print("PROBE begin=", flow.begin(c.chapter, kit, int(found["seed"]), [] as Array[int], null), " base=", _game.base())
	var map = _game.base()
	map.pick_spawn(int(found["entry"]))
	map.step(int(found["next"]))
	var pre = _game.overlay()
	pre.start_battle()
	_screen = _game.overlay()
	print("PROBE screen=", _screen.screen if _screen != null else -1)


func shot(n: String) -> void:
	_shots += 1
	var img := root.get_texture().get_image()
	if img != null and out != "": img.save_png("%s/%s_%02d_%s.png" % [out, speaker, _shots, n])


func _process(_d: float) -> bool:
	_f += 1
	if _f == 3:
		_walk()
	if _f < 4:
		return false
	if _screen == null:
		return true
	var view: BattleView = _screen.view()
	if _f == 20:
		print("PROBE plan=", _screen.barks().map(func(p): return "%.1f %s %s" % [p["time"], p["key"], (p["line"] as BarkLine).text]))
		view.release(BattleView.HOLD_INTRO)
		view.release(BattleView.HOLD_COACH)
		view.set_speed(1.0)
	if _f == 90: shot("early")
	if _f == 200:
		var b := view.log_box()
		print("PROBE log box=", b.get_global_rect(), " ticker=", view.ticker().get_global_rect(), " rows=", view.ticker_rows(), " lh=", view._ticker_line_height(), " font=", view.ticker().get_theme_font_size("normal_font_size"))
		shot("mid")
	if _f == 400:
		view.skip_to_end()
	if _f == 430:
		shot("end")
		Support.cleanup(PREFIX)
		return true
	return false

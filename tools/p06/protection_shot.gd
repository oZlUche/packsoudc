extends SceneTree
## P06-2 牺牲匣 / 旧背包截图（隔离存档 `user://test_shotp06p_*`，试验开关在本工具里打开，不改设置文件）：
## 新局 → 开局弹窗（三只试验包在地上）→ 匣和旧背包放上棋盘、两件小东西放进匣、地上一件名单里的装备 → 背包页 → 战败
## → 结算账单（牺牲匣送回 / 回包架 / P06-3 遗失行囊）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/protection_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "shotp06p"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _c


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	DisplayServer.window_set_size(Vector2i(1600, 1000))
	GameDirector.fades_allowed = false
	var t := OS.get_environment("PACKSDC_TEXT_SIZE")
	if t != "":
		tier = t
		UiTheme.pinned_text_size = StringName(t)
		UiTheme.set_text_size(StringName(t))


func shot(n: String) -> void:
	var p := "%s/p06_protect_%s_%s_%s.png" % [out, lang, tier, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func _ground(id: StringName) -> ItemInstance:
	for raw in _run.storage.items():
		if (raw as ItemInstance).def.id == id:
			return raw
	return null


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_c = NodeScreens._content()
		Support.cleanup(PREFIX)
		_game = (load("res://ui/game/game.tscn") as PackedScene).instantiate()
		_game.save_path = String(Support.paths(PREFIX)["run"])
		_game.meta_path = String(Support.paths(PREFIX)["meta"])
		_game.settings_path = String(Support.paths(PREFIX)["settings"])
		root.add_child(_game)
		UiText.lang = lang
		_flow = _game.flow
		_flow.settings.p06_entrust = true
		_flow.chapters = [_c.chapter] as Array[ChapterDef]
		_flow.player_baseline = CombatantBaseline.with_hp(10000.0)
		_flow.meta.coach_seen.append(String(_c.chapter.coach_for(&"map")))
		_run = _flow.begin(_c.chapter, NodeScreens._kit(_c), 1)
		_map = _game.base()
		if _map.rules_open():
			_map.close_rules()
		if _run.phase == RunState.Phase.PICK_SPAWN:
			_map.pick_spawn(_run.map.entry_ids[0])
	if _f == 12:
		var lp = _map.level_pick_panel()
		if lp != null:
			lp.choose(0)
		var co = _map.coach()
		if co != null:
			co.queue_free()
	if _f == 20:
		shot("1_gift")
		_map.close_gifts()
		var box := _ground(Protect.BOX)
		var old := _ground(Protect.OLD)
		print("WEAR ", Protect._wear(_run, box), " ", Protect._wear(_run, old))
		var d1: ItemDef = Protect._small(_c)
		var d2: ItemDef = Protect._small(_c, [d1.id])
		print("INTO ", Protect._into(_run, Entrust._on_ground(_run, d1), box), " ", Protect._into(_run, Entrust._on_ground(_run, d2), box))
		var gear: Array = P06LostPack.load_rules()["eligible"]     # P06-3：地上再放一件名单里的装备，战败后进遗失行囊
		var g := Entrust._on_ground(_run, _c.items.get_def(StringName(gear[0])))
		_flow.lost_pack_rules = {"eligible": [String(g.def.id)], "chances": 3}
		_map = _game.base()
		_map.toggle_bag()
	if _f == 30:
		shot("2_bag")
		_map.toggle_bag()
		print("FAIL ", _run.fail(&"p06_shot"))
		_flow.resume()
	if _f == 200:
		shot("3_ledger")
		Support.cleanup(PREFIX)
		quit(0)
	return false

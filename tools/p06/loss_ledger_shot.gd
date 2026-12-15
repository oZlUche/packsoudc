extends SceneTree
## P06-3B 战败页「逐件去向」截图（隔离存档 `user://test_shotp063b_*`，试验开关在本工具里打开，不改设置文件）：
## 新局 → 匣上棋盘、两件小东西进匣（一件远程托付、一件留匣）、地上一件名单装备（进遗失行囊）、再撒三十件别的（长清单）
## → 战败 → 1 账单 → 2 展开明细 → 3 滚到底（打印最后一行是否完整可见）。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/p06/loss_ledger_shot.gd -- <outdir> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "shotp063b"
var out := ""
var lang := "zh"
var tier := "medium"
var _f := 0
var _game: Node
var _flow: GameFlow
var _map: Node
var _run: RunState
var _c
var _screen: Node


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
	var p := "%s/p06_loss_%s_%s_%s.png" % [out, lang, tier, n]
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
		_map.close_gifts()
		var box := _ground(Protect.BOX)
		print("WEAR ", Protect._wear(_run, _ground(GameFlow.MESSENGER_ID)), " ", Protect._wear(_run, box))
		var d1: ItemDef = Protect._small(_c)
		var d2: ItemDef = Protect._small(_c, [d1.id])
		var a := Entrust._on_ground(_run, d1)
		print("INTO ", Protect._into(_run, a, box), " ", Protect._into(_run, Entrust._on_ground(_run, d2), box))
		var plan := _flow.remote_entrust_plan(a.uid)
		print("ENTRUST ", _flow.remote_entrust(a.uid, String(plan.get("key", ""))))
		var gear: Array = P06LostPack.load_rules()["eligible"]
		var g := Entrust._on_ground(_run, _c.items.get_def(StringName(gear[0])))
		_flow.lost_pack_rules = {"eligible": [String(g.def.id)], "chances": 3}
		var n := 0
		var ids: Array = _c.items.all_ids()
		ids.sort()
		for id in ids:
			var d: ItemDef = _c.items.get_def(id)
			if d.is_bag or not MetaState.keeps(d) or d.id == g.def.id:
				continue
			Entrust._on_ground(_run, d)
			n += 1
			if n >= 30:
				break
		print("FAIL ", _run.fail(&"p06_shot"))
		_flow.resume()
	if _f == 200:
		_screen = _game.base()
		_screen.ledger().reveal_all()
	if _f == 210:
		shot("1_ledger")
		_screen.detail_toggle().pressed.emit()
	if _f == 220:
		shot("2_detail")
		var sc: ScrollContainer = _screen.detail_scroll()
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)
	if _f == 230:
		var sc: ScrollContainer = _screen.detail_scroll()
		var rows: Node = _screen.detail_panel().find_child("Rows", true, false)
		var last := rows.get_child(rows.get_child_count() - 1) as Control
		var seen := Rect2(sc.global_position, sc.size).grow(1.0).encloses(last.get_global_rect())
		print("LAST_VISIBLE ", seen, " rows=", rows.get_child_count(), " text=", (last as Label).text)
		shot("3_bottom")
		Support.cleanup(PREFIX)
		quit(0)
	return false

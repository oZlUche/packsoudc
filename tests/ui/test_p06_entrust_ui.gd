## P06-1 信使托付屏（ui/game/messenger_screen.gd）：试验开关开着时，地图上背包右键生效的信使背囊 →「远程托付」→ 叠层；
## 选一件只读预览（托付格上框出落点、写已交几件 / 占几格 / 剩几次 / 拿不回来），【取消】什么都不动，【确认送出】才移交。
## 中英 × 小中大：按键不截字、都在屏幕里
extends RefCounted

const GAME := "res://ui/game/game.tscn"
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const SafeTests := preload("res://tests/run/test_safe.gd")
const PREFIX := "p06_entrust_ui"


## 开一局（试验开关开着）、出生、信使背囊放进棋盘。返回 {game, flow, run, bag}；开不了 game = null
static func _game(root: Window, on: bool = true) -> Dictionary:
	var c = NodeScreens._content()
	Support.cleanup(PREFIX)
	var game = (load(GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(PREFIX)["run"])
	game.meta_path = String(Support.paths(PREFIX)["meta"])
	game.settings_path = String(Support.paths(PREFIX)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.settings.p06_entrust = on
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var run := flow.begin(c.chapter, NodeScreens._kit(c), 1)
	if run == null:
		game.queue_free()
		return {"game": null}
	flow.pick_spawn(run.map.entry_ids[0])
	var bag: ItemInstance = null
	for raw in run.storage.items():
		if (raw as ItemInstance).def.id == GameFlow.MESSENGER_ID:
			bag = raw
	if bag != null:
		run.equip(bag.uid)
	return {"game": game, "flow": flow, "run": run, "bag": bag}


static func _end(s: Dictionary) -> void:
	if s.get("game") != null:
		(s["game"] as Node).queue_free()
	Support.cleanup(PREFIX)


static func _action(panel, uid: int, id: StringName) -> ItemActions.Action:
	for a in panel.board_actions(uid):
		if (a as ItemActions.Action).id == id:
			return a
	return null


static func frame_messenger_flow(t: TestCase, root: Window) -> void:
	t.begin("P06-1 · 信使托付屏：背包右键生效的背囊 →【远程托付】→ 叠层；选一件只读预览；取消不动；确认才送出、封存、记次；用完键灰、写原因；开关关着没有这一项")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var s := _game(root)
		if s["game"] == null or s["bag"] == null:
			t.check(false, "%s：开局、地上有信使背囊" % lang)
			_end(s)
			continue
		var flow: GameFlow = s["flow"]
		var run: RunState = s["run"]
		var bag: ItemInstance = s["bag"]
		var game = s["game"]
		var map_screen = game.base()
		map_screen.toggle_bag()
		var panel = map_screen.bag_panel()
		t.not_null(panel, "%s：打开背包" % lang)
		if panel == null:
			_end(s)
			continue
		var act := _action(panel, bag.uid, &"remote_entrust")
		t.check(act != null and act.enabled, "%s：右键信使背囊有【远程托付】，能按" % lang)
		var plain: ItemInstance = null
		for raw in run.board.items():
			if not (raw as ItemInstance).def.is_bag and plain == null:
				plain = raw
		t.eq(_action(panel, plain.uid, &"remote_entrust"), null, "%s：别的东西没有这一项" % lang)
		act.run.call()
		t.check(not map_screen.bag_open() and flow.screen == GameFlow.Screen.MESSENGER, "%s：背包收起、开信使托付屏" % lang)
		var screen = game.overlay()
		t.check(screen is MessengerScreen, "%s：叠层是信使托付屏" % lang)
		if not (screen is MessengerScreen):
			_end(s)
			continue
		var ms := screen as MessengerScreen
		var before := JSON.stringify(run.to_dict())
		t.check(ms.send_key().disabled and ms.cancel_key().disabled, "%s：还没选：两颗键都灰" % lang)
		ms.pick(plain.uid)
		t.eq(ms.plan()["why"], "", "%s：选了能送的一件" % lang)
		var drawn: Array = ms.safe_view()._preview_cells.map(func(c: Vector2i) -> Vector2i: return c + ms.safe_view()._preview_origin)
		t.check(ms.safe_view().preview_ok() and drawn == ms.plan()["cells"], "%s：托付格上框出的格正是它的落点（%s）" % [lang, drawn])
		var info := ms.info_text()
		t.check(info.contains(UiText.t("entrust_remote.final")) and info.contains(UiText.t("entrust_remote.uses") % 1) and info.contains(Names.of(plain.def)), "%s：写了它、剩 1 次、拿不回来（%s）" % [lang, info])
		t.check(not ms.send_key().disabled and not ms.cancel_key().disabled, "%s：两颗键都能按" % lang)
		t.eq(JSON.stringify(run.to_dict()), before, "%s：看了不动这一局" % lang)
		ms.cancel()
		t.check(ms.picked() == -1 and ms.send_key().disabled and not ms.safe_view().preview_ok(), "%s：取消：放下选择、框没了" % lang)
		t.eq(JSON.stringify(run.to_dict()), before, "%s：取消什么都不动" % lang)
		ms.pick(plain.uid)
		t.eq(ms.confirm(), "", "%s：确认送出" % lang)
		var sm := SafeModule.of(run)
		t.check(sm.is_sealed(plain.uid) and not run.board.has_item(plain.uid) and sm.remote_used == 1, "%s：封存、离开棋盘、记一次" % lang)
		t.check(ms.send_key().disabled and ms.why_label().text == UiText.t("entrust_remote.why_no_uses"), "%s：用完：确认键灰、写原因" % lang)
		t.check(bool(ms.safe_view().dim_filter.is_valid()) and not bool(ms.safe_view().dim_filter.call(plain)), "%s：送出的在托付格里压灰" % lang)
		t.check(ms.to_map() and flow.screen == GameFlow.Screen.MAP, "%s：收起回地图" % lang)
		map_screen = game.base()
		map_screen.toggle_bag()
		var again = _action(map_screen.bag_panel(), bag.uid, &"remote_entrust")
		t.check(again != null and not again.enabled and again.reason == UiText.t("entrust_remote.why_no_uses"), "%s：再右键：键灰、写用完了" % lang)
		map_screen.toggle_bag()
		_end(s)
		var off := _game(root, false)
		if off["game"] != null:
			var m2 = (off["game"]).base()
			m2.toggle_bag()
			var bag2: ItemInstance = null
			for raw in (off["run"] as RunState).board.items():
				if (raw as ItemInstance).def.is_bag and bag2 == null:
					bag2 = raw
			t.check(off["bag"] == null and (bag2 == null or _action(m2.bag_panel(), bag2.uid, &"remote_entrust") == null), "%s：开关关着：不发背囊、右键没有这一项" % lang)
		_end(off)
	UiText.lang = keep


static func frame_messenger_fit(t: TestCase, root: Window) -> void:
	t.begin("P06-1 · 信使托付屏中英 × 小中大：取消、确认送出不截字，键和说明都在屏幕里")
	var keep_lang := UiText.lang
	var keep_size := UiTheme.text_size
	for lang in ["zh", "en"]:
		for tier in [&"small", &"medium", &"large"]:
			UiText.lang = lang
			UiTheme.set_text_size(tier)
			var tag := "%s %s" % [lang, tier]
			var s := _game(root)
			if s["game"] == null or not (s["flow"] as GameFlow).open_remote_entrust():
				t.check(false, "%s：开信使托付屏" % tag)
				_end(s)
				continue
			var ms := (s["game"]).overlay() as MessengerScreen
			for raw in (s["run"] as RunState).board.items():
				if not (raw as ItemInstance).def.is_bag:
					ms.pick((raw as ItemInstance).uid)
					break
			for _i in 6:
				_lay_out(ms)
			var view := root.get_visible_rect()
			for key in [ms.cancel_key(), ms.send_key()]:
				var b := key as Button
				var fnt := b.get_theme_font("font")
				var w := fnt.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, b.get_theme_font_size("font_size")).x
				t.check(b.size.x > 0.0 and w <= b.size.x + 0.5, "%s「%s」：字宽 %.0f ≤ 键宽 %.0f" % [tag, b.text, w, b.size.x])
				t.check(view.encloses(b.get_global_rect()), "%s「%s」在屏幕里 %s" % [tag, b.text, b.get_global_rect()])
			var info := ms.find_child("Info", true, false) as Control
			t.check(info != null and view.encloses(info.get_global_rect()), "%s：说明在屏幕里" % tag)
			_end(s)
	UiText.lang = keep_lang
	UiTheme.set_text_size(keep_size)


## 手动排版：自动换行的字按眼下的宽度重算高度，容器重新摆
static func _lay_out(n: Node) -> void:
	if n is Label:
		(n as Label).update_minimum_size()
	if n is Container:
		n.notification(Container.NOTIFICATION_SORT_CHILDREN)
	for c in n.get_children():
		_lay_out(c)

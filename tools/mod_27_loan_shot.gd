extends SceneTree
## MOD-27 截图（隔离存档 `user://mod_27_loan_shot_*`，原配置「每趟借包」在本工具里开、开发覆盖只在内存，不改设置文件）：
## 魔法废墟开局页布鲁图斯 → 1 开着：三只借包 → 2 开发覆盖关后真实鼠标点「卸下」C：拒绝、棋盘不动、框里写一句 →
## 3 用开着时拿的出发判定提交：拒绝，按有效值重摆（没有借包、自有包摆上）→ 4 真实鼠标点「继续」、挑旗 → 5 真实鼠标点「出发」：进局，不记趟。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --script res://tools/mod_27_loan_shot.gd -- <outdir> [zh|en]
const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_16/mod16_loan_keys.gd")
const PREFIX := "mod_27_loan_shot"
var out := ""
var lang := "zh"
var _f := 0
var _g: Node
var _flow: GameFlow
var _setup
var _tk: Dictionary = {}
var _md5 := ""
var _bad := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	if args.size() > 1: lang = args[1]
	DirAccess.make_dir_recursive_absolute(out)
	GameDirector.fades_allowed = false


func shot(n: String) -> void:
	var p := "%s/mod27_%s_%s.png" % [out, lang, n]
	root.get_texture().get_image().save_png(p)
	print("SHOT ", p)


func check(ok: bool, what: String) -> void:
	print(("OK  " if ok else "BAD ") + what)
	if not ok:
		_bad += 1


func _find(n: Node, id: String) -> Control:
	if n.name == id and n is Control and (n as Control).is_visible_in_tree():
		return n
	for c in n.get_children():
		var r := _find(c, id)
		if r != null:
			return r
	return null


func click(c: Control) -> void:
	var pos: Vector2 = root.get_final_transform() * (c.get_screen_transform() * (c.size / 2.0))
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = pos
		e.global_position = pos
		Input.parse_input_event(e)


func _loans() -> Array:
	var o: Array = []
	for it in _setup.board.items():
		if P07ExpeditionBags.is_loan(it):
			o.append(P07ExpeditionBags.slot_of(it))
	o.sort()
	return o


func _trips() -> int:
	return int((_flow.meta.expedition_bags.get("trips", {}) as Dictionary).get("brutus", 0))


func _process(_d: float) -> bool:
	_f += 1
	if _f == 5:
		_g = Formal.game(root, PREFIX)
		_flow = _g.flow
		_flow.settings.expedition_bags = true
		_md5 = FileAccess.get_md5(_flow.settings_path)
		_flow.meta.coach_seen.append("god_pick")
		UiText.lang = lang
		_flow.new_run()
		_setup = _g.base()
		for i in _setup._chapters.size():
			if _setup._chapters[i].id == &"free_mode":
				_setup.choose_chapter(i)
		for i in _setup._characters.size():
			if _setup._characters[i].id == &"brutus":
				_setup.choose_character(i)
		_setup.show_page(1)
		_setup.close_guide()
	if _f == 20:
		shot("1_on")
		check(_loans() == ["A", "B", "C"], "开着：借包 A/B/C")
		_tk = _setup.loan_ticket()
		_flow.loan_dev = {K.KEY: false}
		var k := _find(root, "Unload_C")
		check(k != null, "找到「卸下」C 键")
		if k != null:
			click(k)
	if _f == 30:
		var k := _find(root, "UnloadConfirm")
		if k != null:
			click(k)
	if _f == 40:
		shot("2_box_refused")
		check(_loans() == ["A", "B", "C"], "开发覆盖关：卸下被拒，棋盘不动")
		var r: Dictionary = _setup.submit(_tk)
		check(not bool(r["ok"]) and String(r["why"]) == "switch", "旧判定提交：拒绝（switch）")
	if _f == 55:
		shot("3_relaid")
		check(_loans().is_empty() and _setup.loans_box() == null and not _setup.board.bags().is_empty(), "重摆：没有借包，自有包摆上")
		check(_setup._enter_btn != null, "找到「继续」键")
		click(_setup._enter_btn)
	if _f == 70:
		var ids: Array = _setup._preview.entry_ids() if _setup._preview != null else []
		check(not ids.is_empty() and _setup.pick_spawn(int(ids[0])), "地图页挑一面旗（点旗 = pick_spawn）")
	if _f == 80:
		shot("4_map")
		click(_setup._enter_btn)
	if _f == 95:
		if _flow.screen == GameFlow.Screen.EVENT and bool(_flow.last_payload.get("briefing", false)):
			_flow.close_briefing()
	if _f == 110:
		shot("5_departed")
		check(_flow.run != null and _trips() == 0, "鼠标出发：进局，不记趟")
		check(_flow.settings.expedition_bags and FileAccess.get_md5(_flow.settings_path) == _md5, "内存原配置仍开，设置文件一字不动")
		if is_instance_valid(_g):
			_g.free()
		Support.cleanup(PREFIX)
		quit(0 if _bad == 0 else 1)
	return false

## GATE-01 截图：九位站在门口、说话那一页、挑一件、猜孩子、听一段；图鉴的曲子；地图上的两处字。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/gate_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const R := preload("res://tests/run/test_gate_01.gd")
const PREFIX := "gate01_shot"
var _dir := "/tmp"
var _lang := "zh"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0]
	_lang = a[1]
	_go()


func _shot(name: String, frames: int = 30) -> void:
	for i in frames:
		await process_frame
		for c in root.find_children("*", "CoachOverlay", true, false) + root.find_children("FirstUseGuide*", "", true, false):
			c.queue_free()
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [_dir, name, _lang])


func _go() -> void:
	await process_frame
	var game: Node = Setup._game(root, PREFIX)
	var f: GameFlow = game.flow
	UiText.lang = _lang
	S.pass_tutorials(f)
	f.meta.funds = 3000
	f.meta.callers["n"] = 1
	f.meta.grant_unlock(&"main:sunken_mine")
	for id: StringName in [&"ration", &"meat_scrap", &"broadsword", &"round_shield", &"buckler", &"hand_axe", &"short_bow"]:
		if f.items.get_def(id) != null:
			R._hold(f, id)
	var meta: Node = null
	for id: StringName in GateCallers.ROWS:
		GateCallers.come(f.meta, id, 5, [&"free_mode"] as Array[StringName], f.items)
		f._go(GameFlow.Screen.META)
		meta = game.base()
		meta.show_tab("expedition")
		if id in [GateCallers.LOST, GateCallers.TWINS, GateCallers.CAT]:
			await _shot("camp_" + String(id))
		meta.show_caller()
		await _shot("talk_" + String(id))
		var body: Node = meta.caller_sheet().find_child("CallerBody", true, false)
		if id == GateCallers.SMITH:
			body.choose("give", GateCallers.GEAR)
			await _shot("pick")
		elif id == GateCallers.TWINS:
			body.choose("bet")
			await _shot("twins")
		elif id == GateCallers.SINGER:
			body.choose("hear")
			await _shot("song")
		elif id == GateCallers.LOST:
			body.choose("lot")
			await _shot("lot")
			meta.close_camp_gift()
		meta.close_caller()
	meta.show_tab("codex")
	meta.show_codex_filter("songs")
	await _shot("codex")
	f.meta.callers["next"] = {"kit": 1, "elite": "sunken_mine"}
	f.begin(f.chapter_of(&"sunken_mine"), null, 5)
	if f.run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(f.run.map.entry_ids[0])
	for i in 3:
		for b in root.find_children("*", "Button", true, false):
			if b.is_visible_in_tree() and b.text.contains(UiText.t("arrive.ok")):
				b.pressed.emit()
		if i == 1:
			S.skip_opening_pick(game.base(), f.run)
		await _shot("map", 60)
	S.cleanup(PREFIX)
	quit()

## CARGO-01 截图：委托板「捎货」的两种样子、出征页棋盘上的货和悬浮窗、地图上的收货点、送到弹出来的那页、结算页。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/cargo_01_shot.gd -- <输出目录> <zh|en>
extends SceneTree

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const TF := preload("res://tests/ui/test_faction_specialty.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const PREFIX := "cargo01_shot"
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
	J._open_all(f.meta, 25)
	for id: StringName in Cargo.ROWS:
		f.meta.commissions.arrived[String(Cargo.faction_of(id))] = 0
	for id: StringName in Cargo.ROWS:
		f.meta.set_flag(StringName("arrival_seen_" + String(Cargo.faction_of(id))), 1)
	for n in 12:     # 找一趟轮到鸡蛋的
		f.meta.runs = n
		if String(f.cargo_offer()["id"]) == "cargo_eggs":
			break
	f._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("commissions")
	meta.commission_panel().show_sub("cargo")
	await _shot("board_offer")
	f.take_cargo()
	meta.commission_panel().show_sub("cargo")
	await _shot("board_taken")
	meta.commission_panel().last_sub = "story"
	f.meta.cargo = {"id": "cargo_eggs", "chapter": "free_mode"}
	var setup = TF._setup(game)
	setup.show_page(1)
	var goods: ItemInstance = setup.board.items().filter(func(i: ItemInstance) -> bool: return Cargo.is_cargo(i))[0]
	await _shot("setup")
	setup.close_god_book()
	var tip := HoverTip.new()
	tip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	setup.add_child(tip)
	tip.set_process(false)
	goods.state[Cargo.HURT] = 2
	tip.show_item(ItemTooltip.describe_full(goods, setup.board), Vector2(1100, 500), Rect2(), goods.def)
	setup.board.touch()
	await _shot("setup")
	goods.state.erase(Cargo.HURT)
	tip.queue_free()
	f.next_run_seed = 5
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	S.depart(setup)
	S.skip_opening_pick(game.base(), f.run)
	var mod := CargoModule.of(f.run)
	var view = game.base()._view
	view.zoom = 0.45
	view.center()
	await _shot("map_tag")
	goods = mod.item()
	goods.state[Cargo.HURT] = 2
	f.run.travel.start_at(mod.to)
	mod._arrive(mod.to)
	game.base()._sync_station()
	await _shot("sheet")
	game.base().pick_cargo(0)
	f.run.force_extract()
	f.resume()
	await _shot("result", 300)
	S.cleanup(PREFIX)
	quit()

## FIELD-01 截图：苗圃摆着四样摆件、堆肥在选、「摆件」一栏；垦户社的声望刻度。
##     xvfb-run -a -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1600x1000 \
##         --script res://tools/field_01_shot.gd -- <输出目录> <zh|en>
extends CliTool

const M := preload("res://tests/meta/test_field_01.gd")
const M3 := preload("res://tests/meta/test_faction03.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")

var _out := "user://field_01"
var _lang := "zh"
var _screen: Control = null
var _flow: GameFlow = null
var _frames := 0
var _stage := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	DirAccess.make_dir_recursive_absolute(_out)


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames < 14:
		return false
	_frames = 0
	for b in root.find_children("*", "Button", true, false):     # 收掉引导和开屏提示
		if (b as Button).is_visible_in_tree() and (b as Button).text in ["知道了", "Got it"]:
			(b as Button).pressed.emit()
			return false
	_stage += 1
	match _stage:
		1:
			UiText.lang = _lang
			var t := TestCase.new()
			_flow = M._flow(t)
			var f := _flow
			M._put(t, f, FieldGear.JAR, Vector2i(1, 1))
			M._put(t, f, FieldGear.HIVE, Vector2i(2, 1))
			M._put(t, f, FieldGear.COMPOST, Vector2i(1, 2))
			M._put(t, f, FieldGear.SCARECROW, Vector2i(3, 2))
			M._sow(t, f, &"wild_scallion", Vector2i(0, 2))
			M._sow(t, f, &"mountain_yam", Vector2i(2, 2))
			M._sow(t, f, &"red_berry_cluster", Vector2i(0, 0))
			M._sow(t, f, &"mint_bundle", Vector2i(2, 0))
			for k in 3:
				Nursery.advance(f.meta, "s%d" % k)
			M._sow(t, f, &"honeydew", Vector2i(-1, -1), 0, 1)
			for id in [&"turnip", &"game_meat", &"golden_wheat", &"black_bean"]:
				M3.t_add(f, id)
			_screen = W178._screen(f, root)
			_screen.show_tab("nursery")
			_screen.nursery_panel().group = &"gear"
			_screen.nursery_panel().refresh()
		2:
			_save("field")
			(_screen.nursery_panel().find_child("Compost", true, false) as Button).pressed.emit()
		3:
			_save("compost")
			(_screen.nursery_panel()._body.get_parent().get_parent() as ScrollContainer).scroll_vertical = 2000
		4:
			_save("slips")
			_screen.show_tab("commissions")
			_screen.commission_panel().show_sub("reputation")
			_screen.commission_panel().show_faction(&"growers")
		5:
			_save("standing")
			_screen.free()
			finish(0)
			return true
	return false


func _save(what: String) -> void:
	var path := "%s/%s-%s.png" % [_out, what, _lang]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)

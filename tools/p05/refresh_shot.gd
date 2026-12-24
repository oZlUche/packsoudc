## P05-4 探针：铁匠铺「词条刷新」页签截图 —— 选件、看报价（大魔导杖刷贴边 → 留白）、付费后新旧并排、重进基地恢复待选、留旧后、换新后。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p05/refresh_shot.gd -- <输出目录> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。只读：用测试存档路径，结束删掉
extends CliTool

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
var _frames := 0
var _out := "user://"
var _lang := "zh"
var _tier := "medium"
var _f: GameFlow = null
var _s: Control = null
var _staff: ItemInstance = null
var _steps: Array[String] = ["list", "quote", "paid", "resume", "kept", "taken"]
var _i := 0


func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		_out = args[0]
	if args.size() > 1:
		_lang = args[1]
	DirAccess.make_dir_recursive_absolute(_out)
	UiText.lang = _lang
	var tier := OS.get_environment("PACKSDC_TEXT_SIZE")
	if tier != "":
		_tier = tier
		UiTheme.pinned_text_size = StringName(tier)
		UiTheme.set_text_size(StringName(tier))
	UiTheme.install()
	root.size = Vector2i(1600, 900)
	_f = W178._flow()
	_f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	_f.derive_techs()
	_f.smith_recipes = SmithRecipeDef.load_all()
	_f.meta.funds = 1000
	_f.meta.dust = 1000
	_staff = R._staff(_f.items, ["flat", "pct", "edge"])
	_staff.uid = _f.meta.allocate_uid()
	_f.meta.warehouse.try_add(_staff, true)
	var two := R._staff(_f.items, ["flat", "pct"])
	two.uid = _f.meta.allocate_uid()
	_f.meta.warehouse.try_add(two, true)
	_f.save_meta()
	_s = W178._screen(_f, root)
	_s.show_tab("smithy")
	_s.smithy_panel().show_group("refresh")


func _box() -> RefreshBox:
	return _s.smithy_panel().refresh_box()


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames % 8 == 1:
		if _i >= _steps.size():
			W178._cleanup()
			finish(0)
			return true
		match _steps[_i]:
			"list":
				_box().pick_item(_staff.uid)
				_s.smithy_panel().rebuild()
			"quote":
				_box().pick_slot(2)
			"paid":
				print("PAY ", _box().confirm())
			"resume":
				_s.queue_free()
				_s = W178._screen(_f, root)
			"kept":
				print("KEEP ", _box().choose(false))
				_box().pick_item(_staff.uid)
				_box().pick_slot(2)
			"taken":
				print("PAY ", _box().confirm())
				print("TAKE ", _box().choose(true))
	elif _frames % 8 == 7:
		var path := "%s/p05_refresh_%s_%s_%d_%s.png" % [_out, _lang, _tier, _i + 1, _steps[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false

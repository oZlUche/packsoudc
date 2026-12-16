## P05-3 探针：铁匠铺卷轴的标准制作做法键（补缺 / 尘制 / 真料 / 混料）截图。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p05/smithy_shot.gd -- <输出目录> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large
## PACKSDC_SHOT=success：能做成的那一屏（绿档长剑，真料够、尘够、仓库里另有一块锁住的钢锭）——
## 真料 / 混料 / 尘制三种报价（实际扣料、工钱、尘、词条提示、自动配料没用的件数），再按真料提交一次拍做成之后
extends CliTool

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
var _frames := 0
var _out := "user://"
var _lang := "zh"
var _tier := "medium"
var _p = null
var _modes: Array = ["", StandardCraft.MODE_DUST, StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED]
var _i := 0
var _success := false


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
	_success = OS.get_environment("PACKSDC_SHOT") == "success"
	var f := W178._flow()
	f.meta.tech_levels = {"bargain": 1, "warehouse": 1, "safe_box": 1, "pack": 1, "market": 0, "smithy": 0}
	f.derive_techs()
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.dust = 30
	if _success:
		f.meta.dust = 500
		for id in [&"steel_ingot", &"tanned_leather"]:
			f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(id), 0), true)
		var locked := ItemInstance.create(f.items.get_def(&"steel_ingot"), 0)
		locked.state[ItemInstance.LOCKED_KEY] = true
		f.meta.warehouse.try_add(locked, true)
		_modes = [StandardCraft.MODE_REAL, StandardCraft.MODE_MIXED, StandardCraft.MODE_DUST, "forged"]
	else:
		f.meta.warehouse.try_add(ItemInstance.create(f.items.get_def(&"iron_ore"), 0), true)
	var s: Control = W178._screen(f, root)
	s.show_tab("smithy")
	_p = s.smithy_panel()
	if _success:
		_p.show_group("blade")
	_p.open_recipe(&"smith_longsword" if _success else &"smith_shortsword")


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames % 8 == 1:
		if _i >= _modes.size():
			W178._cleanup()
			finish(0)
			return true
		if String(_modes[_i]) == "forged":
			_p.pick_mode(StandardCraft.MODE_REAL)
			print("FORGE ", _p.forge(&"smith_longsword"))
		else:
			_p.pick_mode(_modes[_i])
	elif _frames % 8 == 7:
		var name := String(_modes[_i]) if String(_modes[_i]) != "" else "patch"
		var path := "%s/p05_smithy_%s%s_%s_%s.png" % [_out, "ok_" if _success else "", _lang, _tier, name]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_i += 1
	return false

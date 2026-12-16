## P05-6 探针：铁匠铺「词条转移」页签截图 —— 列件、选鸢盾第 2 位、来源列表（两面同名钢圆盾按仓库位置区分）、预览、查看消耗、转移后。
##     xvfb-run -a godot --path . --rendering-driver opengl3 --script res://tools/p05/transfer_shot.gd -- <输出目录> [zh|en]
## 字号：PACKSDC_TEXT_SIZE=small|medium|large。只读：用测试存档路径，结束删掉
extends CliTool

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const T := preload("res://tests/run/test_p05_transfer.gd")
var _frames := 0
var _out := "user://"
var _lang := "zh"
var _tier := "medium"
var _f: GameFlow = null
var _s: Control = null
var _kite: ItemInstance = null
var _steel: ItemInstance = null
var _steps: Array[String] = ["list", "slot", "preview", "review", "done"]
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
	_kite = T._shield(_f.items, T.KITE, [["flat", 1], ["edge", 1]])
	_steel = T._shield(_f.items, T.STEEL, [["flat", 1], ["room", 2]])
	var steel2 := T._shield(_f.items, T.STEEL, [["room", 2]])
	for inst in [_kite, _steel, steel2]:
		(inst as ItemInstance).uid = _f.meta.allocate_uid()
		_f.meta.warehouse.try_add(inst, true)
	_f.save_meta()
	_s = W178._screen(_f, root)
	_s.show_tab("smithy")
	_s.smithy_panel().show_group("transfer")
	_box().pick_item(_kite.uid)
	_s.smithy_panel().rebuild()


func _box() -> TransferBox:
	return _s.smithy_panel().transfer_box()


func tick(_delta: float) -> bool:
	_frames += 1
	if _frames % 8 == 1:
		if _i >= _steps.size():
			W178._cleanup()
			finish(0)
			return true
		match _steps[_i]:
			"slot":
				_box().pick_slot(1)
			"preview":
				_box().pick_source(_steel.uid, 1)
			"review":
				_box().review()
			"done":
				print("DONE ", _box().confirm())
	elif _frames % 8 == 7:
		var path := "%s/p05_transfer_%s_%s_%d_%s.png" % [_out, _lang, _tier, _i + 1, _steps[_i]]
		root.get_texture().get_image().save_png(path)
		print("SHOT ", path)
		_print_keys()
		_i += 1
	return false


## QA-Transfer-Preview：截图那一刻，预览 / 确认键在不在转移纸的可视区（视口底、键底、滚动位置）
func _print_keys() -> void:
	var box := _box()
	var view := box.scroll_box().get_global_rect()
	for key in ["review", "confirm", "cancel"]:
		var b := box.button(key)
		if b == null or not b.is_visible_in_tree():
			continue
		var r := b.get_global_rect()
		print("KEYS %s view_bottom=%.2f key_top=%.2f key_bottom=%.2f inside=%s scroll=%d" % [key, view.end.y, r.position.y, r.end.y,
			str(view.encloses(r)), box.scroll_box().scroll_vertical])

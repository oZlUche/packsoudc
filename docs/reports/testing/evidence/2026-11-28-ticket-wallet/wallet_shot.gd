extends SceneTree
## 券不占仓库格子（作者 2026-11-28）：基地仓库页，券夹（制式券 ×2、精锐券 ×1）。参数 <outdir>
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
var out := ""
var _s: Control
var _f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else "user://"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1920, 1080)
	var f := W178._flow()
	for id in [&"iron_ore", &"copper_ingot"]:
		T110._add(f.meta, f.items, id)
	f.meta.add_ticket(&"ticket_standard", 2)
	f.meta.add_ticket(&"ticket_elite", 1)
	_s = W178._screen(f, root)
	_s.show_tab("warehouse")


func _process(_d: float) -> bool:
	_f += 1
	if _f == 20:
		root.get_texture().get_image().save_png(out + "/wallet.png")
		W178._cleanup()
		return true
	return false

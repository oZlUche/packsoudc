extends SceneTree
## 委托卡：键贴下沿、三种状态纸色、能完成的排前（作者 2026-12-03）。参数 <outdir>
## 剧情页：照抄（没接）、核对药包（接着交货）、收获（接着前往）、远道而来（能完成）、初次奉神（能完成）
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const W1 := preload("res://tests/run/test_commissions_w1_336.gd")
var out := ""
var _s: Control
var _f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var f := W178._flow()
	var b := f.meta.commissions
	W1.unlock(b)
	b.arrived["growers"] = 1
	b.arrived["pantheon"] = 1
	b.rep["growers"] = 10
	b.rep["pantheon"] = 10
	for id in ["greylamp_unsigned_letter", "growers_first_bed", "legion_two_routes", "cartographers_verify_vein", "growers_trial_sow"]:
		b.entries[id] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	b.entries["greylamp_check_medkits"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 1, "keys": [], "times": 0, "pick": "", "seq": 1}
	b.entries["growers_first_harvest"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": 2}
	b.entries["pantheon_arrival"] = {"state": CommissionBook.READY, "stage": 0, "progress": 1, "keys": [], "times": 0, "pick": "", "seq": 3}
	b.entries["pantheon_first_rite"] = {"state": CommissionBook.READY, "stage": 0, "progress": 1, "keys": [], "times": 0, "pick": "", "seq": 4}
	_s = W178._screen(f, root)
	_s.show_tab("commissions")


func _process(_d: float) -> bool:
	_f += 1
	if _f == 6:
		for n in root.find_children("*", "Button", true, false):
			if (n as Button).text == UiText.t("arrive.ok"):
				(n as Button).pressed.emit()
	if _f == 14:
		var img := root.get_texture().get_image()
		img.save_png(out + "/story.png")
		var p = _s.commission_panel()
		for c in p.find_child("StoryGrid", true, false).get_children():
			print("CARD ", c.name, " ", c.size)
		W178._cleanup()
		quit()
	return false

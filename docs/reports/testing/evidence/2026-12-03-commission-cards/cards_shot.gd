extends SceneTree
## 委托卡：键贴下沿、三种状态纸色、能完成的排前（作者 2026-12-03）。参数 <outdir>
## 剧情页：照抄（没接）、核对药包（接着交货）、收获（接着前往）、远道而来（能完成）、初次奉神（能完成）
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const W1 := preload("res://tests/run/test_commissions_w1_336.gd")
var out := ""
## 样图：参数二 = 现状 / A（规整纸卡）/ B（毛边纸错落钉放）/ C（浅石刻牌）
var variant := ""
var paper_png := ""
var _s: Control
var _f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: out = a[0]
	if a.size() > 1: variant = a[1]
	if a.size() > 2: paper_png = a[2]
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
	for id in ["greylamp_permit", "society_permit"]:
		b.entries[id] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	for fid in ["legion", "society", "greylamp"]:
		b.rep[fid] = 30
	NoticeBoard.first_fill(f.meta)
	var posted := NoticeBoard.posted(b)
	if posted.size() > 1:
		f.take_commission(StringName(posted[0]))
		f.take_commission(StringName(posted[1]))
	_s = W178._screen(f, root)
	_s.show_tab("commissions")


func _process(_d: float) -> bool:
	_f += 1
	if _f == 6:
		for n in root.find_children("*", "Button", true, false):
			if (n as Button).text == UiText.t("arrive.ok"):
				(n as Button).pressed.emit()
	if _f == 8 and variant != "":
		_restyle()
	if _f == 14:
		root.get_texture().get_image().save_png(out + "/story%s.png" % ("" if variant == "" else "_" + variant))
		var p = _s.commission_panel()
		for c in p.find_child("StoryGrid", true, false).get_children():
			print("CARD ", c.name, " ", c.size)
		p.show_sub("regular")
	if _f == 22:
		root.get_texture().get_image().save_png(out + "/regular%s.png" % ("" if variant == "" else "_" + variant))
		W178._cleanup()
		quit()
	return false


func _restyle() -> void:
	var p = _s.commission_panel()
	var grid: Node = p.find_child("StoryGrid", true, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	(grid as GridContainer).add_theme_constant_override("h_separation", 16)
	(grid as GridContainer).add_theme_constant_override("v_separation", 18)
	for box in grid.get_children():
		var card := (box as Node).get_child(0) as PanelContainer
		match variant:
			"A":
				var tex := ImageTexture.create_from_image(Image.load_from_file(paper_png))
				var sb := StyleBoxTexture.new()
				sb.texture = tex
				for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
					sb.set_texture_margin(side, 14)
					sb.set_content_margin(side, 22)
				card.add_theme_stylebox_override("panel", sb)
			"B":
				card.pivot_offset = Vector2(185, 10)
				card.rotation_degrees = rng.randf_range(-2.0, 2.0)
				(box as Control).position.y += rng.randf_range(0, 14)
			"C":
				UiTheme.stone(card, UiTheme.ART_STONE_FRAME, 22)

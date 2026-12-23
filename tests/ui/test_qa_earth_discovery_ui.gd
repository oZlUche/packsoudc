## QA-Earth-Discovery 1F：万神院大地页的「奉大地时在选牌处给出」开关，换了存档后旧页面上的开关不改新档。
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const R := preload("res://tests/ui/test_p07_1e_share_route.gd")
const PantheonPanelScript := preload("res://ui/game/pantheon_panel.gd")
const PREFIX := "qa_earth_discovery_ui"


static func frame_stale_chip_other_save(t: TestCase, root: Window) -> void:
	t.begin("QA-Earth-Discovery 1F：旧页面的开关在换档后按下，不改新档的偏好；页面刷新成新档")
	var g := Formal.game(root, PREFIX)
	var f: GameFlow = g.flow
	f.settings.earth_trial = true
	f.faith_defs = FaithDef.load_all()
	f.meta.earth_share = {"discovered": true, "prefer": false}
	var p = PantheonPanelScript.new()
	p.setup(f, PantheonPanelScript.VIEW)
	root.add_child(p)
	var chip: Button = p.find_child("Join", true, false)
	t.not_null(chip, "大地页有开关")
	if chip == null:
		p.free()
		R._free(g)
		return
	# 换档：内存里换成另一份账号
	var other := MetaState.new()
	other.earth_share = {"discovered": true, "prefer": false}
	f.meta = other
	chip.pressed.emit()
	t.eq(other.earth_share, {"discovered": true, "prefer": false}, "旧开关按下：新档偏好不动")
	var now: Button = p.find_child("Join", true, false)
	t.check(now != null and not now.button_pressed, "页面按新档刷新：没按下")
	# 对照：新页面上的开关照常生效
	if now != null:
		now.pressed.emit()
	t.eq(other.earth_share, {"discovered": true, "prefer": true}, "对照：新页面开关照常开")
	p.free()
	R._free(g)

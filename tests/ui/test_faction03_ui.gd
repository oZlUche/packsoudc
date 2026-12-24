## FACTION-03 界面：砧面上的【拼单】、纸条上的【改运输】、苗圃的【留种】【催熟】【轮作】；声望没到就不露
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const M := preload("res://tests/meta/test_faction03.gd")
const Note := preload("res://tests/meta/test_notes_note01.gd")
const P := preload("res://core/meta/nursery_perks.gd")
const D := preload("res://core/meta/logistics_deals.gd")


static func open(t: TestCase, root: Window, rep: int) -> Array:
	var f: GameFlow = M._flow(t, {"note_1": Note._note("legion", "hand_in", {"material": "metal"}, 2, 40)}, rep, rep)
	M._stock(f, M._recipe(f, &"smith_plate_cuirass"))
	return [f, W178._screen(f, root)]


static func _key(from: Node, name_: String) -> Button:
	return from.find_child(name_, true, false) as Button


static func frame_keys(t: TestCase, root: Window) -> void:
	t.begin("FACTION-03 · 界面：三处的键都能点，点了照数变")
	ItemInstance.reset_uid_counter()
	var got := open(t, root, 100)
	var f := got[0] as GameFlow
	var s: Control = got[1]
	s.show_tab("smithy")
	var p = s.smithy_panel()
	p.open_recipe(&"smith_plate_cuirass")
	var sc: ForgeDrawer = p.drawer()
	t.check(sc.options.share_key().visible and sc.options.share_key().text.contains("24"), "拼单键写省多少（%s）" % sc.options.share_key().text)
	t.eq(sc.wage(), 120, "没开：原价")
	sc.options.share_key().button_pressed = true
	t.eq([D.share_on(f.meta), sc.wage()], [true, 96], "点开：工钱变 96")
	p.forge(&"smith_plate_cuirass")
	p.open_recipe(&"smith_plate_cuirass")
	p.open_recipe(&"smith_plate_cuirass")
	t.check(not sc.options.share_key().visible, "用掉了：键收起来")
	s.show_tab("commissions")
	var cp = s.commission_panel()
	cp.show_sub("regular")
	var cart := _key(cp, "Cart_note_1")
	t.check(cart != null, "手头的后勤纸条有【改运输】")
	if cart != null:
		cart.pressed.emit()
		t.eq(Commissions.def(&"note_1").stages[0].goal, &"carry_kinds", "改成运输单")
		t.check(_key(cp, "Cart_note_1") == null, "这一轮不再露")
	s.show_tab("nursery")
	var np = s.nursery_panel()
	t.check(_key(np, "Perk_keep") != null and _key(np, "Perk_rotate") == null and _key(np, "Perk_hasten") == null, "空地、没有上一批：只有留种")
	_key(np, "Perk_keep").pressed.emit()
	t.eq(P.keep_plot(f.meta.nursery), 0, "做上记号")
	f.meta.nursery.perks[P.LAST] = {"0": "turnip"}
	np.refresh()
	_key(np, "Perk_rotate").pressed.emit()
	t.check(_key(np, "Perk_rotate").button_pressed, "轮作按下")
	M.t_add(f, &"mint_bundle")
	np.sow(0, &"mint_bundle")
	t.check(_key(np, "Perk_swap") != null, "播种后写换回什么")
	np.show_plot(1)
	np.sow(1, &"rope_hemp")
	t.check(_key(np, "Perk_hasten").disabled, "床用着：别的地不能催熟")
	s.free()
	M.Support.cleanup(M.PREFIX)


static func frame_hidden(t: TestCase, root: Window) -> void:
	t.begin("FACTION-03 · 界面：声望不到 50，一颗键都不露")
	var got := open(t, root, 49)
	var s: Control = got[1]
	s.show_tab("smithy")
	s.smithy_panel().open_recipe(&"smith_plate_cuirass")
	t.check(not s.smithy_panel().drawer().options.share_key().visible, "没有拼单")
	s.show_tab("commissions")
	s.commission_panel().show_sub("regular")
	t.check(_key(s, "Cart_note_1") == null, "没有改运输")
	s.show_tab("nursery")
	t.check(s.nursery_panel().find_child("Perks", true, false) == null, "苗圃没有新键")
	s.free()
	M.Support.cleanup(M.PREFIX)

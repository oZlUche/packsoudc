## SCAV-MAKE-01：营地【拼装】、地图【拼装】点得开；台面上点料、点位置、换蓝图、做成；别处只能看
extends RefCounted

const PREFIX := "user://test_scav_make_ui"
const Setup := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const M := preload("res://tests/run/test_scav_make_01.gd")
const Make := preload("res://core/run/scavenger_make.gd")


## 正式界面里站到一个点上，学会拼装，背包里有几样料
static func open(root: Window, kind: String, cards: Dictionary = {}) -> Node:
	var game := Setup._game(root, PREFIX)
	var f: GameFlow = game.flow
	Support.pass_tutorials(f)
	var why := NodeTrial.enter(f, {"kind": kind, "character": "scavenger"})
	if why != "":
		push_error(why)
	var lv := LevelModule.of(f.run)
	lv.taken["card_scavenger_assemble"] = 1
	for c: String in cards:
		lv.taken["card_scavenger_" + c] = cards[c]
	return game


static func stock(f: GameFlow) -> void:
	for id: StringName in [M.GEAR, M.NAILS, &"fire_gland", M.CLASP]:
		var it := ItemInstance.create(f.items.get_def(id))
		if id == M.CLASP:
			M.Bundle.set_members(it, [ItemInstance.create(it.def).uid, ItemInstance.create(it.def).uid])
		for uid in f.run.board.items().filter(func(i: ItemInstance) -> bool: return not i.is_pinned() and not i.def.is_bag and not i.def.has_tag(&"component") and not i.def.has_tag(&"material")).map(func(i: ItemInstance) -> int: return i.uid):
			var fit := f.run.board.find_first_fit(it.def, true)
			if bool(fit["found"]):
				break
			f.run.board.remove(uid)
		var at := f.run.board.find_first_fit(it.def, true)
		if bool(at["found"]):
			f.run.board.place(it, at["origin"], at["rotation"])


static func close(game: Node) -> void:
	NodeTrial.leave(game.flow)
	game.get_parent().remove_child(game)
	game.free()
	Support.cleanup(PREFIX)


static func _box(from: Node) -> AssembleBox:
	var found := from.find_children("*", "VBoxContainer", true, false).filter(func(n: Node) -> bool: return n is AssembleBox and not n.is_queued_for_deletion())
	return found[0] if not found.is_empty() else null


static func _press(n: Node) -> void:
	(n as BaseButton).pressed.emit()


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("SCAV-MAKE-01 · 营地里点【拼装】：点料填位置，看得到成品，做成放脚下")
	var game := open(root, "rest")
	var f: GameFlow = game.flow
	stock(f)
	var camp: Node = game.overlay()
	camp._reopen(camp._payload)
	t.check(camp.find_child("AssembleKey", true, false) != null, "营地有【拼装】")
	t.check(camp.open_assemble() and not camp.open_assemble(), "开得出，不叠两层")
	var box := _box(camp)
	t.eq(box.find_children("Blue_*", "", true, false).size(), 3, "三张蓝图")
	var make := box.find_child("Make", true, false) as BaseButton
	t.check(make.disabled, "没摆满按不下")
	for want: StringName in [M.GEAR, M.NAILS, M.CLASP]:
		for tile in box.find_child("Stock", true, false).get_children():
			if tile.inst.def.id == want:
				tile.press()
				break
	t.check(not box.picks().has(0), "点三下就摆满 %s" % [box.picks()])
	t.check(not (box.find_child("Make", true, false) as BaseButton).disabled, "能做了")
	var said := Setup._texts(box)
	t.check(said.any(func(s: String) -> bool: return s.contains("每击伤害 12")), "做之前看得到伤害 %s" % [said])
	t.check(said.any(func(s: String) -> bool: return s.contains("地图上看不到后面")), "后面没有休息点，提前说")
	var before := box.picks().duplicate()
	box.put(before[0], 2)
	t.eq(box.picks(), [before[2], before[1], before[0]] as Array[int], "拖到别的位置 = 两个换位")
	box.take_out(1)
	t.eq(box.picks()[1], 0, "点位置 = 拿出来")
	box.put(before[1])
	box.choose(Makeshift.CHARM)
	t.check(not box.picks().has(0), "换蓝图，料留着")
	var n := f.run.board.items().size()
	t.eq(box.assemble(), "", "做成")
	t.eq(M._ground(f).size(), 1, "成品在脚下")
	t.check(f.run.board.items().size() < n and box.picks() == ([0, 0, 0] as Array[int]), "料用掉了，台面空了")
	t.check(Setup._texts(box).any(func(s: String) -> bool: return s.contains("放在脚下")), "说清放在哪")
	camp.close_assemble()
	t.check(_box(camp) == null, "关得掉")
	t.check(game.overlay() == camp and camp._pieces.has(&"sign"), "还在营地里，路标还在")
	var tip := ItemTooltip.describe(M._ground(f)[0])
	t.eq(tip.count("首次出手的等待时间缩短"), 1, "提示不写两遍")
	t.check(tip.contains("离场时还原为原材料"), "提示写着会变回去")
	close(game)


static func frame_map(t: TestCase, root: Window) -> void:
	t.begin("SCAV-MAKE-01 · 不在休息点：地图上也能开，摆得满，按不下，说为什么")
	var game := open(root, "shop")
	var f: GameFlow = game.flow
	stock(f)
	var box := AssembleBox.new(f)
	game.add_child(box)
	for u in M.Blue.units(f.run).slice(0, 3):
		box.put(int(u["uid"]))
	t.check(not box.picks().has(0), "摆得满")
	t.check((box.find_child("Make", true, false) as BaseButton).disabled, "按不下")
	var said := Setup._texts(box)
	t.check(said.has(Make.tx("x_place")), "写着要到休息点")
	t.check(said.any(func(s: String) -> bool: return s.contains("每击伤害")), "成品照样看得到")
	t.eq(box.assemble(), "x_place", "硬按也做不出")
	t.eq(M._ground(f).size(), 0, "什么都没发生")
	close(game)

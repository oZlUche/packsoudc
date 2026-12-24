## GATE-01 营地门口有人，从真实页面走：小人站着、点了才说话、合上还在；选完弹「获得」或念一句；挑一件给他；猜孩子；图鉴里的曲子；猫放下的东西
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const G := preload("res://core/meta/gate_callers.gd")
const MAPS: Array[StringName] = [&"free_mode"]


static func _come(game, id: StringName) -> Control:
	var f: GameFlow = game.flow
	f.meta.callers["n"] = 1
	f.meta.funds = 3000
	G.come(f.meta, id, 5, MAPS, f.items)
	f._go(GameFlow.Screen.META)
	return game.base()


static func _hold(f: GameFlow, id: StringName) -> ItemInstance:
	var it := ItemInstance.create(f.items.get_def(id), 0)
	it.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(it, true)
	return it


static func _press(meta, key: String) -> void:
	(meta.caller_sheet().find_child(key, true, false) as Button).pressed.emit()


static func _said(meta) -> String:
	return (meta.caller_sheet().find_child("Said", true, false) as Label).text


static func frame_talk(t: TestCase, root: Window) -> void:
	t.begin("GATE-01 · 没人就没有小人；九位都打得开、字不裸、选项都在；合上人还在；返回键先关这一页")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	flow._go(GameFlow.Screen.META)
	var meta = game.base()
	t.check(not meta._caller_key.visible and meta.show_caller() == null, "门口没人")
	for id: StringName in G.ROWS:
		meta = _come(game, id)
		t.check(meta._caller_key.visible and meta._caller_key.who == id and meta.caller_sheet() == null, "%s 站着，没点不说话" % id)
		meta._caller_key.pressed.emit()
		var sheet: Control = meta.caller_sheet()
		t.not_null(sheet, "说话")
		t.eq(sheet.find_children("Pick_*", "Button", true, false).size(), G.choices(flow.meta, flow.items).size(), "选项")
		t.eq(J.Bare.audit(sheet, "gate01"), [] as Array[String], "字不裸")
		t.check(meta.escape() and meta.caller_sheet() == null, "返回键关掉")
		t.check(meta._caller_key.visible, "人还在")

	t.begin("GATE-01 · 选完：弹获得、念一句、挑一件；人走了")
	meta = _come(game, G.LOST)
	meta.show_caller()
	_press(meta, "Pick_lot")
	t.check(meta.caller_sheet() == null and not meta._caller_key.visible, "走了")
	t.check(_text(meta).contains(UiText.t("letters.stored")), "弹获得")
	meta = _come(game, G.SINGER)
	meta.show_caller()
	_press(meta, "Pick_hear")
	t.eq(_said(meta), UiText.pick(G.SONGS[0]), "念一段")
	t.check(not meta._caller_key.visible or meta.caller_sheet() != null, "念完才关")
	_press(meta, "Ok")
	t.check(meta.caller_sheet() == null and not meta._caller_key.visible, "走了")
	meta.show_tab("codex")
	meta.show_codex_filter("songs")
	t.check(meta._songs_page.visible and _text(meta._songs_page).contains(UiText.pick(G.SONGS[0])), "图鉴记着")
	t.eq(J.Bare.audit(meta._songs_page, "gate01s"), [] as Array[String], "字不裸")

	var gear: ItemInstance = null
	for id: StringName in flow.items.ids():
		if flow.items.get_def(id).rarity <= 1 and AffixFill.can_gift(ItemInstance.create(flow.items.get_def(id), 0), flow.items):
			gear = _hold(flow, id)
			break
	meta = _come(game, G.SMITH)
	meta.show_caller()
	_press(meta, "Pick_give")
	t.eq(J.Bare.audit(meta.caller_sheet(), "gate01g"), [] as Array[String], "字不裸")
	_press(meta, "Give_%d" % gear.uid)
	t.check(_said(meta).contains(Names.of(gear.def)), _said(meta))
	_press(meta, "Ok")

	meta = _come(game, G.TWINS)
	meta.show_caller()
	_press(meta, "Pick_bet")
	t.eq(J.Bare.audit(meta.caller_sheet(), "gate01t"), [] as Array[String], "字不裸")
	_press(meta, "Guess_0")
	meta.close_caller()
	meta.show_caller()
	t.not_null(meta.caller_sheet().find_child("Guess_0", true, false), "合上再开，接着猜")
	for i in 2:
		if meta.caller_sheet().find_child("Said", true, false) == null:
			_press(meta, "Guess_0")
	t.not_null(meta.caller_sheet().find_child("Said", true, false), "有了输赢")
	_press(meta, "Ok")

	t.begin("GATE-01 · 猫放下的，回营地弹一次")
	flow.cat_left = flow.items.get_def(G.trinkets(flow.items)[0])
	flow._go(GameFlow.Screen.META)
	meta = game.base()
	if meta._camp_gift_popup == null:
		meta._show_camp_gift()
	t.check(_text(meta).contains(UiText.t("gate.cat")) and flow.cat_left == null, "弹了")
	TF._close(game)


static func _text(on: Node) -> String:
	return "\n".join(on.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))

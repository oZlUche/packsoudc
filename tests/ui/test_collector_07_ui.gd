## COLLECTOR-07 界面：背包里调展柜大小（预览、取消、确认），战前屏的【绕行】键
extends RefCounted

const Setup := preload("res://tests/ui/test_setup_180.gd")
const S := preload("res://tests/run/flow_support.gd")
const Acts := preload("res://tests/ui/test_role_actions_01.gd")
const Case := preload("res://core/run/roles/collector_case.gd")
const Geometry := preload("res://core/inventory/case_geometry.gd")
const Curation := preload("res://core/run/roles/collector_curation.gd")
const PREFIX := "collector_07_ui"


static func frame_cards(t: TestCase, root: Window) -> void:
	t.begin("COLLECTOR-07 · 界面：没牌不出现；预览写明落地的东西，取消不动，确认才改；战前屏绕行键随通行证和钱变")
	S.cleanup(PREFIX)
	var game: Variant = Setup._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	f.meta.codex["linen_bolt"] = 1
	f.meta.codex["bandage"] = 1
	var why := Acts.prepare(t, game, Curation.CHARACTER)
	t.eq(why, "", "收藏家正式开局")
	if why == "":
		_case(t, game)
		_detour(t, game)
	game.free()
	S.cleanup(PREFIX)


## 柜外麻袋里放一把刀，拿齐牌
static func stage(f: GameFlow) -> ItemInstance:
	var r := f.run
	var sack := ItemInstance.create(r.items.get_def(&"sack"))
	var knife := ItemInstance.create(r.items.get_def(&"knife"))
	r.board.place(sack, Vector2i(6, 0))
	r.board.place(knife, Vector2i(6, 0))
	return knife


static func _key(bar: Node, id: String) -> Button:
	return bar.find_child(id, true, false) as Button


static func _case(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	var knife := stage(f)
	var m: Variant = game.base()
	m.toggle_bag()
	var bar: Variant = (m as Node).find_child("CaseSizeBar", true, false)
	t.check(bar != null and not bar.visible, "没拿扩建展馆：背包里没有这一条")
	if bar == null:
		return
	LevelModule.of(r).taken["card_collector_annex"] = 1
	bar.refresh()
	t.check(bar.visible and _key(bar, "Open").text == "展柜大小 6×6", "拿了牌：写着现在多大")
	_key(bar, "Open").pressed.emit()
	t.check(_key(bar, "Confirm").disabled, "没改大小：不能确定")
	bar.step(Vector2i.RIGHT)
	t.check(bar.note_text().contains(Names.of(knife.def)) and bar.note_text().contains("粗麻袋"), "预览写明会落地的：%s" % bar.note_text())
	_key(bar, "Cancel").pressed.emit()
	t.check(Geometry.dims(Case.box_of(r)) == Vector2i(6, 6) and r.board.has_item(knife.uid), "取消：什么都没动")
	_key(bar, "Open").pressed.emit()
	bar.step(Vector2i.RIGHT)
	bar.step(Vector2i.RIGHT)
	t.check(not _key(bar, "Confirm").disabled, "加到头就停在 7")
	_key(bar, "Confirm").pressed.emit()
	t.check(Geometry.dims(Case.box_of(r)) == Vector2i(7, 6) and r.storage.has_item(knife.uid), "确定：柜子 7×6，刀在地上")
	t.eq(_key(bar, "Open").text, "展柜大小 7×6", "收起来写新大小")
	Case.commit(r, Vector2i(6, 6))
	m.toggle_bag()


static func _detour(t: TestCase, game: Variant) -> void:
	var f: GameFlow = game.flow
	var r := f.run
	LevelModule.of(r).taken["card_collector_pass"] = 1
	var card := Curation.grant_pass(r)
	var id := -1
	for nid in r.map.node_ids():
		if r.map.get_node(nid).type == &"battle" and EnemyKit.has_enemy(r.map.get_node(nid).content) and nid != r.travel.current_id:
			id = nid
	t.check(id >= 0 and card != null, "【前提】图上有普通战斗点，通行证到手")
	if id < 0 or card == null:
		return
	r.wallet.spend(r.wallet.balance, &"test")
	r.events.pause_before_battle = true
	r.relocate(MoveIntent.teleport(r.travel.current_id, id, 0))
	var pre: Variant = load("res://ui/game/prebattle_screen.gd").new()
	pre.flow = f
	pre.font = UiPalette.cjk_font()
	game.add_child(pre)
	pre.open(f.last_payload)
	var key: Button = pre.detour_button()
	t.check(key != null and key.name == &"CollectorDetour", "战前屏有绕行键")
	if key == null:
		return
	t.eq(key.text, "绕行（60 金）", "写明价钱")
	t.check(key.disabled and key.tooltip_text.contains("展示柜外"), "证还在地上：灰着，写原因")
	r.storage.remove(card.uid)
	r.board.place(ItemInstance.create(r.items.get_def(&"sack")), Vector2i(6, 3))
	r.board.place(card, Vector2i(6, 3))
	t.check(key.disabled and not key.tooltip_text.contains("展示柜外"), "带上了但没钱：还灰着，换了原因")
	r.wallet.earn(60, &"test")
	t.check(not key.disabled, "有钱：能按")
	t.eq(pre.detour(), "", "按下去绕开")
	t.check(r.wallet.balance == 0 and r.events.pending_battle.is_empty(), "扣 60，这一场没打")

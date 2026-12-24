## RELIC-01 旧物，从真实页面走：陈列室换到旧物桌，拿、转、放、放回，拼好换成整件；图鉴写着差哪块；
## 出发页挑一个点看；局内背包翻一件
extends RefCounted

const TF := preload("res://tests/ui/test_faction_specialty.gd")
const J := preload("res://tests/run/test_joint_01.gd")
const R := preload("res://tests/run/test_relic_01.gd")


static func frame_table(t: TestCase, root: Window) -> void:
	t.begin("RELIC-01 · 旧物桌：一块没有就没有这一页；拿起、转、放下、放回；拼好换成整件和那段字，不能再动；字不裸")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	flow.meta.boss_kills = 0
	t.check(not flow.gallery_listed(), "什么都没有：没有陈列室")
	for i in 3:
		Relics._note(flow.meta, "have", R._id(Relics.PLATE, i))
	t.check(flow.gallery_listed(), "有碎块就有")
	flow._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("gallery")
	var table = meta.relic_table()
	t.check(table.visible and not meta.gallery_panel().visible, "还没打过核心：先开旧物")
	t.eq(table.relic, Relics.PLATE, "翻到有碎块的那件")
	t.eq(_tray(table), [0, 1, 2], "三块在右边")
	table.take(0)
	t.eq([table.held, _tray(table)], [0, [1, 2]], "拿起一块")
	table.turn(1)
	t.eq(table.held_rot, 1, "转")
	table.turn(-1)
	t.check(table.lay(Vector2i.ZERO), "放下")
	t.eq([table.held, table.piece_at(Vector2i(3, 0)), table.piece_at(Vector2i(0, 1))], [-1, 0, -1], "在桌上")
	table.take(1)
	t.check(not table.lay(Vector2i(0, 0)), "压着放不下，还拿着")
	table.drop_back()
	t.eq(_tray(table), [1, 2], "放回右边")
	t.eq(J.Bare.audit(table, "relic01"), [] as Array[String], "字不裸")
	Relics._note(flow.meta, "have", R._id(Relics.PLATE, 3))
	table.refresh()
	for i in range(1, 4):
		table.take(i)
		t.check(table.lay(ItemShape.min_of(Relics.home_cells(Relics.PLATE, i))), "放第 %d 块" % (i + 1))
	t.check(Relics.has(flow.meta, Relics.PLATE), "拼好")
	t.eq(_tray(table), [], "右边空了")
	t.check(_says(table, Relics.words_of(Relics.PLATE)) and _says(table, Relics.boon_of(Relics.PLATE)), "那段字和便利")
	table.take(0)
	t.eq(table.held, -1, "不能再动")
	var saved := MetaSave.read(flow.items, flow.meta_path, flow.meta_rules)
	t.check(saved != null and Relics.has(saved, Relics.PLATE), "存下了")
	table.open(Relics.MAP)
	t.check(_says(table, UiText.t("relic.none")), "一块都没有的那件说一声")
	meta.show_relics(false)
	t.check(not table.visible and meta.gallery_panel().visible, "换回雕像")
	meta.show_tab("codex")
	meta.show_codex_filter("relics")
	var page = meta._relics_page
	t.check(page.visible and not meta._item_page.visible, "图鉴有这一页")
	t.check(_says(page, Relics.words_of(Relics.PLATE)), "拼好的写着那段字")
	t.check(_says(page, UiText.t("relic.where") % Names.of(flow.chapter_of(&"frozen_ford"))), "差的写着在哪张图")
	t.eq(J.Bare.audit(page, "relic01c"), [] as Array[String], "字不裸")
	TF._close(game)


static func _tray(table) -> Array:
	return range(4).filter(func(i: int) -> bool:
		return table._tray.get_children().any(func(n: Node) -> bool: return not n.is_queued_for_deletion() and n.name == StringName("Shard_%d" % i)))


static func _says(n: Node, text: String) -> bool:
	if n.is_queued_for_deletion():
		return false
	if n is Label and (n as Label).text.contains(text):
		return true
	return n.get_children().any(func(k: Node) -> bool: return _says(k, text))


static func frame_peek(t: TestCase, root: Window) -> void:
	t.begin("RELIC-01 · 出发页：拼好地图才能挑一个点，挑完写出是什么；换个大小再换回来还在；局内背包能左右翻一件")
	var game = TF._game(root, {})
	var flow: GameFlow = game.flow
	var setup = TF._setup(game)
	setup.show_page(2)
	setup._sync_peek()
	t.check(not setup._preview.peeking and not setup._peek_line.visible, "没拼好：没有")
	R._done(flow.meta, Relics.MAP)
	R._done(flow.meta, Relics.MIRROR)
	setup._sync_peek()
	t.check(setup._preview.peeking and setup._peek_line.text == UiText.t("relic.peek"), "请挑一个")
	var id: int = setup._preview.places.keys()[0]
	setup._preview.size = Vector2(900, 900)
	setup._preview.radius_frac = setup._preview.target_frac     # 不等墨化开
	t.eq(setup._preview.places.keys().filter(func(k: int) -> bool: return setup._preview.place_at(setup._preview.place_point(k)) != k), [], "每个点都点得中")
	setup.peek_place(id)
	t.eq([setup._preview.peeked, setup._preview.peeking], [id, false], "看清了")
	t.check(setup._peek_line.text.contains(NodeText.label_of(setup.preview_graph(setup.chapter(), setup.scale_id).get_node(id).type)), "写着是什么")
	setup.peek_place(setup._preview.places.keys()[1])
	t.eq(setup._preview.peeked, id, "只看一个")
	var type: StringName = setup.preview_graph(setup.chapter(), setup.scale_id).get_node(id).type
	var run := TF._depart(t, game, setup)
	t.eq(run.map.get_node(id).type, type, "进去就是它")
	if run.phase == RunState.Phase.PICK_SPAWN:
		flow.pick_spawn(run.map.entry_ids[0])
		TF.Support.skip_opening_pick(game.base(), run)
	t.check(Relics.can_flip(run), "镜子这一趟还能用")
	TF._close(game)

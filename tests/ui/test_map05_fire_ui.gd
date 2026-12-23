extends RefCounted
## MAP05-B 火堆屏与顶栏读数：雪花写几级；空着、不冷时【点火】按不了；放进去写降到几级和多烧的；双击放不进去的不动并说原因；
## 点火后回地图；收起时退回背包。

const S := preload("res://tests/run/flow_support.gd")
const T180 := preload("res://tests/ui/test_setup_180.gd")
const SCREEN := preload("res://ui/game/fire_screen.gd")
const PREFIX := "map05_fire_ui"


static func frame_fire(t: TestCase, root: Window) -> void:
	t.begin("MAP05-B · 火堆屏：预告、按钮、拒收原因、点火、收起")
	var game: Node = T180._game(root, PREFIX, false)
	var f: GameFlow = game.flow
	f.meta.grant_unlock(&"main:frozen_ford")
	var rs := f.begin(f.chapter_of(&"frozen_ford"), null, 3, [] as Array[int], null, [], null, &"medium")
	f.pick_spawn(rs.map.entry_ids[0])
	S.settle(f)
	var m := ChillModule.of(rs)
	var w := HudWidgets.create(&"chill")
	root.add_child(w)
	w.setup(rs, null)
	t.eq(w.text(), "0", "顶栏写 0 级")
	m._set_level(2)
	t.eq(w.text(), "2", "跟着变")
	w.queue_free()

	rs.board.try_add(ItemInstance.create(rs.items.get_def(&"bag_leather")))
	var cloth := ItemInstance.create(rs.items.get_def(&"rope_coil"))
	var resin := ItemInstance.create(rs.items.get_def(&"pine_resin"))
	var herb := ItemInstance.create(rs.items.get_def(&"iron_ore"))
	for i in [cloth, resin, herb]:
		rs.board.try_add(i)
	t.check(f.open_fire(), "打开")
	var fire: Variant = SCREEN.new()
	fire.flow = f
	fire.font = UiPalette.cjk_font()
	root.add_child(fire)
	fire.open({})
	t.check(fire._light.disabled and fire._note.text == UiText.t("fire.hint"), "空着：点不了，写放什么")
	fire._inv.quick_move(fire._inv.board_view, herb.uid)
	t.check(rs.board.has_item(herb.uid), "烧不着的双击不动")
	t.eq(fire.why_text(herb), UiText.t("fire.why_fuel") % Names.of(herb.def), "说得出原因")
	fire._inv.quick_move(fire._inv.board_view, cloth.uid)
	t.eq(fire._change.text, UiText.t("fire.change") % [2, 1], "写降到几级")
	t.check(not fire._light.disabled, "能点")
	fire._inv.quick_move(fire._inv.board_view, resin.uid)
	t.check(fire._note.text.contains(UiText.t("fire.waste") % 1), "多烧的写出来")
	t.check(fire.take_back(resin.uid) and rs.board.has_item(resin.uid), "拿得回来")
	fire.to_map()
	t.check(f.screen == GameFlow.Screen.MAP and rs.board.has_item(cloth.uid), "收起：退回背包")
	f.open_fire()
	fire._inv.quick_move(fire._inv.board_view, cloth.uid)
	t.check(fire.light() and m.level == 1 and rs.holder_of(cloth.uid) == null, "点火：降级、烧掉")
	fire.queue_free()
	game.queue_free()
	S.cleanup(PREFIX)

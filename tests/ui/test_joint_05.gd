## JOINT-05 的界面：旧存档那一趟，店里和休息点上的小纸片
extends RefCounted

const M := preload("res://tests/meta/test_joint_05.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const U1 := preload("res://tests/ui/test_envoy_01.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
const J := preload("res://core/meta/joint_services.gd")
const Old := preload("res://tests/run/joint_old.gd")


## 带着 [param service] 站在「两家店、两处休息点」那张固定地图上
static func stand(root: Window, service: StringName, rep := 100) -> Array:
	var game = U1._game(root, rep)
	var flow: GameFlow = game.flow
	var place := TestSupport.on_map(flow.chapter_of(&"free_mode"), M.MAP)
	place.opening_qual_pick = false
	var run := flow.begin(place, null, 7, [] as Array[int], null, [], null, &"", 0, 1)
	run.board.requires_bag = false
	Old.board(game, run, service, Old.tier_of(rep))
	run.wallet.earn(500, &"test")
	return [game, run]


static func to_shop(game, run: RunState, node: int) -> void:
	run.map.get_node(node).state = MapNode.State.VISITED
	E1._open(run, node)
	game.flow._flush()


static func frame_assay(t: TestCase, root: Window) -> void:
	t.begin("JOINT-05 · 店里：没有晶石按不下；报价写着总价和加的两成；退出键先合上纸片；换完收走按钮")
	var got := stand(root, J.ASSAY)
	var game = got[0]
	var run: RunState = got[1]
	to_shop(game, run, M.SHOPS[0])
	var shop = game.overlay()
	var key: Button = shop.find_child("JointKey", true, false)
	t.check(key != null and key.disabled and key.tooltip_text == UiText.t("joint.need_crystal"), "写着为什么按不下")
	var mine := E1._give(run, &"fire_crystal_low")
	t.check(not key.disabled, "有了就能按")
	shop.use_joint()
	var p: JointPanel = shop.joint_panel()
	p.pick_offering(mine.uid)
	var order: Dictionary = JointTrade.offers(run, mine, 3)[1]
	var row: Button = p.find_child("Want_%s" % order["id"], true, false)
	t.check(row != null and row.text.contains(str(order["pay"])) and row.text.contains(str(order["extra"])) and int(order["extra"]) > 0, "付之前两个数都在：%s" % (row.text if row != null else ""))
	t.check((p.find_child("Swap", true, false) as Button).disabled, "没挑换成什么：按不下")
	t.check(shop.escape(), "退出键")
	t.check(shop.joint_panel() == null and run.events.current_shop.active, "纸片合上，店还开着")
	shop.use_joint()
	p = shop.joint_panel()
	p.pick_offering(mine.uid)
	p.pick_want(order["id"])
	var had := run.wallet.balance
	t.check(U1._press(p, "Swap"), "换")
	t.eq([run.wallet.balance, shop.joint_panel(), key.visible], [had - int(order["pay"]), null, false], "扣了写着的数，纸片和按钮都收起")
	F._close(game)


static func frame_gland(t: TestCase, root: Window) -> void:
	t.begin("JOINT-05 · 休息点：挑腺体、挑换成哪种；没有那种野兽的标不了，写原因")
	var got := stand(root, J.GLAND)
	var game = got[0]
	var run: RunState = got[1]
	run.travel.current_id = M.RESTS[0]
	var mine := E1._give(run, &"viper_gland", "loot")
	var mod := JointModule.of(run)
	t.eq(mod.why_not(), "", "能用")
	var p := JointPanel.new(mod)
	root.add_child(p)
	p.pick_offering(mine.uid)
	t.eq(p.find_children("Want_*", "Button", true, false).size(), 2, "两种")
	p.pick_want(&"fire_gland")
	var mark: Button = p.find_child("Track", true, false)
	t.check(mark.disabled and mark.tooltip_text == UiText.t("joint.no_lair"), "没有焰狼")
	p.pick_want(&"frost_gland")
	var seen: Array = []
	p.looked.connect(func(id: int): seen.append(id))
	t.check(U1._press(p, "Track"), "标霜蟾")
	t.eq([seen, mod.used, run.board.has_item(mine.uid)], [[7], true, true], "地图转过去；腺体还在")
	p.queue_free()
	F._close(game)

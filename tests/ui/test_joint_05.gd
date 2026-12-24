## JOINT-05 的界面：出征页那几张牌、店里和休息点上的小纸片、试阵台上借刻印那一行
extends RefCounted

const M := preload("res://tests/meta/test_joint_05.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const U1 := preload("res://tests/ui/test_envoy_01.gd")
const F := preload("res://tests/ui/test_faction_specialty.gd")
const B := preload("res://tests/ui/test_array_bench_ui.gd")
const J := preload("res://core/meta/joint_services.gd")


## 带着 [param service] 站在「两家店、两处休息点」那张固定地图上
static func stand(root: Window, service: StringName, rep := 100) -> Array:
	var game = U1._game(root, rep)
	var flow: GameFlow = game.flow
	for id: StringName in J.PAIRS[service]:
		flow.meta.commissions.rep[String(id)] = rep
	flow.joint = service
	var place := TestSupport.on_map(flow.chapter_of(&"free_mode"), M.MAP)
	place.opening_qual_pick = false
	var run := flow.begin(place, null, 7, [] as Array[int], null, [], null, &"", 0, 1)
	run.board.requires_bag = false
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


static func frame_bench(t: TestCase, root: Window) -> void:
	t.begin("JOINT-05 · 试阵台：借一件带两位神；打过才能带清单；出征页跟着变；退掉还次数；翻走就收回")
	var game := B._game(root)
	var f: GameFlow = game.flow
	for id in ["legion", "pantheon", "society", "envoy"]:
		f.meta.commissions.rep[id] = 100
	f.meta.commissions.arrived["pantheon"] = 1
	f._go(GameFlow.Screen.META)
	var meta = game.base()
	meta.show_tab("bench")
	var p = meta.bench_panel()
	t.check(p.find_child("NoSeen", true, false) != null, "一位神都没见过：写原因")
	f.meta.gods_worshipped.append_array([&"brute", &"sun"])
	p._fill_lend()
	var id := M._both(p.bench)
	p.choose_sample(id)
	p.choose_god(1, &"sun")
	p.choose_god(0, &"brute")
	t.eq(p.bench.gods, [&"brute", &"sun"], "一边一位")
	t.check((p.find_child("TakeList", true, false) as Button).disabled, "没打过：带不了清单")
	for i in 2:
		t.check(B._on(p, i, p.bench.SAMPLE_UID), "双击摆上")
	p.go()
	t.check(ImprintSample.used(f.meta), "用掉了")
	p.take_list()
	t.eq(ImprintSample.want(f.meta), id, "带上清单")
	f._go(GameFlow.Screen.SETUP)
	var setup = game.base()
	t.eq([setup.joint_service, setup.joint_why(J.IMPRINT), setup.joint_why(J.ASSAY)], [J.IMPRINT, "", UiText.t("joint.spent_bench")], "这一趟就是它，别的选不了")
	f._go(GameFlow.Screen.META)
	meta = game.base()
	meta.show_tab("bench")
	p = meta.bench_panel()
	t.eq(p.bench.sample, &"", "离开过，试样没了")
	p.choose_sample(id)
	p.return_sample()
	t.check(ImprintSample.used(f.meta), "上一回用掉的不还")
	ImprintSample.release(f.meta)
	p._rebuild()
	p._was_used = false
	p.choose_sample(id)
	B._on(p, p.side, p.bench.SAMPLE_UID)
	p.go()
	p.return_sample()
	t.eq([ImprintSample.used(f.meta), p.bench.sample], [false, &""], "这一回用的，退掉就还")
	p.choose_sample(id)
	meta.show_tab("commissions")
	t.eq(p.bench.sample, &"", "翻走就收回")
	t.check(not f.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return ImprintSample.is_it(i.def, id)), "仓库里没有")
	F._close(game)


static func frame_setup(t: TestCase, root: Window) -> void:
	t.begin("JOINT-05 · 出征页：刻印试样没打过写去哪儿借；猎盟、使团没登场的不列")
	var game = U1._game(root, 100)
	var flow: GameFlow = game.flow
	for id in ["legion", "pantheon", "society", "hunters"]:
		flow.meta.commissions.rep[id] = 100
	var setup = F._setup(game)
	t.eq(setup.joint_why(J.IMPRINT), UiText.t("joint.in_bench" if flow.bench_listed() else "joint.need_bench"), "写原因")
	t.check(not setup.choose_joint(J.IMPRINT) and setup.choose_joint(J.GLAND), "选不了；腺体分离能选")
	var picker: JointPicker = setup._joint_picker
	setup.open_bar(setup.BAR_SPECIALTY)
	setup.show_joint_page(true)
	var told: Label = picker.find_child("Detail", true, false)
	t.eq(told.text, J.text_of(J.GLAND, 3), "写着选中的那种")
	picker.find_child("Joint_%s" % J.IMPRINT, true, false).get_node("Key").mouse_entered.emit()
	t.eq(told.text, J.text_of(J.IMPRINT, 3), "指着哪颗写哪颗，灰着的也写")
	flow.meta.commissions.rep.erase("hunters")
	t.check(not J.open(flow.meta.commissions).has(J.GLAND), "猎盟没有声望：不列")
	F._close(game)

extends RefCounted

const Fixture := preload("res://tests/ui/test_setup_180.gd")
const Support := preload("res://tests/run/flow_support.gd")
const CARGO := &"gravestone_shard"


static func _ids(box: Variant, id: StringName) -> Array:
	return box.items().filter(func(it): return it.def.id == id).map(func(it): return it.uid)


static func frame_hauling(t: TestCase, root: Window) -> void:
	t.begin("Q12 扛重一级和实交二级 · 同装撤离")
	var seed_game: Variant = Fixture._game(root, "h_source", false)
	var owner: GameFlow = seed_game.flow
	Support.pass_tutorials(owner)
	owner.meta.funds = 1800
	owner.meta.insight = 7
	owner.meta.grant_bags([owner.items.get_def(&"bag_leather"), owner.items.get_def(&"bag_leather")])
	owner.meta.commissions.grants["tech"] = true
	t.check(owner.upgrade_tech(&"endurance") and owner.upgrade_tech(&"hauling"), "一级前态")
	for id in [&"beast_hide", &"rope_coil", &"rope_coil"]:
		owner.meta.grant([owner.items.get_def(id)])
	for k in 17:
		owner.meta.grant([owner.items.get_def(CARGO)])
	t.check(owner.save_meta(), "保存")
	var snapshot := FileAccess.get_file_as_string(owner.meta_path)
	seed_game.free()
	Support.cleanup("h_source")
	var low := _journey(root, t, snapshot, false)
	var high := _journey(root, t, snapshot, true)
	if low.is_empty() or high.is_empty():
		t.uncovered("未完成两侧")
		return
	t.eq(low.weight, high.weight, "同重")
	t.check(low.weight > low.cap * 1.2 and high.weight <= high.cap * 1.2, "跨吃力线")
	t.check(high.regen > low.regen, "战斗耐力回复提高")


static func _journey(root: Window, t: TestCase, snapshot: String, upgrade: bool) -> Dictionary:
	var prefix := "hauling2" if upgrade else "hauling1"
	Support.cleanup(prefix)
	var paths := Support.paths(prefix)
	t.eq(AtomicFile.write(paths.meta, snapshot), OK, "复制同档")
	var game: Variant = load("res://ui/game/game.tscn").instantiate()
	game.save_path = paths.run
	game.meta_path = paths.meta
	game.settings_path = paths.settings
	root.add_child(game)
	var result := _play(t, game, upgrade)
	game.free()
	Support.cleanup(prefix)
	return result


static func _play(t: TestCase, game: Variant, upgrade: bool) -> Dictionary:
	var f: GameFlow = game.flow
	var m := f.meta
	var crate := m.warehouse
	var gear := _ids(crate, CARGO)
	var materials := _ids(crate, &"beast_hide") + _ids(crate, &"rope_coil")
	var cash := m.funds
	var insight := m.insight
	print("Q12 ", upgrade, " funds=",cash," insight=",insight," mats=",materials," gear=",gear)
	t.eq([gear.size(),materials.size()], [17,3], "出发前库存")
	f.show_meta()
	game.base().show_tab("tech")
	var panel: Variant = game.base().tech_panel()
	if not panel or not panel.is_visible_in_tree() or not panel.show_tree(&"stat") or not panel.select(&"hauling"):
		t.check(false, "正式科技入口")
		return {}
	if upgrade:
		t.eq(panel.submit_many(&"beast_hide", 1), 1, "交皮")
		t.eq(panel.submit_many(&"rope_coil", 2), 2, "交绳")
		t.eq(m.funds,cash,"投料不扣钱")
		panel.upgrade_button(&"hauling").pressed.emit()
	var saved := MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	t.eq([saved.funds,saved.insight,TechService.level(saved, &"hauling")], [cash - (700 if upgrade else 0),insight,2 if upgrade else 1], "读盘核费用与等级")
	for uid in materials:
		t.eq(saved.warehouse.has_item(uid), not upgrade, "材料去向")
	f.new_run()
	var s: Variant = game.base()
	for i in s._chapters.size():
		if s._chapters[i].id == &"free_mode":
			s.choose_chapter(i)
	s.choose_character(0)
	s.choose_preset(-1)
	s.show_page(1)
	for bag in _ids(m.rack, &"bag_leather").slice(0, 2):
		t.check(s.quick_move(s._rack_view, bag), "准备页摆包")
	for uid in gear:
		if not s.carry_in(uid):
			print("Q12 refused uid=",uid," current=",s.encumbrance_state())
			return {}
	var info: Dictionary = s.encumbrance_state()
	var cap := 62 if upgrade else 55
	var level := 0 if upgrade else 1
	print("Q12 prep ",s.character().id," ",info," funds=",m.funds)
	t.eq([info.cap,info.level], [cap,level], "准备上限和档位")
	s.show_page(2)
	s.set_run_seed(5)
	s._sync_preview()
	s.pick_spawn(s.preview().entry_ids()[0])
	if not Support.depart(s):
		print("Q12 depart refused ", s.status_text())
		return {}
	var r := f.run
	Support.skip_opening_pick(game.base(),r)
	var regen := StatMath.to_float(r.compile_player().baseline.total_of(BattleStats.REGEN_STAMINA))
	var carried: Array = r.board.items().filter(func(it): return it.def.id == CARGO)
	var old := _ids(r.board, CARGO)
	print("Q12 map ",r.run_seed," gear=",old," regen=",regen," cap=",r.carry_capacity()," weight=",r.carry_weight())
	t.eq([r.carry_capacity(),r.carry_weight(),r.encumbrance_level()], [cap,info.weight,level], "地图与准备")
	t.check(MealModule.of(r) == null or MealModule.of(r).satiety == 0, "无餐效")
	t.eq(old.size(),17,"实装")
	var dist := MapNavigator.distance_map(r.map, r.travel.current_id)
	var target := -1
	for id in r.map.node_ids():
		var node := r.map.get_node(id)
		if node.type == &"extract" and PaidExtracts.fee_of(node) == 0 and dist.has(id) and (target < 0 or dist[id] < dist[target]):
			target = id
	print("Q12 route ",r.travel.current_id," -> ",target)
	if target < 0 or not Support.walk_to(f, target, GameFlow.Screen.EVENT) or not f.extract():
		return {}
	game.base().to_step(2)
	var got: Dictionary = game.base().store_all()
	saved = MetaSave.read(f.items, f.meta_path, f.meta_rules, f.tech_defs)
	print("Q12 stored ",got," funds=",saved.funds," gear=",_ids(saved.warehouse,CARGO))
	t.eq(_ids(saved.warehouse,CARGO).size(),17,"入仓一次")
	for it in carried:
		t.check(is_same(crate.get_item(it.uid),it) and saved.warehouse.has_item(it.uid),"实物换号")
	for uid in materials:
		t.eq(saved.warehouse.has_item(uid), not upgrade, "不返还投料")
	game.base().proceed()
	f.meta.weather = {}     # WEATHER-01：打完一趟天气会变，下雨带得少；这里只量科技
	f.new_run()
	var next: Variant = game.base()
	next.choose_character(0)
	next.show_page(1)
	t.eq(next.encumbrance_state().get("cap"), cap, "下一局仍生效")
	return {"weight":info.weight,"cap":info.cap,"regen":regen}

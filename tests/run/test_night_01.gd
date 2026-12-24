extends RefCounted
## NIGHT-01 夜里出发：提灯空几格看几步；看过的不忘；起雾叠加至少看得见一步；猎手停步、商店关门、提一档的次数；
## 蛾子扑灯；夜市的货不重抽；天亮以后变回白天；白天什么都不改。

const S := preload("res://tests/run/flow_support.gd")
const Hunt := preload("res://core/run/hunters/hunter_system.gd")
const PREFIX := "night01"
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


static func run(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode", ["events", "loadouts", "characters", "meta_rules", "buffs", "hunter_defs", "difficulties"])
	_choose(t, c)
	_lamp(t, c)
	_seen(t, c)
	_fog(t, c)
	_dim(t, c)
	_moths(t, c)
	_shops(t, c)
	_lifts(t, c)
	_hunters(t, c)
	_numbers(t, c)
	_market(t, c)
	_dawn(t, c)
	_dust(t, c)
	_day(t, c)
	S.cleanup(PREFIX)


static func _start(c: TestSupport.Content, seed_: int = 7, sky: StringName = &"", night := true, kit: Array[StringName] = [&"bag_leather"]) -> RunState:
	var inputs := {}
	if night:
		inputs[Night.INPUT] = true
	if sky != &"":
		inputs[Weather.INPUT] = String(sky)
	return RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, kit, c.buffs, [] as Array[StringName], c.characters[0], [], null, {}, &"medium", inputs)


## 提灯摆到一块干净的盘中间，四边堵住 [param shut] 格
static func _set_lamp(rs: RunState, c: TestSupport.Content, shut: int, with: StringName = &"moth_dust") -> ItemInstance:
	var lamp := Night.lamp_on(rs.board)
	if lamp != null:
		rs.board.remove(lamp.uid)
	else:
		lamp = Night.make_lamp(c.items)
	rs.board.clear()
	rs.board.loose_cells = true
	rs.board.place(lamp, Vector2i(2, 2))
	for i in shut:
		rs.board.place(ItemInstance.create(c.items.get_def(with), 0), Vector2i(2, 2) + SIDES[i])
	return lamp


static func _choose(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 打赢过首领的主图才有夜里；小型、教学、固定地图没有；选了只管这一趟")
	var f := S.flow(c, PREFIX)
	t.check(not Night.open(f.meta, c.chapter), "没打赢过")
	f.meta.core_clears.append(c.chapter.id)
	t.check(Night.open(f.meta, c.chapter), "打赢过")
	t.eq([Night.fits(&"small"), Night.fits(&"medium"), Night.fits(&"large")], [false, true, true], "小型没有")
	var tut := TestSupport.load_content("prologue").chapter
	var fixed := TestSupport.on_map(c.chapter, "one_search")
	f.meta.core_clears.append_array([tut.id, fixed.id])
	t.check(not Night.open(f.meta, tut) and not Night.open(f.meta, fixed), "教学、固定地图没有")
	f.night = true
	var rs := f.begin(c.chapter, c.loadouts[0], 5, [] as Array[int], c.characters[0], [], null, &"medium")
	t.check(Night.now(rs) and not f.night, "夜里出发，选择用掉")
	t.eq(rs.board.items().filter(func(i: ItemInstance) -> bool: return i.def.id == Night.LAMP).size() + rs.storage.items().filter(func(i: ItemInstance) -> bool: return i.def.id == Night.LAMP).size(), 1, "带着一盏提灯")
	f.night = true
	t.check(not Night.chosen(f.begin(c.chapter, c.loadouts[0], 5, [] as Array[int], c.characters[0], [], null, &"small")), "小型开出来是白天")


static func _lamp(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 四边空 0～4 格，看 1、1、2、3、4 步；灯不在背包里只看得见相邻的；紧挨的武器 +10%")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	var got := []
	for free in 5:
		_set_lamp(rs, c, 4 - free)
		got.append([Night.open_sides(rs.board), Weather.sight(rs)])
	t.eq(got, [[0, 1], [1, 1], [2, 2], [3, 3], [4, 4]], "空几格看几步")
	t.eq(Weather._around(rs.map, rs.travel.current_id, 4).keys().all(func(id: int) -> bool: return not Weather.hidden(rs, id)), true, "四步以内都看清了")
	rs.board.remove(Night.lamp_on(rs.board).uid)
	t.eq(Weather.sight(rs), 1, "灯拿掉")
	_set_lamp(rs, c, 0)
	var sword := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
	var far := ItemInstance.create(c.items.get_def(&"shortsword"), 0)
	t.check(rs.board.place(sword, Vector2i(3, 2)) and rs.board.place(far, Vector2i(5, 2)), "两把剑，一把挨着")
	t.eq(Night.edges(rs.board), {sword.uid: 10.0}, "只有挨着的那把")
	var spec := rs.compile_player(true)
	t.eq(spec.amps.filter(func(a: DamageAmp) -> bool: return a.id == Night.LAMP).map(func(a: DamageAmp) -> Array: return a.by_item.keys()), [[sword.uid]], "编进战斗的也是它")
	var lamp := Night.lamp_on(rs.board)
	t.check(lamp.is_loan() and lamp.is_issued(), "借来的，回营收走")
	t.eq(ItemActions.no_sale(lamp.def) if lamp.def.is_commission() else "", "act.run_only", "不能卖")
	rs.dispose()


static func _seen(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 看见过的不再忘：灯堵死了、读档以后都还在；首领、撤离点一直看得见")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	_set_lamp(rs, c, 0)
	var wide := rs.fog_seen.duplicate()
	_set_lamp(rs, c, 4)
	t.eq(rs.fog_seen, wide, "堵死了不忘")
	t.check(not Weather.hidden_ids(rs).is_empty(), "远处还黑着")
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type in [&"core", &"extract"]:
			t.check(not Weather.hidden(rs, id), "首领、撤离点看得见")
	rs.night["dim"] = 2
	rs.night.merge({"snuffs": 2, "out": 1, "black": true, "rush": true, "more": 1}, true)
	rs.night["lifts"] = 3
	rs.night["rest"] = {"4": 2}
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.eq([back.night, back.fog_seen], [rs.night, rs.fog_seen], "读档一样")
	t.eq(back.events.battle_hp_mult, Night.FOE_HP, "读档后敌人还是夜里的")
	rs.dispose()
	back.dispose()


static func _fog(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 起雾的夜里再少一步，最少一步")
	var rs := _start(c, 7, Weather.FOG)
	rs.pick_spawn(rs.map.entry_ids[0])
	var got := []
	for free in 5:
		_set_lamp(rs, c, 4 - free)
		got.append(Weather.sight(rs))
	t.eq(got, [1, 1, 1, 2, 3], "少一步，最少一步")
	rs.night["dark"] = true
	t.eq(Weather.sight(rs), 2, "灯又暗着，再少一步")
	rs.dispose()


static func _dim(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 灯被扑暗，接下来正好 2 步少看 1 步")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	_set_lamp(rs, c, 0)
	rs.night["dim"] = Night.DIM_STEPS
	var got := [Weather.sight(rs)]
	for _i in 4:
		Night.stepped(rs)
		got.append(Weather.sight(rs))
	t.eq(got, [4, 3, 3, 4, 4], "暗两步就好")
	rs.dispose()


static func _moths(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 扑灯蛾群：夜里普通战斗的四分之一；试用台打一场，掉蛾粉；扑中了灯会暗")
	var rs := _start(c)
	var fights := 0
	var moths := 0
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if n.type == &"battle" and EnemyKit.has_enemy(n.content):
			fights += 1
			moths += int(String(n.content["enemy"]) == String(Night.MOTH))
	t.eq(moths, ceili(fights * Night.MOTH_SHARE), "%d 场里 %d 群" % [fights, moths])
	rs.dispose()
	var hits := 0
	var dims := 0
	for seed_ in range(1, 9):
		var f := NodeTrial.new_flow("user://%s_trial" % PREFIX)
		t.eq(NodeTrial.enter(f, {"kind": "battle", "id": "moth_lamp", "night": true, "seed": seed_, "items": "bag_leather,shortsword"}), "", "进得去")
		var told := []
		f.run.night_told.connect(func(k: String) -> void: told.append(k))
		if not f.run.events.pending_battle.is_empty():
			f.run.events.start_pending_battle()
		var last := f.run.events.last_battle
		t.eq(String(last["content"]["enemy"]), "moth_lamp", "打的是蛾群")
		t.check((last["enemy"] as CombatantSpec).items.size() >= 2, "带着蛾粉")
		var hit := told.has("night.dimmed")
		dims += int(hit)
		hits += 1
		t.eq(int(f.run.night["dim"]), Night.DIM_STEPS if hit else 0, "扑中了才暗")
		NodeTrial.leave(f)
	t.check(dims > 0, "%d 场里 %d 场扑暗了灯" % [hits, dims])


static func _shops(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 一半的店关门：走进去什么也没发生，天亮再来能逛；开着的多一件史诗")
	for seed_ in range(1, 9):
		var rs := _start(c, seed_)
		var shops: Array[MapNode] = []
		for id in rs.map.node_ids():
			if rs.map.get_node(id).type == &"shop":
				shops.append(rs.map.get_node(id))
		var shut := shops.filter(func(n: MapNode) -> bool: return n.content.has(Night.SHUT))
		@warning_ignore("integer_division")
		t.eq(shut.size(), shops.size() / 2, "种子 %d：%d 家关 %d 家" % [seed_, shops.size(), shut.size()])
		if shut.is_empty():
			rs.dispose()
			continue
		rs.pick_spawn(rs.map.entry_ids[0])
		var told := []
		rs.events.shop_shut.connect(func(n: MapNode) -> void: told.append(n.id))
		rs.events.handle(shut[0])
		t.check(told == [shut[0].id] and rs.events.current_shop == null and rs.events.pending.is_empty() and not shut[0].is_visited(), "关着门")
		for n in shops:
			if not shut.has(n):
				rs.events._open_shop(n)
				var day := ShopSession.new(MapNode.from_dict({"id": n.id, "type": "shop", "content_seed": n.content_seed}), rs.economy, c.items, Wallet.new(0), rs.events.depth_at(n), 1.0, rs.bag_pool)
				t.check(_epics(rs.events.current_shop.board) >= _epics(day.board) + 1, "开着的多一件史诗")
				rs.events.current_shop.leave()
				break
		Night.break_dawn(rs)
		rs.events.handle(shut[0])
		t.check(rs.events.current_shop != null or not rs.events.pending.is_empty(), "天亮了，能逛")
		rs.dispose()


static func _epics(board: GridInventory) -> int:
	return board.items().filter(func(i: ItemInstance) -> bool: return i.def.rarity == 3).size()


static func _lifts(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 搜索点头一件正好高一档，每图最多 6 次；同一个点只一次")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	var spots: Array[MapNode] = []
	for id in rs.map.node_ids():
		if rs.map.get_node(id).type == &"search":
			spots.append(rs.map.get_node(id))
	var ups := 0
	for n in spots:
		var pool := SearchSession.candidates(rs.node_rules.search, c.items).filter(func(id: StringName) -> bool: return c.items.get_def(id).rarity == 1 and not c.items.get_def(id).is_unique())
		var got: Array[StringName] = [pool[0], pool[1]]
		var s := SearchSession.new(n, rs.node_rules.search, c.items, RandomNumberGenerator.new())
		Night.lift(rs, s, got)
		t.eq(got[1], pool[1], "只管头一件")
		ups += int(c.items.get_def(got[0]).rarity == 2)
		var again: Array[StringName] = [pool[0]]
		Night.lift(rs, s, again)
		t.eq(again[0], pool[0], "同一个点只一次")
	t.check(spots.size() > Night.LIFTS, "点够多（%d）" % spots.size())
	t.eq([ups, rs.night["lifts"]], [Night.LIFTS, Night.LIFTS], "一共这么多次")
	var before := _start(c, 7, &"", false)
	before.pick_spawn(before.map.entry_ids[0])
	rs.night["lifts"] = 0
	var same := true
	var raised := 0
	for n in spots:
		n.content.erase(Night.LIFTED)
		var a := rs.events._search_session(n)
		rs._night_search(a)
		var b := before.events._search_session(before.map.get_node(n.id))
		var ga: Array = a.search().get("found", [])
		var gb: Array = b.search().get("found", [])
		if ga.size() != gb.size():
			same = false
		elif not ga.is_empty() and ga[0] != gb[0]:
			raised += 1
			t.eq(c.items.get_def(ga[0]).rarity, c.items.get_def(gb[0]).rarity + 1, "正好高一档")
	t.check(same and raised <= Night.LIFTS and raised > 0, "真的搜一遍也是（提了 %d 次）" % raised)
	before.dispose()
	rs.dispose()


static func _hunters(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 猎手追人时每 3 步停 1 步；没在追就从头数；白天不停")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	var h := Hunter.new()
	h.uid = 3
	var got := []
	for chasing in [true, true, true, true, true, true, true, false, true, true, true]:
		got.append(Night.hunter_rests(rs, h, chasing))
	t.eq(got, [false, false, true, false, false, true, false, false, false, false, true], "停的那几步")
	Night.break_dawn(rs)
	t.check(not range(6).any(func(_i: int) -> bool: return Night.hunter_rests(rs, h, true)), "天亮了不停")
	rs.dispose()


static func _numbers(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 普通战斗生命 +15%、经验 +20%；休息多回 1；钟少 2")
	var rs := _start(c)
	var day := _start(c, 7, &"", false)
	rs.pick_spawn(rs.map.entry_ids[0])
	day.pick_spawn(day.map.entry_ids[0])
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		if EnemyKit.has_enemy(n.content) and n.type in [&"battle", &"elite", &"core"]:
			t.eq(float(n.content.get(EnemyKit.HP_MULT, 1.0)), Night.FOE_HP if n.type == &"battle" else 1.0, "%s 的生命" % n.type)
	t.eq(rs.buff_context().rest_bonus - day.buff_context().rest_bonus, 1, "休息多 1")
	t.eq(CountdownModule.of(day).limit() - CountdownModule.of(rs).limit(), 2, "钟少 2")
	var xp := []
	for r: RunState in [rs, day]:
		var lv := LevelModule.of(r)
		for kind in ["battle", "elite"]:
			var was := lv.xp
			r.events.last_battle = {"type": kind}
			lv._on_battle(null, null, true)
			xp.append(lv.xp - was)
	t.eq([xp[0], xp[1]], [xp[2] * 1.2, xp[3]], "普通战斗多两成，精英不变")
	rs.dispose()
	day.dispose()


static func _market(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 夜市：约三成的夜里有；三个摊子，最低稀有，便宜一成；离开、读档、再来都不重抽")
	var seen := 0
	var with := -1
	for seed_ in range(1, 61):
		var r := _start(c, seed_)
		var at := _market_of(r)
		if at >= 0:
			seen += 1
			with = seed_
			for one: Dictionary in r.map.get_node(at).content[Night.STALLS]:
				for id in one[ShopSession.FIXED_KEY]:
					t.check(c.items.get_def(StringName(String(id))).rarity >= 2, "最低稀有")
		r.dispose()
	t.check(seen >= 9 and seen <= 28, "60 个种子里 %d 个有" % seen)
	var rs := _start(c, with)
	rs.event_defs = c.events
	rs.pick_spawn(rs.map.entry_ids[0])
	rs.wallet.earn(5000, &"test")
	var node := rs.map.get_node(_market_of(rs))
	rs.travel.current_id = node.id
	rs.events.handle(node)
	t.check(rs.events.pending_event() != null and rs.events.pending_event().id == Night.MARKET_EVENT, "夜市的那一屏")
	var stock := []
	for i in 3:
		t.check(rs.events.choose(i), "看第 %d 个摊子" % (i + 1))
		var shop := rs.events.current_shop
		t.check(shop != null and shop.board.item_count() > 0, "有货")
		var goods := shop.board.items()
		stock.append(goods.map(func(it: ItemInstance) -> String: return String(it.def.id)))
		for it: ItemInstance in goods:
			if not it.def.is_valuable():
				t.eq(shop.goods_price(it), ShopSession.price_for(it.def, rs.economy, rs.buff_context().shop_price_mult * 0.9), "便宜一成")
		shop.leave()
		t.check(rs.events.pending_event() != null, "看完回到夜市")
	t.check(rs.events.choose(3) and rs.events.pending.is_empty() and not node.is_visited(), "走了，还能再来")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	back.event_defs = rs.event_defs
	for r: RunState in [rs, back]:
		var again := []
		for i in 3:
			r.events._open_stall(r.map.get_node(node.id), i)
			again.append(r.events.current_shop.board.items().map(func(it: ItemInstance) -> String: return String(it.def.id)))
			r.events.current_shop.leave()
			r.events.pending = {}
		t.eq(again, stock, "货一样")
	rs.dispose()
	back.dispose()


static func _market_of(r: RunState) -> int:
	for id in r.map.node_ids():
		if r.map.get_node(id).content.has(Night.STALLS):
			return id
	return -1


static func _dawn(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 打赢首领天就亮：全看得见，敌人变回白天的，店开门，结算记着天亮；钟不还")
	var rs := _start(c)
	rs.pick_spawn(rs.map.entry_ids[0])
	var limit := CountdownModule.of(rs).limit()
	t.check(not RunResult.estimate(rs).dawn, "天还没亮")
	rs.events.boss_defeated.emit(rs.map.get_node(rs.map.goal_ids[0]))
	t.check(Weather.hidden_ids(rs).is_empty() and not Night.now(rs), "全看得见")
	for id in rs.map.node_ids():
		var n := rs.map.get_node(id)
		t.check(not n.content.has(Night.SHUT) and (n.type != &"battle" or not n.content.has(EnemyKit.HP_MULT)), "变回白天")
	t.eq([rs.buff_context().rest_bonus, rs.buff_context().epic_stock, rs.buff_context().battle_xp, rs.events.battle_hp_mult], [0, 0, 0, 1.0], "好处坏处都停")
	t.eq(CountdownModule.of(rs).limit(), limit, "钟不还")
	t.check(RunResult.estimate(rs).dawn, "结算记着天亮")
	rs.dispose()


static func _dust(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 蛾粉打造时顶任意植物类材料，有真的先用真的")
	var dust := c.items.get_def(Night.DUST)
	t.eq([dust.rarity, dust.cell_count(), dust.has_tag(&"nature"), dust.has_tag(&"material")], [1, 1, true, true], "自然材料，1×1，优良")
	var meta := MetaState.new()
	var r := SmithRecipeDef.new()
	r.id = &"t"
	r.inputs = {"ironwood_branch": 1, "iron_ore": 1}
	r.material_slots = [{"material": "wood", "min": 2, "count": 1}] as Array[Dictionary]
	for id in [Night.DUST, Night.DUST, &"iron_ore"]:
		var it := ItemInstance.create(c.items.get_def(id), 0)
		it.uid = meta.allocate_uid()
		t.check(meta.warehouse.try_add(it, true), "放得下")
	t.eq(Smithy.have(meta, r), {"ironwood_branch": 1, "iron_ore": 1, "slot:0": 1}, "两份粉顶两样")
	var picks := Smithy.fill_picks(meta, r, {})
	t.check(Smithy.picks_ok(meta, r, picks), "填得满")
	var real := ItemInstance.create(c.items.get_def(&"ironwood_branch"), 0)
	real.uid = meta.allocate_uid()
	meta.warehouse.try_add(real, true)
	t.eq(Smithy.line_choices(meta, r, "ironwood_branch")[0].uid, real.uid, "真的排前面")
	r.inputs = {"iron_ore": 2}
	r.material_slots = [] as Array[Dictionary]
	t.eq(Smithy.have(meta, r)["iron_ore"], 1, "顶不了矿")


static func _day(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("NIGHT-01 · 白天：没有提灯、没有蛾子、不写存档键")
	var rs := _start(c, 7, &"", false)
	rs.pick_spawn(rs.map.entry_ids[0])
	t.check(rs.night.is_empty() and not rs.to_dict().has("night") and Night.lamp_on(rs.board) == null, "没有夜里的东西")
	t.check(not JSON.stringify(rs.to_dict()).contains("moth_") and not JSON.stringify(rs.to_dict()).contains("night_"), "存档里也没有")
	t.check(Weather.hidden_ids(rs).is_empty(), "全看得见")
	rs.dispose()

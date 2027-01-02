## GUILD-02 · 猎饵屋、完整剥取、放归记录、两种纸条（docs/collaboration/推进/发布/2026-12-23-内容第二十批.md）。
## 用固定图 guild_beasts：1 出生，2、6、5 搜索，3 事件，4 焰狼，7 拦路的人，9 精英穴熊，8 撤离
extends RefCounted

const G1 := preload("res://tests/meta/test_guild_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Ui := preload("res://tests/ui/test_faction_specialty.gd")
const Hunters := preload("res://core/run/specialties/hunters.gd")
const PREFIX := "guild_01"


static func _flow(rep: int) -> Array:
	var c := TestSupport.load_content("free_mode")
	c.chapter = TestSupport.on_map(c.chapter, "guild_beasts")
	var f := G1._flow(c)
	G1._done(f, [G1.TOE, G1.HIDE, G1.LEAD, G1.FIRE, G1.SEED], rep)
	return [f, c]


static func _begin(f: GameFlow, c: TestSupport.Content) -> RunState:
	return G1._begin(f, c, 5)


static func _bait(s: RunState) -> ItemInstance:
	s.board.requires_bag = false
	var inst := ItemInstance.create(s.items.get_def(GuildModule.BAIT), 0)
	return inst if s.board.try_add(inst, true) else null


static func run_house(t: TestCase) -> void:
	t.begin("GUILD-02 · 猎饵屋：50 声望才开；24 金一份，有一份就先不卖，钱不够说明原因；没到声望不装模块、不写存档")
	var fc := _flow(49)
	var f: GameFlow = fc[0]
	f.meta.funds = 100
	t.eq(f.buy_bait(), UiText.t("bait.closed"), "49：没开")
	var low := _begin(f, fc[1])
	t.check(GuildModule.of(low) == null and not low.to_dict()["modules"].has("guild"), "49：没有模块、存档没有这一键")
	var other := low.map.to_dict()
	low.fail(&"time_out")
	f._settle_run()
	f.meta.fell[String(low.chapter.id)] = {}     # FELL-01：上面那趟倒下会在下一趟图上留一处记号，这里只比猎饵屋
	f.meta.commissions.rep["hunters"] = 50
	t.eq([f.buy_bait(), f.meta.funds], ["", 76], "50：买了，扣 24")
	t.eq([f.buy_bait(), f.meta.funds], [UiText.t("bait.own"), 76], "有一份：不再卖，不扣钱")
	f.meta.warehouse.remove(f.meta.warehouse.items()[0].uid)
	f.meta.funds = GuildPerks.PRICE - 1
	t.eq(f.buy_bait(), UiText.t("bait.poor"), "钱不够")
	t.eq(f.meta.warehouse.item_count(), 0, "没给")
	var s := _begin(f, fc[1])
	t.eq(GuildModule.of(s).open, {"bait": true}, "50：只开猎饵")
	t.eq(s.map.to_dict(), other, "同一个种子，图和敌人不变")
	t.eq(f.items.get_def(GuildModule.BAIT).description, "", "说明留空")
	Support.cleanup(PREFIX)


static func run_bait(t: TestCase) -> void:
	t.begin("GUILD-02 · 猎饵：先看得见引来谁、从哪来；对调后两边内容都对；精英、人、任务标着的引不动；没得引不消耗；一趟一次；存读")
	var fc := _flow(50)
	var s := _begin(fc[0], fc[1])
	var mod := GuildModule.of(s)
	var bait := _bait(s)
	t.not_null(bait, "饵带着")
	if bait == null:
		return
	t.eq(mod.bait_options(), [{"to": 2, "from": 4, "enemy": "flame_wolf"}, {"to": 3, "from": 4, "enemy": "flame_wolf"}] as Array[Dictionary], "两处都能丢，引来的是焰狼，不是更近的精英")
	t.eq(mod.lay(bait, 5), "", "不相邻：丢不成")
	t.check(s.board.has_item(bait.uid) and not mod.baited, "饵还在")
	var wolf := s.map.get_node(4).content.duplicate(true)
	var search := s.map.get_node(2).content.duplicate(true)
	var seeds := [s.map.get_node(4).content_seed, s.map.get_node(2).content_seed]
	var tiers := [s.map.get_node(2).tier, s.map.get_node(4).tier]
	var said := mod.lay(bait, 2)
	t.eq(said, UiText.t("bait.done") % "焰狼", "说一句")
	t.eq([s.map.get_node(2).type, s.map.get_node(4).type], [&"battle", &"search"], "类型对调")
	t.eq([s.map.get_node(2).content, s.map.get_node(4).content], [wolf, search], "内容对调：配装一件不差")
	t.eq([s.map.get_node(2).content_seed, s.map.get_node(4).content_seed], seeds, "种子跟着内容走")
	t.eq([s.map.get_node(2).tier, s.map.get_node(4).tier], tiers, "层数跟着地方")
	t.check(not s.board.has_item(bait.uid), "饵用掉了")
	var again := _bait(s)
	t.eq([mod.bait_why(), mod.lay(again, 3)], [UiText.t("bait.used"), ""], "一趟一次")
	t.check(s.board.has_item(again.uid), "第二份还在")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	t.check(back != null and GuildModule.of(back).baited, "读档记得用过")
	# 引不动的
	for why: String in ["beast_gone", "quest", "marked"]:
		var s2 := _begin(fc[0], fc[1])
		var m2 := GuildModule.of(s2)
		var b2 := _bait(s2)
		match why:
			"beast_gone":
				s2.map.get_node(4).state = MapNode.State.VISITED
			"quest":
				s2.map.get_node(4).content["quest"] = "x"
			"marked":
				CommissionModule.of(s2).tracks.marks = [{"node": 4, "kind": "beast", "i": 0}] as Array[Dictionary]
		t.eq(m2.bait_why(), UiText.t("bait.none"), "%s：引不动，说明原因" % why)
		t.eq([m2.lay(b2, 2), s2.board.has_item(b2.uid), m2.baited], ["", true, false], "%s：饵不消耗" % why)
	Support.cleanup(PREFIX)


static func run_dress(t: TestCase) -> void:
	t.begin("GUILD-02 · 完整剥取：头一回打赢普通野兽，退掉赏金换一件；同稀有度，只列有的；精英不算；不和追迹者换同一份；钱不够不能换")
	var fc := _flow(75)
	var f: GameFlow = fc[0]
	var s := _begin(f, fc[1])
	var mod := GuildModule.of(s)
	t.eq(mod.open, {"bait": true, "dress": true}, "75")
	G1._win(s, &"raider", s.map.get_node(7))
	t.check(mod.dress.is_empty(), "打赢人：没有")
	var node := s.map.get_node(4)
	var box: GridInventory = null
	for i in 12:     # 掉不掉兽材看种子：一直没掉就一直等着
		node.content_seed = 7004 + i
		box = G1._win(s, &"flame_wolf", node)
		if not mod.dress.is_empty():
			break
	t.check(not mod.dress.is_empty(), "打赢焰狼：有得换")
	if mod.dress.is_empty():
		return
	var gold := int(mod.dress["gold"])
	t.check(gold > 0 and s.wallet.balance >= gold, "记下这一战的赏金 %d" % gold)
	var uid := int((mod.dress["swap"] as Dictionary).keys()[0])
	var part := box.get_item(uid)
	for id: String in mod.dress["swap"][str(uid)]:
		var def := s.items.get_def(StringName(id))
		t.check(Hunters._is_part(def) and def.rarity == part.def.rarity and def.id != part.def.id and not def.has_tag(&"no_random_source"), "%s 同稀有度、常规来源" % id)
	box.remove(uid)
	s.board.requires_bag = false
	s.board.try_add(part, true)
	var rows := mod.actions(part)
	t.eq(rows.size(), (mod.dress["swap"][str(uid)] as Array).size(), "一样一颗按钮")
	var had := s.wallet.balance
	s.wallet.spend(had, &"test")
	t.check(mod.actions(part).all(func(r: Dictionary) -> bool: return r["why"] == UiText.t("guild.dress_poor") % gold), "钱不够：灰着写原因")
	t.eq((rows[0]["run"] as Callable).call(), "", "钱不够：换不了")
	t.check(s.board.has_item(uid), "还在")
	s.wallet.earn(had, &"test")
	var to := StringName(String(mod.dress["swap"][str(uid)][0]))
	t.check(String((rows[0]["run"] as Callable).call()) != "", "换了")
	t.eq([s.board.has_item(uid), s.wallet.balance, G1._find(s.board, to) != null], [false, had - gold, true], "原件没了，退了赏金，多了那一件")
	t.eq(mod.actions(G1._find(s.board, to)).size(), 0, "只换一次")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	t.eq(GuildModule.of(back).dress["used"], String(to), "读档记得换过")
	# 和追迹者同一份尸体
	mod.dress = {}
	var spec := SpecialtyModule.new()
	spec.slots.append(SpecialtySlot.make(&"hunters", &"", s))
	spec._run = s
	s.modules[SpecialtyModule.ID] = spec
	var corpse := GridInventory.new(Vector2i(4, 4))
	var hide := ItemInstance.create(s.items.get_def(&"beast_hide"), 0)
	corpse.try_add(hide, true)
	s.events.last_battle = {"content": {"enemy": "flame_wolf"}, "type": "battle"}
	spec.slots[0].data["swap"] = {str(hide.uid): ["beast_fang"]}
	mod.on_loot(node, corpse)
	t.check(mod.dress.is_empty(), "追迹者正换着的那一份不再给")
	spec.slots[0].data["swap"] = {}
	s.events.last_battle["type"] = "elite"
	mod.on_loot(node, corpse)
	t.check(mod.dress.is_empty(), "精英不算")
	s.events.last_battle["type"] = "battle"
	mod.on_loot(node, corpse)
	t.check(not mod.dress.is_empty(), "别的普通野兽照给")
	Support.cleanup(PREFIX)


static func _note(f: GameFlow, goal: String, n: int) -> StringName:
	var book := f.meta.commissions
	for r: Dictionary in Commissions.faction(G1.HUNTERS).regular:
		if String(r["goal"]) == goal:
			book.notes["note_9"] = {"faction": "hunters", "goal": goal, "params": {}, "count": n, "band": 0, "left": 3,
				"name": r["name"], "text": r["text"], "names": r["names"], "texts": r["texts"], "funds": 10}
	book.entries["note_9"] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": 1}
	return &"note_9"


static func run_notes(t: TestCase) -> void:
	t.begin("GUILD-02 · 两种纸条各交一遍：辨认足迹到访野兽旁边；脚下留痕同一头旁边看两处，不必打；打掉就换一头，存读接着算")
	var fc := _flow(50)
	var f: GameFlow = fc[0]
	var book := f.meta.commissions
	var id := _note(f, "near_beast", 2)
	var s := _begin(f, fc[1])
	t.eq(G1._kinds(s, CommissionTracks.BEAST).map(func(m: Dictionary) -> int: return m["node"]), [4], "标着焰狼那个点")
	t.eq(CommissionModule.of(s).marks().get(4, ""), UiText.t("track.beast"), "地图上写着")
	G1._enter(s, 2)
	G1._enter(s, 2)
	t.eq(CommissionModule.of(s).progress(id, 0), 1, "同一处只记一次")
	G1._enter(s, 6)
	t.eq(CommissionModule.of(s).progress(id, 0), 1, "不挨着：不算")
	G1._enter(s, 5)
	s.fail(&"time_out")
	f._settle_run()
	t.check(Commissions.is_ready(book, id), "两处：办成，败退也算")
	t.check(bool(f.claim_commission(id)["done"]), "交了")

	id = _note(f, "watch_beast", 1)
	s = _begin(f, fc[1])
	G1._enter(s, 3)
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	t.eq(CommissionModule.of(back).tracks.looks, {4: [3]}, "读档接着算")
	t.eq(CommissionModule.of(s).progress(id, 0), 0, "一处不够")
	G1._enter(s, 2)
	t.eq(CommissionModule.of(s).waiting(&"watch_beast").size(), 0, "两处：办成，没打它")
	s.fail(&"time_out")
	f._settle_run()
	t.check(bool(f.claim_commission(id)["done"]), "交了")

	id = _note(f, "watch_beast", 1)
	s = _begin(f, fc[1])
	s.map.get_node(4).state = MapNode.State.VISITED
	CommissionModule.of(s).refresh_marks()
	t.eq(G1._kinds(s, CommissionTracks.BEAST).size(), 0, "打掉了：不再标")
	t.check(not NoticeBoard.BANDS[&"near_beast"].is_empty() and not NoticeBoard.BANDS[&"watch_beast"].is_empty(), "告示栏贴得出")
	Support.cleanup(PREFIX)


static func run_release(t: TestCase) -> void:
	t.begin("GUILD-02 · 放归：100 声望、标着的野兽才有；不给击杀、掉落、赏金；之后旁边两处照算；一趟一次")
	var fc := _flow(100)
	var f: GameFlow = fc[0]
	var s := _begin(f, fc[1])
	var mod := GuildModule.of(s)
	var node := s.map.get_node(4)
	s.travel.current_id = 4
	s.events.pending_battle = {"node": 4, "type": "battle", "content": node.content, "kind": "node"}
	t.check(not mod.can_release(), "没有观察的纸条：不出现")
	s.fail(&"time_out")
	f._settle_run()
	var id := _note(f, "watch_beast", 1)
	s = _begin(f, fc[1])
	mod = GuildModule.of(s)
	node = s.map.get_node(4)
	G1._enter(s, 2)
	s.travel.current_id = 4
	s.events.pending_battle = {"node": 4, "type": "battle", "content": node.content, "kind": "node"}
	var won := [0]
	s.events.battle_finished.connect(func(_n: MapNode, _r: BattleResult, _w: bool) -> void: won[0] += 1)
	s.events.loot_ready.connect(func(_n: MapNode, _c: GridInventory) -> void: won[0] += 1)
	var gold := s.wallet.balance
	t.check(mod.can_release(), "能放归")
	t.check(f.release_beast(), "放了")
	t.eq([won[0], s.wallet.balance, s.events.pending_battle.is_empty(), node.is_visited()], [0, gold, true, true], "没有战斗、战利品、赏金，点算走过")
	t.eq(CommissionModule.of(s).marks().get(4, ""), UiText.t("track.freed"), "还标着，等着看第二处")
	t.check(not mod.release(), "一趟一次")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())), s.chapter, s.items, s.enemies, s.sets)
	t.eq([GuildModule.of(back).released, CommissionModule.of(back).tracks.freed], [true, [4] as Array[int]], "存读")
	G1._enter(s, 5)
	t.eq(CommissionModule.of(s).waiting(&"watch_beast").size(), 0, "穿过去看第二处：办成")
	s.fail(&"time_out")
	f._settle_run()
	t.check(bool(f.claim_commission(id)["done"]), "交了")
	Support.cleanup(PREFIX)


static func frame_ui(t: TestCase, root: Window) -> void:
	t.begin("GUILD-02 · 界面：营地有买猎饵的一行；背包里猎饵列出能放的点；战前有放归键，按了回到地图")
	var game = Ui._game(root, {})
	var f: GameFlow = game.flow
	f.meta.runs = 6
	f.meta.funds = 100
	f.meta.core_clears.append(&"thunder_ridge")
	f.sync_commissions()
	G1._done(f, [G1.TOE, G1.HIDE, G1.LEAD, G1.FIRE, G1.SEED], 100)
	_note(f, "watch_beast", 1)
	f._go(GameFlow.Screen.META)
	game.base().show_tab("commissions")
	game.base().close_arrival(&"hunters")
	game.base()._commissions.show_sub("story")
	t.check(root.find_child("BaitHouse", true, false) != null, "猎饵屋那一行")
	t.eq(game.base()._commissions.buy_bait(), "", "买到")
	t.eq(f.meta.funds, 100 - GuildPerks.PRICE, "付了钱")
	var setup = Ui._setup(game)
	setup._chapters[0] = TestSupport.on_map(setup._chapters[0], "guild_beasts")
	f.chapters[0] = setup._chapters[0]
	setup.choose_chapter(0)
	setup.set_run_seed(5)
	setup.show_page(2)
	if setup.needs_spawn():
		setup.pick_spawn(setup._preview.entry_ids()[0])
	t.check(Support.depart(setup), "出发")
	game.base().pick_spawn(1)
	Support.skip_opening_pick(game.base(), f.run)
	var inst := _bait(f.run)
	game.base().toggle_bag()
	var acts: Array = game.base().bag_panel().board_actions(inst.uid)
	var bait := acts.filter(func(a: ItemActions.Action) -> bool: return String(a.id).begins_with("bait"))
	t.check(bait.size() == 1 and bait[0].reason == UiText.t("bait.none"), "只有观察目标：引不动，灰着写原因")
	CommissionModule.of(f.run).tracks.marks.clear()
	acts = game.base().bag_panel().board_actions(inst.uid)
	t.eq(acts.filter(func(a: ItemActions.Action) -> bool: return String(a.id).begins_with("bait_") and a.enabled).size(), 2, "两处能放")
	game.base().toggle_bag()
	CommissionModule.of(f.run).refresh_marks()
	f.run.travel.current_id = 2
	t.check(f.step_to(4), "走到野兽那里")
	var key := root.find_child("ReleaseKey", true, false) as BaseButton
	t.check(key != null and key.visible, "战前有放归键")
	if key != null:
		key.pressed.emit()
	t.eq(f.screen, GameFlow.Screen.MAP, "放了，回地图")
	game.queue_free()
	Support.cleanup(PREFIX)

## P04-5 返修（Codex c3d54b121）：「正式开局」—— 走真游戏场景和出发页（新档、跳过序章、选魔法废墟、默认角色、正式生命，不改生命基线），
## 和玩家点「出发」是同一条路（[method SetupScreen.depart]）。A1 的开关对照、A10 的完整跨局路线都从这里开局
extends RefCounted

const FlowSupport := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
## 固定种子的路线定下之后才进随机池（搜索、掉落、包池）的道具：从这份道具库里拿掉，免得每加一件新道具，随机就整条错位、
## 固定路线搜不到原来那件。以后有新道具让固定路线翻不出东西，就把编号加在这里（新道具自己的来源由各自的套件测）
const LATER: Array[StringName] = [&"survey_wheel_2", &"survey_wheel_3", &"survey_wheel_4", &"track_plate_2", &"track_plate_3", &"track_plate_4", &"split_prism_2", &"split_prism_3", &"split_prism_4", &"scripture_folder_2", &"scripture_folder_3", &"scripture_folder_4",
	&"insulated_sleeve_2", &"insulated_sleeve_3", &"insulated_sleeve_4", &"seal_scale_2", &"seal_scale_3", &"seal_scale_4",
	&"slip_strap", &"slip_strap_padded", &"slip_strap_twin", &"cargo_rack", &"cargo_rack_braced", &"cargo_rack_master", &"return_pack",
	&"lab_case_2", &"lab_case_3", &"lab_case_4", &"map_folder_2", &"map_folder_3", &"map_folder_4",
	&"prayer_pouch_2", &"prayer_pouch_3", &"prayer_pouch_4", &"twin_sack_2", &"twin_sack_3", &"twin_sack_4",
	&"alchemy_pack_2", &"alchemy_pack_3", &"alchemy_pack_4", &"bottomless_sack_2", &"bottomless_sack_3", &"bottomless_sack_4",
	&"journal_bag_2", &"journal_bag_3", &"journal_bag_4", &"rescue_pack_2", &"rescue_pack_3", &"rescue_pack_4",
	&"pet_ember_pup", &"pet_tusk_piglet", &"pet_viper_hatchling", &"pet_vulture_chick", &"pet_ram_lamb", &"pet_swift_chick", &"pet_crab_hatchling", &"pet_echo_chick", &"pet_rope_ratling",
	&"struck_timber", &"ram_horn", &"storm_core", &"lightning_rod", &"crab_pincer", &"crab_shell", &"spore_sac", &"collapse_pick",
	&"ring_shield", &"wax_shield", &"spiked_board", &"spring_buckler", &"oilskin_umbrella",     # SHIELD-01
	&"escapement", &"flywheel", &"ratchet_clasp", &"relief_valve",
	&"drover_whip", &"casting_net", &"stone_flail", &"glazed_knife", &"return_dart", &"toll_pike",
	&"mirror_pack", &"mirror_pack_fine", &"mirror_pack_master", &"rift_bag", &"rift_bag_long", &"rift_bag_master",
	&"patch_bag", &"patch_bag_fine", &"patch_bag_master", &"greed_pouch", &"greed_pouch_thick", &"greed_pouch_master",
	&"escort_pouch", &"shuttle_case", &"rotary_rack",
	&"checker_bag", &"checker_bag_fine", &"checker_bag_master", &"well_bag", &"well_bag_wide", &"well_bag_master",     # BAG-PACK-04
	&"tide_line_bag", &"tide_line_bag_wide", &"tide_line_bag_master", &"nesting_bag", &"nesting_bag_wide", &"nesting_bag_master",
	&"quilted_coat", &"bark_vest", &"bone_harness", &"glazed_scale", &"runecloth_robe", &"stone_mantle", &"wicker_shield", &"mirror_shield",
	&"tuning_fork", &"lead_bob", &"blank_clasp", &"candle_stub", &"slow_sand", &"twin_knot", &"cracked_bell", &"counting_rods",
	&"fire_jar", &"lime_pouch", &"caltrops", &"acid_vial",
	&"rope_gloves", &"falconer_glove", &"mailed_fists", &"left_glove", &"felt_boots", &"nailed_boots", &"soft_soles",     # GLOVE-01
	&"share_pack_2", &"share_pack_3", &"share_pack_4", &"graft_shears_2", &"graft_shears_3", &"graft_shears_4", &"seedling_case_2", &"seedling_case_3", &"seedling_case_4",
	&"whistling_arrows", &"hook_arrows", &"gravel_arrows", &"threaded_arrows",
	&"hide_drum", &"bone_flute", &"hand_bell", &"reed_pipe", &"horn_lute",
	&"jealous_blade", &"hungry_box", &"wandering_ring", &"heavy_heart", &"upside_lamp", &"last_page",     # CURSE-01
	&"rusty_sword", &"closed_bud", &"cracked_shield", &"heavy_sack", &"stray_pup", &"blank_book",     # TRANSFORM-01
	&"mourner_spade", &"mourner_coat", &"mourner_bell", &"juggler_knives", &"juggler_ball", &"juggler_shoes", &"wellkeeper_hook", &"wellkeeper_bucket", &"wellkeeper_rope",     # SET-01
	&"returning_blade", &"fish_spear", &"sling_stones", &"juggling_axes", &"last_resort",     # THROW-01
	&"boundary_stone", &"sinker_stone", &"paper_whirl"]     # STAR-SMALL-01


static func hold_later(items: ItemDatabase) -> void:
	for id in LATER:
		items._defs.erase(id)


## 后来才加进这一章的事件：固定种子的路线用这份章节，路上抽到的事件和以前一样（作用同 [constant LATER]）
const LATER_EVENTS: Array[String] = ["event_ruin_well", "event_ruin_toll", "event_ruin_armor",
	&"charm_haste", &"charm_double", &"charm_silence", &"charm_borrow", &"charm_guard", &"charm_seal", &"charm_blank"]


static func route_chapter(chapter: ChapterDef) -> ChapterDef:
	var copy: ChapterDef = chapter.duplicate()
	var by_type := chapter.chapter_events.duplicate(true)
	for type in by_type:
		for id in LATER_EVENTS:
			(by_type[type] as Dictionary).erase(id)
	copy.chapter_events = by_type
	copy.spot_share = 0.0     # SEARCH-01：固定路线定下之后才有的三种搜索点
	copy.line_share = 0.0     # LINE-01
	copy.charm_share = 0.0     # CHARM-ID-01
	copy.hands_share = 0.0     # HANDS-01：同上，要动手摆的四则
	copy.old_event_share = 0.0     # EVENT-MORE-03
	copy.sky_event_share = 0.0     # NIGHT-EVENT-01
	copy.later_share = 0.0     # LATER-01：同上
	return copy


## 同上，固定路线定下之后才进敌人池的精英（ELITE-01）：从这份敌人库的池子副本里拿掉它们的行，免得固定种子的精英点换人
const LATER_ENEMIES: Array[StringName] = [&"mimic_duelist", &"beat_keeper", &"ore_hauler",
	&"coin_snatcher", &"tally_man", &"door_jammer",     # RUINS-FOE-01
	&"candle_keeper", &"brass_twins", &"rope_walker",     # ELITE-05
	&"snow_sweeper", &"bell_seal", &"seed_spitter", &"shed_skin", &"barnacle_pack", &"net_mender",     # FOE-NEW-01
	&"post_road_shield_crossbow"]     # CONTENT-POST-ROAD-SHIELD-CROSSBOW


static func hold_later_enemies(enemies: EnemyDatabase) -> void:
	enemies._enemies.erase(&"archivist")     # RUINS-BOSS-03：不在池里，正式开局另掷
	enemies._enemies.erase(&"missing_hour")     # HOUR-BOSS-03：同上
	for who in ErrandHunter.WHO:     # HUNTER-04：库里没有他们，猎手就不会换人
		enemies._enemies.erase(who)
	for id in enemies._pools:
		var pool := (enemies._pools[id] as EnemyPool).duplicate() as EnemyPool     # 池子资源各套件共用，只改副本
		pool.entries = pool.entries.filter(func(e: EnemyPoolEntry) -> bool: return not LATER_ENEMIES.has(e.enemy))
		enemies._pools[id] = pool


## 开一个真游戏场景（新档，存档放在 [param prefix] 名下）。走出征页的「跳过剩余教程」（[method GameFlow.skip_remaining_tutorials]）：
## 三段序章记成通过、跳过的固定奖励进仓库，和新玩家点【不需要】一样
static func game(root: Window, prefix: String, keep := false) -> Node:
	var p := FlowSupport.paths(prefix)
	if not keep:
		FlowSupport.cleanup(prefix)
	var g = (load(GAME) as PackedScene).instantiate()
	g.save_path = p["run"]
	g.meta_path = p["meta"]
	g.settings_path = p["settings"]
	root.add_child(g)
	var flow: GameFlow = g.flow
	hold_later(flow.items)
	hold_later_enemies(flow.enemies)
	for i in flow.chapters.size():     # SEARCH-01：同 [method route_chapter]，三种搜索点不进固定路线
		var plain := flow.chapters[i].duplicate() as ChapterDef
		plain.spot_share = 0.0
		plain.line_share = 0.0
		plain.charm_share = 0.0
		plain.hands_share = 0.0
		plain.old_event_share = 0.0     # EVENT-MORE-03
		plain.sky_event_share = 0.0     # NIGHT-EVENT-01
		plain.later_share = 0.0
		flow.chapters[i] = plain
	if not keep:
		flow.skip_remaining_tutorials()
	return g


static func chapter_of(flow: GameFlow, id: StringName) -> ChapterDef:
	for c in flow.chapters:
		if c.id == id:
			return c
	return null


## 在出发页选魔法废墟、种子 [param run_seed]、难度（[param difficulty] 为空 = 默认第一档）、默认角色，点「出发」。
## [param build_sample] < 0 = 照章节配置；0 / 1 = 这一次临时关 / 开（关入口基线），出发后还原章节配置。返回这一局；出不了 null
## [param faith] 非空 = 在出发页的万神院面板里选这位神（[method SetupScreen.choose_god]），要先 [method open_temple]
## [param funds] > 0 = 出发页「带钱」滑条拨到这么多（[method SetupScreen.set_carry_funds]）
static func depart(g: Node, run_seed: int, difficulty: StringName = &"", build_sample := -1, faith: StringName = &"", funds := 0) -> RunState:
	var flow: GameFlow = g.flow
	var ch := chapter_of(flow, &"free_mode")
	if ch == null:
		return null
	if difficulty != &"":
		var d: DifficultyDef = null
		for x in flow.difficulties:
			if x.id == difficulty:
				d = x
		if d != null and d.requires_unlock != &"":
			flow.meta.grant_unlock(d.requires_unlock)
		flow.meta.grant_unlock(Pact.UNLOCK)     # 466：进阶改成铜板选择，开铜板
	flow.new_run()
	var setup = g.base()
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			setup.choose_chapter(i)
	setup.choose_scale(&"")
	if difficulty != &"":
		var picked := false
		for x in flow.difficulties:     # 466：旧进阶 N 摆成铜板上对应的选择（[method Pact.legacy]）
			if x.id == difficulty and x.level > 0:
				setup.choose_difficulty(x.level)
				picked = setup.difficulty().points > 0
		if not picked:     # Codex 196e8d143：选不中不许退回默认档
			push_warning("p04_formal: 出发页没有难度 %s" % difficulty)
			return null
	setup.set_run_seed(run_seed)
	if faith != &"" and not setup.choose_god(faith):
		return null
	if funds > 0:
		setup.set_carry_funds(funds)
	# 像玩家一样把仓库里的装备拖进包（[method SetupScreen.carry_in] = 拖进包里，自动找位置），放不下的留在仓库
	var stock: Array = flow.meta.warehouse.items().duplicate()
	stock.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
	for raw in stock:
		var inst := raw as ItemInstance
		if inst.def.is_bag or inst.def.is_bullion():
			continue
		setup.carry_in(inst.uid)
	var keep_flag := ch.build_sample
	if build_sample >= 0:
		ch.build_sample = build_sample == 1
	var went := FlowSupport.depart(setup)
	ch.build_sample = keep_flag
	if not went or flow.run == null:
		return null
	if difficulty != &"" and flow.run.difficulty_id != Pact.ID:     # 466：进阶出发的一局挂契约难度
		push_warning("p04_formal: 选的是 %s，这一局是 %s" % [difficulty, flow.run.difficulty_id])
		return null
	var map = g.base()
	if map != null and map.has_method("rules_open") and map.rules_open():
		map.close_rules()
	FlowSupport.skip_opening_pick(map, flow.run)
	return flow.run


## 一局的身份：角色、实际难度 id、生命上限（编译出来的正式值）、负重上限、开局背包
static func identity(run: RunState) -> Dictionary:
	var spec := run.compile_player()
	return {"character": String(run.character.id) if run.character != null else "", "difficulty": String(run.difficulty_id),
		"max_hp": StatMath.to_int(spec.max_hp),
		"carry_cap": run.carry_capacity(), "board": run.board.items().map(func(i: ItemInstance) -> String: return String(i.def.id))}


## 角色配置文件里写的生命上限（直接读 data/characters/<id>.tres，不经过这一局的编译）；读不到 -1
static func config_max_hp(character_id: String) -> int:
	var path := "res://data/characters/%s.tres" % character_id
	if not ResourceLoader.exists(path):
		return -1
	var def := load(path) as CharacterDef
	return int(def.base_stats.get("max_hp", def.base_stats.get(&"max_hp", -1))) if def != null else -1


## 出发页不动难度时选中的那一档（解锁了的第一档）
static func default_difficulty(flow: GameFlow) -> StringName:
	var avail := flow.available_difficulties()
	return avail[0].id if not avail.is_empty() else &""


## 老玩家存档的前置（新档要撤离好几局、在撤离点和万神院代表谈过才有信仰，见 test_pantheon_377）：
## 记万神院已经到营地（[member CommissionBook.arrived]，和 [method Commissions.arrive] 写的是同一个键）、
## 用一次解锁机会开这座神殿（[method Pantheon.unlock] 的直接写法：机会数这里不模拟）。之后选神、出征、局内全走正式路径
static func open_temple(flow: GameFlow, faith: StringName) -> bool:
	var f := Pantheon.faction()
	if f == null:
		return false
	flow.meta.commissions.arrived[String(f.id)] = 1
	if not flow.meta.temples.has(faith):
		flow.meta.temples.append(faith)
	return Pantheon.god_open(flow.meta, faith) and flow.faith_open()

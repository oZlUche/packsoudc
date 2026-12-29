## 合成与锻造改造 C 批（报告 307 第三、四节）：新增六张拼接配方 —— 三张局内限定（成品照旧不进随机来源），三张另加的（成品原来的随机来源照旧）
extends RefCounted

const NEW := {
	&"fuse_flame_fang": [&"bloodbone_spike", &"fire_gland", &"flame_fang"],
	&"fuse_frost_fang": [&"bloodbone_spike", &"frost_gland", &"frost_fang"],
	&"fuse_thunder_heavy_crossbow": [&"heavy_crossbow", &"shock_sac", &"thunder_heavy_crossbow"],
	&"fuse_bloodletter": [&"cleaver", &"beast_fang", &"bloodletter"],
	&"fuse_horn_bow": [&"shortbow", &"antler", &"horn_bow"],
	&"fuse_heavy_crossbow": [&"steel_crossbow", &"hardwood_plank", &"heavy_crossbow"],
}
const LIMITED: Array[StringName] = [&"flame_fang", &"frost_fang", &"thunder_heavy_crossbow"]


static func run_new_pairs(t: TestCase) -> void:
	t.begin("307 C 批 · 六张新拼接配方：配得上、成品放得进棋盘；局内限定的三件不进随机来源，另加的三件照旧在")
	var db := ItemDatabase.new()
	db.load_dir()
	var recipes := RecipeDef.load_all()
	var pool := db.ids()
	for id in NEW:
		var spec: Array = NEW[id]
		var r := RecipeDef.find(recipes, spec[0], spec[1])
		t.check(r != null and r.id == id and r.output == spec[2], "%s：%s + %s → %s" % [id, spec[0], spec[1], spec[2]])
		var board := GridInventory.new(Vector2i(10, 6), 1, false)
		var b := ItemInstance.create(db.get_def(spec[1]))
		board.try_add(b, true)
		board.remove(b.uid)
		t.check(not Fusion.landing(board, [b], db.get_def(spec[2])).is_empty() or board.try_add(ItemInstance.create(db.get_def(spec[2])), true), "%s：成品放得进棋盘" % id)
		t.eq(pool.has(spec[2]), not LIMITED.has(spec[2]), "%s：随机来源%s" % [spec[2], "不出" if LIMITED.has(spec[2]) else "照旧"])


## 310 第四步：「不进随机来源」（原 forged_only）的道具，作者数据里除了道具本身、拼接与铁匠配方，没有别处点名它（事件奖励、集市、商店、敌人、地图、章节开局都不行）。
## 三角色（#2903）起，角色出征借件（`loan_kit`）也是固定来源：角色文件只许在借件里点名它们，别的字段照旧不行
static func run_no_random_source(t: TestCase) -> void:
	t.begin("310 · 不进随机来源：生成池里没有、图鉴照列；作者数据只有道具、配方、铁匠配方提到它们")
	var db := ItemDatabase.new()
	db.load_dir()
	var ids: Array[String] = []
	var made: Array[String] = []
	for id in db.all_ids():
		var d := db.get_def(id)
		if d.has_tag(&"run_only") and d.is_no_random_source():     # SCAV-MAKE-01：临时拼装的七件底子，只在一趟里现做，图鉴也不列
			if not TrophyModule.is_trophy(d):     # TROPHY-01 的七件也只在一趟里有，自己的测试数
				made.append(String(id))
		elif d.is_no_random_source() and not d.is_blessed():
			ids.append(String(id))
	# QA-Entrust-Coverage：对照独立写下的清单双向求差，不只数总数（换掉一件、漏标一件总数仍可能对上）
	var expected := _expected_no_random()
	var diff := _diff(ids, expected)
	t.eq(diff, {"missing": [] as Array[String], "extra": [] as Array[String]}, "和独立清单一件不差（%d 件）" % expected.size())
	var pool := db.ids()
	var codex := db.ids(true)
	t.eq(_pool_leaks(ids, pool, codex), [] as Array[String], "生成池里没有、图鉴照列")
	made.sort()
	t.eq(made, ["lost_sheep", "makeshift_blade", "makeshift_bow", "makeshift_buckler", "makeshift_charm", "makeshift_cleaver", "makeshift_relic", "makeshift_vest", "spare_handle"] as Array[String], "只在一趟里有的：现做的七件、折下来的柄（TECH-NEW-01）、走丢的羊（HUNTER-04）")
	t.check(made.all(func(id: String) -> bool: return not pool.has(StringName(id)) and not codex.has(StringName(id))), "只在一趟里有的，生成池和图鉴都没有")
	# 负例：检查本身要能抓到错
	var swapped := ids.duplicate()
	swapped.erase("messenger_pack")
	swapped.append("iron_ingot")
	t.eq(_diff(swapped, expected), {"missing": ["messenger_pack"] as Array[String], "extra": ["iron_ingot"] as Array[String]},
		"负例：换掉一件（总数不变）也抓得到")
	var untagged := ids.duplicate()
	untagged.erase("roast_meat_2")
	t.eq(_diff(untagged, expected)["missing"], ["roast_meat_2"] as Array[String], "负例：漏标一件抓得到")
	var leaky := pool.duplicate()
	leaky.append(&"earth_crystal")
	t.eq(_pool_leaks(ids, leaky, codex), ["earth_crystal"] as Array[String], "负例：混进生成池抓得到")
	var hits: Array[String] = []
	_scan("res://data", ids, hits)
	hits.assign(hits.filter(func(h: String) -> bool: return not _own_drops().has(h)))     # 幼崽、弦臂只从对应的敌人来
	t.eq(hits, [] as Array[String], "别处没点名")
	var loose: Array[String] = []
	for ch: CharacterDef in GameFlow.load_characters():
		var lent := {}
		for row: Dictionary in ch.loan_kit:
			lent[String(row.get("id", ""))] = true
		var text := FileAccess.get_file_as_string("res://data/authoring/characters/%s.json" % ch.id)
		for id in ids:
			if text.contains("\"%s\"" % id) and not lent.has(id):
				loose.append("%s: %s" % [ch.id, id])
	t.eq(loose, [] as Array[String], "角色文件只在出征借件里点名")


## 只从对应敌人来的：PET-01 四种野兽各掉自己的幼崽、HOUR-ENEMY-01 上弦人偶的弦臂、MAP03-B 山径三种敌人、MAP04 矿井首领与事件（只许这几处点名；菌盖另有食堂的味道表）
static func _own_drops() -> Array[String]:
	return ["res://data/authoring/reward_pools/paper_charms.json: charm_haste", "res://data/authoring/reward_pools/paper_charms.json: charm_double", "res://data/authoring/reward_pools/paper_charms.json: charm_silence", "res://data/authoring/reward_pools/paper_charms.json: charm_borrow", "res://data/authoring/reward_pools/paper_charms.json: charm_guard", "res://data/authoring/reward_pools/paper_charms.json: charm_blank", "res://data/authoring/reward_pools/ridge_offerings.json: charm_guard",     # CHARM-01 祭坛、神龛
		"res://data/authoring/enemies/crag_ram.json: husk_ram", "res://data/authoring/enemies/tusk_boar.json: husk_boar", "res://data/authoring/enemies/squall_swift.json: husk_swift",     # HUSK-01：空壳包
		"res://data/authoring/enemies/static_wisp.json: husk_crystal", "res://data/authoring/enemies/lightning_spirit.json: husk_crystal",
		"res://data/authoring/enemies/clockwork_sentry.json: husk_doll", "res://data/authoring/enemies/winding_doll.json: husk_doll", "res://data/authoring/enemies/arc_coil.json: husk_coil",
		"res://data/authoring/enemies/steam_turret.json: husk_boiler", "res://data/authoring/enemies/condenser_automaton.json: husk_boiler",
		"res://data/authoring/enemies/gear_golem.json: husk_golem", "res://data/authoring/enemies/mirror_automaton.json: husk_golem",
		"res://data/authoring/enemies/shieldbearer.json: charm_guard",     # 盾兵的一套配装也叫这个编号，不是纸符
		"res://data/authoring/events/event_astro_hill.json: bag_star_ruler", "res://data/authoring/events/event_astro_hill.json: bag_star_cross", "res://data/authoring/events/event_astro_hill.json: bag_star_fork", "res://data/authoring/events/event_astro_hill_back.json: bag_star_ruler", "res://data/authoring/events/event_astro_hill_back.json: bag_star_cross", "res://data/authoring/events/event_astro_hill_back.json: bag_star_fork",     # ROLE-EVENT-01：占星师的星盘只从专属事件来
		"res://data/authoring/events/event_later_sealed_box.json: sealed_box",     # LATER-01：封好的盒子只从那一则事件来
		"res://data/authoring/enemies/flame_wolf.json: pet_ember_pup", "res://data/authoring/enemies/pit_viper.json: pet_viper_hatchling",
		"res://data/authoring/enemies/thunder_vulture.json: pet_vulture_chick", "res://data/authoring/enemies/tusk_boar.json: pet_tusk_piglet",
		"res://data/authoring/enemies/winding_doll.json: winding_arm",
		"res://data/authoring/enemies/crag_ram.json: pet_ram_lamb", "res://data/authoring/enemies/squall_swift.json: pet_swift_chick", "res://data/authoring/enemies/shell_crab.json: pet_crab_hatchling",
		"res://data/authoring/enemies/storm_harvester.json: storm_rod", "res://data/authoring/enemies/crag_ram.json: ram_hoof",
		"res://data/authoring/enemies/squall_swift.json: swift_beak", "res://data/authoring/enemies/mycelium_mother.json: mycelium_lash",
		"res://data/authoring/enemies/counterweight_colossus.json: counterweight_maul",
		"res://data/authoring/enemies/lamp_foreman.json: foreman_pick",     # MINE-BOSS-03
		"res://data/authoring/enemies/ring_counter.json: ring_axe", "res://data/authoring/enemies/ring_counter.json: bark_hands",     # WOOD-BOSS-03
		"res://data/authoring/enemies/drowned_choir.json: choir_voices",     # HULK-BOSS-03
		"res://data/authoring/enemies/thunder_sovereign.json: thunder_maul",
		"res://data/authoring/enemies/white_elk.json: elk_king_antler", "res://data/authoring/enemies/white_elk.json: elk_king_hoof",
		"res://data/authoring/enemies/frost_crown.json: crown_icicle",
		"res://data/authoring/enemies/elder_tree.json: elder_tree_bough", "res://data/authoring/enemies/hive_bear.json: hive_bear_claw",     # MAP06-D
		"res://data/authoring/enemies/anchor_warden.json: ship_anchor", "res://data/authoring/enemies/tide_lady.json: tide_whip",     # MAP07-D
		"res://data/authoring/enemies/candle_keeper.json: candle_snuffer", "res://data/authoring/enemies/brass_twins.json: doll_saber", "res://data/authoring/enemies/rope_walker.json: balance_pole",     # ELITE-05
		"res://data/authoring/enemies/nest_robber.json: long_hook", "res://data/authoring/enemies/moss_armor.json: stone_fist", "res://data/authoring/enemies/stowaway.json: short_knife",     # ELITE-04
		"res://data/authoring/enemies/storm_matriarch.json: matriarch_talon",
		"res://data/authoring/enemies/echo_herald.json: herald_horn", "res://data/authoring/enemies/echo_herald.json: answering_horn",     # RIDGE-BOSS-03
		"res://data/authoring/enemies/archivist.json: ledger_ruler", "res://data/authoring/enemies/archivist.json: index_book",     # RUINS-BOSS-03
		"res://data/authoring/enemies/missing_hour.json: handless_dial", "res://data/authoring/enemies/missing_hour.json: spare_hour",     # HOUR-BOSS-03
		"res://data/authoring/enemies/rope_cutter.json: strap_cutter", "res://data/authoring/enemies/spring_tender.json: spring_wrench",     # HUNTER-02
		"res://data/authoring/enemies/snare_setter.json: snare_sickle", "res://data/authoring/enemies/wreck_salvor.json: salvage_fork",     # HUNTER-03
		"res://data/authoring/enemies/toll_shepherd.json: herd_crook", "res://data/authoring/enemies/grave_tender.json: grave_spade",     # HUNTER-04
		"res://data/authoring/enemies/coin_snatcher.json: sleeve_knife", "res://data/authoring/enemies/tally_man.json: tally_stick",     # RUINS-FOE-01
		"res://data/authoring/enemies/door_jammer.json: door_bar", "res://data/authoring/enemies/moth_lamp.json: moth_dust",
		"res://data/authoring/enemies/body_hauler.json: corpse_hook", "res://data/authoring/enemies/sled_hound.json: sled_fangs", "res://data/authoring/enemies/sled_hound.json: lead_fangs",
		"res://data/authoring/enemies/beat_keeper.json: beat_hammer", "res://data/authoring/enemies/ore_hauler.json: short_pick",
		"res://data/authoring/enemies/cage_carrier.json: mine_mattock", "res://data/authoring/enemies/ice_listener.json: ice_pick",     # ELITE-03
		"res://data/authoring/enemies/toll_keeper.json: toll_ruler", "res://data/authoring/enemies/brazier_bearer.json: brazier_hook",
		"res://data/authoring/commissions/society_root_sample.json: root_knot",     # COMM-02：要交的样本，不是发出来的
		"res://data/authoring/events/event_mine_collapse.json: rootsilver_ore", "res://data/authoring/events/event_mine_gallery.json: glowcap",
		"res://data/authoring/events/event_mine_gallery.json: mycelium_cord", "res://data/authoring/base_rules/canteen.json: glowcap",
		"res://data/authoring/enemies/ice_fisher.json: ice_hook", "res://data/authoring/enemies/frozen_sentry.json: rimed_spear",
		"res://data/authoring/enemies/snow_lynx.json: lynx_hind_leg", "res://data/authoring/enemies/snow_lynx.json: lynx_claw",
		"res://data/authoring/enemies/stump_walker.json: stump_foot", "res://data/authoring/enemies/echo_thrush.json: thrush_beak", "res://data/authoring/enemies/echo_thrush.json: pet_echo_chick",     # MAP06-C
		"res://data/authoring/enemies/resin_tapper.json: tapping_knife",
		"res://data/authoring/enemies/rope_rat.json: rat_teeth", "res://data/authoring/enemies/rope_rat.json: pet_rope_ratling", "res://data/authoring/enemies/ballast_hand.json: ballast_hook",     # MAP07-B
		"res://data/authoring/enemies/lamp_jelly.json: jelly_tendril",
		"res://data/authoring/events/event_umbrella_lend.json: lent_umbrella",
		"res://data/authoring/events/event_umbrella_other.json: lent_umbrella",
		"res://data/authoring/events/event_umbrella_other.json: child_button",
		"res://data/authoring/events/event_umbrella_return.json: lent_umbrella",
		"res://data/authoring/events/event_umbrella_return_button.json: child_button",
		"res://data/authoring/events/event_umbrella_return_button.json: kept_umbrella",
		"res://data/authoring/base_rules/alchemy.json: lent_umbrella", "res://data/authoring/base_rules/alchemy.json: child_button",     # CHAIN-03
		"res://data/authoring/enemies/snow_sweeper.json: snow_broom",     # FOE-NEW-01
		"res://data/authoring/events/event_letter_ferry.json: named_envelope",     # CHAIN-02：信物只从这几段事件来；灯只看带没带，不发
		"res://data/authoring/events/event_letter_ferry.json: wet_letter",
		"res://data/authoring/events/event_letter_found.json: wet_letter",
		"res://data/authoring/events/event_letter_home.json: borrowed_flame",
		"res://data/authoring/events/event_letter_home.json: miners_lamp",
		"res://data/authoring/events/event_letter_home.json: named_envelope",
		"res://data/authoring/events/event_letter_home.json: wet_letter",
		"res://data/authoring/events/event_letter_home_read.json: borrowed_flame",
		"res://data/authoring/events/event_letter_home_read.json: miners_lamp",
		"res://data/authoring/events/event_letter_home_read.json: named_envelope",
		"res://data/authoring/events/event_letter_home_read.json: wet_letter",
		"res://data/authoring/base_rules/alchemy.json: wet_letter",
		"res://data/authoring/base_rules/alchemy.json: named_envelope",
		"res://data/authoring/enemies/snow_lynx.json: snow_down"]


## 独立写下的「不进随机来源」清单（按来由分组，新增一件要在这里点名）
static func _expected_no_random() -> Array[String]:
	var out: Array[String] = []
	out.append_array(["dusty_charm_1", "dusty_charm_2", "dusty_charm_3", "old_charm_1", "old_charm_2", "old_charm_3", "old_charm_4"])     # CHARM-ID-01：搜索、掉落另外抽
	out.append_array(["bare_sword", "open_flower", "mended_shield", "grown_dog", "full_book"])     # TRANSFORM-01：只由没变样的那件变来
	# 局内限定与材料打造
	out.append_array(["imperial_sword", "flame_fang", "frost_fang",
		"flame_berserker_twin_axes", "flame_bonesteel_broadsword", "flame_bonesteel_spear", "flame_composite_bow",
		"flame_execution_blade", "flame_executioner_axe", "flame_meteor_maul",
		"frost_bloodoath_axe", "frost_bonesteel_greatsword", "frost_dragoon_lance",
		"thunder_bloodthirst_twin_blades", "thunder_boneiron_club", "thunder_heavy_crossbow", "thunder_horse_halberd",
		"thunder_siege_spear"])
	# 366 守卫联动道具和失效版
	out.append_array(["beast_king_pact", "beast_king_pact_spent", "rally_horn", "rally_horn_spent",
		"spare_mainspring", "spare_mainspring_spent"])
	# 大地之神压缩出的大地结晶
	out.append("earth_crystal")
	# 458 五档烤肉
	out.append_array(["roast_meat_0", "roast_meat_1", "roast_meat_2", "roast_meat_3", "roast_meat_4"])
	out.append("salted_red_berries")     # CONTENT-SALTED-RED-BERRIES：只能在背包里用粗盐腌红果串
	# P06-1 信使背囊
	out.append("messenger_pack")
	# 学者首段的固定借件，不进随机池。
	out.append_array(["scholar_case", "scholar_record_board"])
	out.append("hunting_bait")     # GUILD-02：只在猎饵屋买
	out.append_array(["herd_crook", "sheep_cheese", "grave_spade"])     # HUNTER-04：赶羊的卖的奶酪、两位手里的家伙
	# P06-2 牺牲匣
	out.append("sacrifice_box")
	# 三角色的 10 件（main #3019 等）：借件 4、破烂摊废品 3、拆解零件 2、投射背包 1
	for id in ["gear_case", "link_pin", "metal_clasp", "rag_bag", "ratchet_hammer", "scrap_armor", "scrap_launcher", "scrap_shield", "scrap_sword", "star_ruler"]:
		out.append(id)
	# 收藏家的展示柜、可试借的经尺
	out.append_array(["display_case", "vip_pass", "bag_star_ruler", "bag_star_cross", "bag_star_fork", "bag_kennel", "pet_ember_pup", "pet_tusk_piglet", "pet_viper_hatchling", "pet_vulture_chick",
		"pet_ram_lamb", "pet_swift_chick", "pet_crab_hatchling", "pet_echo_chick", "pet_rope_ratling"])
	# 沙漏人偶身上的弦臂
	out.append("winding_arm")
	# ITEM-SLIT-SHIELD：狭缝盾首测只从甲胄铺来（摊位点名）
	out.append("slit_shield")
	out.append_array(["datura_seed", "ironwood_seed", "struck_timber_seed"])     # 苗圃种子：集市常备，局内另有一条来源
	# 雷鸣山径三种敌人身上的、沉根矿井首领与事件的
	out.append_array(["storm_rod", "ram_hoof", "swift_beak", "mycelium_lash", "counterweight_maul", "rootsilver_ore", "glowcap", "mycelium_cord", "thunder_maul"])
	# ROLE-MERCHANT-01 行商借的分栏货箱（承运货是委托物，另算）
	out.append("merchant_crate")
	# NPC-01：铁匠借的那把没做完的剑（钱袋是委托物，另算）
	out.append("unfinished_blade")
	# PAGES-01：五页日志凑齐才送
	out.append("wardens_satchel")
	# CHAIN-02：没送到的信，只从那三段事件来
	out.append_array(["wet_letter", "named_envelope"])
	out.append_array(["lent_umbrella", "kept_umbrella", "child_button"])     # CHAIN-03：只从借伞的那几段来
	# RACK-01：出征时租的三种背架
	out.append_array(["rent_rack_long", "rent_rack_wide", "rent_rack_pouch"])
	# HUSK-01：不背包的敌人倒下后留下的空壳，只从它们身上掉
	out.append_array(["husk_ram", "husk_boar", "husk_swift", "husk_crystal", "husk_doll", "husk_boiler", "husk_golem", "husk_coil"])
	# HOUR-ITEM-01 沙漏特产：只在沙漏那一章进随机来源（章节的 local_items）
	out.append_array(["escapement", "flywheel", "ratchet_clasp", "relief_valve"])
	# BREW-01 酿桶里酿出来的七种酒水和陈酿
	for kind in BrewBarrel.KINDS:
		out.append_array([String(kind), String(BrewBarrel.aged_id(kind))])
	# LATER-01：封好的盒子和里面的糖，只从那一则事件来
	out.append_array(["sealed_box", "box_candy"])
	# DISH-01 六道地方菜：只能自己合
	out.append_array(["ash_yam", "spring_toffee", "cliff_wing", "lamp_soup", "ferry_eel", "berry_mead"])
	# 冰封渡口首领身上的
	out.append_array(["elk_king_antler", "elk_king_hoof", "crown_icicle"])
	# 缠根林海首领身上的
	out.append_array(["elder_tree_bough", "hive_bear_claw"])
	# 搁浅船骸首领身上的
	out.append_array(["ship_anchor", "tide_whip"])
	out.append_array(["long_hook", "stone_fist", "short_knife"])     # ELITE-04
	out.append_array(["candle_snuffer", "doll_saber", "balance_pole"])     # ELITE-05
	# 司拍、拉车人、母鹫身上的
	out.append_array(["beat_hammer", "short_pick", "matriarch_talon", "herald_horn", "answering_horn", "ledger_ruler", "index_book", "handless_dial", "spare_hour"])
	out.append_array(["sleeve_knife", "tally_stick", "door_bar"])     # RUINS-FOE-01 废墟三种敌人的武器
	# MAP05-E 冰封渡口的材料
	out.append_array(["slowburn_wood", "snow_down", "white_antler", "crown_shard", "hand_warmer"])
	out.append("clear_ice")     # FORD-BOSS-03
	# MAP04-D：矿灯只从铁匠铺来
	out.append("miners_lamp")
	# UNIQUE-01 四件打破规则的专属道具
	out.append_array(["bridge_mirror", "false_scale", "hollow_ring", "snapped_string"])
	# MAP05-C 冰封渡口三种敌人身上的
	out.append_array(["ice_hook", "rimed_spear", "lynx_hind_leg", "lynx_claw"])
	# GEAR-01：只在铁匠铺打
	out.append_array(["crab_shield", "pincer_shears", "ram_horn_bow", "struck_staff", "swift_darts", "spore_sachet", "storm_maul"])
	# GEAR-02：渡口材料打的五件，只在铁匠铺打
	out.append_array(["down_vest", "antler_pike", "antler_guard", "frost_wand", "ember_box"])
	# ELITE-02：两名精英身上的
	out.append_array(["toll_ruler", "brazier_hook"])
	# MAP06-E 缠根林海：三种材料、修枝刀、活根环
	out.append_array(["root_knot", "wild_honey", "heartwood", "pruning_knife", "living_band"])
	# EXTRACT-01：信号烟只在商店另掷一次、铁匠铺打
	out.append("signal_smoke")
	out.append_array(["charm_haste", "charm_double", "charm_silence", "charm_borrow", "charm_guard", "charm_seal", "charm_blank"])     # CHARM-01：搜索点、商店、祭坛另掷
	out.append_array(["foreman_pick", "foreman_lamp"])     # MINE-BOSS-03
	out.append_array(["ring_axe", "bark_hands", "ringed_stump"])     # WOOD-BOSS-03
	out.append_array(["choir_voices", "drowned_note"])     # HULK-BOSS-03
	out.append_array(["mine_mattock", "ice_pick"])     # ELITE-03
	out.append_array(["strap_cutter", "spring_wrench", "corpse_hook", "sled_fangs", "lead_fangs"])     # HUNTER-02 本地猎手的武器
	out.append_array(["snare_sickle", "salvage_fork"])     # HUNTER-03
	out.append_array(["jealous_blade", "hungry_box", "wandering_ring", "heavy_heart", "upside_lamp", "last_page"])     # CURSE-01
	out.append_array(["stump_foot", "thrush_beak", "tapping_knife"])     # MAP06-C 缠根林海三种敌人身上的
	out.append_array(["rat_teeth", "ballast_hook", "jelly_tendril"])     # MAP07-B 船骸三种敌人身上的
	out.append("snow_broom")     # FOE-NEW-01 扫雪的
	# UNIQUE-02 又四件
	out.append_array(["blank_tag", "late_clasp", "turned_mirror", "borrowed_flame"])
	out.append("loose_goods")     # RULE-RUN-01「身上没钱」换来的散货
	# MAP07-E 搁浅船骸：三种材料、系缆棒、货网
	out.append_array(["tarred_rope", "ship_nail", "figurehead", "belaying_pin", "cargo_net"])
	out.append_array(["moth_dust"])     # NIGHT-01 蛾子身上的粉
	# FUSE-01：八件只能合出来
	out.append_array(["bell_hammer", "anchor_shield", "lamp_hook", "sand_glass_blade", "rain_boots", "echo_gloves", "sap_blade", "twin_mirror"])
	return out


## 双向差集：{missing = 清单有、实际没有, extra = 实际有、清单没有}，各自排好序
static func _diff(actual: Array, expected: Array) -> Dictionary:
	var missing: Array[String] = []
	var extra: Array[String] = []
	for id in expected:
		if not actual.has(id):
			missing.append(String(id))
	for id in actual:
		if not expected.has(id):
			extra.append(String(id))
	missing.sort()
	extra.sort()
	return {"missing": missing, "extra": extra}


## 混进生成池或图鉴没列的
static func _pool_leaks(ids: Array, pool: Array, codex: Array) -> Array[String]:
	var out: Array[String] = []
	for id in ids:
		if pool.has(StringName(id)) or not codex.has(StringName(id)):
			out.append(String(id))
	return out


## 360 A12：难度表按敌人池点名守卫带的联动道具（只给那一名守卫，不是随机来源）
## 角色文件另查（只许借件点名），这里跳过
## ITEM-SLIT-SHIELD：集市固定摊点名（`extra_ids` / `staple_ids`）也是固定来源，见 [method Market._named_only]
## CODEX-01：百科页的 `see_items` 只是「在这儿能看到哪些道具」的链接，不发东西
## 466：首领第三级（守卫核心）在 pact_options 点名联动道具
const _ALLOWED_DIRS := ["items", "recipes", "smith_recipes", "tags", "difficulties", "pact_options", "characters", "market_stalls", "help_pages"]
## P06-2A：信使背囊与牺牲匣的探索来源按定义 id 显式放行（卡片要求点名），只许这一份配置点这两件
## MAP05-F：渡船给慢燃木、钓线给雪绒，只放行这两则事件
## HOUR-ITEM-01：章节特产只许它那一章的章节文件点名（local_items）
const _ALLOWED_FILES := {
	# PUZZLE-01：小题册里摆的都是现造的样品，拿不走；做完第三组送一件棘轮扣，只送一次
	"res://data/authoring/puzzles/bench_puzzles.json": ["escapement", "flywheel", "hollow_ring", "pet_ram_lamb", "pet_swift_chick", "pet_tusk_piglet", "pet_viper_hatchling", "ratchet_clasp", "snapped_string", "tally_stick"],
	# COMM-01：矿井两份委托点名要根银矿（交货，不是来源）
	"res://data/authoring/commissions/legion_mine_haul.json": ["rootsilver_ore"],
	"res://data/authoring/commissions/legion_mine_settle.json": ["rootsilver_ore"],
	# NOTE-04：两份委托点名要自己酿的酒、夜里的蛾粉（带回来，不是来源）
	"res://data/authoring/commissions/greylamp_brew_road.json": ["aged_berry_wine", "aged_frost_cider", "aged_herb_bitters", "aged_honey_mead", "aged_mushroom_brew", "aged_smoked_stout", "berry_wine", "frost_cider", "herb_bitters", "honey_mead", "mushroom_brew", "smoked_stout"],
	"res://data/authoring/commissions/growers_night_moths.json": ["moth_dust"],
	"res://data/authoring/balance/p06_bags.json": ["messenger_pack", "sacrifice_box"],
	"res://data/authoring/chapters/clockwork_hourglass.json": ["escapement", "flywheel", "ratchet_clasp", "relief_valve", "bridge_mirror", "blank_tag"],
	# COMM-03 船骸委托点名要船钉（交货）；MAP07-B/E：缆鼠掉油缆、压舱工掉船钉（设计点名）
	"res://data/authoring/commissions/legion_make_port.json": ["ship_nail"],
	"res://data/authoring/enemies/ballast_hand.json": ["ship_nail"],
	"res://data/authoring/enemies/rope_rat.json": ["tarred_rope"],
	"res://data/authoring/enemies/anchor_warden.json": ["figurehead"],     # 三名首领都掉船首像
	"res://data/authoring/enemies/barnacle_pack.json": ["ship_nail", "tarred_rope"],     # FOE-NEW-01
	"res://data/authoring/enemies/tide_lady.json": ["figurehead"],
	# UNIQUE-01：四件专属道具只在各自那张图的精英、首领身上掉（map_drops）
	"res://data/authoring/chapters/free_mode.json": ["snapped_string"],
	"res://data/authoring/chapters/thunder_ridge.json": ["hollow_ring", "late_clasp"],
	"res://data/authoring/chapters/frozen_ford.json": ["slowburn_wood", "snow_down", "borrowed_flame"],
	# MAP05-E：首领各掉一件
	"res://data/authoring/enemies/lamp_foreman.json": ["foreman_lamp"],     # MINE-BOSS-03
	"res://data/authoring/enemies/ring_counter.json": ["ringed_stump"],     # WOOD-BOSS-03
	"res://data/authoring/enemies/drowned_choir.json": ["drowned_note", "figurehead"],     # HULK-BOSS-03
	"res://data/authoring/enemies/white_elk.json": ["white_antler"],
	# GIFT-01：万神院「祭后分餐」里的烤肉块（设计点名）
	"res://data/authoring/factions/pantheon.json": ["roast_meat_0"],
	"res://data/authoring/enemies/frost_crown.json": ["crown_shard"],
	"res://data/authoring/enemies/ice_reflection.json": ["clear_ice"],     # FORD-BOSS-03
	# EVENT-MORE-03：对岸的人招手，带着绳子才多一座冰桥（查身上有没有，不给）
	"res://data/authoring/events/event_ford_other_side.json": ["tarred_rope"],
	"res://data/authoring/events/event_ford_ferry.json": ["slowburn_wood"],
	"res://data/authoring/events/event_ford_line.json": ["snow_down"],
	"res://data/authoring/events/event_wood_ring.json": ["glowcap"],
	"res://data/authoring/events/event_ford_sled.json": ["slowburn_wood", "snow_down"],
	"res://data/authoring/chapters/sunken_mine.json": ["glowcap", "mycelium_cord", "rootsilver_ore", "false_scale", "turned_mirror"],
	# MAP06-E：野蜂蜜是缠根林海的特产；两名首领身上的三样
	"res://data/authoring/chapters/tangled_wood.json": ["wild_honey"],
	"res://data/authoring/chapters/bee_slope.json": ["hive_bear_claw"],     # AREA-04
	"res://data/authoring/enemies/hive_bear.json": ["wild_honey", "living_band"],
	"res://data/authoring/enemies/elder_tree.json": ["heartwood", "living_band"],
	# MAP07-E：船钉是船骸的特产，油缆在低舷翻出来
	"res://data/authoring/events/event_hulk_tables.json": ["ship_nail"],
	"res://data/authoring/chapters/stranded_hulk.json": ["tarred_rope", "ship_nail"],
	# MAP04-D：夜光菌盖是食堂食材（设计稿「食堂食材」），食材表按 id 登记
	"res://data/authoring/base_rules/canteen.json": ["glowcap", "wild_honey"],
}


static func _scan(dir_path: String, ids: Array[String], hits: Array[String]) -> void:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return
	for sub in dir.get_directories():
		if not _ALLOWED_DIRS.has(sub) and not sub.begins_with("."):
			_scan(dir_path.path_join(sub), ids, hits)
	for f in dir.get_files():
		if not f.ends_with(".json"):
			continue
		var path := dir_path.path_join(f)
		var text := FileAccess.get_file_as_string(path)
		var ok: Array = _ALLOWED_FILES.get(path, [])
		for id in ids:
			if text.contains("\"%s\"" % id) and not ok.has(id):
				hits.append("%s/%s: %s" % [dir_path, f, id])

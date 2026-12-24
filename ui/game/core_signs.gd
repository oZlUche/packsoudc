extends RefCounted


static func stage(run: RunState, node: MapNode) -> int:
	if run == null or node == null:
		return 0
	if run.is_over() or run.boss_cleared:
		return 0
	if run.map == null or run.chapter == null or run.difficulty == null:
		return 0
	if str(run.chapter.profile) != "":
		return 0
	if run.difficulty.intel_range > 0:
		return 0
	if run.sign_shown < 0 or run.sign_shown > 2:
		return 0
	if run.sign_node < 0 or not run.map.has_node(run.sign_node):
		return 0
	var sign_node: MapNode = run.map.get_node(run.sign_node)
	if sign_node != node:
		return 0
	if sign_node.type != &"core" or sign_node.is_visited():
		return 0
	var enemy_from_node: String = str(sign_node.content.get("enemy", ""))
	if enemy_from_node != run.sign_enemy:
		return 0
	var chapter_id: StringName = run.chapter.id
	var enemy: String = run.sign_enemy
	if chapter_id == &"free_mode":
		if enemy != "core_guardian" and enemy != "grand_magus" and enemy != "archivist":
			return 0
	elif chapter_id == &"clockwork_hourglass":
		if enemy != "great_clock" and enemy != "pendulum_foreman" and enemy != "missing_hour":
			return 0
	elif chapter_id == &"sunken_mine":     # MAP04-C
		if StringName(enemy) not in MineCore.BOSSES:
			return 0
	elif chapter_id == &"frozen_ford":     # MAP05-D
		if StringName(enemy) not in FordCore.BOSSES:
			return 0
	elif chapter_id == WoodCore.CHAPTER:     # MAP06-D
		if StringName(enemy) not in WoodCore.BOSSES:
			return 0
	elif chapter_id == HulkCore.CHAPTER:     # MAP07-D
		if StringName(enemy) not in HulkCore.BOSSES:
			return 0
	elif chapter_id == RidgeCore.CHAPTER:     # RIDGE-BOSS-02
		if StringName(enemy) not in RidgeCore.BOSSES:
			return 0
	else:
		return 0
	if run.sign_done != -1:
		if not run.map.has_node(run.sign_done):
			return 0
		var done_node: MapNode = run.map.get_node(run.sign_done)
		if not done_node.is_visited():
			return 0
		if run.sign_done in run.map.entry_ids:
			return 0
		if done_node.type == &"core" or done_node.type == &"extract":
			return 0
		return 2
	else:
		if run.sign_shown == 2:
			return 0
		return 1


static func pending(run: RunState, node: MapNode) -> int:
	var current := stage(run, node)
	return current if current > 0 and current > run.sign_shown else 0


static func message(run: RunState, node: MapNode, phase: int, spec: CombatantSpec = null) -> String:
	# 仅处理阶段 1 与 2
	if phase != 1 and phase != 2:
		return ""
	# 无论哪个阶段都先从真实配置取规格，取不到则不显示
	if spec == null:
		spec = EnemyKit.spec_of(node.content, run.enemies, run.pool, run.items, true)
	if spec == null:
		return ""
	# 先取事实；缺失事实时两个阶段都不显示
	var fact: Dictionary = _fact(run, spec, node)
	if fact.is_empty():
		return ""
	if phase == 1:
		var clue: Dictionary = _clue(run.sign_enemy, node.content_seed)
		if clue.is_empty():
			return ""
		return UiText.pick({"zh":"核心迹象：","en":"Core sign: "}) + UiText.pick(clue)
	return UiText.pick(fact)


# 阶段 1：只给地图氛围线索，不暴露身份
static func _clue(key: String, pick := 0) -> Dictionary:
	match key:
		"echo_herald":     # RIDGE-BOSS-03：两句里固定一句
			if posmod(pick, 2) == 1:
				return {"zh": "有人在山那边喊，喊的是你刚才说过的话。", "en": "Someone is calling beyond the ridge, and the words are the ones you just said."}
			return {"zh": "你咳了一声。对面也咳了一声，比你久一点。", "en": "You cough. Across the way something coughs too, a little longer than you did."}
		"missing_hour":     # HOUR-BOSS-03
			return {"zh": "四点到五点之间，走廊里没有人说得出发生了什么。", "en": "No one in the corridor can say what happened between four and five o'clock."}
		"archivist":     # RUINS-BOSS-03
			return {"zh": "架子上的书都立着。有一格空着，写着你的名字。", "en": "Every book on the shelf stands upright. One slot is empty, and your name is written on it."}
		"core_guardian":
			return {"zh": "新铆钉", "en": "Fresh rivets"}
		"grand_magus":
			return {"zh": "逐盏熄灭的灯", "en": "Lamps going out one by one"}
		"great_clock":
			return {"zh": "钟声间的蒸汽", "en": "Steam between the chimes"}
		"pendulum_foreman":
			return {"zh": "倒走的刻痕", "en": "Reversed tick marks"}
		"mycelium_mother":     # MAP04-C
			return {"zh": "发了芽的矿车", "en": "Mine carts sprouting fungus"}
		"counterweight_colossus":
			return {"zh": "地上成排的砝码印", "en": "Rows of weight prints on the floor"}
		"lamp_foreman":     # MINE-BOSS-03
			return {"zh": "墙上的粉笔线，之字形，一直往下", "en": "Chalk lines zigzagging down the wall"}
		"white_elk":     # MAP05-D
			return {"zh": "雪地上成对的深蹄印", "en": "Paired deep hoofprints in the snow"}
		"frost_crown":
			return {"zh": "沿路的火盆全灭了", "en": "Every brazier along the way is out"}
		"ice_reflection":     # FORD-BOSS-03
			return {"zh": "冰下面有灯，和你手里这盏晃得一样。你停下，它晚了一点才停", "en": "There is a lamp under the ice, swaying just like yours. You stop. It stops a moment late"}
		"elder_tree":     # MAP06-D
			return {"zh": "小路两边的树都往一个方向歪", "en": "The trees along the path all lean one way"}
		"hive_bear":
			return {"zh": "一路上听得见嗡嗡声", "en": "A buzzing follows you along the way"}
		"ring_counter":     # WOOD-BOSS-03
			return {"zh": "树桩一个挨一个，切面上都有手指摸过的印子", "en": "Stump after stump, each cut face worn by fingertips"}
		"anchor_warden":     # MAP07-D
			return {"zh": "舷梯上拖着铁链的印子", "en": "Drag marks of a chain down the companionway"}
		"tide_lady":
			return {"zh": "舱壁上的水印一层比一层高", "en": "Waterlines on the bulkhead, each higher than the last"}
		"drowned_choir":     # HULK-BOSS-03
			return {"zh": "有人在船底下唱歌，唱到一半总要换气", "en": "Someone sings beneath the hull, and always stops halfway for breath"}
		"thunder_sovereign":     # RIDGE-BOSS-02
			return {"zh": "岩壁上成排的焦痕", "en": "Rows of scorch marks on the cliff"}
		"storm_matriarch":
			return {"zh": "山道上新落的大羽毛", "en": "Great feathers freshly fallen on the path"}
	return {}


# 阶段 2：对手名 + 分开的战术事实；缺失则返回空字典
static func _fact(run: RunState, spec: CombatantSpec, node: MapNode = null) -> Dictionary:
	match run.sign_enemy:
		"core_guardian":
			# 开场物理格挡，必须为正数
			var block: float = StatMath.to_float(CombatantRuntime.from_spec(spec, 1).stat(BattleStats.BLOCK))
			if not (block > 0.0):
				return {}
			var n: String = str(block)
			var zh: String = "核心守卫：开场物理格挡 %s" % n
			var en: String = "Core Guardian: opens with %s physical block" % n
			var reserve_text: String = GuardianReserve.display_text(spec, node.content) if node != null else ""
			if reserve_text != "":
				zh += " · " + reserve_text
				en += " · " + reserve_text
			var hands_text := FoeTrick.intel(spec)     # FOE-VARIANT-01
			if hands_text != "":
				zh += " · " + hands_text
				en += " · " + hands_text
			return {"zh": zh, "en": en}
		"grand_magus":
			# 法杖按循环顺序的第一枚晶石元素
			var crystals: Array[Dictionary] = RuinsCore.crystals(spec, run.items)
			if crystals.is_empty():
				return {}
			var first: Dictionary = crystals[0]
			if typeof(first.get("type")) not in [TYPE_STRING_NAME, TYPE_STRING]:
				return {}
			var element: String = DamageTypes.name_of(first["type"])
			if element == "":
				return {}
			var extra := " · " + MagusLamp.intel(spec) if spec.magus_mirror else ""
			return {
				"zh": "大魔导师：法杖首枚晶石为%s" % element + extra,
				"en": "Grand Magus: staff's first crystal is %s" % element + extra,
			}
		"great_clock":
			# 仅显示真实存在的中毒/流血免疫；有效蒸汽阀存在时才补充暂存/泄压事实。
			var poison: bool = &"poison" in spec.immune_buffs
			var bleed: bool = &"bleed" in spec.immune_buffs
			var zh_bits: Array[String] = []
			var en_bits: Array[String] = []
			if poison and bleed:
				zh_bits.append("大钟：免疫中毒与流血")
				en_bits.append("Great Clock: immune to Poison and Bleed")
			elif poison:
				zh_bits.append("大钟：免疫中毒")
				en_bits.append("Great Clock: immune to Poison")
			elif bleed:
				zh_bits.append("大钟：免疫流血")
				en_bits.append("Great Clock: immune to Bleed")
			var vent_parts: Dictionary = ClockVentStation.intel_parts(run, node)
			if not vent_parts.is_empty():
				var vent_zh: String = String(vent_parts.get("zh", ""))
				var vent_en: String = String(vent_parts.get("en", ""))
				if vent_zh != "":
					zh_bits.append(vent_zh)
				if vent_en != "":
					en_bits.append(vent_en)
			var teeth_text := FoeTrick.intel(spec)     # FOE-VARIANT-01
			if teeth_text != "":
				zh_bits.append(teeth_text)
				en_bits.append(teeth_text)
			if zh_bits.is_empty():
				return {}
			return {"zh": " · ".join(zh_bits), "en": " · ".join(en_bits)}
		"pendulum_foreman":
			# 减伤值须在 2..4 之间
			var cut: int = spec.pendulum_cut
			if cut < 2 or cut > 4:
				return {}
			if spec.pendulum_reverse:
				return {
					"zh": "逆摆监工：每4秒换向，开场反摆，4秒后转正摆，非真伤直击各减%d" % cut,
					"en": "Pendulum Foreman: 4s swings. Opens reverse; forward after 4s: non-true direct hits −%d" % cut,
				}
			return {
				"zh": "逆摆监工：每4秒换向，起始正摆，非真伤直击各减%d" % cut,
				"en": "Pendulum Foreman: 4s swings. First: non-true direct hits −%d" % cut,
			}
		"mycelium_mother":     # MAP04-C
			if not spec.mother_revive:
				return {}
			return {
				"zh": "菌床母体：每 8 秒蓄力 2 秒回 %d%% 生命，最多两次；蓄力时打掉 %d%% 生命就打断" % [MotherRevive.HEAL_PCT, MotherRevive.BREAK_PCT],
				"en": "Mycelium Mother: every 8s gathers for 2s to heal %d%% HP, twice at most; deal %d%% HP while it gathers to interrupt" % [MotherRevive.HEAL_PCT, MotherRevive.BREAK_PCT],
			}
		"counterweight_colossus":
			if not spec.colossus:
				return {}
			return {
				"zh": "秤砣巨像：开战称你的包，每超重一档多 %d 护甲，最多两档" % ColossusWeigh.PER_LEVEL,
				"en": "Counterweight Colossus: weighs your pack at the start, +%d armor per overload step, up to two" % ColossusWeigh.PER_LEVEL,
			}
		"lamp_foreman":     # MINE-BOSS-03
			if spec.trick != &"lamp_sweep":
				return {}
			return {
				"zh": "提灯的监工：灯每 %d 秒照亮你背包的一块，没照到的东西急速 −%d%%；整件贴着你自己的灯的一直亮" % [StatMath.to_int(LampSweep.STAY), LampSweep.SLOW],
				"en": "Lamp Foreman: every %ds his light moves to another patch of your bag; items outside it lose %d%% Haste, except those fully beside a lamp of your own" % [StatMath.to_int(LampSweep.STAY), LampSweep.SLOW],
			}
		"white_elk":     # MAP05-D
			if spec.elk_antler < 0:
				return {}
			return {
				"zh": "白角鹿王：顶角打完你还剩护甲，角就卡住 1.5 秒，整场最多 %d 次" % ElkAntler.MAX_STUCK,
				"en": "White Elk: if you still have armor after its antler strike, the antlers stick for 1.5s, up to %d times" % ElkAntler.MAX_STUCK,
			}
		"frost_crown":
			if not spec.frost_crown:
				return {}
			return {
				"zh": "霜冠：每 7 秒吹冷风给你 %d 层【寒冷】，护甲变成你身上【寒冷】层数 × %d" % [FrostCrown.GIVE, FrostCrown.ARMOR_PER],
				"en": "Frost Crown: every 7s its wind gives you %d Chill, and its armor becomes your Chill × %d" % [FrostCrown.GIVE, FrostCrown.ARMOR_PER],
			}
		"ice_reflection":     # FORD-BOSS-03
			return {
				"zh": "冰下的人：背着你的包，左右翻过来，威力只有 %d%%；每 %d 秒从边上掉一列" % [IceFall.PCT, StatMath.to_int(IceFall.EVERY)],
				"en": "The One Under the Ice: carries your pack flipped, at %d%% power; loses an outer column every %ds" % [IceFall.PCT, StatMath.to_int(IceFall.EVERY)],
			}
		"elder_tree":     # MAP06-D
			if not spec.snares:
				return {}
			return {
				"zh": "合抱老树：每 %d 秒缠住你四周空格最多的武器 %d 秒" % [StatMath.to_int(BranchSnare.EVERY), StatMath.to_int(BranchSnare.HOLD)],
				"en": "Elder Tree: every %ds it snares your weapon with the most empty cells around it for %ds" % [StatMath.to_int(BranchSnare.EVERY), StatMath.to_int(BranchSnare.HOLD)],
			}
		"hive_bear":
			if spec.hive_sting <= 0:
				return {}
			return {
				"zh": "驮蜂巢的熊：生命每掉一成放出一群蜂，每群每秒叮你 %s 点；火能赶走蜂" % HiveSwarm.sting_text(spec),
				"en": "Hive Bear: every 10%% HP lost lets out a swarm stinging you for %s a second; fire drives them off" % HiveSwarm.sting_text(spec),
			}
		"ring_counter":     # WOOD-BOSS-03
			if spec.trick != &"ring_count":
				return {}
			return {
				"zh": "数年轮的樵夫：你的武器每出手 %d 次，他抬手 %d 秒劈一斧 %d；%d 秒不出手他也劈" % [RingCount.FIRST, StatMath.to_int(RingCount.WINDUP), RingCount.damage_of(spec), StatMath.to_int(RingCount.IDLE)],
				"en": "Ring Counter: every %d strikes from your weapons, he winds up for %ds and chops for %d; go %ds without striking and he chops anyway" % [RingCount.FIRST, StatMath.to_int(RingCount.WINDUP), RingCount.damage_of(spec), StatMath.to_int(RingCount.IDLE)],
			}
		"anchor_warden":     # MAP07-D
			if spec.trick != &"anchor_drop":
				return {}
			return {
				"zh": "司锚人：每 %d 秒砸中你占格最多的一列，那一列的武器停 %d 秒" % [StatMath.to_int(AnchorDrop.EVERY), StatMath.to_int(AnchorDrop.HOLD)],
				"en": "Anchor Warden: every %ds it smashes your fullest column, halting weapons there for %ds" % [StatMath.to_int(AnchorDrop.EVERY), StatMath.to_int(AnchorDrop.HOLD)],
			}
		"tide_lady":
			if spec.trick != &"tide_rise":
				return {}
			return {
				"zh": "涨潮夫人：每 %d 秒水从背包底下淹上一行，碰到水的武器急速 −%d%%" % [StatMath.to_int(TideRise.EVERY), TideRise.SLOW],
				"en": "Lady of the Tide: every %ds water floods one more row of your bag; weapons it touches lose %d%% Haste" % [StatMath.to_int(TideRise.EVERY), TideRise.SLOW],
			}
		"drowned_choir":     # HULK-BOSS-03
			if spec.trick != &"hull_choir":
				return {}
			return {
				"zh": "船底的合唱：每 %d 秒淹你背包左、中、右一段，水里的东西急速 −%d%%，耐力消耗减半；背包空出整列，他们唱得轻" % [StatMath.to_int(HullChoir.EVERY), HullChoir.SLOW],
				"en": "Drowned Choir: every %ds water floods the left, middle or right of your bag. Items in it lose %d%% Haste but cost half the Stamina. Empty columns quiet the singing" % [StatMath.to_int(HullChoir.EVERY), HullChoir.SLOW],
			}
		"thunder_sovereign":     # RIDGE-BOSS-02
			if ThunderFall.intel(spec) == "":
				return {}
			return {
				"zh": "雷殿之主：每 %d 秒劈停你最高的金属物品 %d 秒" % [StatMath.to_int(ThunderFall.EVERY), StatMath.to_int(ThunderFall.HOLD)],
				"en": "Thunder Sovereign: every %ds lightning halts your highest metal item for %ds" % [StatMath.to_int(ThunderFall.EVERY), StatMath.to_int(ThunderFall.HOLD)],
			}
		"missing_hour":
			if spec.trick != MissingHour.ID:
				return {}
			var from := MissingHour.start_of(spec.trick_value)
			return {
				"zh": "少掉的一小时：每 %d 秒一圈，第 %d～%d 秒双方都不能出手" % [StatMath.to_int(MissingHour.ROUND), from, from + StatMath.to_int(MissingHour.GAP)],
				"en": "The Missing Hour: in every %ds lap, no one can act from second %d to %d" % [StatMath.to_int(MissingHour.ROUND), from, from + StatMath.to_int(MissingHour.GAP)],
			}
		"archivist":
			if spec.trick != BagCatalog.ID:
				return {}
			return {
				"zh": "编目的人：每 %d 秒登记你背包里件数最多的一类，那一类效果 −%d%%；%d 次以后他伤害 +%d%%" % [StatMath.to_int(BagCatalog.EVERY), BagCatalog.CUT, BagCatalog.ROUNDS, BagCatalog.RAGE],
				"en": "The Archivist: every %ds he enters your most numerous kind of item (effects −%d%%); after %d entries he deals +%d%% damage" % [StatMath.to_int(BagCatalog.EVERY), BagCatalog.CUT, BagCatalog.ROUNDS, BagCatalog.RAGE],
			}
		"echo_herald":
			if spec.trick != &"valley_echo":
				return {}
			return {
				"zh": "喊山的人：你的武器命中他，%d 秒后还你 %d%%；那时另一把同名的武器正好出手就弹回去" % [StatMath.to_int(ValleyEcho.WAIT), ValleyEcho.SHARE],
				"en": "Mountain Caller: your weapon hits echo back after %ds for %d%%; strike with another weapon of the same name right then to bounce it" % [StatMath.to_int(ValleyEcho.WAIT), ValleyEcho.SHARE],
			}
		"storm_matriarch":
			if not spec.snatcher:
				return {}
			return {
				"zh": "雷羽母鹫：每 %d 秒抓走你最轻的一件，%d 秒后丢回" % [StatMath.to_int(FeatherSnatch.EVERY), StatMath.to_int(FeatherSnatch.AWAY)],
				"en": "Storm Matriarch: every %ds she carries off your lightest item for %ds" % [StatMath.to_int(FeatherSnatch.EVERY), StatMath.to_int(FeatherSnatch.AWAY)],
			}
	return {}

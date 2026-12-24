## FOE-READ-01 一眼看懂对手（docs/plans/2026-12-24-read-the-enemy.md）：敌人的每种机关用哪个图标、挂在它的哪一件上、停上去写哪一句。
## 图标统一成十种（[constant KINDS]），一种机关最多两个，挑最要紧的。一句话只写什么时候、做什么，不写怎么打，不超过 [constant LONGEST] 个字；
## 数都从各手自己的常量里取。战前屏、战斗里亮的那一下、战记都问这里
class_name FoeSigns
extends RefCounted

## 抢东西、挪东西、封住、挂负面、回血、加护甲、变快变狠、换形态、躲开、数次数
const TAKE := &"take"
const SHIFT := &"shift"
const SEAL := &"seal"
const HEX := &"hex"
const HEAL := &"heal"
const GUARD := &"guard"
const FIERCE := &"fierce"
const FORM := &"form"
const DODGE := &"dodge"
const COUNT := &"count"
const KINDS: Array[StringName] = [TAKE, SHIFT, SEAL, HEX, HEAL, GUARD, FIERCE, FORM, DODGE, COUNT]
const LONGEST := 24

## 先用现有的图（`assets/ui/` 下的名字）；空的 = 还没有图，画个空框（数次数的框里写数）
const ART := {
	TAKE: "hud/coin",
	SHIFT: "",
	SEAL: "tip/lock_badge_2x",
	HEX: "effects/marked",
	HEAL: "effects/axis_regen_hp_pos",
	GUARD: "effects/axis_block_pos",
	FIERCE: "effects/axis_damage_dealt_pos",
	FORM: "effects/sun_shift",
	DODGE: "effects/deflect",
	COUNT: "",
}
static var _BLANK := CombatantSpec.new()
## 不是 [FoeTrick] 的那些机关，战斗里各自的效果名 → 本表的名字
const EFFECTS := {
	ThunderFall.EFFECT: &"thunder", BranchSnare.EFFECT: &"snare", FeatherSnatch.EFFECT: &"snatch", BeatClash.EFFECT: &"beat", OreCarts.EFFECT: &"carts",
	MotherRevive.EFFECT: &"revive", FrostCrown.EFFECT: &"crown", HiveSwarm.EFFECT: &"hive", ColossusWeigh.EFFECT: &"colossus", MagusMirror.EFFECT: &"mirror",
}
## 写在敌人身上的常驻特性（run_buffs，`enemy_trait`）里算机关的几条
const TRAITS: Array[StringName] = [&"brazier_fire", &"frozen_plate", &"chest_mirror", &"oil_skim", &"full_wind"]


## 这名对手身上的图标：[{"id", "kind", "text", "number", "uid"}]，uid = 它棋盘上的哪一件；没有机关 = 空
static func of(spec: CombatantSpec, board: GridInventory) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if spec == null or board == null:
		return out
	for id in ids_of(spec):
		for row: Array in _rows(id, spec):
			var args: Array = row[4]
			out.append({"id": id, "kind": row[0], "text": UiText.pick({"zh": row[2], "en": row[3]}) % args,
				"number": int(row[5]) if row.size() > 5 else 0, "uid": holder(board, row[1])})
	return out


## 有哪几种机关
static func ids_of(spec: CombatantSpec) -> Array[StringName]:
	var out: Array[StringName] = []
	if spec == null:
		return out
	if spec.trick != &"":
		out.append(spec.trick)
	for flag: Array in [[spec.thunder_damage > 0, &"thunder"], [spec.mimic, &"mimic"], [spec.beat, &"beat"], [OreCarts.intel(spec) != "", &"carts"],
			[spec.snatcher, &"snatch"], [spec.toll >= 0, &"toll"], [spec.snares, &"snare"], [spec.hive_sting > 0, &"hive"], [spec.colossus, &"colossus"],
			[spec.frost_crown, &"crown"], [spec.mother_revive, &"revive"], [spec.pendulum_cut > 0, &"pendulum"], [spec.magus_mirror, &"mirror"],
			[spec.guardian_reserve > 0, &"reserve"], [not spec.clock_vent_valves.is_empty(), &"vent"]]:
		if flag[0]:
			out.append(flag[1])
	for p in spec.passives:
		var id := StringName((p as PassiveNote).id)
		if id in TRAITS:
			out.append(id)
	return out


## 挂在哪一件上：[param where] = "w" 头一把武器，"g" 头一件不是武器的；没有就退到另一种，都没有 = -1
static func holder(board: GridInventory, where: String) -> int:
	var weapon := -1
	var gear := -1
	for raw in (board.items() if board != null else []):
		var inst := raw as ItemInstance
		if inst.def == null or board.acts_as_bag(inst.def):
			continue
		if inst.def.has_tag(&"weapon"):
			weapon = inst.uid if weapon < 0 else weapon
		else:
			gear = inst.uid if gear < 0 else gear
	return (weapon if weapon >= 0 else gear) if where == "w" else (gear if gear >= 0 else weapon)


## 对手头一下会碰到我的哪几件（已经有自己画法的几种不在这里：缠住、抛锚、涨潮、提灯、合唱、编目、少掉的一小时）
static func hits(spec: CombatantSpec, board: GridInventory, me: CombatantSpec) -> Array[int]:
	var out: Array[int] = []
	if spec == null or board == null or me == null:
		return out
	if spec.trick in [&"rope_cut", &"net_throw"]:
		out.assign(spec.trick_uids)
	elif spec.trick == &"seed_spit":
		out.assign(spec.trick_uids.slice(0, 1))
	elif spec.snatcher:
		var light := FeatherSnatch.target_of(board)
		out.assign([light.uid] if light != null else [])
	elif spec.thunder_damage > 0:
		var fighters: Array[int] = []
		for it: CompiledItem in me.items:
			if board.has_item(it.source_uid):
				fighters.append(it.source_uid)
		var high := ThunderFall.target_of(board, fighters)
		out.assign([high] if high > 0 else [])
	return out


## 战记那一行前面的小图（不是机关、还没有图 = 空）
static func log_mark(e: BattleEvent) -> String:
	var row := shown(e)
	var art := String(ART.get(row[0], "")) if not row.is_empty() else ""
	return "[img=18x18]res://assets/ui/%s.png[/img] " % art if art != "" else ""


## 战斗里这一条是哪种机关发动；不是 = 空
static func fired(e: BattleEvent) -> StringName:
	if e.name != BattleEvent.EFFECT_RESOLVED:
		return &""
	var effect := e.get_name(&"effect")
	return e.get_name(&"trick") if effect == FoeTrick.EFFECT else EFFECTS.get(effect, &"")


## 战斗里这一条该亮哪个图标、亮在哪一件上：[图标, 挂哪, 框里的数]；不是机关 = 空
static func shown(e: BattleEvent) -> Array:
	var id := fired(e)
	var rows := _rows(id, _BLANK) if id != &"" else []
	if rows.is_empty():
		return []
	var row: Array = rows[1 if rows.size() > 1 and _second(id, e) else 0]
	return [row[0], row[1], int(row[5]) if row.size() > 5 else 0]


## 有两个图标的机关，这一条说的是后一个
static func _second(id: StringName, e: BattleEvent) -> bool:
	match id:
		&"barnacle_grow":
			return e.payload.has("damage")
		&"bag_catalog":
			return not e.payload.has("listed")
		&"bell_dive":
			return e.payload.has("amount")
		&"hull_choir":
			return not e.payload.has("flood")
		&"lamp_sweep":
			return e.payload.has("armor")
		&"ice_fall", &"skin_shed":
			return true
	return false


static func _sec(v: int) -> String:
	return str(snappedf(StatMath.to_float(v), 0.1)).trim_suffix(".0")

## 每种机关一到两行：[图标, 挂哪（见 [method holder]）, 中文, 英文, 数, 框里写的数]
static func _rows(id: StringName, spec: CombatantSpec) -> Array:
	match id:
		&"anchor_drop":
			return [[SEAL, "w", "每 %s 秒砸你一列，那列武器停 %s 秒", "Every %s s smashes one of your columns; its weapons stop %s s", [_sec(AnchorDrop.EVERY), _sec(AnchorDrop.HOLD)]]]
		&"bag_catalog":
			return [[HEX, "w", "每 %s 秒登记你一类东西，效果 −%d%%", "Every %s s lists one kind of your items: effects −%d%%", [_sec(BagCatalog.EVERY), BagCatalog.CUT]],
				[COUNT, "g", "记满 %d 类，伤害 +%d%%", "After %d kinds, damage +%d%%", [BagCatalog.ROUNDS, BagCatalog.RAGE], BagCatalog.ROUNDS]]
		&"ballast_load":
			return [[GUARD, "g", "开战时按你最重一件加护甲，现在 %d", "At the start gains Armor from your heaviest item: %d now", [BallastLoad.armor_of(spec.trick_value)]]]
		&"barnacle_grow":
			return [[GUARD, "g", "每 %s 秒长一格藤壶，格挡 +%d", "Every %s s grows a barnacle: Block +%d", [_sec(BarnacleGrow.EVERY), 3]],
				[COUNT, "g", "每 %s 秒裂开一次，你受 %d 伤害", "Every %s s it cracks: you take %d damage", [_sec(BarnacleGrow.CRACK), BarnacleGrow.DAMAGE], StatMath.to_int(BarnacleGrow.CRACK)]]
		&"bell_dive":
			return [[DODGE, "w", "生命低于一半时潜下去 %s 秒", "Below half health it dives for %s s", [_sec(BellDive.UNDER)]],
				[HEAL, "g", "出水时回 %d%% 生命", "Surfacing heals %d%% health", [BellDive.BACK]]]
		&"cage_song":
			return [[FIERCE, "w", "你的非武器发动一次，他多打一下", "Each time a non-weapon of yours triggers, he strikes again", []]]
		&"candle_guard":
			return [[GUARD, "g", "%d 支蜡烛，每支少受 %d%% 伤害", "%d candles, each cuts damage taken by %d%%", [CandleGuard.CANDLES, CandleGuard.CUT]]]
		&"cargo_weight":
			return [[FIERCE, "w", "看你带的材料加伤害，现在 +%d%%", "More damage for each material you carry: +%d%% now", [spec.trick_value]]]
		&"coin_grab":
			return [[TAKE, "w", "每命中一次摸走 %d 金，最多 %d", "Each hit takes %d coins, up to %d", [CoinGrab.EACH, CoinGrab.CAP]]]
		&"cold_bite":
			return [[FIERCE, "w", "看你的寒冷加伤害，现在 +%d", "More damage for your Chill: +%d now", [mini(ColdBite.CAP, spec.trick_value)]]]
		&"crate_hide":
			return [[DODGE, "g", "每 %s 秒躲 %s 秒，直接伤害打不中", "Every %s s hides for %s s; direct hits miss", [_sec(CrateHide.EVERY), _sec(CrateHide.HIDE)]]]
		&"door_guard":
			return [[GUARD, "g", "前 %s 秒，少受 %d%% 伤害", "For the first %s s takes %d%% less damage", [_sec(DoorGuard.HOLD), DoorGuard.CUT]]]
		&"echo_guard":
			return [[GUARD, "w", "同一把武器连着命中，后一下 −%d%%", "The same weapon twice in a row: the second hit −%d%%", [EchoGuard.CUT]]]
		&"fourth_hit":
			return [[COUNT, "g", "你每命中 %d 次，最后那次不算", "Of every %d hits you land, the last does nothing", [FourthHit.EVERY], FourthHit.EVERY]]
		&"hollow_pack":
			return [[FIERCE, "w", "看你的空格加伤害，现在 +%d", "More damage for your empty cells: +%d now", [spec.trick_value]]]
		&"hull_choir":
			return [[HEX, "g", "每 %s 秒淹你一段，里面急速 −%d%%", "Every %s s floods a stretch of your bag: Haste −%d%%", [_sec(HullChoir.EVERY), HullChoir.SLOW]],
				[FIERCE, "w", "每 2 秒唱一声，一声比一声重", "Sings every 2 s, louder each time", []]]
		&"ice_crack":
			return [[COUNT, "g", "双方出手满 %d 次，各受 %d 伤害", "Every %d attacks by both sides, both take %d damage", [IceCrack.EVERY, IceCrack.DAMAGE], IceCrack.EVERY]]
		&"ice_fall":
			return [[FORM, "w", "背着你的包，左右翻过来，只有 %d%%", "Carries your pack mirrored, at %d%% strength", [IceFall.PCT]],
				[COUNT, "g", "每 %s 秒，它掉下最靠边的一列", "Every %s s its outermost column falls away", [_sec(IceFall.EVERY)], StatMath.to_int(IceFall.EVERY)]]
		&"lamp_dim":
			return [[HEX, "w", "每次命中有 %d%% 机会扑暗提灯", "Each hit has a %d%% chance to dim your lantern", [LampDim.CHANCE]]]
		&"lamp_mend":
			return [[HEAL, "g", "每 %s 秒回 %s 点生命", "Every %s s heals %s health", [_sec(LampMend.EVERY), _sec(LampMend.HEAL)]]]
		&"lamp_sweep":
			return [[HEX, "g", "灯没照到的地方，急速 −%d%%", "Outside the lamplight your items have −%d%% Haste", [LampSweep.SLOW]],
				[GUARD, "w", "每第 %d 镐，护甲 +%d", "Every pick swing number %d: Armor +%d", [LampSweep.KNOCK, LampSweep.ARMOR]]]
		&"loop_snare":
			return [[SEAL, "w", "套住你最强的武器，每出手一次慢 %s 秒", "Snares your strongest weapon: each strike slows it %s s", [_sec(LoopSnare.EACH)]]]
		&"missing_hour":
			return [[SEAL, "g", "每 %s 秒里，有 %s 秒谁都不能出手", "In every %s s, no one can act for %s s", [_sec(MissingHour.ROUND), _sec(MissingHour.GAP)]]]
		&"moss_regrow":
			return [[GUARD, "g", "每 %s 秒长回 %s 点护甲", "Every %s s regrows %s Armor", [_sec(MossRegrow.EVERY), _sec(MossRegrow.BACK)]]]
		&"nest_rob":
			return [[HEAL, "w", "你每次回复生命，他也回一半", "Whenever you heal, he heals half as much", []]]
		&"net_throw":
			return [[SEAL, "w", "每 %s 秒罩住你 2×2 格，停 %s 秒", "Every %s s nets 2×2 of your cells for %s s", [_sec(NetThrow.EVERY), _sec(NetThrow.HOLD)]]]
		&"resin_coat":
			return [[GUARD, "g", "每 %s 秒刷一层树胶，格挡 +1", "Every %s s adds a layer of resin: Block +1", [_sec(ResinCoat.EVERY)]]]
		&"ring_count":
			return [[COUNT, "w", "你的武器每出手 %d 次，他劈一斧", "Every %d strikes of your weapons, he swings his axe", [RingCount.FIRST], RingCount.FIRST]]
		&"root_drink":
			return [[GUARD, "g", "开战时按你的根须加护甲，现在 %d", "At the start gains Armor from your root cells: %d now", [RootDrink.PER * spec.trick_value]]]
		&"rope_cut":
			return [[SEAL, "w", "第 %s 秒，你最下一行停 %s 秒", "At %s s your bottom row stops for %s s", [_sec(RopeCut.AT), _sec(RopeCut.HOLD)]]]
		&"rope_walk":
			return [[DODGE, "g", "走在两头时，只受 %d%% 伤害", "At either end of the rope he takes only %d%% damage", [RopeWalk.EDGE]]]
		&"seed_spit":
			return [[HEX, "w", "每 %s 秒粘一把武器，下次慢 %s 秒", "Every %s s sticks to a weapon: its next strike is %s s late", [_sec(SeedSpit.EVERY), _sec(SeedSpit.SLOW)]]]
		&"skin_shed":
			return [[GUARD, "g", "头 %d 次命中，伤害少 %d%%", "The first %d hits deal %d%% less", [SkinShed.LAYERS, SkinShed.HALF]],
				[FORM, "w", "旧皮没了以后，急速 +%d%%", "Once the old skin is gone, Haste +%d%%", [SkinShed.FASTER]]]
		&"snow_sweep":
			return [[TAKE, "w", "每 %s 秒，扫掉你每种增益一层", "Every %s s sweeps off one stack of each buff you have", [_sec(SnowSweep.EVERY)]]]
		&"split_teeth":
			return [[FIERCE, "w", "两片钟摆一先一后落下", "The two pendulums fall one after the other", []]]
		&"spring_wind":
			return [[FIERCE, "w", "每命中一次快 %s 秒，最快 %s 秒", "Each hit makes him %s s faster, down to %s s", [_sec(SpringWind.CUT), _sec(SpringWind.FLOOR)]]]
		&"stamina_gnaw":
			return [[TAKE, "w", "每命中一次，咬掉你 %d 点耐力", "Each hit costs you %d Stamina", [StaminaGnaw.EACH]]]
		&"tide_rise":
			return [[HEX, "g", "每 %s 秒淹一行，武器急速 −%d%%", "Every %s s floods a row: weapons there have −%d%% Haste", [_sec(TideRise.EVERY), TideRise.SLOW]]]
		&"twin_dolls":
			return [[FORM, "w", "两个各一半生命，你的武器轮流打", "Two bodies with half the health each; your weapons alternate", []],
				[HEAL, "g", "差超过 %d%%，少的每秒补 %s 点", "If they differ by over %d%%, the lower heals %s a second", [TwinDolls.GAP, _sec(TwinDolls.MEND)]]]
		&"two_hands":
			return [[FIERCE, "w", "左手先出，右手晚 %s 秒", "The left hand strikes first, the right %s s later", [_sec(TwoHands.WAIT)]]]
		&"valley_echo":
			return [[FIERCE, "w", "你命中后 %s 秒，还你 %d%% 伤害", "%s s after each of your hits, returns %d%% of it", [_sec(ValleyEcho.WAIT), ValleyEcho.SHARE]]]
		&"thunder":
			return [[SEAL, "w", "每 %s 秒劈最高的金属物，停 %s 秒", "Every %s s strikes your topmost metal item: it stops %s s", [_sec(ThunderFall.EVERY), _sec(ThunderFall.HOLD)]]]
		&"mimic":
			return [[FORM, "w", "学你最左上的那把武器", "Copies your top-left weapon", []]]
		&"beat":
			return [[SEAL, "g", "每 %s 秒，耐力低的一方武器停 %s 秒", "Every %s s, the side lower on Stamina stops for %s s", [_sec(BeatClash.EVERY), _sec(BeatClash.HOLD)]]]
		&"carts":
			return [[FIERCE, "w", "每 %s 秒撞来一车，一车比一车重", "Every %s s a cart hits you, each harder than the last", [_sec(OreCarts.EVERY)]]]
		&"snatch":
			return [[SHIFT, "w", "每 %s 秒抓走你最轻一件，%s 秒后还", "Every %s s grabs your lightest item for %s s", [_sec(FeatherSnatch.EVERY), _sec(FeatherSnatch.AWAY)]]]
		&"toll":
			return [[GUARD, "g", "开战时看你的金币加护甲，现在 %d", "At the start gains Armor from your coins: %d now", [maxi(0, spec.toll)]]]
		&"snare":
			return [[SEAL, "w", "每 %s 秒缠住你一把武器 %s 秒", "Every %s s entangles one of your weapons for %s s", [_sec(BranchSnare.EVERY), _sec(BranchSnare.HOLD)]]]
		&"hive":
			return [[COUNT, "g", "每掉一成生命，放出一群蜂", "Every tenth of health lost looses a swarm", [], HiveSwarm.STEPS]]
		&"colossus":
			return [[GUARD, "g", "开战时你超重，它就多加护甲", "At the start it gains Armor if you are overloaded", []]]
		&"crown":
			return [[HEX, "w", "每 %s 秒吹冷风，给你 %d 层寒冷", "Every %s s blows a cold wind: %d Chill on you", [_sec(FrostCrown.PERIOD), FrostCrown.GIVE]],
				[GUARD, "g", "你每有一层寒冷，它多 %d 护甲", "It has %d Armor for every stack of Chill on you", [FrostCrown.ARMOR_PER]]]
		&"revive":
			return [[HEAL, "g", "每 %s 秒蓄力，蓄满回 %d%% 生命", "Every %s s charges up, then heals %d%% health", [_sec(MotherRevive.PERIOD), MotherRevive.HEAL_PCT]]]
		&"pendulum":
			return [[FORM, "w", "每 4 秒正反摆换一次", "Its swing reverses every 4 s", []]]
		&"mirror":
			return [[GUARD, "g", "每攻击 10 次开镜幕，挡下一半", "Every 10 attacks raises a mirror that halves a hit", []]]
		&"reserve":
			return [[GUARD, "g", "第 %d 秒，补回一截护甲", "At %d s part of its Armor comes back", [maxi(0, StatMath.to_int(spec.guardian_reserve_due))]]]
		&"vent":
			return [[HEX, "w", "头两次灼伤攒着，第三次一起来", "Holds its first two Scorches and lands them with the third", []]]
		&"brazier_fire":
			return [[FIERCE, "g", "每 5 秒，火盆旺一层", "Every 5 s the brazier burns hotter", []]]
		&"frozen_plate":
			return [[HEX, "g", "打它一下，你沾一层寒冷", "Hitting it puts Chill on you", []]]
		&"chest_mirror":
			return [[FIERCE, "g", "打它一下，还你 3 点伤害", "Every hit on it returns 3 damage", []]]
		&"oil_skim":
			return [[TAKE, "w", "每命中一次，偷你 3 点耐力", "Each hit steals 3 Stamina", []]]
		&"full_wind":
			return [[FIERCE, "w", "开场最快，每 3 秒慢一点", "Fastest at the start, slower every 3 s", []]]
	return []

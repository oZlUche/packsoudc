## 大地之神（作者牌表 11-26「大地之神」）：奉神即有核心【天地】（[EarthHeaven] 按摆放分出大地 / 穹顶 / 支柱），
## 大地之神的牌拿了几张就把数填进 [EarthHeaven]（战斗里的那一半）、编译的入参（轴、属性、按件修饰），
## 地图上的那一半在 [method on_node_entered]（进一个点：苦劳、锻炼、修行、万象、西西弗斯）。
## 牌的数在各自的 `run_buffs/god_earth_*.json`（[GodCard]），这里按牌 id 读；一局里攒下的数记在 [member LevelModule.god_state]
class_name EarthHeavenPerk
extends FaithPerk

const ROCK := &"god_earth_rock"
const ROCK_UP := &"god_earth_rock_up"
const SKY := &"god_earth_sky"
const SKY_UP := &"god_earth_sky_up"
const PILLAR := &"god_earth_pillar"
const PILLAR_UP := &"god_earth_pillar_up"
const LIGHT := &"god_earth_light"
const LIGHT_UP := &"god_earth_light_up"
const TOIL := &"god_earth_toil"
const TOIL_UP := &"god_earth_toil_up"
const TRAIN := &"god_earth_train"
const TRAIN_UP := &"god_earth_train_up"
const PRACTICE := &"god_earth_practice"
const PRACTICE_UP := &"god_earth_practice_up"
const MYRIAD := &"god_earth_myriad"
const MYRIAD_UP := &"god_earth_myriad_up"
const STONE := &"god_earth_stone"
const STONE_UP := &"god_earth_stone_up"
const ECHO := &"god_earth_echo"
const ECHO_UP := &"god_earth_echo_up"
## 基础牌
const GROUNDED := &"god_earth_grounded"
const VITAL := &"god_earth_vital"
const STRIVE := &"god_earth_strive"
const DIG := &"god_earth_dig"
const DIG_KEY := "earth_dig_due"
const DIG_DONE_KEY := "earth_dig_done"
const SELECT := &"god_earth_select"
const GEM := &"god_earth_gem"
## 甄选摆出来的三张（不进牌池，牌面写那件道具）
const SELECT_SLOTS: Array[StringName] = [&"god_earth_select_0", &"god_earth_select_1", &"god_earth_select_2"]
const SELECT_KEY := "earth_select"
const SELECT_OFFER := "earth_select_offer"
## 大地共鸣：多翻到的那件按稀有度给几点经验值（普通 → 传说）
const ECHO_XP: Array[int] = [1, 2, 4, 8, 16]
## 专属牌
const RAM := &"god_earth_ram"
const HEAVY := &"god_earth_heavy"
const THICK := &"god_earth_thick"
const QUAKE := &"god_earth_quake"
const JADE := &"god_earth_jade"
const PILLAR_SKY := &"god_earth_pillar_sky"
const RANGES := &"god_earth_ranges"
const SISYPHUS := &"god_earth_sisyphus"
const COMPRESS := &"god_earth_compress"
## 第三批的基础牌：密道（一次【穿行】）、驻扎（一次【扎营】）、提炼（大地结晶价值、重量 +1，拿了压缩才进池）
const TUNNEL := &"god_earth_tunnel"
const CAMP := &"god_earth_camp"
const REFINE := &"god_earth_refine"
const WALK_SKILL := &"earth_walk"
const CAMP_SKILL := &"earth_camp"
## 【穿行】：攒着的那一次（[member LevelModule.god_state]）、几个点的距离之内（作者 11-30：按点的距离量，中间不用有路）
const WALK_KEY := "earth_walk"
const WALK_RANGE := 3
## 量距离的余量（坐标是浮点，正好 3 层远的点不该因为舍入掉出去）
const WALK_SLACK := 0.02
## 【压缩】出的道具、每个结晶按几点价值折算
const CRYSTAL_ID := &"earth_crystal"
const CRYSTAL_VALUE := 5
## 一局里攒的数（[member LevelModule.god_state]）
const TRAIN_HP := "earth_train_hp"
const TRAIN_STAMINA := "earth_train_stamina"
const TYPES_KEY := "earth_types"
const OLD_KEY := "earth_old"
const PRACTICE_DONE := "earth_practice_done"

## 旧内容还写着 part：只有 0 编译
@export var part: int = 0


func compile_into(input: CompileInput, board: GridInventory, run: RunState) -> void:
	if part != 0:
		return
	var lv := LevelModule.of(run)
	var rule := rule_for(lv, board, run)
	input.rules.append(rule)
	if lv == null or board == null:
		return
	var got := EarthHeaven.roles(board, true)
	var grounds := EarthHeaven.count_of(got, EarthHeaven.GROUND)
	var domes := EarthHeaven.count_of(got, EarthHeaven.DOME)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([input.seed, "earth_boons"])
	# 支柱：每件支柱开战给几层随机增益（一件抽一种）
	if lv.has_card(PILLAR):
		var per := pillar_stacks(lv)
		for _uid in EarthHeaven.uids_of(got, EarthHeaven.PILLAR):
			_boon(input, rng, per)
	# 脚踏实地：每件大地开战给 1 层随机增益（拿几张乘几）
	var per_ground := roundi(lv.god_value(GROUNDED, "stacks"))
	if per_ground > 0:
		for _i in grounds * per_ground:
			_boon(input, rng, 1)
	# 生机：大地件数几成的每秒生命恢复
	var vital := lv.god_value(VITAL, "pct")
	if vital > 0.0 and grounds > 0:
		var vm := StatModifier.make(BattleStats.REGEN_HP, StatModifier.Mode.ADD, grounds * vital / 100.0)
		input.baseline_mods.append(vm)
		BattlePassives.card_note(input, lv, VITAL, [vm])
	# 自强不息：每件穹顶增伤
	var strive := lv.god_value(STRIVE, "pct")
	if strive > 0.0 and domes > 0:
		var sm := StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, strive * domes)
		input.mods.append(sm)
		BattlePassives.card_note(input, lv, STRIVE, [sm])
	# 锻炼：一局攒下的耐力 / 生命上限
	var hp := floorf(float(lv.god_state.get(TRAIN_HP, 0.0)))
	var st := floorf(float(lv.god_state.get(TRAIN_STAMINA, 0.0)))
	var train: Array = []
	if hp > 0.0:
		train.append(StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, hp))
	if st > 0.0:
		train.append(StatModifier.make(BattleStats.MAX_STAMINA, StatModifier.Mode.ADD, st))
	for m in train:
		input.baseline_mods.append(m as StatModifier)
	BattlePassives.card_note(input, lv, TRAIN_UP if lv.has_card(TRAIN_UP) else TRAIN, train)
	# 西西弗斯：进旧节点攒下的所有属性
	var old := int(lv.god_state.get(OLD_KEY, 0))
	if lv.has_card(SISYPHUS) and old > 0:
		BattlePassives.card_note(input, lv, SISYPHUS, _all_stats(input, lv.god_value(SISYPHUS, "pct", 1.0) * old))
	# 基石：按种类与稀有度的增益（防具的护甲在 [method effect_for]，魔法材料的经验在 [method xp_pct]）
	var sb := stone_bonus(lv, board)
	var stone: Array = []
	if float(sb["damage"]) > 0.0:
		var dm := StatModifier.make(BattleStats.DAMAGE, StatModifier.Mode.MULT, float(sb["damage"]))
		input.mods.append(dm)
		stone.append(dm)
	if float(sb["haste"]) > 0.0:
		var hm := StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, float(sb["haste"]))
		input.mods.append(hm)
		stone.append(hm)
	if float(sb["hp"]) > 0.0:
		var pm := StatModifier.make(BattleStats.MAX_HP, StatModifier.Mode.ADD, float(sb["hp"]))
		input.baseline_mods.append(pm)
		stone.append(pm)
	if float(sb["stamina"]) > 0.0:
		var tm := StatModifier.make(BattleStats.MAX_STAMINA, StatModifier.Mode.ADD, float(sb["stamina"]))
		input.baseline_mods.append(tm)
		stone.append(tm)
	BattlePassives.card_note(input, lv, STONE_UP if lv.has_card(STONE_UP) else STONE, stone)
	# 举重若轻：武器越重耐力消耗越低（升级另加急速）
	if lv.has_card(LIGHT):
		var up := lv.has_card(LIGHT_UP)
		var cost := _pick(lv, LIGHT, LIGHT_UP, "cost", 2.0)
		var haste := lv.god_value(LIGHT_UP, "haste") if up else 0.0
		for raw in board.items():
			var inst := raw as ItemInstance
			if inst.def == null or not inst.def.has_tag(&"weapon") or inst.is_benched():
				continue
			var w := ItemWeight.of_in(inst, board)
			if w <= 0:
				continue
			var mods: Array = input.item_mods.get(inst.uid, [])
			mods.append(StatModifier.make(BattleStats.STAMINA_COST, StatModifier.Mode.MULT, -minf(100.0, cost * w)))
			if haste > 0.0:
				mods.append(StatModifier.make(BattleStats.HASTE, StatModifier.Mode.MULT, haste * w))
			input.item_mods[inst.uid] = mods


## 【支柱】每件支柱开战给几层随机增益（没拿 = 0）。P07-0 大地试摆与编译共用
static func pillar_stacks(lv: LevelModule) -> int:
	if lv == null or not lv.has_card(PILLAR):
		return 0
	return roundi(_pick(lv, PILLAR, PILLAR_UP, "stacks", 5.0))


## 有升级拿升级版的数，没有拿原牌的
static func _pick(lv: LevelModule, base: StringName, up: StringName, key: String, fallback: float = 0.0) -> float:
	return lv.god_value(up if lv.has_card(up) else base, key, fallback)


## 一种随机增益（标准轴的有利方向，和自然之神【枯荣】同一张表）加 [param stacks] 层
static func _boon(input: CompileInput, rng: RandomNumberGenerator, stacks: int) -> void:
	if stacks <= 0:
		return
	var keys: Array = NatureCyclePerk.BENEFIT.keys()
	var k: StringName = keys[rng.randi_range(0, keys.size() - 1)]
	input.shift_axis(k, int(NatureCyclePerk.BENEFIT[k]) * stacks)


## 所有属性 +[param pct]%（伤害、急速、暴击给每件道具；生命、耐力上限与回复给基线）；返回加上去的那些
static func _all_stats(input: CompileInput, pct: float) -> Array:
	var out: Array = []
	for m in BattleStats.all_stats_mods(pct):
		out.append(m)
		if m.stat in [BattleStats.DAMAGE, BattleStats.HASTE, BattleStats.CRIT_CHANCE, BattleStats.CRIT_DAMAGE]:
			input.mods.append(m)
		else:
			input.baseline_mods.append(m)
	return out


## 拿着 [param lv] 里这些牌、棋盘这样摆的那条规则（[param lv] 空 = 只有核心；测试与台架直接拿）
func rule_for(lv: LevelModule, board: GridInventory, run: RunState = null) -> AbilityRule:
	var trig := FaithMechanicTrigger.new()
	trig.events = [BattleEvent.BATTLE_START, BattleEvent.BEFORE_DAMAGE, BattleEvent.DAMAGE] as Array[StringName]
	trig.sees_pure = lv != null and lv.has_card(RANGES)
	var rule := AbilityRule.new()
	rule.trigger = trig
	rule.cadence = EffectRegistry.instantiate(&"cadence", &"always")
	rule.effects.append(effect_for(lv, board, run))
	return rule


## 核心的数 + 牌的数
static func effect_for(lv: LevelModule, board: GridInventory, run: RunState = null) -> EarthHeaven:
	var e := EarthHeaven.new()
	var got := EarthHeaven.roles(board, true)
	e.ground = EarthHeaven.count_of(got, EarthHeaven.GROUND)
	e.dome = EarthHeaven.count_of(got, EarthHeaven.DOME)
	e.pillar = EarthHeaven.count_of(got, EarthHeaven.PILLAR)
	if lv == null or board == null:
		return e
	if lv.has_card(ROCK):
		var per := _pick(lv, ROCK, ROCK_UP, "armor", 8.0)
		for uid in EarthHeaven.uids_of(got, EarthHeaven.GROUND):
			e.armor_gain += roundi(per * board.get_item(uid).def.cell_count())
	e.armor_gain += roundi(float(stone_bonus(lv, board)["armor"]))
	if lv.has_card(SKY):
		var dmg := _pick(lv, SKY, SKY_UP, "damage", 5.0)
		for uid in EarthHeaven.uids_of(got, EarthHeaven.DOME):
			e.sky_true += roundi(dmg * board.get_item(uid).def.cell_count())
	if lv.has_card(RAM):
		e.ram = got.size()
	if lv.has_card(HEAVY):
		e.heavy = run.carry_weight() if run != null else ItemWeight.total(board)
	if lv.has_card(THICK):
		for uid in got:
			e.thick = maxi(e.thick, board.get_item(int(uid)).def.cell_count())
	if lv.has_card(QUAKE):
		e.quake = e.ground
		e.quake_cd = lv.card_value(QUAKE, "cd", 6.0)
	if lv.has_card(JADE):
		var doomed := jade_target(board, got)
		e.jade = ItemValue.of_in(doomed, board) if doomed != null else 0
	if lv.has_card(PILLAR_SKY):
		e.elements = e.pillar
	if lv.has_card(RANGES):
		e.ranges = mini(e.dome, e.ground)
	return e


#region 负重（磐石）
## 408（作者 12-12）：选牌窗里磐石按现在的背包算一遍 —— {armor 开场护甲, weight 多出的负重}；[param card_id] 是摆出来的那张（原牌 / 升级）
static func rock_preview(lv: LevelModule, card_id: StringName) -> Dictionary:
	var run := lv.run_state() if lv != null else null
	var board := run.board if run != null else null
	if board == null:
		return {"armor": 0, "weight": 0}
	var per := lv.card_value(card_id, "armor", 8.0)
	var pct := lv.card_value(card_id, "weight", 50.0)
	var armor := 0
	for uid in EarthHeaven.uids_of(EarthHeaven.roles(board, true), EarthHeaven.GROUND):
		armor += roundi(per * board.get_item(uid).def.cell_count())
	var sum := 0.0
	for uid in EarthHeaven.uids_of(EarthHeaven.roles(board), EarthHeaven.GROUND):
		sum += ItemWeight.of_in(board.get_item(uid), board) * pct / 100.0
	return {"armor": armor, "weight": roundi(sum)}


static func is_rock(card_id: StringName) -> bool:
	return card_id == ROCK or card_id == ROCK_UP


## 磐石：大地的重量多算几成（[method RunState.carry_weight] 加上它）。没奉大地、没拿 = 0
static func extra_weight(run: RunState) -> int:
	if run == null or run.active_faith_id() != &"earth" or run.board == null:
		return 0
	var lv := LevelModule.of(run)
	if lv == null or not lv.has_card(ROCK):
		return 0
	var pct := _pick(lv, ROCK, ROCK_UP, "weight", 50.0)
	var got := EarthHeaven.roles(run.board)
	var sum := 0.0
	for uid in EarthHeaven.uids_of(got, EarthHeaven.GROUND):
		sum += ItemWeight.of_in(run.board.get_item(uid), run.board) * pct / 100.0
	return roundi(sum)
#endregion


#region 经验与金钱（万象）
## 万象：经验值多给百分之几（满级时升级版的经验加成有一半挪去金钱）
## 另加基石里魔法材料的经验加成
static func xp_pct(lv: LevelModule) -> float:
	if lv == null or lv.god() != &"earth":
		return 0.0
	var stone := float(stone_bonus(lv, lv.run_state().board if lv.run_state() != null else null)["xp"])
	if not lv.has_card(MYRIAD):
		return stone
	var pct := _pick(lv, MYRIAD, MYRIAD_UP, "pct", 10.0) * _types_seen(lv)
	if lv.has_card(MYRIAD_UP) and lv.level() >= lv.rules().level_cap:
		pct *= 0.5
	return pct + stone


## 万象：打赢、事件、苦劳的进账多给百分之几（满级时加上挪过来的那一半经验加成）
static func gold_pct(lv: LevelModule) -> float:
	if lv == null or lv.god() != &"earth" or not lv.has_card(MYRIAD):
		return 0.0
	var pct := _pick(lv, MYRIAD, MYRIAD_UP, "pct", 10.0) * _types_seen(lv)
	if lv.has_card(MYRIAD_UP) and lv.level() >= lv.rules().level_cap:
		pct *= 1.5
	return pct


static func _types_seen(lv: LevelModule) -> int:
	var t: Variant = lv.god_state.get(TYPES_KEY, [])
	return (t as Array).size() if t is Array else 0


## 进账的原因里哪几样吃万象（卖东西不算：不然就是倒买倒卖）
const GOLD_REASONS: Array[StringName] = [&"battle", &"event", &"earth"]
#endregion


## 万象：记下进过的点的类型
static func _see_type(lv: LevelModule, node: MapNode) -> void:
	var kind := String(NodeEvents.effective_type(node))
	var seen: Array = (lv.god_state.get(TYPES_KEY, []) as Array).duplicate() if lv.god_state.get(TYPES_KEY, []) is Array else []
	if kind != "" and not seen.has(kind):
		seen.append(kind)
		lv.god_state[TYPES_KEY] = seen


## 没用掉的点再进：只记万象的类型（本来就去重），不再给首访奖励
func on_node_reopened(run: RunState, node: MapNode) -> String:
	var lv := LevelModule.of(run)
	if lv != null and node != null and lv.god() == &"earth":
		_see_type(lv, node)
	return ""


## 进一个点：记万象的类型；第一次进的点给苦劳、锻炼、修行；进过的点给西西弗斯
func on_node_entered(run: RunState, node: MapNode, first_visit: bool) -> String:
	var lv := LevelModule.of(run)
	if lv == null or node == null or lv.god() != &"earth":
		return ""
	var lines: PackedStringArray = []
	_see_type(lv, node)
	if not first_visit:
		if lv.has_card(SISYPHUS):
			lv.god_state[OLD_KEY] = int(lv.god_state.get(OLD_KEY, 0)) + 1
			lines.append(UiText.t("perk.earth_sisyphus") % TextTemplate.num(lv.god_value(SISYPHUS, "pct", 1.0) * int(lv.god_state[OLD_KEY])))
		return "\n".join(lines)
	if lv.has_card(TOIL) and run.wallet != null:
		var gold := roundi(run.carry_weight() * _pick(lv, TOIL, TOIL_UP, "pct", 100.0) / 100.0)
		var got := run.wallet.earn(gold, &"earth") if gold > 0 else 0
		if got > 0:
			lines.append(UiText.t("perk.earth_toil") % got)
	if lv.has_card(TRAIN) and run.board != null:
		var grounds := EarthHeaven.count_of(EarthHeaven.roles(run.board), EarthHeaven.GROUND)
		var add := grounds * _pick(lv, TRAIN, TRAIN_UP, "pct", 50.0) / 100.0
		if add > 0.0:
			var rng := RandomNumberGenerator.new()
			rng.seed = hash([run.run_seed, node.id, "earth_train"])
			var key := TRAIN_HP if rng.randi_range(0, 1) == 0 else TRAIN_STAMINA
			lv.god_state[key] = float(lv.god_state.get(key, 0.0)) + add
			lines.append(UiText.t("perk.earth_train_hp" if key == TRAIN_HP else "perk.earth_train_stamina") % TextTemplate.num(add))
	if lv.has_card(PRACTICE):
		lines.append_array(_practice(lv, run))
	if lv.has_card(STONE) and run.board != null:
		var made := _make_stone(run, node)
		if made != null:
			lines.append(UiText.t("perk.earth_stone") % Names.of(made.def))
	return "\n".join(lines)


## 修行：负重盈余（上限 − 负重，不到 0 算 0）几成的经验值；升级版满级时这张牌变成一次质变选牌
static func _practice(lv: LevelModule, run: RunState) -> PackedStringArray:
	var out: PackedStringArray = []
	if lv.has_card(PRACTICE_UP) and lv.level() >= lv.rules().level_cap:
		if not bool(lv.god_state.get(PRACTICE_DONE, false)):
			lv.god_state[PRACTICE_DONE] = true
			lv.god_state[LevelModule.SACRIFICE_DUE] = lv.sacrifice_due() + 1
			lv.level_changed.emit()
			out.append(UiText.t("perk.earth_practice_qual"))
		return out
	var spare := maxi(0, run.carry_capacity() - run.carry_weight())
	var xp := spare * _pick(lv, PRACTICE, PRACTICE_UP, "pct", 100.0) / 100.0
	if xp > 0.0:
		var got := lv.gain(xp, LevelModule.SRC_FAITH, "earth_practice")
		if got > 0.0:
			out.append(UiText.t("perk.earth_practice") % roundi(got))
	return out


#region 基石
## 基石：随机一件还不是基石的大地成为基石（锁在棋盘上）。没有大地 = null
static func _make_stone(run: RunState, node: MapNode) -> ItemInstance:
	var pool: Array[int] = []
	var got := EarthHeaven.roles(run.board)
	for uid in EarthHeaven.uids_of(got, EarthHeaven.GROUND):
		if not run.board.get_item(uid).is_stone():
			pool.append(uid)
	if pool.is_empty():
		return null
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, node.id if node != null else 0, "earth_stone"])
	var inst := run.board.get_item(pool[rng.randi_range(0, pool.size() - 1)])
	inst.set_stone(true)
	run.board.changed.emit()
	return inst


## 419（作者 11-30）：棋盘上不是大地的基石解锁（v10.31 之前横放道具的分层算错，有的不贴边也被选成基石）。返回解锁了几件
static func free_misplaced_stones(run: RunState) -> int:
	if run == null or run.board == null:
		return 0
	var got := EarthHeaven.roles(run.board)
	var n := 0
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if inst.is_stone() and got.get(inst.uid, &"") != EarthHeaven.GROUND:
			inst.set_stone(false)
			n += 1
	return n


## 基石是哪一种（作者备注：武器 / 防具 / 饰品 / 自然、工艺、魔法材料）；都不是 = 空
static func stone_kind(def: ItemDef) -> String:
	if def == null:
		return ""
	if def.has_tag(&"weapon") or def.has_tag(&"staff"):
		return "weapon"
	if def.has_tag(&"armor") or def.has_tag(&"shield"):
		return "armor"
	if def.has_tag(&"trinket"):
		return "trinket"
	if SearchSession.is_material(def):
		if def.has_tag(&"magic") or def.has_tag(&"crystal"):
			return "magic"
		if def.has_tag(&"crafted"):
			return "crafted"
		if def.has_tag(&"nature"):
			return "nature"
	return ""


## 棋盘上所有基石合起来的增益：{damage 增伤%, armor 开战护甲, haste 急速%, hp 生命上限, stamina 耐力上限, xp 经验%}；
## 每件 = 这一种的数 ×（稀有度 + 1），升级版翻倍
static func stone_bonus(lv: LevelModule, board: GridInventory) -> Dictionary:
	var out := {"damage": 0.0, "armor": 0.0, "haste": 0.0, "hp": 0.0, "stamina": 0.0, "xp": 0.0}
	if lv == null or board == null or not lv.has_card(STONE):
		return out
	var src := STONE_UP if lv.has_card(STONE_UP) else STONE
	var keys := {"weapon": "damage", "armor": "armor", "trinket": "haste", "nature": "hp", "crafted": "stamina", "magic": "xp"}
	for raw in board.items():
		var inst := raw as ItemInstance
		if not inst.is_stone():
			continue
		var kind := stone_kind(inst.def)
		if kind == "":
			continue
		var per := lv.card_value(src, kind, 0.0) * lv.card_value(src, "mult", 1.0)
		out[keys[kind]] = float(out[keys[kind]]) + per * (inst.rarity() + 1)
	return out

## 419（作者 11-30）：一件基石给的那一份 [键, 数]（键同 [method stone_bonus]）；不是基石、没牌、这一类不给 = 空
static func stone_bonus_of(lv: LevelModule, inst: ItemInstance) -> Array:
	if lv == null or inst == null or not inst.is_stone() or not lv.has_card(STONE):
		return []
	var kind := stone_kind(inst.def)
	if kind == "":
		return []
	var src := STONE_UP if lv.has_card(STONE_UP) else STONE
	var keys := {"weapon": "damage", "armor": "armor", "trinket": "haste", "nature": "hp", "crafted": "stamina", "magic": "xp"}
	return [keys[kind], lv.card_value(src, kind, 0.0) * lv.card_value(src, "mult", 1.0) * (inst.rarity() + 1)]


## 419：棋盘上每件基石写在悬浮窗里的那行加成（uid → 文字）；不是这一类的写「没有加成」
static func stone_lines(run: RunState) -> Dictionary:
	var out := {}
	if run == null or run.board == null:
		return out
	var lv := LevelModule.of(run)
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not inst.is_stone():
			continue
		var got := stone_bonus_of(lv, inst)
		if got.is_empty():
			out[inst.uid] = UiText.t("tip.stone_none")
			continue
		var v := float(got[1])
		var num := str(snappedf(v, 0.1)) if not is_equal_approx(v, roundf(v)) else str(int(roundf(v)))
		out[inst.uid] = UiText.t("tip.stone_" + String(got[0])) % num
	return out
#endregion


#region 拿牌那一下（宝石化、发掘、甄选）与搜索（大地共鸣）
## [LevelModule] 拿到一张大地之神的牌时调
static func on_pick(lv: LevelModule, cid: StringName) -> void:
	var run := lv.run_state()
	if run == null:
		return
	match cid:
		GEM:
			_gem(lv, run)
		DIG:
			_dig(lv, run)
		SELECT:
			_roll_select(lv, run)
		TUNNEL:
			_grant_belt(run, WALK_SKILL)
		CAMP:
			_grant_belt(run, CAMP_SKILL)
		REFINE:
			restamp_crystals(run)


## 宝石化：随机一件道具价值和重量翻倍，先挑支柱（不是大地也不是穹顶的）；同一件可以再翻
static func _gem(lv: LevelModule, run: RunState) -> void:
	if run.board == null:
		return
	var got := EarthHeaven.roles(run.board)
	var pool := EarthHeaven.uids_of(got, EarthHeaven.PILLAR)
	if pool.is_empty():
		for uid in got:
			pool.append(int(uid))
		pool.sort()
	if pool.is_empty():
		return
	var rng := NatureGifts.rng_for(run, "earth_gem")
	var inst := run.board.get_item(pool[rng.randi_range(0, pool.size() - 1)])
	ItemValue.normalize(inst)     # 旧档整数先读成三部分（认不出的留着当基础，倍率乘在它上面）
	inst.state[ItemValue.MULT_KEY] = float(inst.state.get(ItemValue.MULT_KEY, 1.0)) * 2.0     # Codex 1dedd42dc：记倍率，不记算好的整数 —— 碎没碎、提炼几次都在读的时候算（ItemValue.unit_of）
	inst.state[ItemWeight.WEIGHT_MULT_KEY] = float(inst.state.get(ItemWeight.WEIGHT_MULT_KEY, 1.0)) * 2.0
	lv.god_state["earth_gem_last"] = String(inst.def.id)
	run.board.changed.emit()
	run.refresh_encumbrance()


## 发掘：拿牌那一下记一次「欠着的搜索」；地图屏选完牌就开（[method start_dig]）。读档回来没搜完的照样欠着
static func _dig(lv: LevelModule, _run: RunState) -> void:
	lv.god_state[DIG_KEY] = int(lv.god_state.get(DIG_KEY, 0)) + 1


## 还欠着几次发掘
static func dig_due(lv: LevelModule) -> int:
	return int(lv.god_state.get(DIG_KEY, 0)) if lv != null else 0


## 开一次欠着的发掘：在当前所在的点当场搜一次（不会遇敌）—— 普通搜索的池子（456 起没有出征倾向了）。
## 走搜索屏，搜完（关屏）才算还掉一次。开了返回 true
static func start_dig(lv: LevelModule) -> bool:
	var run := lv.run_state() if lv != null else null
	if run == null or dig_due(lv) <= 0 or run.events == null or run.items == null:
		return false
	var node := run.current_node() if run.map != null and run.travel != null else null
	var rng := NatureGifts.rng_for(run, "earth_dig:%d" % int(lv.god_state.get(DIG_DONE_KEY, 0)))
	var session := run.events.open_dig(node, [], rng)     # 456：出征倾向删了，就是普通搜索
	if session == null:
		return false
	var wr: WeakRef = weakref(session)     # 237：闭包不抓会话本身
	var done := func(_why: StringName) -> void:
		lv.god_state[DIG_KEY] = maxi(0, dig_due(lv) - 1)
		lv.god_state[DIG_DONE_KEY] = int(lv.god_state.get(DIG_DONE_KEY, 0)) + 1
		var names: PackedStringArray = []
		var live := wr.get_ref() as SearchSession
		for id in (live.found if live != null else [] as Array[StringName]):
			var d := run.items.get_def(id)
			if d != null:
				names.append(Names.of(d))
		lv.god_state["earth_dig_last"] = ", ".join(names)
	if session.active:
		session.ended.connect(done)
	else:
		done.call(&"exhausted")
	return true


## 甄选：抽三件稀有度至少【稀有】的材料（不重样），等着三选一
static func _roll_select(lv: LevelModule, run: RunState) -> void:
	var pool: Array[StringName] = []
	for id in run.items.ids():
		var d := run.items.get_def(id)
		if d != null and SearchSession.is_material(d) and d.rarity >= 2 and not d.is_bag and not d.is_unique():
			pool.append(id)
	pool.sort()
	if pool.is_empty():
		return
	var rng := NatureGifts.rng_for(run, "earth_select")
	var picks: Array = []
	while picks.size() < SELECT_SLOTS.size() and not pool.is_empty():
		var at := rng.randi_range(0, pool.size() - 1)
		picks.append(String(pool[at]))
		pool.remove_at(at)
	lv.god_state[SELECT_KEY] = picks
	lv.level_changed.emit()


## 甄选等着选
static func select_due(lv: LevelModule) -> bool:
	return lv != null and lv.god_state.get(SELECT_KEY, []) is Array and not (lv.god_state.get(SELECT_KEY, []) as Array).is_empty()


## 选牌窗正摆着甄选的三件
static func select_offer(lv: LevelModule) -> bool:
	return lv != null and bool(lv.god_state.get(SELECT_OFFER, false)) and not lv.offer_ids.is_empty()


## 摆出来的那几张（几件就几张）
static func select_cards(lv: LevelModule) -> Array[String]:
	var out: Array[String] = []
	var picks: Array = lv.god_state.get(SELECT_KEY, [])
	for i in mini(picks.size(), SELECT_SLOTS.size()):
		out.append(String(SELECT_SLOTS[i]))
	return out


## 第 [param i] 张那件道具（没有 null）
static func select_item(lv: LevelModule, cid: StringName) -> ItemDef:
	var i := SELECT_SLOTS.find(cid)
	var picks: Array = lv.god_state.get(SELECT_KEY, [])
	var run := lv.run_state()
	if i < 0 or i >= picks.size() or run == null or run.items == null:
		return null
	return run.items.get_def(StringName(String(picks[i])))


## 挑了 [param cid]：给那件道具（放进背包，放不下放地上）
static func select_choose(lv: LevelModule, cid: StringName) -> void:
	var d := select_item(lv, cid)
	lv.god_state.erase(SELECT_KEY)
	lv.god_state.erase(SELECT_OFFER)
	if d != null:
		NatureGifts.give(lv.run_state(), d)


## 牌面：那件道具的名字和稀有度
static func select_text(lv: LevelModule, cid: StringName) -> String:
	var d := select_item(lv, cid)
	if d == null:
		return ""
	return UiText.t("level.earth_select_item") % [Names.of(d), UiText.t("tip.rarity_%d" % d.rarity)]


## 大地共鸣：材料节点每搜一次多翻一件（升级两件），翻到的按稀有度给经验值
static func on_search(lv: LevelModule, session: SearchSession) -> void:
	if lv == null or session == null or lv.god() != &"earth" or not lv.has_card(ECHO) or session.only_tags.is_empty():
		return
	session.bonus_items = roundi(_pick(lv, ECHO, ECHO_UP, "n", 1.0))
	session.bonus_cb = func(ids: Array[StringName]) -> void:
		var run := lv.run_state()
		var xp := 0.0
		for id in ids:
			var d := run.items.get_def(id) if run != null and run.items != null else null
			if d != null:
				xp += ECHO_XP[clampi(d.rarity, 0, ECHO_XP.size() - 1)]
		if xp > 0.0:
			lv.gain(xp, LevelModule.SRC_FAITH, "earth_echo")
#endregion


#region 玉石俱焚（作者 11-28）：开战消耗最高价的道具
## 能被玉石俱焚消耗的：参战的非包道具，跳过委托物、随身之物、特殊道具和锁住的（基石、玩家上了锁的）
static func jade_ok(inst: ItemInstance) -> bool:
	if inst == null or inst.def == null:
		return false
	var d := inst.def
	return not (d.is_commission() or d.is_signature() or d.is_keepsake() or inst.is_locked_by_player())


## 这一场会被消耗的那件：[param got] 里（[method EarthHeaven.roles] 的结果）价值最高的（按包的倍率算，一样高取 uid 小的）；没有 null
static func jade_target(board: GridInventory, got: Dictionary) -> ItemInstance:
	var best: ItemInstance = null
	var top := 0
	var uids: Array = got.keys()
	uids.sort()
	for uid in uids:
		var inst := board.get_item(int(uid))
		if not jade_ok(inst):
			continue
		var v := ItemValue.of_in(inst, board)
		if best == null or v > top:
			best = inst
			top = v
	return best


## 419：棋盘上要标的分层（uid → 大地 / 穹顶 / 支柱，参战的非包道具）；没奉大地之神给空。
## 大地、穹顶是核心【天地】给的，一奉神就标；【支柱】是拿了【支柱】牌才有的（牌面「……成为【支柱】」），没拿不标（遮罩、悬浮窗字样都不出）
static func board_roles(run: RunState) -> Dictionary:
	if run == null or run.board == null or run.active_faith_id() != &"earth":
		return {}
	var got := EarthHeaven.roles(run.board, true)
	var lv := LevelModule.of(run)
	if lv == null or not lv.has_card(PILLAR):
		for uid in EarthHeaven.uids_of(got, EarthHeaven.PILLAR):
			got.erase(uid)
	return got


## 拿了玉石俱焚时这一场会消耗的那件的 uid（开战界面标出来）；没拿 / 没有 -1
static func jade_uid(run: RunState) -> int:
	var lv := LevelModule.of(run)
	if lv == null or run.board == null or lv.god() != &"earth" or not lv.has_card(JADE):
		return -1
	var board := KnackModule.fight_board(run, run.board)
	var t := jade_target(board, EarthHeaven.roles(board, true))
	return t.uid if t != null else -1


## 真的开打时（[NodeEvents] 的 before_battle，战斗单位已经编好）：把那件消耗掉 —— 一摞大地结晶消耗一半（向上取整，至少 1），别的整件没了。
## 返回消耗了的道具名（没消耗空串）
static func consume_jade(run: RunState) -> String:
	var uid := jade_uid(run)
	if uid < 0:
		return ""
	var inst := run.board.get_item(uid)
	var name := Names.of(inst.def)
	var n := inst.stack_count()
	if inst.def.stackable and n > 1:
		inst.set_stack(n - maxi(1, ceili(n / 2.0)))
		run.board.touch()
	else:
		run.board.remove(uid)
	return name
#endregion


#region 第三批：穿行、扎营、压缩、提炼
## 密道 / 驻扎：腰带里放一个（腰带限的是种类：已经有这种就叠上，没有又满了就放不下）
static func _grant_belt(run: RunState, skill: StringName) -> void:
	var belt := BeltModule.of(run)
	if belt != null:
		belt.add(skill, 1)


## 【穿行】攒着没有
static func walk_armed(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	return lv != null and int(lv.god_state.get(WALK_KEY, 0)) > 0


static func arm_walk(run: RunState) -> void:
	var lv := LevelModule.of(run)
	if lv != null:
		lv.god_state[WALK_KEY] = 1


## 【穿行】能去的点：离脚下不超过 [constant WALK_RANGE] 个点的距离（不含脚下），升序。没攒着是空（[param any] 真 = 不管攒没攒）。
## 作者 11-30：「三步」是三个点的距离，**中间可以没有路**——量的是地图上的直线距离，单位是一层 / 一环的间距
## （[member RunState.map_positions]，和猎手的绝对距离同一把尺）；没注入坐标时退回图上的步数
static func walk_targets(run: RunState, any: bool = false) -> Array[int]:
	var out: Array[int] = []
	if run == null or run.map == null or run.travel == null or (not any and not walk_armed(run)):
		return out
	var here := run.travel.current_id
	var pos := run.map_positions
	if pos.has(here):
		var origin := Vector2(pos[here])
		for id in run.map.node_ids():
			if id != here and pos.has(id) and origin.distance_to(Vector2(pos[id])) <= float(WALK_RANGE) + WALK_SLACK:
				out.append(id)
	else:
		for id in MapNavigator.within_steps(run.map, here, WALK_RANGE):
			if int(id) != here:
				out.append(int(id))
	out.sort()
	return out


## 【穿行】传到 [param id]：计一步（负重的倍数照乘），落地那个点头一回踩就照常发生。走不了返回 false、那一次还留着
static func walk_to(run: RunState, id: int) -> bool:
	if run == null or run.phase != RunState.Phase.ON_MAP or run.is_over() or not walk_targets(run).has(id):
		return false
	var lv := LevelModule.of(run)
	lv.god_state.erase(WALK_KEY)
	var ok := run.relocate(MoveIntent.teleport(run.travel.current_id, id, 1))
	if not ok:
		lv.god_state[WALK_KEY] = 1
	return ok


## 【压缩】拿了没有
static func can_compress_any(run: RunState) -> bool:
	var lv := LevelModule.of(run)
	return lv != null and lv.god() == &"earth" and lv.has_card(COMPRESS)


## 这一件能不能压：拿了压缩、不是包、不是结晶本身、没被锁 / 不是基石 / 不是委托物
static func can_compress(run: RunState, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or not can_compress_any(run):
		return false
	var d := inst.def
	return not d.is_bag and d.id != CRYSTAL_ID and not d.is_commission() and not inst.is_locked_by_player()


## 压出几个：原本价值 ÷ 每个结晶的价值（四舍五入，至少 1）
static func crystals_for(inst: ItemInstance) -> int:
	return maxi(1, roundi(float(ItemValue.of_instance(inst)) / float(CRYSTAL_VALUE)))


## 压缩：[param insts] 里能压的（调用方已经从原处拿走）换成一摞大地结晶，放进背包（放不下放地上）。返回那一摞（一件没压 null）
static func compress(run: RunState, insts: Array) -> ItemInstance:
	if run == null or run.items == null:
		return null
	var n := 0
	for raw in insts:
		var it := raw as ItemInstance
		if can_compress(run, it):
			n += crystals_for(it)
	var d := run.items.get_def(CRYSTAL_ID)
	if n <= 0 or d == null:
		return null
	var inst := ItemInstance.create(d)
	inst.set_stack(n)
	_stamp_crystal(inst, _refine(run))
	if run.board != null and run.board.try_add(inst):
		return inst
	if run.storage != null and run.storage.insert(inst):
		return inst
	return null


static func _refine(run: RunState) -> int:
	var lv := LevelModule.of(run)
	return roundi(lv.god_value(REFINE, "n")) if lv != null else 0


## 提炼了几次就每个多几点价值、几点重量（记在实例上，带出这一局也算）
## Codex 1dedd42dc：价值记成加值（[constant ItemValue.ADD_KEY]），宝石化的倍率留着、读的时候乘在（基础 + 加值）上，和重量一样。
## 旧档写成整数的先 [method ItemValue.normalize]：认得出的改写成三部分；认不出的（旧版一摞宝石化）原样保留，不再往上加
static func _stamp_crystal(inst: ItemInstance, refine: int) -> void:
	if refine <= 0:
		return
	if ItemValue.normalize(inst) != "frozen":
		inst.state[ItemValue.ADD_KEY] = refine
	inst.state[ItemInstance.WEIGHT_ADD_KEY] = refine


## 提炼：背包里、地上的大地结晶按现在的提炼次数重记
static func restamp_crystals(run: RunState) -> void:
	var refine := _refine(run)
	for c in [run.board, run.storage]:
		var box := c as ItemContainer
		if box == null:
			continue
		for raw in box.items():
			var it := raw as ItemInstance
			if it.def != null and it.def.id == CRYSTAL_ID:
				_stamp_crystal(it, refine)
		box.touch()
#endregion


func _summary() -> String:
	return UiText.t("perk.earth_heaven")


## 作用于角色本身 → 进 buff 栏
func battle_note(_run: RunState) -> String:
	return _summary() if part == 0 else ""

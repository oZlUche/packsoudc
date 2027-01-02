## 背包棋盘 + 这一场的外来加成 → 战斗单位（架构文档 4.2）。
##
## [b]必须是纯函数[/b]：同样的棋盘与同样的 [CompileInput] 永远编译出同样的 [CombatantSpec]。
## 玩家拖动物品时 UI 会实时重编译来显示预估 DPS，这是此类游戏的核心爽点；
## 回放、批量模拟与存档也全都依赖这一点。按件随机挑选（[ScopedMod.pick]）也在这一句之内 ——
## 随机只由 [member CompileInput.seed] 决定，编译器不自己造随机、不认识 [RunState]。
##
## 105：战斗单位**只有这一个来源**。信仰的 8 条效果以前是编译完再 `modify_spec(spec)` 改一遍，
## 现在一律翻译成 [CompileInput] 的字段，由这里并进来。
##
## 九步，全部与遍历顺序无关：
## [codeblock]
## 1  只收集棋盘上的非包物品（地上不参战，见 3.4）
## 2  各物品写入基础值                       ← base 只在这里写，和第 7 步的 base_scale
## 3  包体效果：按 bag_of() 聚合，施加给内容物
## 4  整单位的修饰（套装、一局 buff）：input.mods → 每件
## 4b 信力解锁的功能：这件道具的信仰现在第几阶；生长（207）：这件长到了第几阶
## 5  邻接标记点亮：数每件物品的增益/受益格被几个【不同的】物品占住
## 6  打包 CompiledItem（先不算 max_hp）
## 7  按件：input.scoped 逐条筛一批件，加修饰 / 缩放基础值 / 挂规则
## 8  整单位：基线修饰、单位级规则、开战时的轴层数、结算旗子
## 9  max_hp = 基线生命 + Σ 每件生命        ← 最后算，所以改基线的不用再手工补账
## [endcodeblock]
class_name BattleCompiler
extends RefCounted


## 薄的兼容入口：只关心棋盘与这几样的调用方（测试、台架、调参场景）用它，内部造一份 [CompileInput]。
## 信仰重构 A：有效信仰取 [method FaithState.board_tag] —— 记了选择的棋盘按选择，组装出来的按组装结果（不看置入先后）。
## 正式的玩家编译走 [method compile] + 完整的 [CompileInput]（有效信仰、信仰效果、轴、按件修饰都在里面）
static func compile_board(
	board: GridInventory, baseline: CombatantBaseline = null,
	set_mods: Array[StatModifier] = [] as Array[StatModifier],
	set_rules: Array[AbilityRule] = [] as Array[AbilityRule]
) -> CombatantSpec:
	var inp := CompileInput.of(baseline, set_mods, set_rules)
	inp.faith = FaithState.board_tag(board)
	return compile(board, inp)


## [param input] 装齐这一场的全部外来加成（套装、一局 buff、信力、信仰效果、轴的初值）。
##
## 编译器不认识 [SetTracker]，也不自己去数套装件数 —— 计数与激活是背包层的事，
## 物品一拖进棋盘就已经算好了（UI 要实时显示暗／亮）。这里只负责并入。
static func compile(board: GridInventory, input: CompileInput = null) -> CombatantSpec:
	var inp := input if input != null else CompileInput.new()
	var base := inp.baseline if inp.baseline != null else CombatantBaseline.default_baseline()
	var spec := CombatantSpec.new()
	spec.baseline = StatSet.new()
	base.seed_stats(spec.baseline)
	spec.axes = inp.axes.duplicate()
	spec.undying_sec = inp.undying_sec
	spec.taken_pct = inp.taken_pct     # 395
	spec.taken_by_type = inp.taken_by_type.duplicate()     # RAIN-SNOW-02
	spec.immune_buffs = inp.immune_buffs.duplicate()     # 210
	spec.halved_buffs = inp.halved_buffs.duplicate()     # AILMENT-01
	spec.only_damage_type = inp.only_damage_type     # 281
	spec.element_body = inp.element_body     # 426
	spec.element_body_taken = inp.element_body_taken
	spec.faith = inp.faith if not inp.wild else &""     # 信仰重构 A：这一场按哪位神编的（战记、战后信力结算读它，不回头看背包）

	# --- 1. 收集参战物品：棋盘上的非包物品，按 uid 升序 ---
	# 信仰（重构 A）：有效信仰显式由 input.faith 给（编译器不扫棋盘），别的信仰的道具休眠。
	# 087（作者定）：休眠的仍可能有**通用效果**（盾的固定减伤、武器的攻击力 = 它自己的 combat）：留着的照样参战，
	# 只丢赐福效果与邻接（`dormant` 记着谁是休眠的）；不留的（护符）彻底不参战
	# 140：没有棋盘（敌人基线、测试）只跳过这一段 —— 后面几步对着空的 fighters 自然什么都不做，九步只有一条路
	# 212：魔兽的棋盘不认信仰（身上本来就没有信仰道具；不让 is_dormant 去猜）
	var active_faith := inp.faith if not inp.wild else &""
	var fighters: Array[int] = []
	var dormant: Dictionary = {}     # uid -> true
	var unblessed: Dictionary = {}     # 信仰重构 B：带赐福效果的道具休眠 = 只停赐福层，基础层照常参战、邻接、生长
	for inst in (board.items() if board != null else []):
		var item := inst as ItemInstance
		if item.def == null or board.acts_as_bag(item.def):
			continue
		# 2026-10-22（作者）：标了「不参战」的不进 fighters —— 东西还在棋盘上（占格、能拖），只是这一场不算它
		if item.is_benched():
			continue
		if Showcase.shown(board, item):     # ROLE-COLLECTOR-01：展示柜里的是展品，不参战
			continue
		if not ClearAbove.lit(board, item) or not Fuel.hot(board, item):     # MAP04-D：矿灯指着的那格被占就熄；MAP05-E：手炉没指着燃料就凉。都不参战
			continue
		if Cursed.quiet(board, item):     # CURSE-01：挨着武器的剑、指着的那条没空出来的灯
			continue
		if not inp.skip_tags.is_empty() and item.def.has_any_tag(inp.skip_tags):     # 458：食物吃了才算
			continue
		if not inp.wild and FaithState.is_dormant(item.def, active_faith):
			if FaithState.keeps_base_layer(item.def):
				unblessed[item.uid] = true
			elif not FaithState.keeps_combat_when_dormant(item.def):
				continue
			else:
				dormant[item.uid] = true
		fighters.append(item.uid)
	fighters.sort()
	spec.top_metal = ThunderFall.target_of(board, fighters)     # MAP03-C：落雷会劈哪件

	# --- 2. 基础值 ---
	var stats: Dictionary = {}  # uid -> StatSet
	for uid in fighters:
		var set_ := StatSet.new()
		var profile := profile_of(board.get_item(uid).def, inp.wild)
		if profile != null:
			profile.seed_stats(set_)
			quality_stats(set_, profile, board.get_item(uid).quality_power())     # 279 补充二；P05-2：新品质不加数
		stats[uid] = set_

	# --- 3. 包体效果施加给内容物 ---
	_apply_bag_effects(board, fighters, stats)
	# --- 3b. P04：永久词条、孤王行囊（[BuildLayers]，试摆与提示共用）---
	BuildLayers.apply_affixes(board, fighters, stats)
	BuildLayers.apply_solo_bags(board, fighters, stats)
	PackRules.hurry(board, fighters, stats)     # BAG-EVEN-02：镜面、裂隙
	OddBags.apply(board, fighters, stats)     # BAG-PACK-04：分水袋、套娃袋
	OldCharm.apply(board, fighters, stats)     # CHARM-ID-01
	HandleShape.apply(board, fighters, stats)     # TECH-NEW-01：折短、加长
	LineMarks.apply(board, fighters, stats)     # LINE-01：冲过孔的

	# --- 4. 整单位的修饰：套装与一局 buff 给每一件参战道具（规则在第 8 步收）---
	for uid in fighters:
		for mod in inp.mods:
			(mod as StatModifier).apply_to(stats[uid], 1)

	# --- 4b. 赐福效果（作者 2026-11-30）：这件道具的神是有效信仰就并进来（规则在第 6 步收）；休眠的只剩基础层 ---
	var bonus_rules: Dictionary = {}  # uid -> Array[AbilityRule]
	for uid in fighters:
		var def := board.get_item(uid).def
		if inp.wild or not def.has_faith() or def.faith_bonuses.is_empty() or dormant.has(uid) or unblessed.has(uid):
			continue
		var extra: Array[AbilityRule] = []
		for b in def.faith_bonuses:
			var bonus := b as FaithBonus
			if bonus == null:
				continue
			for mod in bonus.mods:
				(mod as StatModifier).apply_to(stats[uid], 1)
			extra.append_array(bonus.rules)
		if not extra.is_empty():
			bonus_rules[uid] = extra

	# --- 4c. P04：局内临时赐福层「大地守护」（只在有效奉大地时）---
	# 编译输入里的信仰是对象标签（`faith:earth`，[method RunState.compile_player] 用 [method FaithTags.tag_of] 填），先换回神 ID 再比（A5 返修）
	if not inp.wild and FaithTags.id_of_tag(active_faith) == TempLayers.EARTH:
		var grants := BuildLayers.earth_guard_grants(board, fighters, dormant)
		if inp.earth_share.is_valid():
			grants = inp.earth_share.call(board, fighters, dormant, grants)     # P07-1E：试用时按 1A 只替换支柱来源那一份一次
		spec.earth_grants = grants     # P07-1D：实际采用的那一份留给战后记账
		spec.earth_input = {"fighters": fighters.duplicate(), "dormant": dormant.duplicate()}
		for g in grants:
			if int(g["amount"]) > 0:
				StatModifier.make(BattleStats.BLOCK, StatModifier.Mode.ADD, int(g["amount"])).apply_to(stats[int(g["to"])], 1)

	# --- 4b'. 生长（207）：长到第几阶记在实例上，取当前阶那一份（不累加）+ 抽中的额外效果；休眠的不算 ---
	for uid in fighters:
		var inst := board.get_item(uid)
		if inst.def.growth == null or dormant.has(uid):
			continue
		var st := GrowthProfile.current(inst)
		if st == null:
			continue
		var grown: Array[AbilityRule] = []
		for mod in st.mods:
			(mod as StatModifier).apply_to(stats[uid], 1)
		grown.append_array(st.rules)
		for gb in GrowthProfile.bonuses_of(inst):
			for mod in gb.mods:
				(mod as StatModifier).apply_to(stats[uid], 1)
			grown.append_array(gb.rules)
		if not grown.is_empty():
			var merged: Array[AbilityRule] = []
			merged.append_array(bonus_rules.get(uid, [] as Array[AbilityRule]))
			merged.append_array(grown)
			bonus_rules[uid] = merged

	# --- 4d. GEAR-01：摆法条件（[PlacementBonus]）—— 现在的摆法满足就并进来；休眠的不算、魔兽持有的不算 ---
	for uid in fighters:
		if inp.wild or dormant.has(uid):
			continue
		var placed_rules: Array[AbilityRule] = []
		for pb in board.get_item(uid).def.placement_bonuses:
			var share := pb.times(board, uid) if pb != null else 0
			if share <= 0:
				continue
			for mod in pb.mods:
				(mod as StatModifier).apply_to(stats[uid], share)
			placed_rules.append_array(pb.rules)
		if not placed_rules.is_empty():
			var with_place: Array[AbilityRule] = []
			with_place.append_array(bonus_rules.get(uid, [] as Array[AbilityRule]))
			with_place.append_array(placed_rules)
			bonus_rules[uid] = with_place

	# --- 5. 邻接标记。顺带记下连结关系，供 OnItemFired 的 LINKED 来源使用 ---
	var links: Dictionary = {}  # uid -> {uid: true}
	var social: Array[int] = []     # 参与邻接的：休眠的不给也不收
	for uid in fighters:
		if not dormant.has(uid) and not inp.wild and uid != inp.adjacency_without:     # 212：魔兽的棋盘不跑邻接
			social.append(uid)
	var attach_pending: Dictionary = {}     # uid -> [[rule, origin], ...]（108：邻居给我挂的规则，第 6 步打包时挂上）
	var fed: Dictionary = {}     # 148：这一场真的供给了的（魔晶石点亮了法杖）uid -> true，耐久按它扣
	var early := {}     # MINE-BOSS-03：uid → 头几秒急速加百分之几
	var pushes := {}     # WEAPON-01：uid → 它命中后推动的邻居
	spec.loads = _apply_adjacency(board, social, stats, links, attach_pending, fed, active_faith, inp.adjacency_without, pushes, early)
	var fed_list: Array[int] = []
	for f in fed:
		fed_list.append(int(f))
	fed_list.sort()
	spec.fed_uids = fed_list

	# --- 6. 打包 ---
	for uid in fighters:
		var set_: StatSet = stats[uid]
		var def := board.get_item(uid).def
		var item := CompiledItem.new()
		item.source_uid = uid
		item.def_id = def.id
		item.tags = def.tags.duplicate()
		item.stats = set_
		var profile := profile_of(def, inp.wild)
		if profile != null:
			item.rules = quality_rules(profile.rules, board.get_item(uid).quality_power())     # 279 补充二：有品质的改副本；P05-2：新品质不改
			item.rules = AffixKinds.shift_cost(item.rules, AffixKinds.cost_shift(board, board.get_item(uid), fighters))     # AFFIX-01：配重、坠铁
			var in_bag := bag_fx_of(board, uid)
			if in_bag != null:
				item.rules = amount_scaled_rules(item.rules, in_bag.bag_amount_mult)     # 410：药草囊里的药回得多
				item.rules = extra_uses_rules(item.rules, in_bag.bag_extra_uses)     # 443：药水带里的药多喝一次
			item.power_mult = StatMath.from_float(profile.power_mult)     # 273：法杖威力系数
		if bonus_rules.has(uid):
			item.rules.append_array(bonus_rules[uid])
		for pair in attach_pending.get(uid, []):
			_attach(item, pair[0], pair[1], int(pair[2]) if pair.size() > 2 else 0)
		# 175 补充五：道具自己的「造成伤害后施加」简写，也走附加入口（来源是道具自己 → 直接来源，130 的「施加时」听得到）
		var applies := def.wild_applies if inp.wild else def.applies     # 212：魔兽咬人施加的是 wild_applies
		if not applies.is_empty():
			_attach(item, ElementApply.rule_of(applies), ElementApply.ORIGIN)
		# 175 第三批：附魔（铸牌附上的覆盖预置的）走同一个附加入口，一把只挂一条；表里查不到了就不挂
		var ench := Forge.enchant_of(board.get_item(uid))
		if not ench.is_empty():
			_attach(item, Forge.rule_of(ench), Forge.ORIGIN)
		var linked: Array[int] = []
		for other in (links.get(uid, {}) as Dictionary).keys():
			linked.append(other)
		linked.sort()  # 顺序稳定，编译结果才可复现
		item.linked_uids = linked
		if pushes.has(uid):
			(pushes[uid] as Array).sort()
			item.push = {"uids": pushes[uid], "delta": StatMath.from_float(GrowthProfile.adjacency_of(board.get_item(uid)).grant_push)}     # WEAPON-01
		item.early = StatMath.from_float(float(early.get(uid, 0.0)) / 100.0)
		item.loaded = cycle_order(board, uid, spec.loads)
		if not item.loaded.is_empty():
			set_.ensure(BattleStats.LOAD_STEPS).base = item.loaded.size() * StatMath.ONE     # 175：一轮几下，[CycleCadence] 读它
		spec.add(item)
	resolve_calls(board, spec)     # P04-4
	Brews.compile_into(spec)     # BREW-01
	if board != null and not inp.wild:
		Stagger.compile_into(spec, board)     # STAGGER-01
		WeaponFold.compile_into(spec, board)
	if board != null:
		FlaskToss.compile_into(spec, board)     # FLASK-01
	if board != null and board.requires_bag:
		ShuttleCase.compile_into(spec, board)     # BAG-PACK-03
	if not inp.wild:
		RuleBreakers.compile_into(spec, board, active_faith)     # UNIQUE-01
		Gloves.compile_into(spec, board, active_faith)     # GLOVE-01
		TwoInOne.compile_into(spec, board)     # FUSE-01
		ItemChange.compile_into(spec, board)     # TRANSFORM-01
		Outfits.compile_into(spec, board)     # SET-01
		Cursed.compile_into(spec, board)     # CURSE-01
		_apply_weapon_auras(spec, board, dormant)     # ARMOR-01

	Terrain.compile_into(spec, board, inp.terrain)     # TERRAIN-01
	ThrowPlan.compile_into(spec, board, inp)     # THROW-01

	# --- 7. 按件（105 3.2）---
	_apply_scoped(spec, board, inp)
	BoardStack.compile_into(spec, board)     # STACK-01：被压着的按露出来的面积折减，放在加成都算完之后
	if board != null and not inp.wild:
		Charms.compile_into(spec, board)     # CHARM-01
	if board != null and board.requires_bag:
		RotaryRack.compile_into(spec, board)     # 排在最后：迟到扣、穿梭匣、机关匣、封字符管着的不上架

	# --- 8. 整单位 ---
	for mod in inp.baseline_mods:     # 基线修饰（食物护甲、`stat_mod(baseline)`）
		(mod as StatModifier).apply_to(spec.baseline, 1)
	spec.set_rules.append_array(inp.rules)

	# --- 9. 生命上限。放在最后，所以第 8 步改基线生命的不用再手工补一遍 ---
	var hp := spec.baseline.total_of(BattleStats.MAX_HP)
	for it in spec.items:
		hp += (it as CompiledItem).stats.total_of(BattleStats.MAX_HP)
	spec.max_hp = maxi(0, hp)
	spec.board = board
	return spec


## 279 补充二：品质每档 +10% 的那几样（伤害、护甲），向下取整到定点。
## 305（作者 2026-11-11 17:13「格挡值我要整数，不能用乘法」）：格挡不在这里，品质每档 +[constant QUALITY_BLOCK_STEP]
const QUALITY_SCALED: Array[StringName] = [BattleStats.DAMAGE, BattleStats.MAX_ARMOR]
const QUALITY_STEP := 0.1
## 305：品质每档给格挡加几点（整数）
const QUALITY_BLOCK_STEP := 1
## 句子里的百分比每档 +5 个百分点（暴击率这类写在自带属性里的）
const QUALITY_PERCENT_STEP := 0.05


## 279 补充二：按品质改这一件的基础值 —— 伤害 / 护甲 ×(1 + 0.1 × 品质)、格挡每档 +1（305）；自带的暴击率每档 +5 点。品质 0 什么也不动
static func quality_stats(into: StatSet, profile: CombatProfile, q: int) -> void:
	if q <= 0:
		return
	for key in QUALITY_SCALED:
		if profile.base_stats.has(String(key)):
			into.set_base(key, int(floor(float(into.ensure(key).base) * (1.0 + QUALITY_STEP * q))))
	if profile.base_stats.has(String(BattleStats.BLOCK)):
		into.set_base(BattleStats.BLOCK, into.ensure(BattleStats.BLOCK).base + StatMath.ONE * QUALITY_BLOCK_STEP * q)
	if profile.base_stats.has(String(BattleStats.CRIT_CHANCE)):
		var v := into.ensure(BattleStats.CRIT_CHANCE)
		v.base += StatMath.from_float(QUALITY_PERCENT_STEP * q)


## 279 补充二：按品质改规则里的个数 —— 施加的层数、轴的层数、写死的点数（真实伤害、追加伤害、下一下加伤）每档 +1。
## 281（作者 11-05「照加」）：每下触发的规则和一次性的一视同仁，都加（v5.12 的每下不加作废）。
## 品质 0 = 原样（浅拷贝，和以前一样）；否则规则和它的每个效果各拷一份再改（效果引用的 buff 等仍是同一份），定义不碰。耐力价（costs）不动
static func quality_rules(rules: Array[AbilityRule], q: int) -> Array[AbilityRule]:
	if q <= 0:
		return rules.duplicate()
	var out: Array[AbilityRule] = []
	for r in rules:
		var copy := (r as AbilityRule).duplicate(false) as AbilityRule
		var fx: Array[CombatEffect] = []
		for e in (r as AbilityRule).effects:
			var ec := (e as CombatEffect).duplicate(false) as CombatEffect
			_quality_effect(ec, q)
			fx.append(ec)
		copy.effects = fx
		out.append(copy)
	return out


static func _quality_effect(e: Resource, q: int) -> void:
	if e is ApplyStatus:
		(e as ApplyStatus).stacks += q
	elif e is ShiftAxis:
		var s := e as ShiftAxis
		s.delta += q if s.delta >= 0 else -q
	elif e is DealDamage:
		var d := e as DealDamage
		if d.damage_stat == &"" and d.amount > 0.0:
			d.amount += q
	elif e is PrimeNextHit:
		(e as PrimeNextHit).amount += q
	elif e is GainArmor:
		(e as GainArmor).amount += q
	elif e is RaiseOwnBlock:
		(e as RaiseOwnBlock).amount += q


## 212：这件道具这一边用哪份战斗定义 —— 魔兽持有（[param wild]）且写了 `wild` 就用它，否则 `combat`
static func profile_of(def: ItemDef, wild: bool) -> CombatProfile:
	if def == null:
		return null
	return def.wild if wild and def.wild != null else def.combat


## ARMOR-01：[WeaponAura] —— 每件带着它的道具（休眠的不算）给自己这一边合条件的武器各加一份
static func _apply_weapon_auras(spec: CombatantSpec, board: GridInventory, dormant: Dictionary) -> void:
	for giver in spec.items:
		var inst := board.get_item(giver.source_uid)
		if inst == null or dormant.has(giver.source_uid):
			continue
		for aura in inst.def.weapon_auras:
			for item in spec.items:
				if aura != null and aura.fits(item, giver.source_uid, board):
					for mod in aura.mods:
						mod.apply_to(item.stats, aura.times(board, giver.source_uid))


## 第 7 步：按件修饰。逐条按下标顺序 —— 随机挑选的种子里带着下标，所以两条都挑 3 把时挑的不是同一批
static func _apply_scoped(spec: CombatantSpec, board: GridInventory, inp: CompileInput) -> void:
	var keyed: Array = inp.item_mods.keys()
	keyed.sort()
	for uid in keyed:     # 信仰重构 C：按 uid 的修饰（承托），uid 升序
		var item := spec.item_of(int(uid))
		if item == null:
			continue
		for mod in inp.item_mods[uid]:
			(mod as StatModifier).apply_to(item.stats, 1)
	for i in inp.scoped.size():
		var scope := inp.scoped[i] as ScopedMod
		if scope == null or scope.is_empty():
			continue
		var hits: Array[int] = []
		for it in spec.items:
			var item := it as CompiledItem
			var inst := board.get_item(item.source_uid)
			if inst != null and scope.matches(inst.def, item.is_active()):
				hits.append(item.source_uid)
		hits.sort()     # 候选按 uid 升序：挑的结果只由 seed 与候选集决定
		var chosen := scope.choose(hits, hash("%d:scoped:%d" % [inp.seed, i])) if inp.thrown_ids.is_empty() else (inp.picked.get(i, hits) as Array[int])
		if inp.thrown_ids.is_empty():
			inp.picked[i] = chosen     # THROW-01：有东西扔出去时还是这几件
		for uid in chosen:
			_apply_scope_to(spec.item_of(uid), scope)


static func _apply_scope_to(item: CompiledItem, scope: ScopedMod) -> void:
	if item == null:
		return
	for mod in scope.mods:
		(mod as StatModifier).apply_to(item.stats, 1)
	if not is_equal_approx(scope.base_scale, 1.0):
		for key in item.stats.keys():
			var k := StringName(String(key))
			if scope.scales(k):
				var v := item.stats.ensure(k)
				v.base = roundi(float(v.base) * scope.base_scale)
	for r in scope.rules:
		_attach(item, r as AbilityRule, scope.origin)


## 108（作者定）：**附加规则的唯一入口** —— 把 [param rule] 挂到宿主 [param item] 上：深拷贝、把 [OnItemFired] 绑成只听宿主、记来源。
## 邻接的增益规则（[member AdjacencyProfile.grant_rules]）和按件修饰（[member ScopedMod.rules]，日神附魔）都从这里进。
## 挂上去之后它就是宿主的一条规则：以宿主身份跑（`item_stat` 读宿主、伤害来源是宿主 → 直接伤害，106 §八）
## PET-01：[param giver] = 邻接里给这条规则的那件（0 = 没有）；写了 [member OnItemFired.from_giver] 的就绑成只听它
static func _attach(item: CompiledItem, rule: AbilityRule, origin: StringName, giver: int = 0) -> void:
	if item == null or rule == null:
		return
	var copy := rule.duplicate(true) as AbilityRule
	# 挂到单件上的规则里的「有道具出手」绑成只听宿主 —— 否则一件附魔会被全场出手都触发
	if copy.trigger is OnItemFired:
		var trig := copy.trigger as OnItemFired
		if trig.from_giver and giver != 0 and giver != item.source_uid:
			trig.include_self = false
			trig.source_uids = [giver] as Array[int]
		else:
			trig.include_self = true
			trig.source_uids = [item.source_uid] as Array[int]
	item.rules.append(copy)
	if origin != &"":
		var note := {"rule_index": item.rules.size() - 1, "origin": origin}
		if giver != 0:
			note["from"] = giver
		item.attached.append(note)


## 包只作用于自己**整件**装着的东西。横跨两个包的物品 bag_of() 为空，两边的加成都拿不到 ——
## 跨包是用空间换加成的取舍，不是双份加成的漏洞。按 bag_of() 查归属，这条规则
## （3.2）在这里直接兑现为「每件物品的归属包唯一」。
static func _apply_bag_effects(board: GridInventory, fighters: Array[int], stats: Dictionary) -> void:
	for uid in fighters:
		var bag := bag_fx_of(board, uid)
		if bag == null:
			continue
		for mod in bag.bag_mods:
			(mod as StatModifier).apply_to(stats[uid], 1)
		if bag.bag_amount_mult != 1.0:
			_scale_resource_base(stats[uid], bag.bag_amount_mult)


## 410：[param uid] 整件所在、而且效果对口（[method ItemDef.bag_targets]）的那个包；不在包里、跨包、不对口 = null
static func bag_fx_of(board: GridInventory, uid: int) -> ItemDef:
	if board == null:
		return null
	var bag_uid := board.bag_of(uid)
	if bag_uid == GridInventory.EMPTY_UID:
		return null
	var bag := board.get_item(bag_uid)
	var item := board.get_item(uid)
	if bag == null or bag.def == null or item == null or not bag.def.bag_targets(item.def):
		return null
	return bag.def


## 410：[param uid] 给出去的数值加成（增益格、供给）的倍率 —— 所在的包的 [member ItemDef.bag_give_mult]，不在对口的包里 = 1
static func give_mult_of(board: GridInventory, uid: int) -> float:
	var bag := bag_fx_of(board, uid)
	return bag.bag_give_mult if bag != null else 1.0


## 410：按倍率放大的一份修饰（倍率 1 就是原来那条，不拷贝）
static func scaled_mod(mod: StatModifier, mult: float) -> StatModifier:
	if mod == null or mult == 1.0:
		return mod
	return StatModifier.make(mod.stat, mod.mode, mod.amount * mult)


## 410：包内数值倍率 —— 自己的资源数（max_* / regen_* 的正基础值）× [param mult]，取整到整数
static func _scale_resource_base(into: StatSet, mult: float) -> void:
	for key in into.keys():
		var k := String(key)
		if not (k.begins_with(BattleStats.MAX_PREFIX) or k.begins_with(BattleStats.REGEN_PREFIX)):
			continue
		var v := into.ensure(StringName(k))
		if v.base > 0:
			v.base = StatMath.ONE * roundi(StatMath.to_float(v.base) * mult)


## 410：包内数值倍率 —— 规则里写死的获得量（[ChangeResource] 正数、不读属性）× [param mult]，取整到整数。
## 倍率 1 原样返回；否则改的规则和效果各拷一份，定义不碰（同 [method quality_rules]）
static func amount_scaled_rules(rules: Array[AbilityRule], mult: float) -> Array[AbilityRule]:
	if mult == 1.0:
		return rules
	var out: Array[AbilityRule] = []
	for r in rules:
		var rule := r as AbilityRule
		var copy := rule.duplicate(false) as AbilityRule
		var fx: Array[CombatEffect] = []
		for e in rule.effects:
			var cr := e as ChangeResource
			if cr != null and cr.amount > 0.0 and cr.amount_stat == &"":
				cr = cr.duplicate(false) as ChangeResource
				cr.amount = float(roundi(cr.amount * mult))
				fx.append(cr)
			else:
				fx.append(e)
		copy.effects = fx
		out.append(copy)
	return out


## 443：[param rules] 里带「每场限 N 次」耗费的规则改成限 N + [param extra] 次（改副本；extra ≤ 0 原样返回）
static func extra_uses_rules(rules: Array[AbilityRule], extra: int) -> Array[AbilityRule]:
	if extra <= 0:
		return rules
	var out: Array[AbilityRule] = []
	for r in rules:
		var rule := r as AbilityRule
		var costs: Array[Cost] = []
		var changed := false
		for c in rule.costs:
			var uc := c as UsesCost
			if uc != null:
				uc = uc.duplicate(false) as UsesCost
				uc.max_uses = maxi(1, uc.max_uses) + extra
				costs.append(uc)
				changed = true
			else:
				costs.append(c)
		if changed:
			var copy := rule.duplicate(false) as AbilityRule
			copy.costs = costs
			out.append(copy)
		else:
			out.append(rule)
	return out


## [param links] 收集双向的连结关系：uid -> {对方 uid: true}。
##
## 连结是**对称**的 —— 「我给你加成」和「你给我加成」都算连着。
## 非对称会让内容作者踩坑：把配件贴在武器旁边，却只有一边听得见对方出手。
## [param without] 那件当不在（RIDGE-BOSS-02；它自己已不在 [param fighters] 里）
static func _apply_adjacency(
	board: GridInventory, fighters: Array[int], stats: Dictionary, links: Dictionary,
	attach_pending: Dictionary, fed: Dictionary, active_faith: StringName = &"?", without := 0, pushes: Dictionary = {}, early: Dictionary = {}
) -> Dictionary:
	for uid in fighters:
		var holder := board.get_item(uid)
		var profile: AdjacencyProfile = GrowthProfile.adjacency_of(holder)     # 256：军功牌的增益圈跟着阶走
		if profile == null:
			continue

		# 增益：站在这些格子上的邻居，各得一份
		if profile.has_grant():
			var give := give_mult_of(board, uid)
			var receivers := _lit_neighbors(
				board, holder, profile.grant_cells, profile.grant_filter, profile.grant_filter_all, active_faith, true
			)
			if profile.grant_limit > 0 and receivers.size() > profile.grant_limit:
				receivers = _first_by_cells(board, holder, profile.grant_cells, receivers, profile.grant_limit)
			if not profile.grant_met(board, receivers):     # TRINKET-01：两头得凑成一对才给
				receivers = [] as Array[int]
			if picks_takers(holder.def):
				receivers = takers_of(board, holder, active_faith)
			receivers.erase(without)     # 名额不让给别人：它只走开几秒
			for other in receivers:
				if not stats.has(other):
					continue  # 不参战的（比如包）跳过
				_link(links, uid, other)
				if profile.grant_push > 0.0 or profile.grant_link:
					(pushes.get_or_add(uid, []) as Array).append(other)     # WEAPON-01
				if profile.grant_early > 0.0:
					early[other] = float(early.get(other, 0.0)) + profile.grant_early
				for mod in profile.grant_mods:
					scaled_mod(mod as StatModifier, give).apply_to(stats[other], 1)     # 410：工具卷里的配件给得多
				for r in profile.grant_rules:     # 108：规则等第 6 步宿主打包好再挂（holder 按 uid 升序，挂的顺序稳定）
					if r != null:
						(attach_pending.get_or_add(other, []) as Array).append([r, holder.def.id, uid])

		# 受益：点亮几个格，本物品就得几份
		if not profile.receive_cells.is_empty():
			var providers := _lit_neighbors(
				board, holder, profile.receive_cells, profile.receive_filter, [] as Array[StringName], active_faith, true
			)
			providers.erase(without)
			if profile.has_receive():
				for other in providers:
					if stats.has(other):
						_link(links, uid, other)
				if not providers.is_empty():
					for mod in profile.receive_mods:
						(mod as StatModifier).apply_to(stats[uid], providers.size())
				for other in providers:     # 132：每个点亮的邻居给本件挂一份受益规则，来源记邻居
					var giver := board.get_item(other)
					for r in profile.receive_rules:
						if r != null and giver != null:
							(attach_pending.get_or_add(uid, []) as Array).append([r, giver.def.id, other])
	# 148 / 171 供给：装载格上的晶石把自己带的「给宿主的东西」交给宿主。一颗晶石只给一把（[method load_assignments]）；一把一颗一份；用坏了的不给
	var social := {}
	for uid in fighters:
		social[uid] = true
	var loads := load_assignments(board, social, active_faith)
	var crystals := loads.keys()
	crystals.sort()
	for other in crystals:
		var uid: int = loads[other]
		var feeder := board.get_item(other)
		var fp: AdjacencyProfile = feeder.def.adjacency
		_link(links, uid, other)
		fed[other] = true
		var cycler := is_cycler(board.get_item(uid).def)
		var feed_mult := give_mult_of(board, other)     # 410：箭囊里的箭、工具卷里的晶石给得多
		for mod in fp.feed_mods:
			if cycler and (mod as StatModifier).stat == BattleStats.DAMAGE:
				continue     # 175：轮读的法杖，晶石的伤害只在轮到它那一下加（[member CompiledItem.loaded]）
			scaled_mod(mod as StatModifier, feed_mult).apply_to(stats[uid], 1)
		for r in fp.feed_rules:
			if r != null:
				if cycler and (convert_to(r) != &"" or not applies_of(r).is_empty() or ArrowTrick.of_rule(r) != null):
					continue     # 175：换型也一样，轮到它那一下才换；补充五：施加元素也是，轮到它那一下才施加
				(attach_pending.get_or_add(uid, []) as Array).append([r, feeder.def.id, other])
	return loads


## 175：规则里有 [FireLoaded] 的宿主 —— 晶石的伤害与换型按轮次用，不常驻
static func is_cycler(def: ItemDef) -> bool:
	if def == null or def.combat == null:
		return false
	for r in def.combat.rules:
		for e in (r as AbilityRule).effects:
			if e is FireLoaded:
				return true
	return false


## 175：一条供给规则若是「受伤前把我的伤害换成某型」，返回那个类型；不是 = 空
static func convert_to(rule: AbilityRule) -> StringName:
	if rule == null:
		return &""
	for e in rule.effects:
		if e is ConvertDamageType:
			return (e as ConvertDamageType).to
	return &""


## 175 补充五：一条供给规则若是「这件造成伤害后施加某个状态」（on_damage DEALT + [ApplyStatus]），返回 `{buff: id, stacks}`；不是 = 空。
## 轮读的法杖把它记进轮读表（[member CompiledItem.loaded] 每颗的 `applies`），轮到那颗才施加
static func applies_of(rule: AbilityRule) -> Dictionary:
	if rule == null or not (rule.trigger is OnDamage) or (rule.trigger as OnDamage).direction != DamageTrigger.Direction.DEALT:
		return {}
	for e in rule.effects:
		if e is ApplyStatus and (e as ApplyStatus).buff != null:
			return {"buff": (e as ApplyStatus).buff.id, "stacks": maxi(1, (e as ApplyStatus).stacks)}
	return {}


## 175（作者定，待定 6 推荐 A）：法杖 [param holder_uid] 的轮读表 —— 归属给它的晶石按**顺时针**排：
## 以法杖占格的中心为原点，晶石压在装载格上那几格的中心为方位，从 12 点起顺时针；同角按 `placed_seq`、再按 uid。
## 每颗 `{uid, id, type, damage, applies}`（见 [member CompiledItem.loaded]；applies 空 = 这颗只打伤害、不施加）。宿主不轮读 / 没有晶石 = 空
static func cycle_order(board: GridInventory, holder_uid: int, loads: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var holder := board.get_item(holder_uid) if board != null else null
	if holder == null or not is_cycler(holder.def) or holder.def.adjacency == null:
		return out
	var center := _centroid(_abs_cells(holder))
	var slots := {}
	for c in holder.absolute_cells(holder.def.adjacency.load_cells):
		slots[c] = true
	var keyed: Array = []
	for other in loads:
		if int(loads[other]) != holder_uid:
			continue
		var feeder := board.get_item(other)
		var on: Array[Vector2i] = []
		for c in _abs_cells(feeder):
			if slots.has(c):
				on.append(c)
		var d := _centroid(on) - center
		var ang := fposmod(atan2(d.x, -d.y), TAU)
		keyed.append([roundi(ang * 1000000.0), feeder.placed_seq, int(other)])
	keyed.sort()
	for k in keyed:
		var feeder := board.get_item(int(k[2]))
		out.append(loaded_entry_of(feeder.def, feeder.uid, give_mult_of(board, feeder.uid), ArrowTrick.beside(board, holder)))
	return out


## 一颗晶石 / 一捆箭在轮读表里的那一条（按定义算；台架给弓弩装箭也用它）。410：[param mult] = 它所在的包给出去的倍率（箭囊）
## ARROW-01：[param beside] = 挨着宿主的武器，只有哨箭用
static func loaded_entry_of(def: ItemDef, uid: int, mult: float = 1.0, beside: Array[int] = []) -> Dictionary:
	var fp: AdjacencyProfile = def.adjacency
	var dmg := StatSet.new()
	for mod in fp.feed_mods:
		if (mod as StatModifier).stat in [BattleStats.DAMAGE, BattleStats.TRUE_DAMAGE]:
			scaled_mod(mod as StatModifier, mult).apply_to(dmg, 1)
	var type := &""
	var applies := {}
	var trick := {}
	for r in fp.feed_rules:
		var own := ArrowTrick.of_rule(r as AbilityRule)
		if own != null:
			trick = own.entry(beside)
		var to := convert_to(r as AbilityRule)
		if to != &"":
			type = to
		var app := applies_of(r as AbilityRule)
		if not app.is_empty():
			applies = app
	var out := {"uid": uid, "id": def.id, "type": type if type != &"" else DamageTypes.PHYSICAL, "damage": dmg.total_of(BattleStats.DAMAGE),
		"applies": applies, "true": dmg.total_of(BattleStats.TRUE_DAMAGE)}
	if not trick.is_empty():
		out["trick"] = trick
	return out


static func _abs_cells(inst: ItemInstance) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for c in inst.cells():
		out.append(inst.origin + c)
	return out


static func _centroid(cells: Array[Vector2i]) -> Vector2:
	if cells.is_empty():
		return Vector2.ZERO
	var sum := Vector2.ZERO
	for c in cells:
		sum += Vector2(c) + Vector2(0.5, 0.5)
	return sum / cells.size()


## 171（作者定）：装载归属 —— 晶石 uid → 法杖 uid。每颗（有供给、没碎、命中法杖的 load_filter，法杖命中它的 feed_filter）
## 压着几把法杖的装载格，只给 `placed_seq` 最大的那把（**后来者优先**；一样大按 uid 大的）。没压着任何一把的不在表里。
## 编译、悬浮窗（法杖的装载行、晶石的「装在」）都查它，所以永远说同一句话
## 不参战的法杖不算（MOD-232）：编译本来就不带它，界面上也不亮它
## [param only]：只算这些 uid（编译时 = 参与邻接的；空 = 棋盘上全部）
## [param active]：有效信仰（编译时由 input.faith 给；`?` = 读棋盘上记着的选择，界面用）
static func load_assignments(board: GridInventory, only: Dictionary = {}, active: StringName = &"?") -> Dictionary:
	var out := {}
	if board == null:
		return out
	var best := {}     # 晶石 uid → 目前给的那把法杖
	for item in board.items():
		var holder := item as ItemInstance
		var profile: AdjacencyProfile = holder.def.adjacency if holder.def != null else null
		if profile == null or not profile.has_load() or holder.is_benched() or (not only.is_empty() and not only.has(holder.uid)):
			continue
		for other in _lit_neighbors(board, holder, profile.load_cells, profile.load_tags(), [] as Array[StringName], active):
			if not only.is_empty() and not only.has(other):
				continue
			var feeder := board.get_item(other)
			var fp: AdjacencyProfile = feeder.def.adjacency if feeder != null and feeder.def != null else null
			if fp == null or not fp.has_feed() or feeder.is_broken() or not AdjacencyProfile.accepts(fp.feed_filter, holder.def):
				continue
			var cur: ItemInstance = best.get(other, null)
			if cur == null or holder.placed_seq > cur.placed_seq or (holder.placed_seq == cur.placed_seq and holder.uid > cur.uid):
				best[other] = holder
	for other in best:
		out[other] = (best[other] as ItemInstance).uid
	return out


## 171：压着这颗晶石的所有法杖（装载格上、互相接受），不管最后给了谁。悬浮窗写「另一把的装载槽也压着」用
static func load_claimants(board: GridInventory, crystal_uid: int) -> Array[int]:
	var out: Array[int] = []
	var feeder := board.get_item(crystal_uid) if board != null else null
	var fp: AdjacencyProfile = feeder.def.adjacency if feeder != null and feeder.def != null else null
	if fp == null or not fp.has_feed():
		return out
	for item in board.items():
		var holder := item as ItemInstance
		var profile: AdjacencyProfile = holder.def.adjacency if holder.def != null else null
		if profile == null or not profile.has_load() or holder.is_benched() or not AdjacencyProfile.accepts(fp.feed_filter, holder.def):
			continue
		if _lit_neighbors(board, holder, profile.load_cells, profile.load_tags()).has(crystal_uid):
			out.append(holder.uid)
	out.sort()
	return out


static func _link(links: Dictionary, a: int, b: int) -> void:
	if a == b:
		return
	(links.get_or_add(a, {}) as Dictionary)[b] = true
	(links.get_or_add(b, {}) as Dictionary)[a] = true


## 占住指定标记格的邻居，**去重**后按 uid 升序返回。
##
## 去重直接来自「一件物品最多只能填另一件的一个格」这条规则：一件物品压住多个标记格
## 也只算一次。正因为是去重计数而不是匹配，结果才与遍历顺序无关。
## 排序只为调试时可读，对结果无影响。
## [param bridge]（UNIQUE-01、BAG-PACK-01）：增益 / 受益格把【搭桥镜】【镜面背囊】【裂隙双袋】连上的也算进来，过滤条件照查；装载格不算
static func _lit_neighbors(
	board: GridInventory,
	holder: ItemInstance,
	marker_cells: Array[Vector2i],
	filter: Array[StringName],
	filter_all: Array[StringName] = [],
	p_active: StringName = &"?",
	bridge: bool = false
) -> Array[int]:
	var found: Array[int] = []
	if holder.def.shape == null:
		return found

	var seen := {}
	var active: StringName = p_active     # `?` = 还没查过（界面路径：读棋盘上记着的选择）
	var near: Array[int] = []
	for cell in holder.absolute_cells(marker_cells):
		near.append(board.cell_uid(cell))
	if bridge:
		near.append_array(RuleBreakers.bridged(board, holder, marker_cells))
		near.append_array(PackRules.linked(board, holder, marker_cells))
	for other in near:
		if other == GridInventory.EMPTY_UID or other == holder.uid or seen.has(other):
			continue
		var other_inst := board.get_item(other)
		# 244：标了「不参战」= 不在场，既不给邻接也不受；补充一（作者 08:15）：休眠的也视为不存在
		#（留着通用效果的自己照打，对别人等于没有）。当前信仰只在碰到信仰道具时才查
		if other_inst == null or other_inst.is_benched() or Showcase.shown(board, other_inst) or not ClearAbove.lit(board, other_inst) or Cursed.quiet(board, other_inst) or not Fuel.hot(board, other_inst) or not (AdjacencyProfile.accepts(filter, other_inst.def) or RuleBreakers.stands_in(board, other_inst, filter)) or not AdjacencyProfile.accepts_all(filter_all, other_inst.def):
			continue
		if other_inst.def.has_faith():
			if active == &"?":
				active = FaithState.board_tag(board)
			if FaithState.is_inert(other_inst.def, active):
				continue
		seen[other] = true
		found.append(other)
	found.sort()
	return found


## 增益槽站上了也不一定吃得到的道具：手套只管一把、一把只戴一副（GLOVE-01），断弦和迟到扣同名的只有一件起作用（UNIQUE-01）
static func picks_takers(def: ItemDef) -> bool:
	return Gloves.is_glove(def) or (def != null and RuleBreakers.ON_WEAPONS.has(def.id))


## [method picks_takers] 的那几件现在真的给了谁；编译和格位点亮都查它
static func takers_of(board: GridInventory, holder: ItemInstance, active: StringName = &"?") -> Array[int]:
	if Gloves.is_glove(holder.def):
		return Gloves.served(board, holder, active)
	return RuleBreakers.weapons_at(board, holder.def.id, active) if RuleBreakers.active(board, holder.def.id) == holder else ([] as Array[int])


## HOUR-ITEM-01：[member AdjacencyProfile.grant_limit] —— 从点亮的邻居里按标记格的先后挑前 [param limit] 件（同一件占几格按它最先出现的那格算）
static func _first_by_cells(board: GridInventory, holder: ItemInstance, marker_cells: Array[Vector2i], lit: Array[int], limit: int) -> Array[int]:
	var out: Array[int] = []
	for cell in holder.absolute_cells(marker_cells):
		var other := board.cell_uid(cell)
		if lit.has(other) and not out.has(other):
			out.append(other)
			if out.size() >= limit:
				break
	return out


## P04-4（Q66/67，测试配置）：规则里带 [CallItem] 的件，调用占着它原点左边一格的那件参战物（不是它自己）。
## 被调用的那件停掉自主（[member CompiledItem.stopped]）。一件只调一件；左边没有参战物就不配，出手时记「没有被调用物」
static func resolve_calls(board: GridInventory, spec: CombatantSpec) -> void:
	for raw in spec.items:
		var item := raw as CompiledItem
		if not _has_call(item.rules):
			continue
		var inst := board.get_item(item.source_uid)
		if inst == null:
			continue
		var left := board.cell_uid(inst.origin + Vector2i(-1, 0))
		var target := spec.item_of(left) if left != GridInventory.EMPTY_UID and left != item.source_uid else null
		if target == null:
			continue
		item.calls = left
		target.stopped = true


static func _has_call(rules: Array[AbilityRule]) -> bool:
	for rule in rules:
		if rule == null:
			continue
		for e in rule.effects:
			if e is CallItem:
				return true
	return false

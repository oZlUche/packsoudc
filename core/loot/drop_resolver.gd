## 打赢了掉什么（架构文档 6.1，M4-2）。纯逻辑、可复现：同一份内容 + 同一个上下文 + 同一个种子 → 同样的掉落。
##
## 两段：
## 1. **敌人自己的道具各掷一次。** 概率 = 基础（按稀有度，越稀有越低）+ 难度 × difficulty_bonus + 幸运 × luck_bonus
##    + 道具 / 套装的战利品效果（`LootContext.drop_owned_chance`）。夹进 0～1。
## 2. **珍宝。** `rolls` 次尝试（基础 1，战利品效果可加），每次按 treasure_chance（可选吃同一套修正）掷；
##    中了按 treasure_weights（+ rarity_bias）抽稀有度，再在「带珍宝标签、这个稀有度、敌人**没有**」的道具里抽一件
##    （category_bias 加权）。珍宝道具还没定义时会记下 `treasure_missing`，不掉、不报错。
##
## 结果装进尸体容器（[method corpse_of]）：就是一个 [GridInventory]，M1 的代码原样复用。
class_name DropResolver
extends RefCounted

const MATERIAL_TAG := &"material"
const COMPONENT_TAG := &"component"


## 敌人自己这件道具掉不掉的概率
static func owned_chance(rule: DropRule, ctx: LootContext, def: ItemDef) -> float:
	if rule == null or def == null:
		return 0.0
	var p := rule.base_of(def.rarity) + _common_bonus(rule, ctx)
	if ctx != null:
		p += StatMath.to_float(ctx.drop_owned_chance)
		p *= ctx.drop_mult
	return clampf(p, 0.0, 1.0)


## 一次珍宝尝试的概率
static func treasure_chance(rule: DropRule, ctx: LootContext) -> float:
	if rule == null:
		return 0.0
	var p := rule.treasure_chance
	if rule.treasure_modified:
		p += _common_bonus(rule, ctx)
	if ctx != null:
		p *= ctx.drop_mult
	return clampf(p, 0.0, 1.0)


## 难度与幸运：两个都是 LootContext 自带的数
static func _common_bonus(rule: DropRule, ctx: LootContext) -> float:
	if ctx == null:
		return 0.0
	return float(maxi(0, ctx.difficulty)) * rule.difficulty_bonus + float(ctx.luck) * rule.luck_bonus


## 敌人自己的道具（节点内容里记的），一件一条 `{"id": StringName, "carried": bool}`（126：是不是携带品）。
## 140：原来是 id 与「是不是携带品」两个靠下标对齐的数组，合成一次遍历
static func carried_entries(content: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw in content.get("items", []):
		var d := raw as Dictionary
		out.append({"id": StringName(String(d.get("id", ""))), "carried": bool(d.get("carried", false))})
	return out


## 敌人自己的道具 id 列表
static func carried_ids(content: Dictionary) -> Array[StringName]:
	var out: Array[StringName] = []
	for e in carried_entries(content):
		out.append(e["id"])
	return out


## 可以当珍宝掉的道具：带珍宝标签、是这个稀有度、敌人没有。id 升序，抽出来的才可复现
static func treasure_candidates(rule: DropRule, items: ItemDatabase, rarity: int, carried: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = []
	for id in items.ids():
		var d := items.get_def(id)
		if d == null or d.rarity != rarity or carried.has(id) or not d.tags.has(rule.treasure_tag):
			continue
		out.append(id)
	Ids.sort(out)     # 按文本排，不是 StringName 的指针序（见 [Ids]）
	return out


## 掷：返回 {"dropped": [敌人自己掉的 id], "treasure": [珍宝 id], "treasure_missing": 中了却没有可掉的珍宝的次数}
static func roll(
	content: Dictionary, rule: DropRule, ctx: LootContext, items: ItemDatabase, rng: RandomNumberGenerator, boss: bool = false, _elite: bool = false,
	regular: bool = false, trace_core: bool = false
) -> Dictionary:
	var out := {"dropped": [] as Array[StringName], "treasure": [] as Array[StringName], "treasure_missing": 0}
	if rule == null or items == null:
		return out
	var carried := carried_ids(content)
	# 087（作者定）：BOSS 保底一件金色 —— 排在最前，别的掷骰照旧
	if boss and rule.boss_rarity >= 0:
		var pick := rarity_guarantee(rule.boss_rarity, rule, items, carried, rng)
		if pick != &"":
			(out["treasure"] as Array[StringName]).append(pick)
	# 404（作者 11-28）：精英点那一件保底不再进战利品，改成打赢后原地留一个精英宝箱（[method NodeEvents._leave_elite_chest]）。
	# 参数 [param _elite] 留着不挪后面参数的位置
	# 093（日神 4 级）：必掉额外一件某稀有度的 —— 和 BOSS 保底同一条路，从这一档往低找
	if ctx != null and ctx.extra_drop_rarity >= 0:
		var extra := rarity_guarantee(ctx.extra_drop_rarity, rule, items, carried, rng)
		if extra != &"":
			(out["treasure"] as Array[StringName]).append(extra)
	var forced := 0     # 126：必掉的携带品件数，不占保底名额
	# 仅本次核心掉落保留逐份来源。未明确掷中的位置一律保护。
	var sources: Array[Dictionary] = []
	var ordinal := -1
	for e in carried_entries(content):
		ordinal += 1
		var id: StringName = e["id"]
		var def := items.get_def(id)
		if def == null or def.is_unique() or def.is_lesser() or def.is_ticket() or def.is_commission():     # 281：红武与劣化版只按 [RedSources] 的掉落率掉
			continue
		if rule.carried_always_drop and bool(e["carried"]):
			(out["dropped"] as Array[StringName]).append(id)
			forced += 1
			continue
		# 作者定：敌人身上的包必掉（bags_always_drop，序章），不占保底名额；209：开关关着就不参与第一段（装东西的包由 roll_bags 掷）
		if def.is_bag:
			if rule.bags_always_drop:
				(out["dropped"] as Array[StringName]).append(id)
			continue
		if rng.randf() < owned_chance(rule, ctx, def):
			if trace_core:
				while sources.size() < out.dropped.size():
					sources.append({})
				sources.append({"slot": ordinal, "id": id, "value": ItemValue.of(def)})
			(out["dropped"] as Array[StringName]).append(id)
	# 395 第六节：魔兽的战利品（肉、器官）另记在 `spoils`，不在它的棋盘上，掷中了就掉，不占保底名额
	for raw in content.get("spoils", []):
		if items.get_def(StringName(String(raw))) != null:
			(out["dropped"] as Array[StringName]).append(StringName(String(raw)))
			forced += 1
	# 084：节点内容 `guaranteed_drops` 一定掉（教程：遭遇的敌人必掉一个包）。**只能是它身上有的**（作者：敌人不能掉没有的东西）
	var protected := {}
	for raw in content.get("guaranteed_drops", []):
		var gid := StringName(String(raw))
		if trace_core:
			# 与赐福前 rest.erase 的逐份顺序一致。即使不追加也已抵数。
			var index: int = out.dropped.find(gid, protected.get(gid, 0))
			if index >= 0:
				protected[gid] = index + 1
				if index < sources.size():
					sources[index] = {}
		if carried.has(gid) and items.get_def(gid) != null and not items.get_def(gid).is_unique() and not items.get_def(gid).is_lesser() and not items.get_def(gid).is_ticket() and not items.get_def(gid).is_commission() and not (out["dropped"] as Array[StringName]).has(gid):
			(out["dropped"] as Array[StringName]).append(gid)
	# 084：至少掉 min_drops 件身上有的（包不算数）—— 掷完不够，从没掉的非包里随机补
	var dropped_list: Array[StringName] = out["dropped"]
	if rule.min_drops > 0 and _non_bag_count(dropped_list, items) - forced < rule.min_drops:
		var left: Array[StringName] = []
		for id in carried:
			var d := items.get_def(id)
			if d != null and not d.is_bag and not d.is_unique() and not d.is_lesser() and not d.is_ticket() and not d.is_commission() and not dropped_list.has(id):
				left.append(id)
		while _non_bag_count(dropped_list, items) - forced < rule.min_drops and not left.is_empty():
			var k := rng.randi_range(0, left.size() - 1)
			dropped_list.append(left[k])
			left.remove_at(k)
	# 360 第一批：普通敌人持有物的最低掉落占比 —— 第二轮补足（另行发放的奖励、包不算）
	if regular:
		top_up(carried, dropped_list, held_floor_of(rule, ctx), rule, items, rng)
	if trace_core:
		while sources.size() < dropped_list.size():
			sources.append({})
		out["core_sources"] = sources
	var tries := ctx.rolls if ctx != null else 1
	for i in maxi(0, tries):
		if rng.randf() >= treasure_chance(rule, ctx):
			continue
		var rarity := _pick_rarity(rule, ctx, rng)
		var cands := treasure_candidates(rule, items, rarity, carried)
		if cands.is_empty():
			# 这一档没有就看别的珍宝档位 —— 珍宝还没定义时全空，记一笔
			for r in rule.treasure_rarities():
				if r != rarity:
					cands = treasure_candidates(rule, items, r, carried)
					if not cands.is_empty():
						break
		if cands.is_empty():
			out["treasure_missing"] = int(out["treasure_missing"]) + 1
			continue
		(out["treasure"] as Array[StringName]).append(_pick_weighted(cands, ctx, items, rng))
	return out


## 360：这一场精英额外奖励的稀有度（难度优先，没写用掉落规则）；-1 = 不给。404 起是精英宝箱的档（也是宝箱里必出那一件的档）
static func elite_rarity_of(rule: DropRule, ctx: LootContext) -> int:
	if ctx != null and ctx.elite_rarity >= -1:
		return ctx.elite_rarity
	return rule.elite_rarity if rule != null else -1


## 360：普通敌人持有物的最低掉落占比（0～1；难度优先，没写用掉落规则）
static func held_floor_of(rule: DropRule, ctx: LootContext) -> float:
	if ctx != null and ctx.held_floor >= 0.0:
		return clampf(ctx.held_floor, 0.0, 1.0)
	return clampf(float(rule.held_floor_percent) / 100.0, 0.0, 1.0) if rule != null else 0.0


## 能参与随机掉落的持有物（作者难度表「来源与读法」：武器、护甲、食物、药品、饰品、材料按件数算；包、红武、劣化版、券、信物不算）
static func is_droppable(d: ItemDef) -> bool:
	return d != null and not d.is_bag and not d.is_unique() and not d.is_lesser() and not d.is_ticket() and not d.is_commission()


## 360 第一批（作者难度表 G 列的两轮算法）第二轮：持有 M 件可掉的、第一轮掉了 K 件，补抽 max(0, ceil(M × r) − K) 件。
## 只从没掉的里抽（同 id 有几件按几件算），抽中一件移出一件；权重 = 这件稀有度的基础掉率（越常见越容易补到，高稀有度不因保底变好拿）。
## 补到的直接追加进 [param dropped]。返回补了几件
static func top_up(
	carried: Array[StringName], dropped: Array[StringName], floor_share: float, rule: DropRule, items: ItemDatabase, rng: RandomNumberGenerator
) -> int:
	if floor_share <= 0.0 or items == null:
		return 0
	var left: Array[StringName] = []
	for id in carried:
		if is_droppable(items.get_def(id)):
			left.append(id)
	var m := left.size()
	if m == 0:
		return 0
	var k := 0
	for id in dropped:
		var at := left.find(id)
		if at >= 0:
			left.remove_at(at)
			k += 1
	var need := maxi(0, ceili(float(m) * floor_share - 0.000001) - k)
	var added := 0
	while added < need and not left.is_empty():
		var weights: Array[float] = []
		for id in left:
			weights.append(maxf(0.0001, rule.base_of(items.get_def(id).rarity) if rule != null else 1.0))
		var i := MapRng.pick_index(weights, rng)
		if i < 0:
			i = 0
		dropped.append(left[i])
		left.remove_at(i)
		added += 1
	return added


## 某个稀有度的保底一件（087 BOSS 保底与 093 日神的额外掉落共用）：这个稀有度里先挑珍宝，没有挑任何非包道具，
## 还没有往低一档找；全没有返回空
static func rarity_guarantee(rarity: int, rule: DropRule, items: ItemDatabase, carried: Array[StringName], rng: RandomNumberGenerator) -> StringName:
	var r := rarity
	while r >= 0:
		var cands: Array[StringName] = []
		if rule.guarantee_pool.is_empty():
			cands = treasure_candidates(rule, items, r, carried)
		if cands.is_empty():
			for id in items.ids():
				var d := items.get_def(id)
				if d != null and d.rarity == r and not d.is_bag and not d.is_bullion() and not carried.has(id) \
						and (rule.guarantee_pool.is_empty() or rule.guarantee_pool.has(id)):     # 244：金银只有商店出；切片只在 guarantee_pool 里挑
					cands.append(id)
			Ids.sort(cands)     # 按文本排，不是 StringName 的指针序（见 [Ids]）
		if not cands.is_empty():
			return cands[rng.randi_range(0, cands.size() - 1)]
		r -= 1
	return &""


## 319：额外奖励的合格道具（这个稀有度）：能随机出现（[method ItemDatabase.ids] 已拦掉红武、劣化版、券、不进随机来源、赐福版、铸牌、随身之物），
## 再去掉包、金银、归神的手写道具和不在白名单里的素材。id 升序
static func bounty_candidates(rule: DropRule, items: ItemDatabase, rarity: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if rule == null or items == null:
		return out
	for id in items.ids():
		var d := items.get_def(id)
		if d == null or d.rarity != rarity or d.is_bag or d.is_bullion() or (d.has_faith() and not d.is_blessed()):     # 归神的手写道具（原来的信物）不进
			continue
		if (d.tags.has(MATERIAL_TAG) or d.tags.has(COMPONENT_TAG)) and not rule.bounty_materials.has(id):     # 436：零件跟素材一样不进
			continue
		out.append(id)
	Ids.sort(out)
	return out


## 319：额外奖励抽一件（有放回：抽了不从池里拿走）。这类点没配返回空；配了的档位一件合格的都没有，返回空并报错（发布前就该被测试拦下）。
## [param deeper]：更深一层（LINK-01），稀有的更容易出
static func bounty_pick(rule: DropRule, items: ItemDatabase, node_type: StringName, rng: RandomNumberGenerator, deeper: float = 0.0) -> StringName:
	if rule == null or items == null or rule.bounty_rarities(node_type).is_empty():
		return &""     # 413：这类点没配（切片、序章不给）就不给，不算错
	var rarities: Array[int] = []
	var weights: Array[float] = []
	var pools: Array = []
	for r in rule.bounty_rarities(node_type):
		var cands := bounty_candidates(rule, items, r)
		var w := rule.bounty_weight(node_type, r) * (1.0 + deeper * r)
		if cands.is_empty() or w <= 0.0:
			continue
		rarities.append(r)
		weights.append(w)
		pools.append(cands)
	if rarities.is_empty():
		push_error("DropResolver: 额外奖励池是空的（掉落规则 %s，点 %s）" % [rule.id, node_type])
		return &""
	var i := MapRng.pick_index(weights, rng)
	var pick: Array[StringName] = pools[i if i >= 0 else 0]
	return pick[rng.randi_range(0, pick.size() - 1)]


## 珍宝的稀有度：表里的权重 + 战利品效果的 rarity_bias（同单位：权重）
static func _pick_rarity(rule: DropRule, ctx: LootContext, rng: RandomNumberGenerator) -> int:
	var rarities := rule.treasure_rarities()
	if rarities.is_empty():
		return -1
	var weights: Array[float] = []
	for r in rarities:
		var w := rule.treasure_weight(r)
		if ctx != null:
			w += float(ctx.rarity_bias.get(r, 0))
		weights.append(maxf(0.0, w))
	var i := MapRng.pick_index(weights, rng)
	return rarities[i if i >= 0 else rarities.size() - 1]


## 候选里抽一件：每件权重 1 + 它标签上的 category_bias 之和（百分比换成比例）
static func _pick_weighted(cands: Array[StringName], ctx: LootContext, items: ItemDatabase, rng: RandomNumberGenerator) -> StringName:
	var weights: Array[float] = []
	for id in cands:
		var w := 1.0
		if ctx != null:
			for tag in items.get_def(id).tags:
				w += float(ctx.category_bias.get(tag, 0)) / 100.0
		weights.append(maxf(0.0, w) * items.favor_of(id))
	var i := MapRng.pick_index(weights, rng)
	return cands[i if i >= 0 else rng.randi_range(0, cands.size() - 1)]


## 预估要掷几次（[method expected_count]）
const EXPECT_SAMPLES := 64
## 预估用的固定种子：同一个点每次预览给同一个数
const EXPECT_SEED := 20261007

## 期望掉几件（地图屏敌人预览用）。140：就用 [method roll] 掷 [constant EXPECT_SAMPLES] 次取均值（固定种子）——
## 保底、BOSS 保底、额外掉落、携带品这些规则改了，预估自己跟上，不再另写一份近似公式
static func expected_count(content: Dictionary, rule: DropRule, ctx: LootContext, items: ItemDatabase, boss: bool = false, elite: bool = false, regular: bool = false) -> float:
	if rule == null or items == null:
		return 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = EXPECT_SEED
	var total := 0
	for i in EXPECT_SAMPLES:
		var r := roll(content, rule, ctx, items, rng, boss, elite, regular)
		total += (r["dropped"] as Array).size() + (r["treasure"] as Array).size()
	return float(total) / float(EXPECT_SAMPLES)


## 尸体容器：掉下来的东西摆进一块棋盘（大小照敌人的棋盘；珍宝塞不下就加高，见 [LootPacker]）。
## 就是一个 GridInventory —— 搜刮界面直接拿它当容器
## 掉了几件不是包的（保底只数这些）
static func _non_bag_count(ids: Array[StringName], items: ItemDatabase) -> int:
	var n := 0
	for id in ids:
		var d := items.get_def(id)
		if d != null and not d.is_bag:
			n += 1
	return n


static func corpse_of(content: Dictionary, rolled: Dictionary, items: ItemDatabase) -> GridInventory:
	var size_raw: Array = content.get("board", [4, 3])
	var size := Vector2i(int(size_raw[0]), int(size_raw[1]))
	var dropped: Array[StringName] = []
	dropped.append_array(rolled.get("dropped", [] as Array[StringName]))
	var treasure: Array[StringName] = []
	treasure.append_array(rolled.get("treasure", [] as Array[StringName]))
	var bags: Array[StringName] = []
	bags.append_array(rolled.get("bags", [] as Array[StringName]))     # 209：第二段掷出来装东西的包
	# 087（作者定）：敌人的包掉了就照它的棋盘摆 —— 包按原位当背景（不用探明），掉的东西回到原位（摆在包上），
	# 珍宝与原位被占的自动找位。209：第二段的包是敌人自己背着的那种就占它的原位，不是就找位。
	# 没有包掉下来（或有东西摆不下）走老路：自由容器（包也当一件东西摆）
	var packed := _corpse_on_bags(content, dropped, treasure, bags, size, items)
	if packed == null:
		var ids: Array[StringName] = dropped.duplicate()
		ids.append_array(bags)
		ids.append_array(treasure)
		packed = LootPacker.board_of(ids, size, items)
	_restore_charges(packed, content)
	return packed


## 246 补充二：掉下来的魔晶石就是敌人身上那颗 —— 内容条目记的剩余次数按同 id 先后对上（两条路摆的实例都是新建的）
static func _restore_charges(board: GridInventory, content: Dictionary) -> void:
	var left := {}
	for raw in content.get("items", []):
		var e := raw as Dictionary
		if e.has(CrystalRoll.CHARGES) or e.has(ItemInstance.QUALITY_KEY):     # 360 第二批：武器的品质同样跟着这一把
			var id := String(e.get("id", ""))
			(left.get_or_add(id, []) as Array).append(e)
	if left.is_empty() or board == null:
		return
	for raw in board.items():
		var inst := raw as ItemInstance
		var queue: Array = left.get(String(inst.def.id), [])
		if not queue.is_empty():
			var e: Dictionary = queue.pop_front()
			CrystalRoll.restore(inst, e)
			inst.set_quality(int(e.get(ItemInstance.QUALITY_KEY, 0)))


## 209：第二段 —— 掉下来的东西（[param rolled] 的 dropped + treasure）要几个包装：要装的格数 = 东西的格数 / [member BagPool.fill_target]，
## 第一段已经掉了的包（`guaranteed_drops`）先算进容量；第一个包必抽，之后每个按 [member BagPool.extra_bag_chance] 决定还抽不抽，
## 容量够了或到 [member BagPool.max_bags] 停。候选稀有度 ≤ [param rarity_cap]（-1 不限，BOSS），敌人身上背着的包权重 × [member BagPool.own_bag_weight_mult]。
## 一件东西都没掉就不掉包。返回包 id（可重复）
static func roll_bags(
	rolled: Dictionary, content: Dictionary, pool: BagPool, rarity_cap: int, items: ItemDatabase, rng: RandomNumberGenerator
) -> Array[StringName]:
	var out: Array[StringName] = []
	if pool == null or items == null:
		return out
	var need_cells := 0
	var room := 0
	for key in ["dropped", "treasure"]:
		for id in rolled.get(key, []):
			var d := items.get_def(StringName(String(id)))
			if d == null:
				continue
			if d.is_bag:
				room += d.cell_count()
			else:
				need_cells += d.cell_count()
	if need_cells <= 0:
		return out
	var need := ceili(float(need_cells) / maxf(0.01, pool.fill_target))
	if room >= need:
		return out
	var cands := pool.candidates(items, rarity_cap)
	if cands.is_empty():
		return out
	var own: Array = []
	for e in carried_entries(content):
		var d := items.get_def(e["id"])
		if d != null and d.is_bag:
			own.append(e["id"])
	while true:
		var id := BagPool.pick(cands, rng, own, pool.own_bag_weight_mult)
		for _n in PackRules.copies(items.get_def(id)):     # BAG-PACK-01：裂隙双袋一次两只
			out.append(id)
			room += items.get_def(id).cell_count()
		if room >= need or out.size() >= pool.max_bags or rng.randf() >= pool.extra_bag_chance:
			break
	return out


## 209：一具尸体的第二段 —— 没有包池、或敌人 `bagless`（212 魔兽 / 210 机关）不掉包；稀有度上限按敌人档位（BOSS 不限）
static func bags_for(
	rolled: Dictionary, content: Dictionary, enemies: EnemyDatabase, enemy_pool: EnemyPool, bag_pool: BagPool,
	items: ItemDatabase, rng: RandomNumberGenerator, boss: bool = false
) -> Array[StringName]:
	var edef := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	if bag_pool == null or (edef != null and edef.bagless):
		return [] as Array[StringName]
	var tier := enemy_pool.tier_of(int(content.get("strength", 0))) if enemy_pool != null else null
	var cap := -1 if boss or tier == null else tier.rarity_cap
	return roll_bags(rolled, content, bag_pool, cap, items, rng)


## 按敌人的棋盘摆：包在原位（第二段的包是它身上那种就占原位，不是就找位）、掉的东西在原位、别的找位。
## 全摆下了返回容器；没有包、或有东西摆不下返回 null
static func _corpse_on_bags(
	content: Dictionary, dropped: Array[StringName], treasure: Array[StringName], extra_bags: Array[StringName],
	size: Vector2i, items: ItemDatabase
) -> GridInventory:
	if items == null:
		return null
	var entries: Array = content.get("items", [])
	var remaining: Array[StringName] = dropped.duplicate()
	var bags: Array[StringName] = []
	for id in remaining:
		var d := items.get_def(id)
		if d != null and d.is_bag:
			bags.append(id)
	bags.append_array(extra_bags)
	if bags.is_empty():
		return null
	for id in bags:
		remaining.erase(id)
	var board := GridInventory.new(size, 0, true)
	# 包先按原位（同名的包一个原位只给一个）
	for e in entries:
		var id := StringName(String((e as Dictionary).get("id", "")))
		var def := items.get_def(id)
		if def == null or not def.is_bag or not bags.has(id):
			continue
		var at_raw: Array = (e as Dictionary).get("at", [0, 0])
		var rot := int((e as Dictionary).get("rot", 0))
		if board.place(ItemInstance.create(def, rot), Vector2i(int(at_raw[0]), int(at_raw[1])), rot):
			bags.erase(id)
	for id in bags:
		if not board.try_add(ItemInstance.create(items.get_def(id), 0), true):
			return null     # 包摆不下：走自由容器
	# 掉的道具回原位（在包上）
	var loose: Array[StringName] = []
	for e in entries:
		var id := StringName(String((e as Dictionary).get("id", "")))
		var def := items.get_def(id)
		if def == null or def.is_bag or not remaining.has(id):
			continue
		var at_raw: Array = (e as Dictionary).get("at", [0, 0])
		var rot := int((e as Dictionary).get("rot", 0))
		var inst := ItemInstance.create(def, rot)
		remaining.erase(id)
		if not board.place(inst, Vector2i(int(at_raw[0]), int(at_raw[1])), rot):
			loose.append(id)
	loose.append_array(remaining)     # 身上没记位置的（保底补的、数据里没有的）
	loose.append_array(treasure)
	for id in loose:
		var def := items.get_def(id)
		if def == null:
			continue
		if not board.try_add(ItemInstance.create(def, 0), true):
			return null     # 摆不下：走自由容器的老路（会加高）
	# 12-10：摆完再开「空格也能放」—— 掉的东西照旧都摆在包上；之后玩家把包上的东西挪到空格，包就能单独拿走
	board.loose_cells = true
	return board

## JSON → 引擎资源（架构文档 10.2）。
##
## [b]本类不认识任何一种具体效果。[/b] 它只做三件事：
##
## 1. 问 Godot 目标类有哪些属性、各是什么类型（[ContentSchema]）；
## 2. 碰到抽象基类就按 JSON 里的 `type` 去 [ContentRegistries] 查；
## 3. 严格校验，有错就一个资产都不产出。
##
## 因此新增一种时机／频率／消耗／效果，这个文件一行都不用改。
##
## 只有三处例外，都是「JSON 里的写法和资源结构本来就不同构」，各自注明了理由：
## 形状（0/1 数字串）、增益引用（按 id）、以及 combat.rules 的糖。
class_name ContentImporter
extends RefCounted


## 导入过程中的共享上下文：先导入的东西，后面的可以按 id 引用。
class Context:
	extends RefCounted
	var chapters: Dictionary = {}
	## id -> BuffDef
	var buffs: Dictionary = {}
	## id -> ItemDef。敌人的招牌道具与流派标签对着它查
	var items: Dictionary = {}
	## id -> EnemyDef。池的条目对着它查
	var enemies: Dictionary = {}
	## id -> EnemyPool。章节对着它查
	var pools: Dictionary = {}
	## id -> DropRule。章节对着它查
	var drop_rules: Dictionary = {}
	## 126：id -> CarryRule。章节对着它查
	var carry_rules: Dictionary = {}
	## 209：id -> BagPool。章节对着它查
	var bag_pools: Dictionary = {}
	## 事件方案 2026-11-11 §8.4：id -> RewardPool。事件的「从池里给」对着它查
	var reward_pools: Dictionary = {}
	## 129：id -> EncumbranceRules。章节对着它查
	var encumbrance_rules: Dictionary = {}
	## id -> NodeRules。章节对着它查
	var node_rules: Dictionary = {}
	## id -> EconomyRules。章节对着它查
	var economy_rules: Dictionary = {}
	## id -> LoadoutDef
	var loadouts: Dictionary = {}
	## 096：id -> TagDef。道具的标签对着它提醒（没登记只是警告）
	var tags: Dictionary = {}

	## 按 id 登记；没有 id 的（导入已报错）不进表。下面那排 register_* 只是带类型的入口
	func _put(table: Dictionary, def) -> void:
		if def != null and def.id != &"":
			table[def.id] = def

	func register_tag(def: TagDef) -> void:
		_put(tags, def)

	func register_buff(def: BuffDef) -> void:
		_put(buffs, def)

	## 146：id -> RulePartDef。规则里的 `"@id"` 对着它查
	var rule_parts: Dictionary = {}

	func register_rule_part(def: RulePartDef) -> void:
		_put(rule_parts, def)

	## 146：批量导入（import_content / normalize_content）设 true —— 只认这一趟登记过的 buff 与构件。
	## 默认 false：单件导入（编辑器、测试读一份真实道具）登记表里没有的，到盘上的库（[ContentLibrary]）里找
	var strict: bool = false

	func find_buff(id: StringName) -> BuffDef:
		var def: BuffDef = buffs.get(id, null)
		if def == null and not strict:
			def = ContentLibrary.buffs().get(id, null)
		return def

	func find_rule_part(id: StringName) -> RulePartDef:
		var def: RulePartDef = rule_parts.get(id, null)
		if def == null and not strict:
			def = ContentLibrary.part(id)
		return def

	## 146：正在填 buff / 构件的第几层（>0 时规则里不许再引用构件：buff 的规则请内联；构件不套构件）
	var buff_depth: int = 0
	var part_depth: int = 0

	func register_item(def: ItemDef) -> void:
		_put(items, def)

	func register_enemy(def: EnemyDef) -> void:
		_put(enemies, def)

	func register_pool(pool: EnemyPool) -> void:
		_put(pools, pool)

	func register_encumbrance_rules(rules: EncumbranceRules) -> void:
		_put(encumbrance_rules, rules)

	func register_carry_rule(rule: CarryRule) -> void:
		_put(carry_rules, rule)

	func register_bag_pool(pool: BagPool) -> void:
		_put(bag_pools, pool)

	func register_reward_pool(pool: RewardPool) -> void:
		_put(reward_pools, pool)

	func register_drop_rule(rule: DropRule) -> void:
		_put(drop_rules, rule)

	func register_node_rules(rules: NodeRules) -> void:
		_put(node_rules, rules)

	func register_economy_rules(rules: EconomyRules) -> void:
		_put(economy_rules, rules)

	func register_loadout(def: LoadoutDef) -> void:
		_put(loadouts, def)

	## id -> CharacterDef
	var characters: Dictionary = {}

	func register_character(def: CharacterDef) -> void:
		_put(characters, def)

	## id -> DifficultyDef
	var difficulties: Dictionary = {}

	func register_difficulty(def: DifficultyDef) -> void:
		_put(difficulties, def)

	## id -> HunterDef
	var hunters: Dictionary = {}

	func register_hunter(def: HunterDef) -> void:
		_put(hunters, def)

	## id -> MetaRules
	var meta_rules: Dictionary = {}

	func register_meta_rules(rules: MetaRules) -> void:
		_put(meta_rules, rules)

	## id -> FaithDef（8-4）。道具的信仰对象标签对着它查
	var faiths: Dictionary = {}

	func register_faith(def: FaithDef) -> void:
		_put(faiths, def)

	## id -> RunBuffDef
	var run_buffs: Dictionary = {}

	func register_run_buff(def: RunBuffDef) -> void:
		_put(run_buffs, def)

	## id -> EventDef。节点规则对着它查
	var events: Dictionary = {}

	func register_event(def: EventDef) -> void:
		_put(events, def)

	## id -> HelpPageDef（114）。「相关」对着它查
	var help_pages: Dictionary = {}
	## id -> ChestSkinDef（154）。章节的 chest_skin 对着它查
	var chest_skins: Dictionary = {}
	## 160 补一：id -> BeltSkillDef。章节、经济规则、事件、科技对着它查
	var belt_skills: Dictionary = {}

	func register_belt_skill(def: BeltSkillDef) -> void:
		_put(belt_skills, def)

	func register_chest_skin(def: ChestSkinDef) -> void:
		_put(chest_skins, def)

	func register_help_page(def: HelpPageDef) -> void:
		_put(help_pages, def)

	## id -> TechDef（118）。树（前置、成环、撞位）全部导完才查得全
	var techs: Dictionary = {}
	## id -> SmithRecipeDef（252：配方要的科技等科技导完才查）
	var smith_recipes: Dictionary = {}

	## 336：id -> FactionDef / CommissionDef（委托对着阵营查）
	var factions: Dictionary = {}
	var commissions: Dictionary = {}

	func register_faction(def: FactionDef) -> void:
		_put(factions, def)

	func register_commission(def: CommissionDef) -> void:
		_put(commissions, def)

	func register_smith_recipe(def: SmithRecipeDef) -> void:
		_put(smith_recipes, def)

	func register_tech(def: TechDef) -> void:
		_put(techs, def)

	## id -> AchievementDef（091）
	var achievements: Dictionary = {}

	func register_achievement(def: AchievementDef) -> void:
		_put(achievements, def)

	## 道具里带某个标签的有几件。批量导入时才有意义 —— 单独导一个敌人时上下文是空的，
	## 这类「对着别的东西查」的校验就跳过（见 _validate_enemy）
	func items_tagged(tag: StringName) -> int:
		var n := 0
		for id in items:
			if (items[id] as ItemDef).tags.has(tag):
				n += 1
		return n


## 25 种内容都先查这一条。返回有没有 id，好让调用方把「id 格式」的检查接在后面
static func _require_id(id: StringName, what: String, report: ImportReport) -> bool:
	if id == &"":
		report.error("id", what + "必须有 id")
		return false
	return true


#region 顶层入口
## 种类 → 导入函数。`tools/import_content.gd` 与 `tools/normalize_content.gd` 共用这一张表 ——
## 加一种内容就在这儿接一臂（种类名与 [member ContentPaths.KINDS] 一致）
static func _importers() -> Dictionary:
	return {
		"tags": import_tag, "damage_types": import_damage_type, "buffs": import_buff, "rule_parts": import_rule_part,
		"reactions": import_reaction, "forge": import_forge_table, "sets": import_set, "enemies": import_enemy,
		"enemy_pools": import_enemy_pool, "drop_rules": import_drop_rule, "carry_rules": import_carry_rule, "bag_pools": import_bag_pool, "reward_pools": import_reward_pool,
		"encumbrance_rules": import_encumbrance_rules, "node_rules": import_node_rules, "economy_rules": import_economy_rules,
		"loadouts": import_loadout, "characters": import_character, "difficulties": import_difficulty, "pact_options": import_pact_option, "hunters": import_hunter,
		"meta_rules": import_meta_rules, "run_buffs": import_run_buff, "faiths": import_faith, "recipes": import_recipe,
		"smith_recipes": import_smith_recipe, "base_rules": import_market_rules, "events": import_event, "chapters": import_chapter,
		"achievements": import_achievement, "techs": import_tech, "help_pages": import_help_page, "chest_skins": import_chest_skin,
		"market_stalls": import_market_stall, "npcs": import_npc, "barks": import_bark, "belt_skills": import_belt_skill, "items": import_item,     # 270、282
		"factions": import_faction, "commissions": import_commission,     # 336
	}


## 按种类分派到各导入函数。不认识的种类报错并返回 null
static func import_of(kind: String, data: Dictionary, ctx: Context, report: ImportReport) -> Resource:
	if kind == "base_rules" and String(data.get("id", "")) == String(ScoreRules.ID):
		return import_score_rules(data, ctx, report)     # 269
	if kind == "base_rules" and String(data.get("id", "")) == String(AlchemyRules.ID):
		return import_alchemy_rules(data, ctx, report)     # 354
	if kind == "base_rules" and String(data.get("id", "")) == String(CanteenRules.ID):
		return import_canteen_rules(data, ctx, report)     # 355
	if kind == "base_rules" and String(data.get("id", "")) == String(LevelRules.ID):
		return import_level_rules(data, ctx, report)     # 372
	if kind == "base_rules" and String(data.get("id", "")) == String(PactRules.ID):
		return import_pact_rules(data, ctx, report)     # 466
	var importer: Callable = _importers().get(kind, Callable())
	if not importer.is_valid():
		report.error("", "不认识的内容种类 '%s'（登记在 ContentPaths.KINDS，并在 ContentImporter.import_of 接一臂）" % kind)
		return null
	return importer.call(data, ctx, report)


static func import_buff(data: Dictionary, ctx: Context, report: ImportReport) -> BuffDef:
	var def := BuffDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "增益", report)
	validate_buff_duration(def, "", report)
	_validate_buff_decay(def, report)
	warn_axis_candidate(def, "", report)
	if def.has_blurb and def.blurb.strip_edges() == "":
		report.warn("blurb", "「%s」勾了有专属解说但解说是空的（句子里只会写名字）" % def.id)     # 171
	ctx.register_buff(def)
	return def


## 175：一种元素反应。两种不同的、认得的元素，id 就是这两种按元素顺序拼起来（`fire_poison`）；吃印写 both / none / 两种之一；
## 175 补充二：反应效果里随 N 变的数字（内联写法 `{"per_stack": X}` / `{"stacks": "n"}` / `{"seconds": "n", "max": 10}`；补充四加 `{"stacks": "n/2"}`）
## 抽进 [param out]（[member ReactionDef.scaling] 的行），效果里换成占位数；返回改过的一份（不动传进来的）
static func _pull_reaction_scaling(data: Dictionary, out: Array, report: ImportReport) -> Dictionary:
	var effects: Variant = data.get("effects", [])
	if not (effects is Array):
		return data
	var copy := data.duplicate(true)
	for i in (copy["effects"] as Array).size():
		var e: Variant = copy["effects"][i]
		if not (e is Dictionary):
			continue
		for key in (e as Dictionary).keys():
			var v: Variant = e[key]
			if not (v is Dictionary) or key == "buff":
				continue
			var spec := v as Dictionary
			var row := {"effect": i, "field": ReactionDef.BUFF_DURATION if key == "duration_sec" else String(key)}
			var path := "effects[%d].%s" % [i, key]
			if spec.has("per_stack"):
				if not (spec["per_stack"] is float or spec["per_stack"] is int):
					report.error(path, "per_stack 得是数（N × 它）")
					continue
				row["kind"] = ReactionDef.KIND_PER_STACK
				row["x"] = float(spec["per_stack"])
			elif String(spec.get("stacks", "")) == "n":
				row["kind"] = ReactionDef.KIND_N
			elif String(spec.get("stacks", "")) == "n/2":
				row["kind"] = ReactionDef.KIND_HALF     # 175 补充四：爆燃重叠 N / 2 层灼伤（向下取整，0 不叠）
			elif String(spec.get("seconds", "")) == "n":
				row["kind"] = ReactionDef.KIND_SECONDS
				if not spec.has("max"):
					report.error(path, "按 N 秒的得写 max（封顶几秒）")
			else:
				continue     # 不是随 N 变的写法，交给 _fill 照常处理（报它自己的错）
			if spec.has("max"):
				if spec["max"] is float or spec["max"] is int:
					row["max"] = float(spec["max"])
				else:     # qa-418：别的写法 float() 成 0 = 不封顶，静默解除上限。报在 max 上、不记这一行；下面照样换成占位数，免得 _fill 再报一条
					report.error(path + ".max", "max 得是数（封顶多少；≤ 0 不封顶，不想封顶也可以不写）")
			if row.has("max") or not spec.has("max"):
				out.append(row)
			if key == "duration_sec":
				(e as Dictionary).erase(key)
			elif row["kind"] in [ReactionDef.KIND_N, ReactionDef.KIND_HALF]:
				e[key] = 1
			else:
				e[key] = 1.0
	return copy


## 随 N 变的数字只能落在效果真有的数字字段上；按 N 秒的时长只能给不可叠、会过期的状态（可叠层的永续，085）
static func _check_reaction_scaling(def: ReactionDef, report: ImportReport) -> void:
	for raw in def.scaling:
		var row := raw as Dictionary
		var i := int(row["effect"])
		var field := String(row["field"])
		var e: CombatEffect = def.effects[i] if i < def.effects.size() else null
		var path := "effects[%d].%s" % [i, "duration_sec" if field == ReactionDef.BUFF_DURATION else field]
		if e == null:
			report.error(path, "没有这个效果")
		elif field == ReactionDef.BUFF_DURATION:
			var a := e as ApplyStatus
			if a == null or a.buff == null:
				report.error(path, "时长只能写在 apply_status 上")
			elif a.buff.is_stackable():
				report.error(path, "「%s」可叠层、永续，没有时长可调（085）" % a.buff.id)
		elif not (field in e) or not (e.get(field) is float or e.get(field) is int):
			report.error(path, "这个效果没有叫 %s 的数字" % field)


## 效果是普通的规则内容（施加的 buff 按 id 查），不许空
static func import_reaction(data: Dictionary, ctx: Context, report: ImportReport) -> ReactionDef:
	var def := ReactionDef.new()
	var scaling: Array = []
	data = _pull_reaction_scaling(data, scaling, report)
	_fill(def, data, "", ctx, report)
	def.scaling = scaling
	_check_reaction_scaling(def, report)
	_require_id(def.id, "反应", report)
	if def.display_name.strip_edges() == "":
		report.error("display_name", "反应得有名字")
	if def.elements.size() != 2:
		report.error("elements", "反应得恰好两种元素")
	else:
		for i in 2:
			if not ReactionResolver.is_element(def.elements[i]):
				report.error("elements[%d]" % i, "不认识的元素 '%s'（%s）" % [def.elements[i], ", ".join(ReactionResolver.ELEMENTS)])
		var key := ReactionResolver.pair_key(def.elements[0], def.elements[1])
		if key == "":
			report.error("elements", "两种元素得不同")
		elif def.id != &"" and String(def.id) != key:
			report.error("id", "反应的 id 应为 '%s'（两种元素按 %s 的顺序拼）" % [key, "、".join(ReactionResolver.ELEMENTS)])
	if def.effects.is_empty():
		report.error("effects", "反应得有效果")
	return def


## 146：规则构件库里的一份。四类里正好填一个
## 175 第三批：铸炉的一张映射表（时机 / 效果 / 数值）。每列都要有 default 行；时机行要有扳机、稀有度行要有节奏；
## 效果行要有效果、数值写到的那一项效果上得有；拼出来的附魔规则不许有消耗（规则上本来就没有这一格）。
## 195：稀有度 0–5；效果的材质行攻式、守式两套基础句都要写（数值那一项各自校验，空 = 不写数）；用途行的 stance 只认 attack / guard
static func import_forge_table(data: Dictionary, ctx: Context, report: ImportReport) -> ForgeTable:
	var def := ForgeTable.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "铸炉映射表", report)
	if def.id != &"" and not ForgeTable.SLOTS.has(def.id):
		report.error("id", "铸炉映射表只有 timing / effect / value 三张（现在是 %s）" % def.id)
		return def
	for col in ["material", "purpose", "rarity"]:
		var rows: Array[ForgeEntry] = def.get(col)
		if ForgeTable.find(rows, ForgeTable.DEFAULT) == null:
			report.error(col, "要有一行 default（查不到时落到它）")
		for i in rows.size():
			var e := rows[i]
			var at := "%s[%d]" % [col, i]
			if e == null or e.key == &"":
				report.error(at, "每一行要写 key")
				continue
			if col == "rarity" and e.key != ForgeTable.DEFAULT and not (String(e.key).is_valid_int() and int(String(e.key)) >= 0 and int(String(e.key)) <= 5):
				report.error(at + ".key", "稀有度行的 key 写 0–5 或 default")
			match def.id:
				&"timing":
					if col == "material" and e.trigger == null:
						report.error(at + ".trigger", "时机的材质行要写扳机")
					if col == "rarity" and e.cadence == null:
						report.error(at + ".cadence", "时机的稀有度行要写节奏")
				&"effect":
					if col == "material":
						if e.effect == null:
							report.error(at + ".effect", "效果的材质行要写效果（攻式基础句）")
						elif e.amount_field != &"" and not (String(e.amount_field) in e.effect):
							report.error(at + ".amount_field", "效果上没有「%s」这一项" % e.amount_field)
						if e.guard_effect == null:
							report.error(at + ".guard_effect", "效果的材质行要写守式基础句")
						elif e.guard_amount_field != &"" and not (String(e.guard_amount_field) in e.guard_effect):
							report.error(at + ".guard_amount_field", "守式效果上没有「%s」这一项" % e.guard_amount_field)
					if col == "purpose" and (e.target < -1 or e.target > 2):
						report.error(at + ".target", "给谁写 0（对手）/ 1（自己）/ 2（双方）/ -1（不改）")
					if col == "purpose" and not [&"", &"attack", &"guard"].has(e.stance):
						report.error(at + ".stance", "攻守只写 attack / guard（现在是 %s）" % e.stance)
	return def


static func import_rule_part(data: Dictionary, ctx: Context, report: ImportReport) -> RulePartDef:
	var def := RulePartDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "规则构件", report)
	if def.filled() != 1:
		report.error("", "一份构件只填扳机 / 节奏 / 消耗 / 效果中的一个（现在填了 %d 个）" % def.filled())
	ctx.register_rule_part(def)
	return def


## 146：规则里的 `"@id"` —— 到库里找那份构件，复制一份打上 `part_ref`。类不对（把扳机填进效果）、
## 在 buff 的规则里、在构件里面都报错
static func _resolve_part(class_id: StringName, id: String, path: String, ctx: Context, report: ImportReport) -> Object:
	if ctx.buff_depth > 0:
		report.error(path, "buff 的规则请内联，不能引用规则构件（@%s）" % id)
		return null
	if ctx.part_depth > 0:
		report.error(path, "构件里不能再引用构件（@%s）" % id)
		return null
	var def := ctx.find_rule_part(StringName(id))
	if def == null:
		report.error(path, "找不到规则构件 '@%s'（data/authoring/rule_parts）" % id)
		return null
	if def.root() != class_id:
		report.error(path, "规则构件 '@%s' 是 %s，这里要的是 %s" % [id, def.root(), class_id])
		return null
	return ContentLibrary.instance_of(def)


## 作者定的规矩（085）：可叠层的 buff 永续，不许填时长；不可叠层的才可以过期
static func validate_buff_duration(def: BuffDef, path: String, report: ImportReport) -> void:
	if def != null and def.is_stackable() and def.duration_sec > 0.0:
		report.error(path + "duration_sec", "「%s」可叠层，可叠层的 buff 永续，不填时长（要会过期就写 stackable: false）" % def.id)


## 175 补充四：按层计时与减半只给可叠层的；减半时机只认那几种；按类型的易伤键得是认得的伤害类型
static func _validate_buff_decay(def: BuffDef, report: ImportReport) -> void:
	if not def.is_stackable() and (def.seconds_per_stack > 0 or def.decay_halve_on != &""):
		report.error("seconds_per_stack", "「%s」不可叠层，没有层数可计时 / 减半" % def.id)
	if def.seconds_per_stack < 0:
		report.error("seconds_per_stack", "每层几秒不能是负数")
	if not BuffDef.HALVE_ON.has(def.decay_halve_on):
		report.error("decay_halve_on", "减半的时机只认 tick / weapon_fired / stamina_paid（现在是 %s）" % def.decay_halve_on)
	for k in def.damage_taken_by_type.keys():
		if not DamageTypes.has(StringName(String(k))):
			report.error("damage_taken_by_type", "不认识的伤害类型 '%s'" % k)
	# 255：回复打折 —— 键是资源（stamina / hp / mana …），值 0..100；门槛 0..100
	for k in def.regen_cut.keys():
		var v: Variant = def.regen_cut[k]
		if not (v is int or v is float) or float(v) < 0.0 or float(v) > 100.0:
			report.error("regen_cut", "'%s' 的值得是 0..100 的百分数" % k)
	if def.regen_cut_below < 0 or def.regen_cut_below > 100:
		report.error("regen_cut_below", "门槛得是 0..100 的百分数")
	if (def.heal_cut_tags.size() > 0) and def.heal_cut <= 0:
		report.error("heal_cut_tags", "写了只截哪类治疗，却没写截走几成（heal_cut）")


## 道具里内联的 buff（apply_status.buff）也按同一条规矩查
static func _validate_item_buffs(def: ItemDef, report: ImportReport) -> void:
	if def.combat == null:
		return
	for i in def.combat.rules.size():
		var rule := def.combat.rules[i] as AbilityRule
		if rule == null:
			continue
		for j in rule.effects.size():
			var e := rule.effects[j] as ApplyStatus
			if e != null and e.buff != null:
				validate_buff_duration(e.buff, "combat.rules[%d].effects[%d].buff." % [i, j], report)
				warn_axis_candidate(e.buff, "combat.rules[%d].effects[%d].buff." % [i, j], report)


## 107（作者定）：**毒与流血没有「直接伤害」形态** —— 它们天生就是 buff（每层每秒掉血、无视护甲与格挡），
## 武器顶多给对手加【中毒】/【流血】。所以道具自己的出手规则（以及信力规则）里不许出现 `poison` / `bleed` 的 deal_damage；
## buff 内部的那条照旧（内容里毒刀、毒瓶、弯刀、剁刀都是这样写的）
const BUFF_ONLY_DAMAGE: Array[StringName] = [&"poison", &"bleed"]


## 道具里所有装规则的地方：[路径, 规则数组]。下面四条校验遍历的是同一组 —— 加一种规则容器只改这里
static func _rule_groups(def: ItemDef) -> Array:
	var groups: Array = []
	if def.combat != null:
		groups.append(["combat.rules", def.combat.rules])
	if def.wild != null:
		groups.append(["wild.rules", def.wild.rules])     # 212：魔兽持有的那一面
	for k in def.faith_bonuses.size():
		var fb := def.faith_bonuses[k] as FaithBonus
		if fb != null:
			groups.append(["faith_bonuses[%d].rules" % k, fb.rules])
	for k in def.placement_bonuses.size():     # GEAR-01
		if def.placement_bonuses[k] != null:
			groups.append(["placement_bonuses[%d].rules" % k, def.placement_bonuses[k].rules])
	if def.adjacency != null:
		groups.append(["adjacency.grant_rules", def.adjacency.grant_rules])     # 108：附加规则同样适用
		groups.append(["adjacency.receive_rules", def.adjacency.receive_rules])     # 132
		groups.append(["adjacency.feed_rules", def.adjacency.feed_rules])     # 148
	if def.growth != null:     # 207：各阶的规则与额外效果池
		for k in def.growth.stages.size():
			var st := def.growth.stages[k]
			if st == null:
				continue
			groups.append(["growth.stages[%d].rules" % k, st.rules])
			for j in st.bonus_pool.size():
				if st.bonus_pool[j] != null:
					groups.append(["growth.stages[%d].bonus_pool[%d].rules" % [k, j], st.bonus_pool[j].rules])
	return groups


static func _validate_buff_only_damage(def: ItemDef, report: ImportReport) -> void:
	for g in _rule_groups(def):
		var rules: Array = g[1]
		for i in rules.size():
			var rule := rules[i] as AbilityRule
			if rule == null:
				continue
			for j in rule.effects.size():
				var dd := rule.effects[j] as DealDamage
				if dd != null and BUFF_ONLY_DAMAGE.has(dd.damage_type):
					report.error("%s[%d].effects[%d].damage_type" % [g[0], i, j],
						"「%s」直接打出 %s 伤害 —— 毒与流血没有直接伤害形态，只能由 buff 每秒造成（用 apply_status 加【中毒】/【流血】）" % [def.id, dd.damage_type])


## 130：状态联动的两条死路，导入器拦下 ——
## 「转化」不许转成自己（`convert_status.to` 就是 `from`）；「某状态被施加时」的规则不许再施加同一个状态（含转化成它）：
## 本方施加 X → 触发 → 又施加 X → 又触发……一直连锁到派发上限被截断
static func _validate_status_loops(def: ItemDef, report: ImportReport) -> void:
	for g in _rule_groups(def):
		validate_status_loops(g[1], g[0], report)


static func validate_status_loops(rules: Array, path: String, report: ImportReport) -> void:
	for i in rules.size():
		var rule := rules[i] as AbilityRule
		if rule == null:
			continue
		var listen := rule.trigger as OnStatusApplied
		for j in rule.effects.size():
			var at := "%s[%d].effects[%d]" % [path, i, j]
			var e = rule.effects[j]
			var gives: StringName = &""
			if e is ConvertStatus:
				var cv := e as ConvertStatus
				if cv.to != null and cv.to.id == cv.from:
					report.error(at + ".to", "「转化状态」把 %s 转成它自己 —— to 不能是 from" % cv.from)
				gives = cv.to.id if cv.to != null else &""
			elif e is ApplyStatus and (e as ApplyStatus).buff != null:
				gives = (e as ApplyStatus).buff.id
			if listen != null and gives != &"" and gives == listen.buff_id:
				report.error(at, "「%s被施加时」又施加 %s —— 自己点燃自己，会一直连锁到派发上限" % [listen.buff_id, gives])


## 132：规则的「配了也没用」与各构件自己的校验。
## 警告（不拦）：改写伤害包的效果不在受伤前；`per_stack` 写在道具自己的规则里（只有 buff 规则与「施加时」才有层数可读）；
## 自发配 always；按伤害比例的回复不在受伤后；「只在暴击时」配受到。错误：比例伤害没填比例、资源条件一个界都没填、
## 轴不存在、改伤害类型改成不存在的或毒 / 血
const PACKET_EFFECTS := ["ModifyDamage", "ReflectDamage", "LowHpEmpower", "ConvertDamageType"]


static func _validate_rule_shapes(def: ItemDef, ctx: Context, report: ImportReport) -> void:
	for g in _rule_groups(def):
		validate_rule_shapes(g[1], g[0], report, true, ctx)


static func validate_rule_shapes(rules: Array, path: String, report: ImportReport, item_level: bool, ctx: Context = null, depth: int = 0) -> void:
	for i in rules.size():
		var rule := rules[i] as AbilityRule
		if rule == null:
			continue
		var at := "%s[%d]" % [path, i]
		if rule.trigger is OnSchedule and rule.cadence is Always:
			report.warn(at + ".cadence", "自发配「每次都行」：没有冷却就排不出下一次出手，改成 cooldown")
		if rule.trigger is OnDamage and (rule.trigger as OnDamage).crit_only \
				and (rule.trigger as OnDamage).direction == DamageTrigger.Direction.TAKEN:
			report.warn(at + ".trigger.crit_only", "「只在暴击时」配「受到」：暴击旗说的是这一下是不是暴击，挨打一方一般不该听它，确认一下")
		if rule.trigger is OnItemFired and ctx != null and not ctx.tags.is_empty():
			for tag in (rule.trigger as OnItemFired).source_tags:
				if not ctx.tags.has(tag):
					report.warn(at + ".trigger.source_tags", "没有登记的标签 '%s'：确认没拼错" % tag)
		for c in rule.costs:
			if c is ResourceCondition and not (c as ResourceCondition).has_bounds():
				report.error(at + ".costs", "资源条件一个界都没填（min_percent / max_percent / absolute_min / absolute_max 至少一个）")
			if c is AxisCondition and not StatAxes.has((c as AxisCondition).axis):
				report.error(at + ".costs", "没有这条标准轴：%s" % (c as AxisCondition).axis)
			if c is AxisCost and not StatAxes.has((c as AxisCost).axis):
				report.error(at + ".costs", "没有这条标准轴：%s" % (c as AxisCost).axis)
		for j in rule.effects.size():
			var e = rule.effects[j]
			var eat := "%s.effects[%d]" % [at, j]
			var cls := RegistryLookup.class_of(e, false)
			if PACKET_EFFECTS.has(cls) and not (rule.trigger is OnBeforeDamage):
				report.warn(eat, "%s 只在受伤前阶段有效，这条规则的时机不是 on_before_damage，触发了也改不到伤害" % cls)
			if item_level and not (rule.trigger is OnStatusApplied) and _effect_per_stack(e):
				report.warn(eat + ".per_stack", "per_stack 读的是来源 buff 的层数，写在道具自己的规则里恒为 1（只有 buff 的规则与「施加时」读得到层数）")
			if e is ChangeResource and (e as ChangeResource).percent_of_damage > 0 and not (rule.trigger is OnDamage):
				report.warn(eat + ".percent_of_damage", "按伤害比例回复只在受伤后（on_damage）有那一包伤害，别的时机这部分恒为 0")
			if e is DealDamage and (e as DealDamage).percent_of != &"":
				var dd := e as DealDamage
				if not DealDamage.PERCENT_OF.has(dd.percent_of):
					report.error(eat + ".percent_of", "percent_of 只能是 max_hp / current_hp / missing_hp")
				elif dd.percent <= 0:
					report.error(eat + ".percent", "填了 percent_of 就得填 percent（> 0）")
			if e is ConvertDamageType:
				var to := (e as ConvertDamageType).to
				if BUFF_ONLY_DAMAGE.has(to):
					report.error(eat + ".to", "不能改成 %s —— 毒与流血只由 buff 造成" % to)
				elif to == &"" or not DamageTypes.has(to):
					report.error(eat + ".to", "没有这种伤害类型：%s" % to)
			if e is ApplyStatus and (e as ApplyStatus).buff != null and depth < 3:     # buff 的规则可以再施加 buff：限深，防自引用
				validate_rule_shapes((e as ApplyStatus).buff.rules, eat + ".buff.rules", report, false, ctx, depth + 1)


static func _effect_per_stack(e) -> bool:
	return (e is DealDamage and (e as DealDamage).per_stack) or (e is ChangeResource and (e as ChangeResource).per_stack) \
		or (e is ApplyStatus and (e as ApplyStatus).per_stack) or (e is ShiftAxis and (e as ShiftAxis).per_stack)


## 108（作者定）：附加规则（增益格挂给邻居的 `grant_rules`）的意义是「宿主出手时附带」，所以
## 触发器必须是 `on_item_fired`（受伤 / 开战这类时机写在道具自己身上）；不许有 costs（宿主出手已经付过耐力，附带不二次扣）；
## 必须有频率（建议 always，写冷却也行：「每 3 秒最多附带一次」）。直接毒伤 / 流血伤由 [method _validate_buff_only_damage] 一并拦
## 132：[param strict] = false 是受益规则（`receive_rules`）—— 跑在本件身上，时机不限，只保留「不许 costs」与「要有频率」
static func validate_attached_rules(rules: Array, path: String, report: ImportReport, strict: bool = true) -> void:
	for i in rules.size():
		var rule := rules[i] as AbilityRule
		var at := "%s[%d]" % [path, i]
		if rule == null:
			report.error(at, "空的附加规则")
			continue
		if strict and not (rule.trigger is OnItemFired):
			report.error(at + ".trigger", "附加规则听的是宿主出手（on_item_fired）；受伤 / 开战这类时机写在道具自己身上")
		# PET-01：「攒够 N 次」（charge）只数次数、不扣东西，雏鹫跟着伙伴每三下啄一下靠它
		# TAMER-02：「每场最多 N 次」（uses）也只数次数，岩羊羔的五层上限靠它
		if rule.costs.any(func(c): return not (c is ChargeCost or c is UsesCost)):
			report.error(at + ".costs", "附加规则不能有消耗 —— 宿主出手已经付过耐力，附带的不再二次扣")
		if rule.cadence == null:
			report.error(at + ".cadence", "规则必须有频率（附加规则一般写 always）")
		if rule.effects.is_empty():
			report.warn(at + ".effects", "附加规则没有任何效果")


## 103 4e：能用标准轴表达的简单增减一律走轴 —— 只有一条落在轴属性上的 mod、没有规则的可叠层 buff，提示改成 shift_axis
static func warn_axis_candidate(def: BuffDef, path: String, report: ImportReport) -> void:
	if def == null:
		return
	for i in def.axes.size():     # 152：带的轴得是轴表里有的
		var a := def.axes[i] as BuffAxis
		if a != null and not StatAxes.has(a.axis):
			report.error("%saxes[%d].axis" % [path, i], "没有这条标准轴 '%s'（可用：%s）" % [a.axis, ", ".join(StatAxes.ORDER)])
		elif a != null and a.stacks == 0:
			report.warn("%saxes[%d].stacks" % [path, i], "「%s」带 0 层 %s，这条不起作用" % [def.id, a.axis])
	# 153（作者定）：格挡只来自盾牌 —— buff 不许直接改格挡，临时的加减走格挡轴（加固 / 破绽）
	for i in def.mods.size():
		var bm := def.mods[i] as StatModifier
		if bm != null and bm.stat == BattleStats.BLOCK:
			report.error("%smods[%d].stat" % [path, i], "「%s」：格挡只能来自盾牌；buff 里临时的加减写 axes —— {axis: block, stacks: N}（加固为正、破绽为负，153）" % def.id)
	if def.is_stackable() and def.mods.size() == 1 and def.axes.is_empty() and def.rules.is_empty() \
			and def.on_apply.is_empty() and def.on_expire.is_empty() and (def.mods[0] as StatModifier).stat != BattleStats.BLOCK:
		var only := StatAxes.axis_for_stat((def.mods[0] as StatModifier).stat)
		if only != &"":
			report.warn(path + "mods", "「%s」只是一条 %s 的增减，改用标准轴：shift_axis(%s)（增益正、减益负，直接相抵）" % [def.id, (def.mods[0] as StatModifier).stat, only])
			return
	# 152（作者定）：buff 里落在标准轴上的增减，改成「每层带几层轴」（axes），不直接写百分比 / 固定值
	for i in def.mods.size():
		var m := def.mods[i] as StatModifier
		var axis := StatAxes.axis_for_stat(m.stat) if m != null else &""
		if axis != &"" and axis != StatAxes.BLOCK:     # 格挡上面已经报错了
			report.warn("%smods[%d]" % [path, i], "「%s」的 %s 增减落在标准轴上：改写成 axes —— 每层带几层【%s】（152）" % [
				def.id, m.stat, StatAxes.name_of(axis, 1 if m.amount >= 0.0 else -1)])


## 103 第 1、2 条（作者定）：带武器标签的道具必须造成伤害；只有带武器标签的道具才消耗耐力。
## 「造成伤害」只认道具自己规则里直接的 deal_damage —— 施加会掉血的 buff 是施毒，不算；
## 反过来不限：不带武器标签的也可以造成伤害，武器也可以不耗耐力
static func _validate_item_combat(def: ItemDef, report: ImportReport) -> void:
	var is_weapon := def.tags.has(&"weapon")
	var deals_damage := false
	if def.combat != null:
		for r in def.combat.rules:
			var rule := r as AbilityRule
			if rule == null:
				continue
			for e in rule.effects:
				if e is DealDamage:
					deals_damage = true
	if is_weapon and not deals_damage:
		report.error("tags", "「%s」带武器标签却不造成伤害 —— 武器至少要有一条直接造成伤害的规则" % def.id)
	if is_weapon:
		return
	for g in _rule_groups(def):
		if String(g[0]).begins_with("wild."):
			continue     # 212：魔兽身上的器官就是它的武器，耗耐力照人
		var rules: Array = g[1]
		for i in rules.size():
			var rule := rules[i] as AbilityRule
			if rule == null:
				continue
			for c in rule.effective_costs():
				var rc := c as ResourceCost
				if rc != null and rc.resource_key == &"stamina":
					report.error("%s[%d].costs" % [g[0], i], "「%s」不带武器标签却消耗耐力 —— 耐力只归武器" % def.id)


static func import_set(data: Dictionary, ctx: Context, report: ImportReport) -> ItemSetDef:
	var def := ItemSetDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "套装", report)
	if def.tiers.is_empty():
		report.warn("tiers", "套装没有任何档位，永远不会生效")
	return def


static func import_item(data: Dictionary, ctx: Context, report: ImportReport) -> ItemDef:
	var def := ItemDef.new()
	_fill(def, data, "", ctx, report)
	_validate_item(def, report)
	_validate_item_tags(def, ctx, report)
	_validate_item_faith(def, ctx, report)
	_validate_item_buffs(def, report)
	_validate_buff_only_damage(def, report)
	_validate_item_combat(def, report)
	_validate_status_loops(def, report)
	_validate_rule_shapes(def, ctx, report)
	_validate_power(def, ctx, report)
	_validate_block(def, report)
	_validate_wild(def, report)
	for k in def.eat_trait:     # 395：器官的特性
		if not OrganTraits.KEYS.has(StringName(String(k))):
			report.error("eat_trait.%s" % k, "认不得的特性（%s）" % " / ".join(OrganTraits.KEYS))
		elif not (def.eat_trait[k] is float or def.eat_trait[k] is int):
			report.error("eat_trait.%s" % k, "得是数")
	if not def.eat_trait.is_empty() and not def.tags.has(BruteRagePerk.FLESH_TAG):
		report.error("eat_trait", "只有【血肉】能进食，带特性的得有血肉标签")
	ctx.register_item(def)
	return def


## 151（待定 5 按推荐）：武器的稀有度和战斗力估算推荐的差两档以上才提醒（流派件单看偏弱是故意的，差一档正常）。只提醒、不拦
static var _power_weights: PowerWeights = null


## 153（作者定）：格挡只来自盾牌 —— 非盾道具的基础属性、信仰加成不许给格挡（error）；自己的规则给自己加固提醒（buff 里的查不了来源）
static func _validate_block(def: ItemDef, report: ImportReport) -> void:
	if def.tags.has(BattleStats.SHIELD_TAG) or def.tags.has(&"pet"):     # TAMER-02：宠物的独特效果（幼蟹）可以给格挡，照旧多个来源只取最高
		return
	if def.combat != null and (def.combat.base_stats.has(String(BattleStats.BLOCK)) or def.combat.base_stats.has(BattleStats.BLOCK)):
		report.error("combat.base_stats.block", "「%s」不是盾（没有 shield 标签）：格挡只归盾牌（153）" % def.id)
	if _bonuses_touch_block(def.faith_bonuses):
		report.error("faith_bonuses", "「%s」不是盾：信仰加成不能给格挡（153）" % def.id)
	for g in _rule_groups(def):
		var rules: Array = g[1]
		for i in rules.size():
			var rule := rules[i] as AbilityRule
			if rule == null:
				continue
			for j in rule.effects.size():
				var e := rule.effects[j] as ShiftAxis
				if e != null and e.axis == StatAxes.BLOCK and e.delta > 0 and e.target != CombatEffect.Target.OPPONENT:
					report.warn("%s[%d].effects[%d]" % [g[0], i, j], "「%s」不是盾却给自己加固：加固应来自盾牌（153）" % def.id)


static func _bonuses_touch_block(bonuses: Array) -> bool:
	for fb in bonuses:
		if fb == null:
			continue
		for m in (fb as FaithBonus).mods:
			if m != null and (m as StatModifier).stat == BattleStats.BLOCK:
				return true
	return false


static func _validate_power(def: ItemDef, ctx: Context, report: ImportReport) -> void:
	if not def.tags.has(&"weapon") or def.combat == null or def.combat.rules.is_empty():
		return
	if _power_weights == null:
		_power_weights = PowerWeights.load_from()
	var est := PowerEstimate.estimate(def, _power_weights, ctx.buffs)
	if est.rarity >= 0 and absi(est.rarity - def.rarity) >= 2:
		report.warn("rarity", "稀有度 %d 和战斗力估算推荐的 %d 差两档以上（战斗力 %.1f，格数预算比 %.2f）：改数值或改 data/authoring/balance/power_weights.json（151）" % [
			def.rarity, est.rarity, est.power, est.ratio])


## 122：素材的本源标签，三选一（作者补正：魔晶石等魔法类不算自然也不算工艺，归【魔法】）
const MATERIAL_ORIGINS: Array[StringName] = [&"crafted", &"nature", &"magic"]


## 096：标签是内容 —— 没登记的标签不是错（随手加的词照样能用），但提醒一句：登记了才有名字、别的语言和词条
static func _validate_item_tags(def: ItemDef, ctx: Context, report: ImportReport) -> void:
	if ctx.tags.is_empty():
		return
	for t in def.tags:
		if String(t).begins_with(FaithTags.PREFIX):
			continue
		if not ctx.tags.has(t):
			# 171：标签先在标签制作器里建，道具只从下拉里挑 —— 没登记的是错，不再漏过
			report.error("tags", "没有登记的标签 '%s'：先在标签制作器（data/authoring/tags）里建一份" % t)
	var sources: Array[String] = []
	for t in def.tags:
		if _is_source(ctx, t):
			sources.append(String(t))
	# 250（作者定）：类别恰好一个（包、铸牌免）
	var kinds = _kind_tags(def, ctx)
	var implied := _implied_tags(def, ctx)     # 394：子类标签的上级（血肉 → 素材 + 食材）
	for t in implied:
		if not def.tags.has(t):
			report.error("tags", "带了子类标签就得带它的上级 '%s'" % t)
	if kinds != null and not implied.is_empty() and kinds.size() > 1 and kinds.all(func(k: String) -> bool: return implied.has(StringName(k))):
		kinds = [kinds[0]]
	if kinds != null and not def.is_bag and not def.is_token() and kinds.size() != 1:
		report.error("tags", "类别（%s）得恰好带一个，现在带了 %d 个%s" % [" / ".join(PackedStringArray(_category_tags(ctx, TagRegistry.KIND))),
			kinds.size(), ("：" + " / ".join(PackedStringArray(kinds))) if not kinds.is_empty() else ""])
	# 250：武器恰好一个射程（近战 / 远程，内部标签，敌人配装靠它）
	if def.tags.has(&"weapon") and int(def.tags.has(&"melee")) + int(def.tags.has(&"ranged")) != 1:
		report.error("tags", "武器得在 melee / ranged 里恰好带一个")
	# 122 / 171 / 250：素材按本源分【工艺】/【自然】/【魔法】—— 恰好一个，材质字段必填；其余道具本源最多一个
	if def.tags.has(&"material"):
		if sources.size() != 1:
			report.error("tags", "素材得在本源（%s）里恰好带一个，现在带了 %d 个" % [" / ".join(PackedStringArray(_source_tags(ctx))), sources.size()])
		if def.material == "":
			report.error("material", "素材得填材质（%s）" % " / ".join(_string_choices(def, "material")))
	elif sources.size() > 1:
		report.error("tags", "本源（%s）最多带一个，现在带了 %d 个" % [" / ".join(PackedStringArray(_source_tags(ctx))), sources.size()])
	if def.material != "" and not _string_choices(def, "material").has(def.material):
		report.error("material", "认不得的材质 '%s'" % def.material)


## 250：道具带的类别标签；上下文里的标签不是 [TagDef]（测试只登记了 id）时查不了，返回 null
static func _kind_tags(def: ItemDef, ctx: Context):
	var out: Array[String] = []
	for t in def.tags:
		var tag = ctx.tags.get(t, null)
		if tag == null:
			continue
		if not (tag is TagDef):
			return null
		if (tag as TagDef).category == TagRegistry.KIND:
			out.append(String(t))
	return out


## 394：道具身上的子类标签要求的上级标签（[member TagDef.parents]）
static func _implied_tags(def: ItemDef, ctx: Context) -> Array[StringName]:
	var out: Array[StringName] = []
	for t in def.tags:
		var tag = ctx.tags.get(t, null)
		if tag is TagDef:
			for p in (tag as TagDef).parents:
				if not out.has(p):
					out.append(p)
	return out


## 250：某一类登记了的标签 id（报错时列出来）
static func _category_tags(ctx: Context, cat: String) -> Array[String]:
	var out: Array[String] = []
	for id in ctx.tags:
		var tag = ctx.tags[id]
		if tag is TagDef and (tag as TagDef).category == cat:
			out.append(String(id))
	out.sort()
	return out


## 171：来源类的标签（122 的工艺 / 自然 / 魔法）。上下文里登记的不是 [TagDef]（测试只登记了 id）就按 [constant MATERIAL_ORIGINS] 认
static func _source_tags(ctx: Context) -> Array[String]:
	var out: Array[String] = []
	for id in ctx.tags:
		if _is_source(ctx, id):
			out.append(String(id))
	out.sort()
	return out


static func _is_source(ctx: Context, id: StringName) -> bool:
	var tag = ctx.tags.get(id, null)
	if tag is TagDef:
		return (tag as TagDef).category == "source"
	return tag != null and MATERIAL_ORIGINS.has(id)


## 096：标签定义 —— 得有 id 与名字
static func import_tag(data: Dictionary, ctx: Context, report: ImportReport) -> TagDef:
	var def := TagDef.new()
	_fill(def, data, "", ctx, report)
	if _require_id(def.id, "标签", report) and (String(def.id).contains(":") or String(def.id).contains(" ")):
		report.error("id", "标签 id 里别带冒号或空格（`faith:<id>` 这类动态标签不用登记）")
	if def.display_name.strip_edges() == "":
		report.error("display_name", "标签得有名字（没名字就不用登记）")
	for k in def.display_names:
		if not (def.display_names[k] is String):
			report.error("display_names", "'%s' 的值得是文字" % k)
	if not _string_choices(def, "category").has(def.category):     # 171：得归一类
		report.error("category", "标签得归一类：%s" % " / ".join(_string_choices(def, "category")))
	elif def.category == "internal" and not def.internal:
		report.warn("internal", "内部类的标签应该勾上「内部标签」（玩家看不到）")
	# 193：写了图标就得有那张图（空 = 用 id，没图不报错）
	if def.icon != "" and TagRegistry.icon_path_of_file(def.icon) == "":
		report.error("icon", "图标 '%s' 不在 %s" % [def.icon, TagRegistry.ICON_DIR])
	ctx.register_tag(def)
	return def


## 096：伤害类型定义 —— 得有 id 与名字；三个性质是布尔，反射填错了导入器之前就拦
static func import_damage_type(data: Dictionary, ctx: Context, report: ImportReport) -> DamageTypeDef:
	var def := DamageTypeDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "伤害类型", report)
	if def.display_name.strip_edges() == "":
		report.error("display_name", "伤害类型得有名字")
	# 175 补充五（作者定）：只有流血是真实伤害，别的类型不许打开它
	if def.pure and def.id != DamageTypes.BLEED:
		report.error("pure", "只有流血是真实伤害（175 补充五）：%s 不能写 pure" % def.id)
	if def.family != &"" and def.family != def.id and not DamageTypes.has(def.family):
		report.error("family", "认不得的伤害大类 '%s'" % def.family)
	return def


## 信仰体系（8-4，报告 081）
## 合成配方（084）：恰好两件输入、一件产物，都得是道具库里有的（批量导入时道具在前，查得到）
static func import_recipe(data: Dictionary, ctx: Context, report: ImportReport) -> RecipeDef:
	var def := RecipeDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "配方", report)
	if def.inputs.size() != 2:
		report.error("inputs", "配方是两件合一件：inputs 得恰好两个")
	if def.output == &"":
		report.error("output", "配方得有产物")
	if not def.adjacent:
		report.error("adjacent", "310：配方都走拖放 + 确认窗这一种，adjacent 得是 true")
	for i in def.inputs.size():
		if not ctx.items.is_empty() and not ctx.items.has(def.inputs[i]):
			report.error("inputs[%d]" % i, "道具库里没有 %s" % def.inputs[i])
	if not ctx.items.is_empty() and def.output != &"" and not ctx.items.has(def.output):
		report.error("output", "道具库里没有 %s" % def.output)
	return def


## 251：铁匠铺配方 —— 产物得是道具库里的武器 / 防具 / 盾，素材都得在、件数至少 1，钱不为负，级 1 ～ 3；补充一：大类必填。
## 252：冶炼类（`smelt`）的产物得是素材；写了科技的，科技在不在、级数够不够等全部导完再查（[method validate_smith_recipe_techs]）
static func import_smith_recipe(data: Dictionary, ctx: Context, report: ImportReport) -> SmithRecipeDef:
	var def := SmithRecipeDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "铁匠铺配方", report)
	if def.output == &"":
		report.error("output", "配方得有产物")
	elif not ctx.items.is_empty():
		var out: ItemDef = ctx.items.get(def.output, null)
		if out == null:
			report.error("output", "道具库里没有 %s" % def.output)
		elif def.group == SmithRecipeDef.SMELT:
			if not out.tags.has(&"material"):
				report.error("output", "冶炼的产物得是素材：%s 不是" % def.output)
		elif def.group == SmithRecipeDef.CHARM:     # CHARM-01
			if not Charms.is_charm(out) or out.rarity > 1:
				report.error("output", "写符只出优良以下的纸符：%s 不是" % def.output)
		elif not out.is_bag and not SMITH_OUTPUT_TAGS.any(func(t: StringName) -> bool: return out.tags.has(t)):
			report.error("output", "铁匠铺只打武器 / 防具 / 盾 / 插件 / 箭 / 包：%s 不是" % def.output)
	if def.output_count < 1:     # MAP04-D
		report.error("output_count", "一次至少出 1 件")
	elif def.output_count > 1 and not def.group in [SmithRecipeDef.SMELT, SmithRecipeDef.CHARM]:
		report.error("output_count", "一次出好几件只给冶炼和写符（打出来的武器、饰物一次一件）")
	if def.inputs.is_empty() and def.slots().is_empty():
		report.error("inputs", "配方至少要一样素材")
	for key in def.inputs:
		if int(def.inputs[key]) < 1:
			report.error("inputs.%s" % key, "件数至少 1")
		if not ctx.items.is_empty() and not ctx.items.has(StringName(String(key))):
			report.error("inputs.%s" % key, "道具库里没有 %s" % key)
	for i in def.material_slots.size():     # 310：带件数的格只认这三个键
		for k in def.material_slots[i]:
			if not ["material", "min", "count"].has(String(k)):
				report.error("material_slots[%d].%s" % [i, k], "未知字段（可用：material, min, count）")
	var slots := def.slots()
	for i in slots.size():     # 279：按材质类认的素材；310：带件数的格
		var slot := slots[i]
		var m := String(slot["material"])
		var at := "material_inputs.%s" % m if i < def.material_inputs.size() else "material_slots[%d]" % (i - def.material_inputs.size())
		var r := int(slot["min"])
		if not ItemMaterials.is_material(StringName(m)) and not SmithRecipeDef.is_crystal_key(m):
			report.error(at, "没有这类材质（%s，或 crystal:元素家族）" % " / ".join(PackedStringArray(ItemMaterials.IDS)))
		elif r < 0 or r > 5:
			report.error(at, "最低稀有度 0 ～ 5")
		elif int(slot["count"]) < 1:
			report.error(at, "件数至少 1（门槛写 min，件数写 count，两样分开）")
		elif not ctx.items.is_empty() and not ctx.items.values().any(func(d: ItemDef) -> bool: return SmithRecipeDef.slot_fits(slot, d)):
			report.error(at, "道具库里没有能顶这一格的素材")
	for id in def.needs_brought:     # GEAR-01
		if not def.inputs.has(id) and not def.inputs.has(String(id)):
			report.error("needs_brought", "「先带回过」的 %s 得是这张配方点名要的素材" % id)
	if def.funds < 0:
		report.error("funds", "钱不能是负的")
	if def.level < 1 or def.level > 3:
		report.error("level", "铁匠铺只有 1 ～ 3 级")
	if not SmithRecipeDef.GROUPS.has(def.group):     # 251 补充一：左列按它分组
		report.error("group", "配方得写大类（%s）" % " / ".join(PackedStringArray(SmithRecipeDef.GROUPS)))
	if def.tech_level < 1:
		report.error("tech_level", "科技级数至少 1")
	ctx.register_smith_recipe(def)
	return def


## 252：全部导完后查配方要的科技 —— 科技得在，级数不超过它的级数上限
static func validate_smith_recipe_techs(ctx: Context, report: ImportReport) -> void:
	var ids: Array = ctx.smith_recipes.keys()
	ids.sort()
	for id in ids:
		var r := ctx.smith_recipes[id] as SmithRecipeDef
		if r.tech == &"":
			continue
		var t := ctx.techs.get(r.tech, null) as TechDef
		if t == null:
			report.error("smith_recipes/%s.tech" % id, "科技 %s 不存在" % r.tech)
		elif r.tech_level > t.tiers.size():
			report.error("smith_recipes/%s.tech_level" % id, "科技 %s 只有 %d 级，写了 %d" % [r.tech, t.tiers.size(), r.tech_level])
	for tid in ctx.techs:
		var e := (ctx.techs[tid] as TechDef).effect as TechRecipes
		if e != null and e.tech != tid:
			report.error("techs/%s.effect.tech" % tid, "解锁配方的科技得写自己的 id（写了 %s）" % e.tech)


## 251：铁匠铺能打的产物得带其中一个标签
const SMITH_OUTPUT_TAGS: Array[StringName] = [&"weapon", &"armor", &"shield", &"component", &"trinket", &"ammo"]     # ARROW-01：箭也打


## 251：集市的规矩 —— 每级的表等长、格数至少 1、倍数为正。270：散货摊的权重不能是负数、至少一档为正，换货价不能是负数
static func import_market_rules(data: Dictionary, ctx: Context, report: ImportReport) -> MarketRules:
	var rules := MarketRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "集市规矩", report)
	var n := rules.slots_per_level.size()
	if n == 0:
		report.error("slots_per_level", "至少一级")
	if rules.rarity_cap_per_level.size() != n:
		report.error("rarity_cap_per_level", "和 slots_per_level 一样长（%d 级）" % n)
	for i in n:
		if rules.slots_per_level[i] < 1:
			report.error("slots_per_level[%d]" % i, "至少 1 格")
	if rules.price_mult <= 0.0:
		report.error("price_mult", "得是正数")
	if rules.loose_rarity_weights.any(func(w: float) -> bool: return w < 0.0) or not rules.loose_rarity_weights.any(func(w: float) -> bool: return w > 0.0):
		report.error("loose_rarity_weights", "不能是负数，至少一档大于 0")
	if rules.refresh_cost < 0 or rules.refresh_step < 0:
		report.error("refresh_cost", "换货价不能是负数")
	if rules.battle_tags.is_empty():
		report.error("battle_tags", "散货摊至少卖一类")
	return rules


## 270：集市的一个摊位 —— 固定摊得写标签；点名排除的得是真道具（道具都导完了才查）
static func import_market_stall(data: Dictionary, ctx: Context, report: ImportReport) -> StallDef:
	var def := StallDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "集市摊位", report)
	if def.fixed and def.tags.is_empty():
		report.error("tags", "固定摊至少一个标签")
	for t in def.tags:
		if not ctx.tags.is_empty() and not ctx.tags.has(t):
			report.error("tags", "没有登记的标签 '%s'" % t)
	for id in def.excluded_ids:
		if not ctx.items.is_empty() and not ctx.items.has(id):
			report.error("excluded_ids", "找不到道具 '%s'" % id)
	for id in def.extra_ids:
		if not ctx.items.is_empty() and not ctx.items.has(id):
			report.error("extra_ids", "找不到道具 '%s'" % id)
	for id in def.staple_ids:
		if not ctx.items.is_empty() and not ctx.items.has(id):
			report.error("staple_ids", "找不到道具 '%s'" % id)
	for id: String in def.staple_from:
		if not ctx.items.is_empty() and not ctx.items.has(StringName(id)):
			report.error("staple_from", "找不到道具 '%s'" % id)
	return def


## 336：阵营 —— 389：声望节点（id 不重复、声望不是负数、种类和效果认得）；开放的设施认得
static func import_faction(data: Dictionary, ctx: Context, report: ImportReport) -> FactionDef:
	var def := FactionDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "阵营", report)
	var seen := {}
	for i in def.nodes.size():
		var n := def.nodes[i]
		var at := "nodes[%d]" % i
		var nid := String(n.get("id", ""))
		if nid == "" or seen.has(nid):
			report.error(at + ".id", "节点要有 id，同一方里不重复")
		seen[nid] = true
		if not (n.get("rep", null) is int or n.get("rep", null) is float) or int(n.get("rep", 0)) < 0:
			report.error(at + ".rep", "声望要写，不能是负数")
		if not Commissions.KINDS.has(StringName(String(n.get("kind", "")))):
			report.error(at + ".kind", "种类只认 %s" % ", ".join(Commissions.KINDS))
		var eff := StringName(String(n.get("effect", "")))
		if not (eff == &"" and Commissions.is_placeholder(n)) and not Commissions.EFFECTS.has(eff):
			report.error(at + ".effect", "不认识的效果 '%s'（只认 %s；空的只给占位节点）" % [eff, ", ".join(Commissions.EFFECTS)])
	for i in def.gift_pool.size():     # 389 第七节：赠礼一样 = 金币或一种道具
		var g := def.gift_pool[i]
		var gid := StringName(String(g.get("item", "")))
		if Commissions.is_tag_gift(g):     # 450：按标签随机 —— 几种、几件、权重都要是数
			for key in ["kinds", "count", "weights", "tilt"]:
				var v: Variant = g.get(key, null)
				if v != null and not (v is Array and (v as Array).all(func(x: Variant) -> bool: return (x is int or x is float) and float(x) >= 0.0)):
					report.error("gift_pool[%d].%s" % [i, key], "要写一组非负的数")
			if not ["rarity", "crop"].has(String(g.get("tier", "rarity"))):
				report.error("gift_pool[%d].tier" % i, "只认 rarity / crop")
		elif int(g.get("funds", 0)) <= 0 and gid == &"":
			report.error("gift_pool[%d]" % i, "要写 funds、item 或 tag")
		elif gid != &"" and not ctx.items.is_empty() and not ctx.items.has(gid):
			report.error("gift_pool[%d].item" % i, "找不到道具 '%s'" % gid)
	for i in def.gift_rows.size():     # GIFT-01：回礼新表 —— 三列权重、给的东西都认得、抽得出那么多种
		var row := def.gift_rows[i]
		var at := "gift_rows[%d]" % i
		var ws: Variant = row.get("weights", null)
		if not (ws is Array and (ws as Array).size() == FactionGifts.BAND_FROM.size() and (ws as Array).all(func(x: Variant) -> bool: return (x is int or x is float) and float(x) >= 0.0)):
			report.error(at + ".weights", "要写三个非负的数")
		if String(row.get("id", "")) == "" or String(row.get("name", "")) == "":
			report.error(at, "要写 id 和 name")
		var from: Array = row.get("from", [])
		if int(row.get("pick", 0)) > from.size() or (int(row.get("pick", 0)) <= 0 and not from.is_empty()):
			report.error(at + ".pick", "要在 1 到 from 的种数之间")
		if (row.get("items", {}) as Dictionary).is_empty() and from.is_empty() and int(row.get("funds", 0)) <= 0:
			report.error(at, "要写 items、from 或 funds")
		for id in (row.get("items", {}) as Dictionary).keys() + from:
			if not ctx.items.is_empty() and not ctx.items.has(StringName(String(id))):
				report.error(at, "找不到道具 '%s'" % id)
	for k in def.facilities:
		if not Commissions.opens_known(StringName(String(k))):
			report.error("facilities", "不认识的设施 '%s'（只认 %s）" % [k, ", ".join(Commissions.FACILITIES + Commissions.FEATURES)])
	for i in def.regular.size():     # 342 B2：告示栏模板 —— 目标认得、单份酬值为正、有名字和说明（{n} = 件数）
		var r := def.regular[i]
		if not NoticeBoard.BANDS.has(StringName(String(r.get("goal", "")))):
			report.error("regular[%d].goal" % i, "告示栏只认 %s" % ", ".join(NoticeBoard.BANDS.keys()))
		if int(r.get("u", 0)) <= 0 or String(r.get("name", "")) == "" or not String(r.get("text", "")).contains("{n}"):
			report.error("regular[%d]" % i, "要写 u（正数）、name、text（含 {n}）")
	ctx.register_faction(def)
	return def


## 336：委托 —— 阵营在、档位认得、至少一步；每一步的目标种类认得、完成地点是这种目标允许的；
## 任务道具得在、带 `commission` 标签；酬金不为负、实物得在。前置与互斥要对着全部委托查（[method Commissions.validate_all]，测试里跑）
static func import_commission(data: Dictionary, ctx: Context, report: ImportReport) -> CommissionDef:
	var def := CommissionDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "委托", report)
	if not ctx.factions.is_empty() and not ctx.factions.has(def.faction):
		report.error("faction", "找不到阵营 '%s'" % def.faction)
	if not CommissionDef.TIERS.has(def.tier):
		report.error("tier", "档位只认 %s" % ", ".join(CommissionDef.TIERS))
	if def.stages.is_empty():
		report.error("stages", "至少一步")
	for i in def.stages.size():
		var s := def.stages[i]
		var at := "stages[%d]" % i
		if not Commissions.GOALS.has(s.goal):
			report.error(at + ".goal", "不认识的目标 '%s'（只认 %s）" % [s.goal, ", ".join(Commissions.GOALS.keys())])
		elif not (Commissions.GOALS[s.goal] as Array).has(s.where):
			report.error(at + ".where", "%s 只能在 %s 完成" % [s.goal, ", ".join(Commissions.GOALS[s.goal])])
		if not CommissionStage.WHERES.has(s.where):
			report.error(at + ".where", "完成地点只认 camp / field / carry")
		if s.count < 1:
			report.error(at + ".count", "至少做一次")
		if s.goal == &"leave_item" and not ctx.items.is_empty() and not ctx.items.has(StringName(String(s.params.get("id", "")))):     # COMM-02
			report.error(at + ".params", "留下哪一件要写 id（现在 '%s'）" % s.params.get("id", ""))
		if s.goal == &"hand_in":     # 342 B2：交货要么点名一样（id），要么一类材质（material，可带 min 稀有度）
			var want := StringName(String(s.params.get("id", "")))
			var any: Array = s.params.get("ids", [])     # COMM-01
			if want == &"" and any.is_empty() and String(s.params.get("material", "")) == "" and String(s.params.get("tag", "")) == "":
				report.error(at + ".params", "交货要写 id、ids、material 或 tag")
			for one in any:
				if not ctx.items.is_empty() and not ctx.items.has(StringName(String(one))):
					report.error(at + ".params", "找不到道具 '%s'" % one)
			if want != &"" and not ctx.items.is_empty() and not ctx.items.has(want):
				report.error(at + ".params", "找不到道具 '%s'" % want)
		var wrong := CaseFile.problem(s.goal, s.params)     # ENVOY-01
		if wrong != "":
			report.error(at + ".params", wrong)
		_check_hunter_goal(s, at, ctx, report)     # GUILD-01
		if s.entrust_ok and s.where != CommissionStage.CARRY:
			report.error(at + ".entrust_ok", "只有带回的步骤才谈得上托付算不算")
		if s.item != &"" and not ctx.items.is_empty():
			var item: ItemDef = ctx.items.get(s.item, null)
			if item == null:
				report.error(at + ".item", "找不到道具 '%s'" % s.item)
			elif not item.tags.has(&"commission"):
				report.error(at + ".item", "任务道具 '%s' 要带 commission 标签" % s.item)
	if not def.report.is_empty():
		_check_options(def.report, "report", report)     # GUILD-01
	if def.funds < 0:
		report.error("funds", "酬金不能是负数")
	for id in def.items:
		if not ctx.items.is_empty() and not ctx.items.has(StringName(String(id))):
			report.error("items", "找不到道具 '%s'" % id)
	if def.reputation < 0:
		report.error("reputation", "声望不能是负数")
	if def.opens != &"" and (not Commissions.opens_known(def.opens) or def.tier == CommissionDef.TEMPLATE):
		report.error("opens", "只有剧情委托能开设施，设施只认 %s" % ", ".join(Commissions.FACILITIES + Commissions.FEATURES))
	if def.tier == CommissionDef.TEMPLATE and def.reputation > 1:
		report.warn("reputation", "模板一次最多给 1 点（重复刷不该冲级）")
	ctx.register_commission(def)
	return def


## GUILD-01：歇脚处恰好一处对；猎获证明要有这件任务道具，猎物得是真有的敌人
static func _check_hunter_goal(s: CommissionStage, at: String, ctx: Context, report: ImportReport) -> void:
	match s.goal:
		&"choose":
			_check_options(s.params, at + ".params", report)
		&"pick_camp":
			var spots: Array = s.params.get("spots", [])
			if spots.size() < 2 or spots.filter(func(o: Dictionary) -> bool: return bool(o.get("right", false))).size() != 1:
				report.error(at + ".params.spots", "至少两处，恰好一处写 right")
		&"hunt_proof":
			var item: ItemDef = ctx.items.get(StringName(String(s.params.get("proof", ""))), null)
			if not ctx.items.is_empty() and (item == null or not item.tags.has(&"commission")):
				report.error(at + ".params.proof", "要写一件带 commission 标签的道具")
			_check_options(s.params, at + ".params", report)
			for o in s.params.get("options", []):
				if not ctx.enemies.is_empty() and not ctx.enemies.has(StringName(String(o.get("id", "")))):
					report.error(at + ".params.options", "找不到敌人 '%s'" % o.get("id", ""))


## 要挑的那几样：至少两样，每样有 id（不重复）和 text，最多一样写 right
static func _check_options(choice: Dictionary, at: String, report: ImportReport) -> void:
	var seen := {}
	var right := 0
	for o in choice.get("options", []):
		var oid := String(o.get("id", ""))
		if oid == "" or seen.has(oid) or String(o.get("text", "")) == "":
			report.error(at + ".options", "每样要有 id（不重复）和 text")
		seen[oid] = true
		right += 1 if bool(o.get("right", false)) else 0
	if seen.size() < 2 or right > 1:
		report.error(at + ".options", "至少两样，最多一样写 right")


## 282：NPC —— 只认三个固定 id；句 id 不重复、种类只许 lore / guide；专属对话给的道具得在、得是独一道具。台词空着不报（留给作者）
## 423: an opponent's short lines ([BarkDef]). The speaker is a hunter id or an enemy id
static func import_bark(data: Dictionary, ctx: Context, report: ImportReport) -> BarkDef:
	var def := BarkDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "bark", report)
	if def.id != &"" and not ctx.enemies.is_empty() and not ctx.enemies.has(def.id) and not ctx.hunters.has(def.id):
		report.error("id", "barks: '%s' is neither a hunter nor an enemy" % def.id)
	for i in def.lines.size():
		var l := def.lines[i]
		if l == null:
			continue
		var at := "lines[%d]" % i
		if not BarkScript.valid_key(l.key):
			report.error(at + ".key", "barks: unknown key '%s' (%s; status: / reaction: / open_lost: may be narrowed)" % [l.key, ", ".join(BarkScript.KEYS)])
		if not BarkLine.WHENS.has(l.when):
			report.error(at + ".when", "barks: when is one of strong / weak / empty ('%s')" % l.when)
		var base := BarkScript.base_of(l.key)
		var tail := String(l.key).trim_prefix(String(base) + ":") if base != l.key else ""
		if base == BarkScript.STATUS and tail != "" and not ctx.buffs.is_empty() and not ctx.buffs.has(StringName(tail)):
			report.error(at + ".key", "barks: no buff '%s'" % tail)
		if l.text.strip_edges() == "":
			report.warn(at + ".text", "barks: empty line, never said")
	return def


static func import_npc(data: Dictionary, ctx: Context, report: ImportReport) -> NpcDef:
	var def := NpcDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "NPC", report)
	var common := def.id == NpcDef.COMMON     # 284 §3.4：通用句
	if def.id != &"" and not NpcDef.IDS.has(def.id) and not common:
		report.error("id", "认不得的 NPC '%s'（只认 %s，通用句是 %s）" % [def.id, ", ".join(NpcDef.IDS), NpcDef.COMMON])
	if common and (def.portrait != &"" or not def.specials.is_empty() or def.display_name != ""):
		report.error("id", "通用句只写 lines（不要名字、头像、专属对话）")
	var seen := {}
	for i in def.lines.size():
		var l := def.lines[i]
		if l == null:
			continue
		if l.id == &"" or seen.has(l.id):
			report.error("lines[%d].id" % i, "句得有 id、不能重复（'%s'）" % l.id)
		if String(l.id).begins_with(NpcDef.COMMON_PREFIX) != common:
			report.error("lines[%d].id" % i, "通用句的 id 以 %s 开头，各人的句不许（'%s'）" % [NpcDef.COMMON_PREFIX, l.id])
		seen[l.id] = true
		if not NpcLine.KINDS.has(l.kind):
			report.error("lines[%d].kind" % i, "种类只许 %s（给的是 '%s'）" % [", ".join(NpcLine.KINDS), l.kind])
	for i in def.specials.size():
		var sp := def.specials[i]
		if sp == null:
			continue
		if sp.id == &"" or seen.has(sp.id):
			report.error("specials[%d].id" % i, "专属对话得有 id、不能和别的句重复（'%s'）" % sp.id)
		seen[sp.id] = true
		if sp.give != &"" and not ctx.items.is_empty():
			if not ctx.items.has(sp.give):
				report.error("specials[%d].give" % i, "找不到道具 '%s'" % sp.give)
			elif not (ctx.items[sp.give] as ItemDef).is_unique():
				report.error("specials[%d].give" % i, "'%s' 不是独一道具（专属对话只给一辈子一件的东西）" % sp.give)
	return def


## 372：局内成长的规矩 —— 等级上限与每级的点数是正数；每张牌在三类里、权重不是负数、出牌条件认得、后续牌接的是池里的牌，
## 牌的 id 得是一份一局的 buff（`run_buffs`，scope MAP）
static func import_level_rules(data: Dictionary, ctx: Context, report: ImportReport) -> LevelRules:
	var rules := LevelRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "局内成长规矩", report)
	if rules.level_cap < 2:
		report.error("level_cap", "至少 2 级")
	if rules.cost_base + rules.cost_step < 1:
		report.error("cost_base", "升一级至少要 1 点")
	if rules.difficulty_step < 0.0:
		report.error("difficulty_step", "不能是负数")
	if rules.choices < 1:
		report.error("choices", "每级至少出一张牌")
	for lv in rules.qual_levels:
		if lv < 2 or lv > rules.level_cap:
			report.error("qual_levels", "质变位的级数得在 2 到 %d 之间（开局那一次是 qual_opening）" % rules.level_cap)
	for key in rules.battle:
		if typeof(rules.battle[key]) not in [TYPE_INT, TYPE_FLOAT] or float(rules.battle[key]) < 0.0:
			report.error("battle.%s" % key, "得是不小于 0 的数")
		else:
			rules.battle[key] = int(rules.battle[key])
	for key in rules.cards:
		var at := "cards.%s" % key
		var row: Variant = rules.cards[key]
		if not (row is Dictionary):
			report.error(at, "得是一张表")
			continue
		var r := row as Dictionary
		if not LevelRules.KINDS.has(StringName(String(r.get("kind", "")))):
			report.error(at + ".kind", "得是 stat / weapon / explore / god 之一")
		var god := String(r.get("god", ""))
		if (god != "") != (String(r.get("kind", "")) == String(LevelRules.KIND_GOD)):
			report.error(at + ".god", "神的牌（kind god）要写 god，别的不写")
		var up := String(r.get("upgrade_of", ""))
		if up != "" and (not rules.cards.has(up) or not bool((rules.cards[up] as Dictionary).get("qual", false))):
			report.error(at + ".upgrade_of", "'%s' 不是池里的质变牌" % up)
		for x in r.get("excludes", []):
			if not rules.cards.has(String(x)):
				report.error(at + ".excludes", "互斥的牌 '%s' 不在池里" % x)
		if float(r.get("weight", 1.0)) < 0.0:
			report.error(at + ".weight", "不能是负数")
		if float(r.get("weight_after", 0.0)) < 0.0:
			report.error(at + ".weight_after", "不能是负数")
		var req := String(r.get("requires", ""))
		if req != "" and not [String(LevelRules.REQ_WEAPON), String(LevelRules.REQ_ELEMENT)].has(req) and not ctx.tags.is_empty() and not ctx.tags.has(StringName(req)):
			report.error(at + ".requires", "认不得的出牌条件 '%s'（weapon / element / 一个标签）" % req)
		var after := String(r.get("after", ""))
		if after != "" and not rules.cards.has(after):
			report.error(at + ".after", "接的牌 '%s' 不在池里" % after)
		var also := String(r.get("also", ""))
		if also != "" and not rules.cards.has(also):
			report.error(at + ".also", "接的牌 '%s' 不在池里" % also)
		var echo := String(r.get("echo", ""))
		if echo != "" and not [String(LevelRules.ECHO_BODY), String(LevelRules.ECHO_FASTER), String(LevelRules.ECHO_STACKS)].has(echo):
			report.error(at + ".echo", "得是 body / faster / stacks 之一")
		var oneshot := String(r.get("oneshot", ""))
		if oneshot != "" and not [String(LevelRules.ONESHOT_SEARCH), String(LevelRules.ONESHOT_MIRACLE), String(LevelRules.ONESHOT_SACRIFICE)].has(oneshot):
			report.error(at + ".oneshot", "只认 search / miracle / sacrifice")
		for x in r.get("removes", []):
			if not rules.cards.has(String(x)):
				report.error(at + ".removes", "要拿掉的牌 '%s' 不在池里" % x)
		if not ctx.run_buffs.is_empty():
			var b: RunBuffDef = ctx.run_buffs.get(StringName(String(key)), null)
			if b == null:
				report.error(at, "没有这份一局的 buff（data/authoring/run_buffs/%s.json）" % key)
			elif not b.is_map():
				report.error(at, "'%s' 得是一局里的 buff（scope MAP）" % key)
	return rules


## 269：计分规矩 —— 击败 / 探索的分不能是负数，难度每档加的不能是负数
## 354：炼金术的规矩 —— 起始折损在 20% 到 50% 之间（作者 2026-11-21）；389 起降折损写在协会的声望节点上
static func import_alchemy_rules(data: Dictionary, ctx: Context, report: ImportReport) -> AlchemyRules:
	var rules := AlchemyRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "炼金术规矩", report)
	if rules.loss < 0.2 or rules.loss > 0.5:
		report.error("loss", "折损得在 0.2 到 0.5 之间")
	return rules


## 355：灰灯食堂的规矩 —— 每条食材：认得的道具、带「食材」标签、四类之一、固定值和百分比只写一样且是正数、饱腹不是负数；
## 带「食材」标签的道具都得在表里（不然下了锅什么也不给）；锅和仓库的边长是正数
static func import_canteen_rules(data: Dictionary, ctx: Context, report: ImportReport) -> CanteenRules:
	var rules := CanteenRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "食堂规矩", report)
	for field in ["pot_side", "store_w", "store_h"]:     # 389：起始大小；变大写在灰灯的声望节点上
		if int(rules.get(field)) <= 0:
			report.error(field, "得是正数")
	for key in rules.entries:
		var at := "entries.%s" % key
		var e: Variant = rules.entries[key]
		if not (e is Dictionary):
			report.error(at, "得是一张表")
			continue
		var row := e as Dictionary
		if not CanteenRules.CATEGORIES.has(StringName(String(row.get("category", "")))):
			report.error(at + ".category", "得是 staple / meat / veg / fruit 之一")
		var has_flat := row.has("flat")
		var has_pct := row.has("pct")
		var organ: ItemDef = ctx.items.get(StringName(String(key)), null) if not ctx.items.is_empty() else null
		if organ != null and BruteRagePerk.is_organ(organ):     # 395：器官下锅给特性（写在道具上），不写 flat / pct
			if has_flat or has_pct:
				report.error(at, "器官下锅给的是特性（道具的 eat_trait），别写 flat / pct")
		elif has_flat == has_pct:
			report.error(at, "固定值 flat 和百分比 pct 只写一样")
		elif float(row.get("flat", row.get("pct", 0))) <= 0.0:
			report.error(at, "加成得是正数")
		if int(row.get("satiety", 0)) < 0:
			report.error(at + ".satiety", "不能是负数")
		if not ctx.items.is_empty():
			var def: ItemDef = ctx.items.get(StringName(String(key)), null)
			if def == null:
				report.error(at, "找不到道具 '%s'" % key)
			elif not def.tags.has(Canteen.TAG):
				report.error(at, "'%s' 没有「食材」标签" % key)
	for kind in rules.also:     # MEAL-WORTH-01
		var more: Variant = rules.also[kind]
		if not CanteenRules.CATEGORIES.has(StringName(String(kind))) or not (more is Dictionary) or not Canteen.STATS.has(StringName(String((more as Dictionary).get("stat", "")))) \
				or float((more as Dictionary).get("flat", 0)) <= 0.0 or float((more as Dictionary).get("pct", 0)) <= 0.0:
			report.error("also.%s" % kind, "得写明 stat、flat、pct，倍数是正数")
	for id in ctx.items:
		var d := ctx.items[id] as ItemDef
		if d != null and d.tags.has(Canteen.TAG) and not rules.entries.has(String(id)):
			report.error("entries", "带「食材」标签的 '%s' 不在食材表里" % id)
	return rules


static func import_score_rules(data: Dictionary, ctx: Context, report: ImportReport) -> ScoreRules:
	var rules := ScoreRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "计分规矩", report)
	for field in ["kill", "explore"]:
		var d: Dictionary = rules.get(field)
		for key in d:
			if typeof(d[key]) not in [TYPE_INT, TYPE_FLOAT] or float(d[key]) < 0.0:
				report.error("%s.%s" % [field, key], "得是不小于 0 的数")
			else:
				d[key] = int(d[key])
	if rules.difficulty_step < 0.0:
		report.error("difficulty_step", "不能是负数")
	for i in rules.difficulty_mults.size():     # 320：各档难度系数 —— 不小于 1、不降
		if rules.difficulty_mults[i] < 1.0 or (i > 0 and rules.difficulty_mults[i] < rules.difficulty_mults[i - 1]):
			report.error("difficulty_mults[%d]" % i, "得不小于 1、不比前一档低")
	if rules.extract_bonus < 0:
		report.error("extract_bonus", "不能是负数")
	for i in rules.insight_ladder.size():     # 319：见识阶梯 —— 正数、严格升序
		if rules.insight_ladder[i] <= 0 or (i > 0 and rules.insight_ladder[i] <= rules.insight_ladder[i - 1]):
			report.error("insight_ladder[%d]" % i, "见识阶梯得是正数、从小到大")
	return rules


static func import_faith(data: Dictionary, ctx: Context, report: ImportReport) -> FaithDef:
	var def := FaithDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "信仰", report)
	if String(def.id).begins_with(FaithTags.PREFIX) or String(def.id).contains(":"):
		report.error("id", "id 里别带前缀或冒号：道具上的标签会自动写成 %s<id>" % FaithTags.PREFIX)
	if def.display_name.strip_edges() == "":
		report.error("display_name", "信仰得有名字")
	# 经验值行为（082）：行为非空、点数正
	for i in def.deeds.size():
		var d := def.deeds[i] as FaithDeed
		if d == null:
			report.error("deeds[%d]" % i, "空的行为")
		elif d.amount < 1:
			report.error("deeds[%d].amount" % i, "每次至少给 1 点")
	# 153（作者定）：格挡只来自盾牌 —— 赐福项给格挡的，只能落在盾上（标签只写 shield）
	for i in def.blessings.size():
		var b := def.blessings[i] as Blessing
		if b == null or not _bonuses_touch_block(b.faith_bonuses):
			continue
		if b.tags.size() != 1 or b.tags[0] != BattleStats.SHIELD_TAG or not b.items.is_empty():
			report.error("blessings[%d]" % i, "这条赐福给格挡：格挡只归盾牌，标签只写 shield（防具 / 装备改给护甲上限，153）")
	ctx.register_faith(def)
	return def




## 208：耐久的 `broken_into` 得是一件 1 格的道具（换上去占原点那一格）—— 批量导入完了查，道具之间没有先后
static func validate_wear_targets(ctx: Context, report: ImportReport) -> void:
	for iid in ctx.items:
		var item := ctx.items[iid] as ItemDef
		if item == null or item.wear == null or item.wear.broken_into == &"":
			continue
		var to := ctx.items.get(item.wear.broken_into, null) as ItemDef
		if to == null:
			report.error("items/%s" % iid, "wear.broken_into：找不到道具 '%s'" % item.wear.broken_into)
		elif ItemVolume.cells_of(to) != 1:
			report.error("items/%s" % iid, "wear.broken_into：「%s」得是 1 格（换上去占原点那一格）" % to.display_name)


## P05-3b（Codex 修订方案，作者 2026-12-14 转）：同物同价的无风险经济闭环 —— 用这一趟导入出来的道具、配方、集市、炼化、出售规则跑 [EconomyCheck]。
## 无限供给里有无损 / 套利闭环（回收 ≥ 100%）就整批不产出并报路径；超过首测目标（0.9）只警告（要调或写专项说明）；散货摊（有限供给）单独警告。
## [param built] = 产出路径 → 资源；缺的那几样按盘上的补
static func validate_economy(ctx: Context, report: ImportReport, built: Dictionary) -> void:
	var inp := EconomyCheck.Inputs.new()
	inp.items = ItemDatabase.new()
	for id in ctx.items:
		inp.items.register(ctx.items[id] as ItemDef)
	var recipes: Array = []
	var stalls: Array = []
	var factions: Array = []
	for path in built:
		var res: Resource = built[path]
		if res is SmithRecipeDef:
			recipes.append(res)
		elif res is StallDef:
			stalls.append(res)
		elif res is MarketRules and inp.market == null:
			inp.market = res
		elif res is AlchemyRules and inp.alchemy == null:
			inp.alchemy = res
		elif res is MetaRules and String(path).get_file().get_basename() == "standard":
			inp.sell_ratio = (res as MetaRules).sell_ratio
		elif res is FactionDef:
			factions.append(res)
	inp.recipes = recipes if not recipes.is_empty() else SmithRecipeDef.load_all()
	inp.stalls = stalls if not stalls.is_empty() else Market.stalls()
	if inp.market == null:
		inp.market = Market.load_rules()
	if inp.alchemy == null:
		inp.alchemy = Alchemy.load_rules()
	inp.min_loss = inp.alchemy.loss
	for f in (factions if not factions.is_empty() else Commissions.factions()):
		if (f as FactionDef).id != inp.alchemy.faction:
			continue
		for n in Commissions.nodes_of(f):
			if String(n.get("effect", "")) == "alchemy_loss":
				inp.min_loss = minf(inp.min_loss, float(n.get("value", inp.min_loss)))
	inp.rho = EconomyCheck.target_of(StandardCraft.rules())
	if inp.rho <= 0.0 or inp.rho >= 1.0:
		report.error("craft_rules", "economy.max_recovery 要在 (0, 1) 里（首测 0.9）：现在 %s" % inp.rho)
		return
	for why in CraftCatalog.audit(inp.recipes, inp.items, StandardCraft.rules())["errors"]:     # 紫档同批：名单全库校验（含蓝档（二）实物规则）；写错的那张在游戏里保持关闭
		report.error("craft_rules", why)
	var got := EconomyCheck.run(inp)
	var fixed: Dictionary = got["fixed"]
	var g := String(fixed["grade"])
	var top: Dictionary = fixed["loop"]
	if g == EconomyCheck.GAIN or g == EconomyCheck.EVEN:
		report.error("economy", "无限供给的无风险闭环%s（回收 %.3f）—— %s；建议先调：%s" % [g, float(fixed["max"]), top.get("text", ""), top.get("hint", "")])
	elif g == EconomyCheck.OVER:
		report.warn("economy", "无风险闭环超标（回收 %.3f > %.2f），要调或写专项说明 —— %s" % [float(fixed["max"]), inp.rho, top.get("text", "")])
	_validate_spread(inp, built, report)
	var loose: Dictionary = got["loose"]
	if not loose.is_empty() and float(loose["max"]) > inp.rho + EconomyCheck.EPS:
		report.warn("economy", "散货摊（有限供给）闭环%s（回收 %.3f）—— %s" % [String(loose["grade"]), float(loose["max"]), (loose["loop"] as Dictionary).get("text", "")])


## P05-3b 全局买卖价差（[SpreadCheck]）：能买又能直接卖的逐项查。非正买价 / 等价 / 倒挂报错（整批不产出）；可重复的超过上限警告（B10 不过）；有限供给超过上限汇总成一条警告（待验）
static func _validate_spread(eco: EconomyCheck.Inputs, built: Dictionary, report: ImportReport) -> void:
	var inp := SpreadCheck.Inputs.new()
	inp.items = eco.items
	inp.market = eco.market
	inp.stalls = eco.stalls
	inp.sell_ratio = eco.sell_ratio
	inp.rho = eco.rho
	var buffs: Array = []
	for path in built:
		var res: Resource = built[path]
		if res is EconomyRules:
			inp.economies.append(res)
		elif res is RunBuffDef:
			buffs.append(res)
	if inp.economies.is_empty():
		inp.economies = SpreadCheck.load_economies()
	inp.shop_mult = SpreadCheck.best_shop_mult(buffs if not buffs.is_empty() else RunBuffs.load_all().values())
	for path in built:
		if built[path] is BagPool and String((built[path] as BagPool).id) == String(inp.market.bag_pool if inp.market != null else &"standard"):
			inp.bag_pool = built[path]
	if inp.bag_pool == null:
		inp.bag_pool = BagPool.standard()
	inp.shelves = SpreadCheck.load_shelves()
	var got := SpreadCheck.run(inp)
	for r in got["errors"]:
		report.error("spread", SpreadCheck.describe(r))
	for msg in got.get("inexact", []):
		report.error("spread", String(msg))
	for r in got["over"]:
		report.warn("spread", "可重复转卖" + SpreadCheck.describe(r))
	var limited: Array = got["limited"]
	if not limited.is_empty():
		var ids := {}
		for r in limited:
			ids[String(r["id"])] = true
		report.warn("spread", "有限供给转卖超过 %.2f（%d 行，%d 种：%s），待验库存与刷新代价；例：%s" % [inp.rho, limited.size(), ids.size(), ", ".join(ids.keys().slice(0, 8)), SpreadCheck.describe(limited[0])])


## 305（作者 2026-11-11 17:13「格挡值我要整数，不能用乘法，考虑改成加法」）：格挡只许加减、只许整数 ——
## 道具 / 敌人的基础格挡、任何一条改格挡的 [StatModifier]（包体、插槽、buff、套装…）都查。乘算或带小数报错
## P04：永久词条规则表（`balance/affix_rules.json`）里点名的道具得存在、主属性真被消费、不是包 / 独有 / 红装
static func validate_affix_rules(ctx: Context, report: ImportReport, r: Dictionary = ItemAffixes.rules()) -> void:
	if r.is_empty():
		report.error("affix_rules", "读不到 %s（文件缺失或不是 JSON 对象）" % ItemAffixes.PATH)
		return
	# 先查容器和元素类型，类型对了才遍历、转换（复验 P04-1：类型错的值不许脚本报错后照样「导入成功」）
	_validate_affix_shape(report, r)
	if ItemAffixes.has_sources(r):     # P05-4：有普通位的每一档都要有刷新费率（缺了拒绝报价，不回落为免费）
		for bad in AffixRefresh.fee_problems(r):
			report.error("affix_rules", bad)
		for bad in AffixFill.fee_problems(r):     # P05-5：补槽费用（正整数）
			report.error("affix_rules", bad)
		for bad in AffixTransfer.fee_problems(r):     # P05-6：转移费用（正整数）
			report.error("affix_rules", bad)
	for bad in ItemAffixes.process_open_problems(r):     # P05-7 回退开关：只许三项加工、只许真假
		report.error("affix_rules", bad)
	# 下面两段只在各自的容器和元素类型都对时才遍历（类型错已在上面报过）
	var items: Variant = r.get("items", null)
	if not (items is Dictionary) or (items as Dictionary).values().any(func(v: Variant) -> bool: return not (v is String)):
		items = {}
	for raw in items:
		var id := StringName(String(raw))
		var def := ctx.items.get(id) as ItemDef
		if def == null:
			report.error("affix_rules", "items.%s：不是已导入的道具" % id)
			continue
		var why := ItemAffixes.exclusion(def, r)
		if not why.is_empty():
			report.error("affix_rules", "items.%s：不能有词条（%s）" % [id, why])
	var tier := -1
	var bags_raw: Variant = r.get("search_bags", [])
	var bags: Array = bags_raw if bags_raw is Array and (bags_raw as Array).all(func(v: Variant) -> bool: return v is String) else []
	for i in bags.size():
		var id := StringName(String(bags[i]))
		var bag := ctx.items.get(id) as ItemDef
		var where := "search_bags[%d] '%s'" % [i, id]
		if bag == null:
			report.error("affix_rules", "%s：不是已导入的道具" % where)
			continue
		if not bag.is_bag:
			report.error("affix_rules", "%s：不是包" % where)
		if bag.has_tag(&"unique"):
			report.error("affix_rules", "%s：是专属物，不进普通搜索" % where)
		if tier >= 0 and bag.rarity != tier:
			report.error("affix_rules", "%s：要和前面同一档（它是 %d，前面是 %d）" % [where, bag.rarity, tier])
		tier = bag.rarity


## 规则表结构：每个出错的值报出它在表里的位置（`键[下标]` / `candidates.<id>.<键>`）和原因，字段说明见表里的 `field_notes`。
static func _validate_affix_shape(report: ImportReport, r: Dictionary) -> void:
	var at := "affix_rules"
	if not _int_value(r.get("version", null)) or int(r["version"]) != ItemAffixes.RULES_VERSION:
		report.error(at, "version：要整数 %d（现在 %s）" % [ItemAffixes.RULES_VERSION, JSON.stringify(r.get("version", null))])
	var slots: Variant = r.get("slots_by_rarity", null)
	if not (slots is Array) or (slots as Array).size() != ItemAffixes.RED:
		report.error(at, "slots_by_rarity：要 %d 行（稀有度 0～4）（现在 %s）" % [ItemAffixes.RED, JSON.stringify(slots)])
	else:
		for i in (slots as Array).size():
			var row: Variant = slots[i]
			if not (row is Array) or (row as Array).size() != 2 or not _nonneg_int(row[0]) or not _nonneg_int(row[1]) or float(row[0]) > float(row[1]):
				report.error(at, "slots_by_rarity[%d]：要 [下限, 上限] 两个非负整数、下限 ≤ 上限（现在 %s）" % [i, JSON.stringify(row)])
	var caps: Variant = r.get("complex_cap_by_rarity", null)
	if not (caps is Array) or (caps as Array).size() != ItemAffixes.RED:
		report.error(at, "complex_cap_by_rarity：要 %d 个（稀有度 0～4）（现在 %s）" % [ItemAffixes.RED, JSON.stringify(caps)])
	else:
		for i in (caps as Array).size():
			if not _nonneg_int(caps[i]):
				report.error(at, "complex_cap_by_rarity[%d]：要非负整数（现在 %s）" % [i, JSON.stringify(caps[i])])
	var weights: Variant = r.get("category_weights", null)
	if not (weights is Dictionary):
		report.error(at, "category_weights：要是表（现在 %s）" % JSON.stringify(weights))
		weights = {}
	for k in weights:
		var w: Variant = weights[k]
		if not (w is float or w is int) or float(w) < 0.0:
			report.error(at, "category_weights.%s：要非负数（现在 %s）" % [k, JSON.stringify(w)])
	var bags: Variant = r.get("search_bags", [])
	if not (bags is Array):
		report.error(at, "search_bags：要是道具 id 的列表（现在 %s）" % JSON.stringify(bags))
	else:
		for i in (bags as Array).size():
			if not (bags[i] is String) or String(bags[i]).is_empty():
				report.error(at, "search_bags[%d]：要是道具 id 字符串（现在 %s）" % [i, JSON.stringify(bags[i])])
	var items: Variant = r.get("items", null)
	if not (items is Dictionary):
		report.error(at, "items：要是「道具 id → 主属性」的表（现在 %s）" % JSON.stringify(items))
	else:
		for k in items:
			var stat: Variant = items[k]
			if not (stat is String) or not ItemAffixes.STATS.has(StringName(String(stat))):
				report.error(at, "items.%s：主属性要是 damage / block / max_armor（现在 %s）" % [k, JSON.stringify(stat)])
	_validate_affix_sources(report, r)
	var src_table: Variant = r.get("sources", null)
	var cands: Variant = r.get("candidates", null)
	if not (cands is Dictionary):
		report.error(at, "candidates：要是表（现在 %s）" % JSON.stringify(cands))
		return
	for id in cands:
		var row: Variant = cands[id]
		var path := "candidates.%s" % id
		if not (row is Dictionary):
			report.error(at, "%s：要是表（现在 %s）" % [path, JSON.stringify(row)])
			continue
		var d := row as Dictionary
		# 复验 8642eefc3：运行时只认这四种候选（[ItemAffixes] 的 FLAT / PCT / EDGE / ROOM），写错 id（flatt）的那条永远抽不中却照样导入
		if not AFFIX_CANDIDATES.has(String(id)):
			report.error(at, "%s：不是认得的候选（只有 %s）" % [path, ", ".join(AFFIX_CANDIDATES)])
			continue
		# 比例条要写 percent；定值、边缘、留白要写 values 表（运行时直接读，缺了就是 0 或默认值，不报错）
		if String(id) == String(ItemAffixes.PCT) and not d.has("percent"):
			report.error(at, "%s.percent：比例条要写正整数百分点（现在缺）" % path)
		if AffixKinds.ALL.has(StringName(String(id))):     # AFFIX-01：绿～金各一个数
			_validate_affix_tiers(report, at, path, d)
		elif String(id) != String(ItemAffixes.PCT) and not d.has("values"):
			report.error(at, "%s.values：要写「主属性 → 非负整数」的表（现在缺）" % path)
		if not (d.get("category", null) is String) or not (weights as Dictionary).has(String(d.get("category", ""))):
			report.error(at, "%s.category：要是 category_weights 里的类别（现在 %s）" % [path, JSON.stringify(d.get("category", null))])
		if d.has("values"):
			var values: Variant = d["values"]
			if values is Dictionary:
				for stat in values:
					if not ItemAffixes.STATS.has(StringName(String(stat))):
						report.error(at, "%s.values.%s：主属性不认识" % [path, stat])
					elif not _nonneg_int(values[stat]):
						report.error(at, "%s.values.%s：要非负整数（现在 %s；格挡只许整数加减，305）" % [path, stat, JSON.stringify(values[stat])])
			else:
				report.error(at, "%s.values：要是表（现在 %s）" % [path, JSON.stringify(values)])
		if d.has("percent") and (not _int_value(d["percent"]) or float(d["percent"]) <= 0.0):
			report.error(at, "%s.percent：要正整数百分点（现在 %s）" % [path, JSON.stringify(d["percent"])])
		if d.has("min_free") and not _nonneg_int(d["min_free"]):
			report.error(at, "%s.min_free：要非负整数（现在 %s）" % [path, JSON.stringify(d["min_free"])])
		if d.has("complex") and not (d["complex"] is bool):
			report.error(at, "%s.complex：要 true / false（现在 %s）" % [path, JSON.stringify(d["complex"])])
		if d.has("excludes"):
			var ex: Variant = d["excludes"]
			if not (ex is Array):
				report.error(at, "%s.excludes：要是候选 id 的列表（现在 %s）" % [path, JSON.stringify(ex)])
			else:
				for other in ex:
					if not (other is String) or not (cands as Dictionary).has(String(other)):
						report.error(at, "%s.excludes：'%s' 不是候选" % [path, other])
		# P05-1：候选的来源限制
		if d.has("sources"):
			var only: Variant = d["sources"]
			if not (only is Array) or (only as Array).is_empty():
				report.error(at, "%s.sources：要是非空的来源名列表（现在 %s）" % [path, JSON.stringify(only)])
			else:
				for src in only:
					if not (src is String) or not (src_table is Dictionary) or not (src_table as Dictionary).has(String(src)):
						report.error(at, "%s.sources：'%s' 不在 sources 白名单里" % [path, src])
		if d.has("exclusive") and not (d["exclusive"] is bool):
			report.error(at, "%s.exclusive：要 true / false（现在 %s）" % [path, JSON.stringify(d["exclusive"])])


## AFFIX-01：`tiers`（主属性 → 绿～金四个非负整数）、`price`（同样四个）、`weight`（类内权重，正数）
static func _validate_affix_tiers(report: ImportReport, at: String, path: String, d: Dictionary) -> void:
	var tiers: Variant = d.get("tiers", null)
	if not (tiers is Dictionary) or (tiers as Dictionary).is_empty():
		report.error(at, "%s.tiers：要写「主属性 → 绿～金四个非负整数」（现在 %s）" % [path, JSON.stringify(tiers)])
		return
	for stat in tiers:
		if not ItemAffixes.STATS.has(StringName(String(stat))):
			report.error(at, "%s.tiers.%s：主属性不认识" % [path, stat])
		_validate_four(report, at, "%s.tiers.%s" % [path, stat], tiers[stat])
	if d.has("price"):
		_validate_four(report, at, "%s.price" % path, d["price"])
	var w: Variant = d.get("weight", 1)
	if not (w is int or w is float) or float(w) <= 0.0:
		report.error(at, "%s.weight：要正数（现在 %s）" % [path, JSON.stringify(w)])


static func _validate_four(report: ImportReport, at: String, path: String, list: Variant) -> void:
	if not (list is Array) or (list as Array).size() != ItemAffixes.RED - 1 or not (list as Array).all(_nonneg_int):
		report.error(at, "%s：要绿～金四个非负整数（现在 %s）" % [path, JSON.stringify(list)])


## P05-1：品类推主属性表和来源白名单的形状（两样都可以不写：不写照 P04）
static func _validate_affix_sources(report: ImportReport, r: Dictionary) -> void:
	var at := "affix_rules"
	if r.has("quality_mode") and not (r["quality_mode"] is String and [ItemAffixes.QUALITY_LEGACY, ItemAffixes.QUALITY_P05].has(r["quality_mode"])):
		report.error(at, "quality_mode：只能是 legacy 或 p05（现在 %s）" % JSON.stringify(r["quality_mode"]))
	if r.has("categories"):
		var cats: Variant = r["categories"]
		if not (cats is Array):
			report.error(at, "categories：要是 [[标签, 主属性], ...] 的列表（现在 %s）" % JSON.stringify(cats))
		else:
			for i in (cats as Array).size():
				var row: Variant = cats[i]
				if not (row is Array) or (row as Array).size() != 2 or not (row[0] is String) or String(row[0]).is_empty() \
						or not (row[1] is String) or not ItemAffixes.STATS.has(StringName(String(row[1]))):
					report.error(at, "categories[%d]：要 [标签, damage / block / max_armor]（现在 %s）" % [i, JSON.stringify(row)])
	if not r.has("sources"):
		return
	var src: Variant = r["sources"]
	if not (src is Dictionary) or (src as Dictionary).is_empty():
		report.error(at, "sources：要是非空的「来源 → 设置」表（现在 %s）" % JSON.stringify(src))
		return
	for key in src:
		var row: Variant = src[key]
		var path := "sources.%s" % key
		if not (row is Dictionary):
			report.error(at, "%s：要是表（现在 %s）" % [path, JSON.stringify(row)])
			continue
		var scope: Variant = (row as Dictionary).get("scope", null)
		if not (scope is String) or not [ItemAffixes.SCOPE_LISTED, ItemAffixes.SCOPE_CATEGORY].has(String(scope)):
			report.error(at, "%s.scope：要 listed / category（现在 %s）" % [path, JSON.stringify(scope)])
		elif String(scope) == ItemAffixes.SCOPE_CATEGORY and not (r.get("categories", null) is Array):
			report.error(at, "%s.scope：category 要先写 categories" % path)
		var initial: Variant = (row as Dictionary).get("initial", null)
		if not (initial is String) or not [ItemAffixes.INITIAL_RARITY, ItemAffixes.INITIAL_ONE, ItemAffixes.INITIAL_NONE].has(String(initial)):
			report.error(at, "%s.initial：要 rarity / one / none（现在 %s）" % [path, JSON.stringify(initial)])
		if (row as Dictionary).has("label") and not ((row as Dictionary)["label"] is String):
			report.error(at, "%s.label：要是字符串（现在 %s）" % [path, JSON.stringify((row as Dictionary)["label"])])


## P04：运行时认得的候选 id（[ItemAffixes]）
const AFFIX_CANDIDATES: Array[String] = ["flat", "pct", "edge", "room", "grip", "abreast", "physic", "counter", "seam", "laden", "bulky", "thin"]


## JSON 的数都是浮点：整数值才算整数（1.5 不算，不截断）
static func _int_value(v: Variant) -> bool:
	return (v is int or v is float) and float(v) == floorf(float(v))


static func _nonneg_int(v: Variant) -> bool:
	return _int_value(v) and float(v) >= 0.0


static func validate_block_integer(ctx: Context, report: ImportReport) -> void:
	for table in [ctx.items, ctx.buffs, ctx.enemies]:
		for id in table:
			var hits: Array[String] = []
			_block_walk(table[id], hits, {})
			for h in hits:
				report.error(String(id), h)


static func _block_walk(v: Variant, hits: Array[String], seen: Dictionary) -> void:
	if v is Array:
		for x in v:
			_block_walk(x, hits, seen)
		return
	if not (v is Resource) or seen.has(v):
		return
	seen[v] = true
	if v is StatModifier and (v as StatModifier).stat == BattleStats.BLOCK:
		var m := v as StatModifier
		if m.is_mult():
			hits.append("格挡不许乘算（%s%%）—— 改成加减" % m.amount)
		elif m.amount != floorf(m.amount):
			hits.append("格挡得是整数（现在 %s）" % m.amount)
	if v is CombatProfile and (v as CombatProfile).base_stats.has(String(BattleStats.BLOCK)):
		var b := float((v as CombatProfile).base_stats[String(BattleStats.BLOCK)])
		if b != floorf(b):
			hits.append("基础格挡得是整数（现在 %s）" % b)
	for prop in (v as Resource).get_property_list():
		if int(prop["usage"]) & PROPERTY_USAGE_STORAGE and (int(prop["type"]) == TYPE_OBJECT or int(prop["type"]) == TYPE_ARRAY):
			_block_walk((v as Resource).get(prop["name"]), hits, seen)


## 信仰标签（作者定的机制）：信仰道具带 `faith` + 恰好一个 `faith:<id>`；对象标签得是登记过的信仰（批量导入时）
static func _validate_item_faith(def: ItemDef, ctx: Context, report: ImportReport) -> void:
	var objects: Array[StringName] = []
	for t in def.tags:
		if String(t).begins_with(FaithTags.PREFIX):
			objects.append(t)
	if objects.size() > 1:     # 250：带 `faith:<神>` 的就是信物（faith 标签删了），最多一位神
		report.error("tags", "信仰对象标签（%s<id>）最多一个，现在有 %d 个" % [FaithTags.PREFIX, objects.size()])
	if def.has_faith() and objects.size() == 1 and not ctx.faiths.is_empty():
		var fid := FaithTags.id_of_tag(objects[0])
		if not ctx.faiths.has(fid):
			report.error("tags", "没有登记过的信仰 '%s'（已知：%s）" % [fid, ", ".join(ctx.faiths.keys())])
	# 赐福效果只对信仰道具有意义（作者 2026-11-30：不再分阶 / 按信力份数，奉着这位神就生效）
	if not def.faith_bonuses.is_empty() and not def.has_faith():
		report.error("faith_bonuses", "只有信仰道具才有赐福效果")
	for i in def.placement_bonuses.size():     # GEAR-01
		var pb := def.placement_bonuses[i]
		if pb == null or (pb.mods.is_empty() and pb.rules.is_empty()):
			report.error("placement_bonuses[%d]" % i, "摆法条件得有修饰或规则")
	for i in def.weapon_auras.size():     # ARMOR-01
		if def.weapon_auras[i] == null or def.weapon_auras[i].mods.is_empty():
			report.error("weapon_auras[%d]" % i, "武器加成得写修饰")
	for i in def.faith_bonuses.size():
		var b := def.faith_bonuses[i] as FaithBonus
		if b == null:
			report.error("faith_bonuses[%d]" % i, "空的加成")
		elif b.mods.is_empty() and b.rules.is_empty():
			report.error("faith_bonuses[%d]" % i, "加成得有修饰或规则")


## 111：字符串枚举字段的可选值（`@export_enum`）
static func _string_choices(owner: Object, key: String) -> Array[String]:
	for prop in owner.get_property_list():
		if String(prop["name"]) == key:
			return ContentSchema.enum_options(prop)
	return [] as Array[String]


## 112：说明文本里引用的道具 / 敌人（`{item:id}` `{enemy:id}` `{item_stat:id:字段}`）得存在 —— 写错了当场报，
## 不然游戏里原样露出一个花括号。库是空的（单件导入）就不查
static func check_text_refs(text: String, at: String, ctx: Context, report: ImportReport) -> void:
	for ref in TextTemplate.refs(text):
		var id := StringName(String(ref["id"]))
		if ref["kind"] == "enemy":
			if not ctx.enemies.is_empty() and not ctx.enemies.has(id):
				report.error(at, "文本里的 {enemy:%s}：敌人库里没有它" % id)
		elif ref["kind"] == "faith":
			if not ctx.faiths.is_empty() and not ctx.faiths.has(id):
				report.error(at, "文本里引用的信仰 %s 不存在" % id)
		elif not ctx.items.is_empty() and not ctx.items.has(id):
			report.error(at, "文本里引用的道具 %s 在道具库里没有" % id)


## 112：事件导入时敌人还没导（事件排在敌人前面），所以事件文本的引用在全部导完后统一查
static func validate_event_text_refs(ctx: Context, report: ImportReport) -> void:
	var ids: Array = ctx.events.keys()
	ids.sort()
	for eid in ids:
		var def := ctx.events[eid] as EventDef
		if def == null:
			continue
		report.source = "events/%s.json" % eid
		check_text_refs(def.title, "title", ctx, report)
		check_text_refs(def.text, "text", ctx, report)
		for lang in def.titles:
			check_text_refs(String(def.titles[lang]), "titles.%s" % lang, ctx, report)
		for lang in def.texts:
			check_text_refs(String(def.texts[lang]), "texts.%s" % lang, ctx, report)
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			if opt != null:
				check_text_refs(opt.label, "options[%d].label" % i, ctx, report)
				check_text_refs(opt.hint_when_hidden, "options[%d].hint_when_hidden" % i, ctx, report)
				for lang in opt.labels:
					check_text_refs(String(opt.labels[lang]), "options[%d].labels.%s" % [i, lang], ctx, report)
				for lang in opt.hints_when_hidden:
					check_text_refs(String(opt.hints_when_hidden[lang]), "options[%d].hints_when_hidden.%s" % [i, lang], ctx, report)


## 敌人（M4-1）。校验里「对着道具查」的那几条只在批量导入（上下文里有道具）时生效。
static func import_enemy(data: Dictionary, ctx: Context, report: ImportReport) -> EnemyDef:
	var def := EnemyDef.new()
	_fill(def, data, "", ctx, report)
	_validate_enemy(def, ctx, report)
	ctx.register_enemy(def)
	return def


static func import_enemy_pool(data: Dictionary, ctx: Context, report: ImportReport) -> EnemyPool:
	var pool := EnemyPool.new()
	_fill(pool, data, "", ctx, report)
	_validate_enemy_pool(pool, ctx, report)
	ctx.register_pool(pool)
	return pool


## 126：敌人携带规则 —— 件数区间非负且 min ≤ max、value_power > 0
static func import_carry_rule(data: Dictionary, ctx: Context, report: ImportReport) -> CarryRule:
	var rule := CarryRule.new()
	_fill(rule, data, "", ctx, report)
	_require_id(rule.id, "携带规则", report)
	for i in rule.count_by_strength.size():
		var c := rule.count_by_strength[i]
		if c.x < 0 or c.y < c.x:
			report.error("count_by_strength[%d]" % i, "件数区间得是 [min, max]，0 ≤ min ≤ max")
	if rule.value_power <= 0.0:
		report.error("value_power", "得大于 0（越大越偏向便宜货）")
	if rule.tags.is_empty():
		report.warn("tags", "没有标签，什么都抽不到")
	ctx.register_carry_rule(rule)
	return rule


## 209：包池 —— 每行是道具库里的包、权重 > 0；fill_target 在 (0, 1]、max_bags ≥ 1、两个概率 / 倍率不为负
static func import_bag_pool(data: Dictionary, ctx: Context, report: ImportReport) -> BagPool:
	var pool := BagPool.new()
	_fill(pool, data, "", ctx, report)
	_require_id(pool.id, "包池", report)
	if pool.entries.is_empty():
		report.error("entries", "包池是空的")
	for i in pool.entries.size():
		var e := pool.entries[i]
		if e == null:
			continue
		if e.weight <= 0.0:
			report.error("entries[%d].weight" % i, "权重得大于 0")
		if not ctx.items.is_empty():
			if not ctx.items.has(e.bag):
				report.error("entries[%d].bag" % i, "找不到道具 '%s'" % e.bag)
			elif not (ctx.items[e.bag] as ItemDef).is_bag:
				report.error("entries[%d].bag" % i, "'%s' 不是包" % e.bag)
	if pool.fill_target <= 0.0 or pool.fill_target > 1.0:
		report.error("fill_target", "得在 (0, 1] 之间")
	if pool.max_bags < 1:
		report.error("max_bags", "至少 1")
	if pool.extra_bag_chance < 0.0 or pool.extra_bag_chance > 1.0:
		report.error("extra_bag_chance", "概率应在 0～1 之间")
	if pool.own_bag_weight_mult < 0.0:
		report.error("own_bag_weight_mult", "不能为负")
	ctx.register_bag_pool(pool)
	return pool


## 事件方案 2026-11-11 §8.4：主题奖励池 —— 每行是道具库里的道具、基础权重 > 0、倍率有限且不为负、最浅深度在 0～1；
## 不收包、金银、封存的、独一的（独一的给了也收不下）；一份不能空
static func import_reward_pool(data: Dictionary, ctx: Context, report: ImportReport) -> RewardPool:
	var pool := RewardPool.new()
	_fill(pool, data, "", ctx, report)
	_require_id(pool.id, "奖励池", report)
	if pool.entries.is_empty():
		report.error("entries", "奖励池是空的")
	for f in ["level_rarity_gain", "level_depth_relax"]:     # 441
		var v := float(pool.get(f))
		if v < 0.0 or is_nan(v) or is_inf(v):
			report.error(f, "得是有限的、不为负")
	var shallow := false
	for i in pool.entries.size():
		var e := pool.entries[i]
		var at := "entries[%d]" % i
		if e == null:
			report.error(at, "空的一行")
			continue
		if not (e.weight > 0.0) or is_inf(e.weight):
			report.error(at + ".weight", "基础权重得大于 0")
		for f in ["deep_mult", "hard_mult"]:
			var v := float(e.get(f))
			if v < 0.0 or is_nan(v) or is_inf(v):
				report.error("%s.%s" % [at, f], "倍率得是有限的、不为负")
		if e.min_depth < 0.0 or e.min_depth > 1.0:
			report.error(at + ".min_depth", "最浅深度在 0～1 之间")
		if e.min_depth <= 0.0 and e.chapters.is_empty():
			shallow = true
		if not ctx.items.is_empty():
			var d: ItemDef = ctx.items.get(e.item, null)
			if d == null:
				report.error(at + ".item", "找不到道具 '%s'" % e.item)
			elif d.is_bag or d.is_bullion() or d.is_sealed() or d.has_tag(&"unique"):
				report.error(at + ".item", "'%s' 是包 / 金银 / 封存 / 独一的，奖励池不收" % e.item)
	# 各支持的上下文至少一个合格候选：最浅处、不限章节的那一行至少要有一行（限章节的池由审计逐章查）
	if not pool.entries.is_empty() and not shallow and not _pool_covers_all_chapters(pool):
		report.warn("entries", "没有「深度 0、不限章节」的一行：浅处或别的章节可能抽不出东西（选项会灰掉）")
	ctx.register_reward_pool(pool)
	return pool


static func _pool_covers_all_chapters(pool: RewardPool) -> bool:
	for e in pool.entries:
		if e != null and e.min_depth <= 0.0 and e.chapters.is_empty():
			return true
	return false


## 129：负重规则 —— 每级 over ≥ 1 且严格递增、travel_mult ≥ 1、减益不碰伤害（作者定）
static func import_encumbrance_rules(data: Dictionary, ctx: Context, report: ImportReport) -> EncumbranceRules:
	var rules := EncumbranceRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "负重规则", report)
	var last := 0.0
	for i in rules.levels.size():
		var lv := rules.levels[i]
		if lv == null:
			report.error("levels[%d]" % i, "空的一级")
			continue
		if lv.over < 1.0 or lv.over < last:
			report.error("levels[%d].over" % i, "得 ≥ 1 且不比上一级小（超过上限的倍数）")
		last = lv.over
		if lv.travel_mult < 1:
			report.error("levels[%d].travel_mult" % i, "走路倍数至少 1")
		for m in lv.mods:
			if m != null and m.stat == BattleStats.DAMAGE:
				report.error("levels[%d].mods" % i, "负重不直接减伤害（作者定：只减耐力回复、耐力上限、急速）")
	ctx.register_encumbrance_rules(rules)
	return rules


static func import_drop_rule(data: Dictionary, ctx: Context, report: ImportReport) -> DropRule:
	var rule := DropRule.new()
	_fill(rule, data, "", ctx, report)
	_validate_drop_rule(rule, report)
	ctx.register_drop_rule(rule)
	return rule


static func import_economy_rules(data: Dictionary, ctx: Context, report: ImportReport) -> EconomyRules:
	var rules := EconomyRules.new()
	_fill(rules, data, "", ctx, report)
	_validate_economy_rules(rules, report)
	for k in rules.belt_stock:
		check_belt_ref(StringName(String(k)), "belt_stock", ctx, report)
		if float(rules.belt_stock[k]) < 0.0:
			report.error("belt_stock", "权重不能为负")
	for field in ["bullion_shallow", "bullion_deep"]:     # 244 补充一：金银那一格的两张权重表
		var table: Dictionary = rules.get(field)
		for k in table:
			if float(table[k]) < 0.0:
				report.error(field, "%s 的权重不能为负" % k)
			if not ctx.items.is_empty() and not ctx.items.has(StringName(String(k))):
				report.error(field, "没有道具 '%s'" % k)
	ctx.register_economy_rules(rules)
	return rules


## 开局装备（M6）。「对着道具查」的两条只在批量导入（上下文里有道具）时生效
static func import_loadout(data: Dictionary, ctx: Context, report: ImportReport) -> LoadoutDef:
	var def := LoadoutDef.new()
	_fill(def, data, "", ctx, report)
	_validate_loadout_def(def, ctx, report)
	ctx.register_loadout(def)
	return def


## 角色（058 第 2 条，067）：体力上限、棋盘都得是正数；初始包至少一个、每个得存在且是包（对着道具查的只在批量导入时生效）；上限 -1 = 不限
## 149 铁律：科技只做所有人都能做的事，角色只做别人做不到的事 —— 角色被动用的一局规则构件，不许也出现在科技的局外 buff（`tech_*`）里。
## 批量导入时 run_buffs 先导（[constant ContentPaths.ORDER]），单独导一个角色时上下文是空的，跳过
static func _check_not_in_techs(e: Effect, at: String, ctx: Context, report: ImportReport) -> void:
	if e.get_script() == null:
		return
	var ids := ctx.run_buffs.keys()
	ids.sort()
	for bid in ids:
		if not String(bid).begins_with(TechsTable.BUFF_PREFIX):
			continue
		for other in (ctx.run_buffs[bid] as RunBuffDef).effects:
			if other != null and (other as Object).get_script() == e.get_script():
				report.error(at, "和科技「%s」用了同一种效果：科技只做谁都能做的事，角色只做别人做不到的事（149）" % bid)
				return


## 255：角色棋盘最宽几格 —— 选角色屏、开局屏、背包窗都按九格定宽，窄的居中加内距（作者 2026-10-26 10:51）
const CHARACTER_BOARD_MAX_W := CharacterDef.BOARD_MAX_W


## 255：缺格与随身之物 —— 缺格在盘内、不重复；随身之物找得到、是普通道具（不是包）、整件在盘内、不压缺格、彼此不重叠
static func _check_character_board(def: CharacterDef, ctx: Context, report: ImportReport) -> void:
	var missing := {}
	for i in def.board_mask.size():
		var c: Vector2i = def.board_mask[i]
		if c.x < 0 or c.y < 0 or c.x >= def.board_size.x or c.y >= def.board_size.y:
			report.error("board_mask[%d]" % i, "缺格 %s 在棋盘 %s 外" % [c, def.board_size])
		elif missing.has(c):
			report.error("board_mask[%d]" % i, "缺格 %s 重复" % c)
		missing[c] = true
	if missing.size() >= def.board_size.x * def.board_size.y:
		report.error("board_mask", "缺格把整块棋盘都挖掉了")
	if not missing.is_empty():     # 美术 11:21：只有两个对角格可用的顶点拼不出框
		for v in BoardContour.pinch_points(def.board_size, func(c: Vector2i) -> bool: return not missing.has(c)):
			report.error("board_mask", "缺格在 %s 两格只对角相连，框拼不出来" % v)
	var taken := {}
	for i in def.fixed_items.size():
		var f: FixedItem = def.fixed_items[i]
		var at := "fixed_items[%d]" % i
		if f == null:
			report.error(at, "空的随身之物")
			continue
		if f.rot < 0 or f.rot > 3:
			report.error(at + ".rot", "朝向只能是 0..3")
		if ctx.items.is_empty():
			continue
		var item: ItemDef = ctx.items.get(f.id, null)
		if item == null:
			report.error(at + ".id", "找不到道具 '%s'" % f.id)
			continue
		if item.is_bag:
			report.error(at + ".id", "'%s' 是包：随身之物自带底板，不能是包" % f.id)
		if item.is_sealed():
			report.error(at + ".id", "'%s' 已封存" % f.id)
		for c in item.cells_rotated(posmod(f.rot, 4)):
			var p: Vector2i = f.origin + c
			if p.x < 0 or p.y < 0 or p.x >= def.board_size.x or p.y >= def.board_size.y:
				report.error(at, "'%s' 摆在 %s 出了棋盘" % [f.id, f.origin])
				break
			if missing.has(p):
				report.error(at, "'%s' 压到了缺格 %s" % [f.id, p])
				break
			if taken.has(p):
				report.error(at, "'%s' 和别的随身之物重叠在 %s" % [f.id, p])
				break
			taken[p] = true


static func import_character(data: Dictionary, ctx: Context, report: ImportReport) -> CharacterDef:
	var def := CharacterDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "角色", report)
	if def.vitality_max < 1:
		report.error("vitality_max", "体力上限至少 1")
	if def.board_size.x < 1 or def.board_size.y < 1:
		report.error("board_size", "棋盘至少 1×1")
	if def.board_size.x > CHARACTER_BOARD_MAX_W:
		report.error("board_size", "棋盘最宽 %d 格（255：选角色屏与各面板按九格定宽）" % CHARACTER_BOARD_MAX_W)
	_check_character_board(def, ctx, report)
	if def.carry_max_items < -1 or def.carry_rarity_cap < -1:
		report.error("carry_max_items", "上限只能是 -1（不限）或非负数")
	if not def.loan_kit.is_empty() and not ctx.items.is_empty():
		var grid := GridInventory.new(def.board_size, 0, true)
		for entry in def.loan_kit:
			var item: ItemDef = ctx.items.get(StringName(entry.get("id", "")))
			var at := Vector2i(entry.get("x", -1), entry.get("y", -1))
			if item == null or item.is_sealed() or not grid.place(ItemInstance.create(item), at):
				report.error("loan_kit", "配发不存在、已封存或无法按顺序摆入")
		if not def.fixed_items.is_empty() or not def.board_mask.is_empty():
			report.error("loan_kit", "配发不能和固定物或缺格混用")
	if def.starting_bags.is_empty() and def.loan_kit.is_empty() and not def.own_gear:
		report.error("starting_bags", "至少一个初始包：棋盘上只有包里的东西参战（3.2），没有包一格都用不了（自备行装的角色写 own_gear: true）")
	if def.own_gear and (not def.starting_bags.is_empty() or not def.loan_kit.is_empty()):
		report.error("own_gear", "自备行装的角色不能再写初始包或配发")
	for key in def.base_stats:
		if not (def.base_stats[key] is float or def.base_stats[key] is int):
			report.error("base_stats", "'%s' 的值得是数" % key)
	var seen_skills := {}
	var all_skills: Array = def.skills.duplicate()
	if def.flaw != null:
		all_skills.append(def.flaw)     # 255：短板和技能同一套构件、同样的校验（键名写 flaw）；补充三（作者 13:59）起选填，只给确实改变玩法决策的角色
		if def.flaw.is_active():
			report.error("flaw", "短板只能是被动（type passive）")
	for i in all_skills.size():
		var sk := all_skills[i] as RunSkill
		var at := "skills[%d]" % i if i < def.skills.size() else "flaw"
		if sk == null:
			report.error(at, "空的技能")
			continue
		if sk.id == &"":
			report.error(at + ".id", "技能必须有 id（记次数与冷却用）")
		elif seen_skills.has(sk.id):
			report.error(at + ".id", "技能 id 重复：%s" % sk.id)
		seen_skills[sk.id] = true
		if sk.uses < -1:
			report.error(at + ".uses", "次数只能是 -1（不限）或非负数")
		if sk.cooldown_steps < 0:
			report.error(at + ".cooldown_steps", "冷却不能为负")
		if sk.rest_recharge < 0:
			report.error(at + ".rest_recharge", "休息点补的次数不能为负")
		if sk.show_prebattle and not sk.is_active():
			report.error(at + ".show_prebattle", "只有主动技能能在战前屏给键")
		if sk is AssaultSkill and ((sk as AssaultSkill).hp_fraction <= 0.0 or (sk as AssaultSkill).hp_fraction > 1.0):
			report.error(at + ".hp_fraction", "突击扣的比例应在 (0, 1]")
		if sk is EvadeSkill and (sk as EvadeSkill).steps < 1:
			report.error(at + ".steps", "躲避至少 1 步")
		for j in sk.passive.size():
			var e := sk.passive[j] as Effect
			if e == null:
				report.error("%s.passive[%d]" % [at, j], "空的效果")
			elif e.scope() != EffectScope.LOOT and e.scope() != EffectScope.RUN:
				report.error("%s.passive[%d]" % [at, j], "技能的被动只放掉落或一局规则的效果；战斗效果写进基线或道具")
			else:
				_check_not_in_techs(e, "%s.passive[%d]" % [at, j], ctx, report)
	if not ctx.items.is_empty():
		for i in def.starting_bags.size():
			var item: ItemDef = ctx.items.get(def.starting_bags[i], null)
			if item == null:
				report.error("starting_bags[%d]" % i, "找不到道具 '%s'" % def.starting_bags[i])
			elif not item.is_bag:
				report.error("starting_bags[%d]" % i, "'%s' 不是包" % def.starting_bags[i])
			elif item.is_sealed():
				report.error("starting_bags[%d]" % i, "'%s' 已封存" % def.starting_bags[i])
	ctx.register_character(def)
	return def


## 进阶难度（069）：档位非负；机制不能是空的；effects 只放掉落或一局规则的效果（和 buff 一样）
## 360 A12：守卫核心 —— {"pools": {敌人池: 联动道具}, "beast": 联动道具, "reinforce": {联动道具: 增援 buff，或 {属性: 增援 buff}}}；道具、buff 要在
static func _validate_guard_core(def: DifficultyDef, ctx: Context, report: ImportReport) -> void:
	if def.guard_core.is_empty():
		return
	var links: Array = []
	var pools: Variant = def.guard_core.get("pools", {})
	if not (pools is Dictionary):
		report.error("guard_core.pools", "要写成 {敌人池 id: 联动道具 id}")
	else:
		links.append_array((pools as Dictionary).values())
	if String(def.guard_core.get("beast", "")) != "":
		links.append(def.guard_core["beast"])
	var table: Variant = def.guard_core.get("reinforce", {})
	if not (table is Dictionary):
		report.error("guard_core.reinforce", "要写成 {联动道具 id: 增援 buff id}")
		return
	for link in links:
		var lid := StringName(String(link))
		if not ctx.items.is_empty() and not ctx.items.has(lid):
			report.error("guard_core", "没有道具 '%s'" % lid)
		if not (table as Dictionary).has(String(lid)):
			report.error("guard_core.reinforce", "联动道具 '%s' 没写增援" % lid)
	for link in table:
		var v: Variant = table[link]
		var ids: Array = (v as Dictionary).values() if v is Dictionary else [v]
		for b in ids:
			if not ctx.run_buffs.is_empty() and not ctx.run_buffs.has(StringName(String(b))):
				report.error("guard_core.reinforce.%s" % link, "没有这份一局的 buff（data/authoring/run_buffs/%s.json）" % b)


## 466 契约难度的一条选项：至少一级、每级至少 1 点、每级都写了效果和要加的规则
static func import_pact_option(data: Dictionary, ctx: Context, report: ImportReport) -> PactOptionDef:
	var def := PactOptionDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "契约选项", report)
	if def.ranks.is_empty():
		report.error("ranks", "至少一级")
	for i in def.ranks.size():
		var rk := def.ranks[i]
		if rk == null:
			report.error("ranks[%d]" % i, "空的一级")
			continue
		if rk.points < 1:
			report.error("ranks[%d].points" % i, "每级至少 1 点")
		if rk.text.strip_edges() == "":
			report.error("ranks[%d].text" % i, "要写这一级的效果")
		if rk.fields == null:
			report.error("ranks[%d].fields" % i, "要写这一级加的规则")
		else:
			for j in rk.fields.mechanics.size():
				if rk.fields.mechanics[j] == null:
					report.error("ranks[%d].fields.mechanics[%d]" % [i, j], "空的机制")
	if def.total_text != "" and def.total_field == &"":
		report.error("total_field", "写了累计说明就要写累计哪个字段")
	return def


## 466 契约难度的奖励规矩：门槛严格升序、从 0 开始；档表不空；旧档对照 13 份
static func import_pact_rules(data: Dictionary, ctx: Context, report: ImportReport) -> PactRules:
	var rules := PactRules.new()
	_fill(rules, data, "", ctx, report)
	if rules.thresholds.is_empty() or rules.thresholds[0] != 0:
		report.error("thresholds", "门槛表从 0 开始")
	for i in range(1, rules.thresholds.size()):
		if rules.thresholds[i] <= rules.thresholds[i - 1]:
			report.error("thresholds[%d]" % i, "门槛要严格升序")
	if rules.tail_step < 1:
		report.error("tail_step", "至少 1")
	if rules.tiers.is_empty():
		report.error("tiers", "至少一档")
	if rules.score_tail < 0.0:
		report.error("score_tail", "不能是负数")
	for i in rules.tiers.size():
		var row := rules.tiers[i]
		if row.has("search_floors"):
			var sf: Variant = row["search_floors"]
			if not (sf is Dictionary):
				report.error("tiers[%d].search_floors" % i, "应为 {normal, advanced}")
			else:
				for key in (sf as Dictionary).keys():
					if not ["normal", "advanced"].has(String(key)):
						report.error("tiers[%d].search_floors" % i, "键只能是 normal / advanced")
					else:
						sf[key] = _floor_rows([sf[key]], "tiers[%d].search_floors.%s" % [i, key], report)[0] if sf[key] is Array else []
		for key in ["held_floor_percent", "elite_rarity"]:
			if row.has(key):
				row[key] = int(row[key])
	return rules


static func import_difficulty(data: Dictionary, ctx: Context, report: ImportReport) -> DifficultyDef:
	var def := DifficultyDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "难度", report)
	if def.level < 0:
		report.error("level", "档位不能为负（0 = 普通）")
	# 127：搜索保底的覆盖只有 normal / advanced 两种，值是逐件稀有度下限
	for key in def.search_floors.keys():
		if not ["normal", "advanced"].has(String(key)):
			report.error("search_floors", "键只能是 normal / advanced，不认识 '%s'" % key)
			continue
		def.search_floors[key] = _floor_rows([def.search_floors[key]], "search_floors.%s" % key, report)[0] if def.search_floors[key] is Array else []
		if not (def.search_floors[key] is Array) or (def.search_floors[key] as Array).is_empty():
			report.error("search_floors.%s" % key, "应为非空的稀有度下限表，比如 [1, 0]")
	for i in def.mechanics.size():
		if def.mechanics[i] == null:
			report.error("mechanics[%d]" % i, "空的机制")
		elif def.mechanics[i] is ErosionMechanic:
			var em := def.mechanics[i] as ErosionMechanic
			if em.first_at_action < 0 or em.interval_actions < 1:
				report.error("mechanics[%d]" % i, "侵蚀：第一次不能为负、间隔至少 1")
			if em.warn_lead_actions < 1:
				report.error("mechanics[%d].warn_lead_actions" % i, "侵蚀必须预警（5.7）：提前量至少 1")
			for j in em.effects.size():
				var ee := em.effects[j] as ErosionEffect
				if ee == null:
					report.error("mechanics[%d].effects[%d]" % [i, j], "空的侵蚀效果")
				elif ee.chance < 0.0 or ee.chance > 1.0 or ee.from_depth < 0:
					report.error("mechanics[%d].effects[%d]" % [i, j], "概率应在 0～1、起始层非负")
		elif def.mechanics[i] is HunterMechanic:
			var hm := def.mechanics[i] as HunterMechanic
			if hm.bracket_steps.is_empty() or hm.bracket_steps[0] != 0:
				report.error("mechanics[%d].bracket_steps" % i, "段位表第一项得是 0")
			for j in range(1, hm.bracket_steps.size()):
				if hm.bracket_steps[j] < hm.bracket_steps[j - 1]:
					report.error("mechanics[%d].bracket_steps[%d]" % [i, j], "段位表得非递减")
			for arr in [hm.hp_from, hm.hp_to]:     # 320 A3：段内生命渐变
				if arr.size() > hm.bracket_steps.size() or arr.any(func(x: float) -> bool: return x <= 0.0):
					report.error("mechanics[%d]" % i, "段内生命倍率得是正数、不比段位表长")
	if def.held_floor_percent < -1 or def.held_floor_percent > 100 or def.elite_rarity < -1 or def.elite_rarity > 5:     # 360 第一批
		report.error("held_floor_percent", "持有物下限在 0～100（-1 = 沿用掉落规则），精英额外稀有度在 0～5（-1 = 沿用）")
	if def.enemy_hp_percent <= -100 or def.advanced_percent < 0 or def.advanced_percent > 100 or def.advanced_skip_first < 0:
		report.error("enemy_hp_percent", "生命多几成得大于 -100，强敌份额在 0～100，开头几场不能为负")
	if def.enemy_stamina_percent <= -100:     # 454
		report.error("enemy_stamina_percent", "耐力多几成得大于 -100")
	for key in ["gear_cap_battle", "gear_cap_elite", "elite_extra_items", "enemy_weapon_quality", "boss_hp_percent", "hunter_loss_extra"]:     # 360 第二批
		if int(def.get(key)) < 0:
			report.error(key, "进阶只加不减：不能是负数")
	if def.rest_keep_percent < 0 or def.rest_keep_percent > 100 or def.boss_speed_percent < 0 or def.boss_speed_percent >= 100:
		report.error("rest_keep_percent", "休息点留下的份额在 0～100，首领加速在 0～99")
	for eid in def.boss_upgrades:     # 360 A10：敌人 id → {title, titles, item}
		var up: Variant = def.boss_upgrades[eid]
		if not (up is Dictionary) or String((up as Dictionary).get("title", "")) == "":
			report.error("boss_upgrades.%s" % eid, "要写成 {\"title\": 名字, \"item\": 道具 id}")
		elif not ctx.enemies.is_empty() and not ctx.enemies.has(StringName(String(eid))):
			report.error("boss_upgrades.%s" % eid, "没有敌人 '%s'" % eid)
	_validate_guard_core(def, ctx, report)     # 360 A12
	for key in ["hunter_hp_percent", "hunter_damage_percent", "countdown_percent", "hunter_chase_percent", "hunter_chase_window"]:     # 320 C、E
		if int(def.get(key)) < 0:
			report.error(key, "进阶只加不减：不能是负数")
	for i in def.effects.size():
		var e := def.effects[i] as Effect
		if e == null:
			report.error("effects[%d]" % i, "空的效果")
		elif e.scope() != EffectScope.LOOT and e.scope() != EffectScope.RUN:
			report.error("effects[%d]" % i, "难度的 effects 只放掉落或一局规则的效果")
	ctx.register_difficulty(def)
	return def


## 成就（091）：种类得认识；要对象的种类得写 target；数至少 1；对象是道具的批量导入时对着道具库查
static func import_achievement(data: Dictionary, ctx: Context, report: ImportReport) -> AchievementDef:
	var def := AchievementDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "成就", report)
	if def.display_name.strip_edges() == "":
		report.error("display_name", "成就得有名字")
	if not AchievementDef.KINDS.has(def.kind):
		report.error("kind", "认不得的条件种类 '%s'（可用：%s）" % [def.kind, ", ".join(AchievementDef.KINDS)])
	if AchievementDef.TARGETED.has(def.kind) and def.target == &"":
		report.error("target", "条件 '%s' 得写对象（target）" % def.kind)
	if not AchievementDef.TARGETED.has(def.kind) and def.target != &"":
		report.warn("target", "条件 '%s' 不看对象，target 不会生效" % def.kind)
	if def.amount < 1:
		report.error("amount", "要达到的数至少 1")
	if (def.kind == &"codex_has" or def.kind == &"keepsake") and not ctx.items.is_empty() and not ctx.items.has(def.target):
		report.error("target", "道具库里没有 %s" % def.target)
	if def.kind == &"feat" and not Feats.IDS.has(def.target):
		report.error("target", "没有这件事 '%s'（可用：%s）" % [def.target, ", ".join(Feats.IDS)])
	if def.kind == &"marks" and not Feats.SETS.has(def.target):
		report.error("target", "没有这一组 '%s'（可用：%s）" % [def.target, ", ".join(Feats.SETS)])
	for i in def.grants.size():
		if def.grants[i] == &"":
			report.error("grants[%d]" % i, "空的解锁 id")
	ctx.register_achievement(def)
	return def


## 局外科技（110）：得有 id、名字、效果、至少一级；每级的钱不为负；材料件数至少 1，批量导入时对着道具库查
static func import_tech(data: Dictionary, ctx: Context, report: ImportReport) -> TechDef:
	var def := TechDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "科技", report)
	if def.display_name.strip_edges() == "":
		report.error("display_name", "科技得有名字")
	if def.effect == null:
		report.error("effect", "科技得写每升一级做什么（effect）")
	elif def.effect is TechBeltGrant:
		check_belt_ref((def.effect as TechBeltGrant).skill, "effect.skill", ctx, report)     # 160 补一
	if def.tiers.is_empty():
		report.error("tiers", "科技至少一级")
	for i in def.tiers.size():
		var tier := def.tiers[i]
		if tier == null:
			report.error("tiers[%d]" % i, "空的一级")
			continue
		if tier.funds < 0:
			report.error("tiers[%d].funds" % i, "钱不能是负的")
		if def.is_mechanism() and (tier.insight < 1 or tier.funds != 0 or not tier.items.is_empty()):
			report.error("tiers[%d]" % i, "机制树每级只花见识（insight ≥ 1，funds 0，不要材料）")     # 319
		elif not def.is_mechanism() and tier.insight != 0:
			report.error("tiers[%d].insight" % i, "数值树不花见识")
		for key in tier.items:
			var n := int(tier.items[key])
			if n < 1:
				report.error("tiers[%d].items.%s" % [i, key], "件数至少 1")
			if not ctx.items.is_empty() and not ctx.items.has(StringName(String(key))):
				report.error("tiers[%d].items.%s" % [i, key], "道具库里没有 %s" % key)
	# 118：树的字段
	if not TechDef.TREES.has(def.tree):
		report.error("tree", "树得是 %s 之一" % ", ".join(TechDef.TREES))     # 319
	if def.column < 0:
		report.error("column", "列从 0 起")
	if def.lift < 0:
		report.error("lift", "上移不能是负数")
	for i in def.requires.size():
		if def.requires[i] == def.id:
			report.error("requires[%d]" % i, "前置不能是自己")
	for id in def.needs:     # TECH-FOLD-01
		if not (def.needs[id] is int or def.needs[id] is float) or int(def.needs[id]) < 1 or float(def.needs[id]) != floorf(float(def.needs[id])):
			report.error("needs.%s" % id, "级数得是正整数")
		else:
			def.needs[id] = int(def.needs[id])
	if def.deed != &"" and not TechDef.DEEDS.has(def.deed):
		report.error("deed", "没有这件要做的事：%s（可用 %s）" % [def.deed, ", ".join(TechDef.DEEDS)])
	check_text_refs(def.description, "description", ctx, report)
	# 118：每级给一条局外 buff —— 条数等于级数，每条得存在且是局外（META）的
	if def.effect is TechRunBuff:
		var rb := def.effect as TechRunBuff
		if rb.buffs.size() != def.tiers.size():
			report.error("effect.buffs", "每一级给一条 buff：写了 %d 条，科技有 %d 级" % [rb.buffs.size(), def.tiers.size()])
		for i in rb.buffs.size():
			var b: RunBuffDef = ctx.run_buffs.get(rb.buffs[i], null)
			if not ctx.run_buffs.is_empty() and b == null:
				report.error("effect.buffs[%d]" % i, "没有局外 buff %s（data/authoring/run_buffs）" % rb.buffs[i])
			elif b != null and not b.is_meta():
				report.error("effect.buffs[%d]" % i, "buff %s 不是局外的（scope 得是 META）" % rb.buffs[i])
	_check_tech_alts(def, ctx, report)
	ctx.register_tech(def)
	return def


## TECH-TREE-02：另一种选法 —— id 不重、从第几级起在级数以内、说明或效果至少有一样；带 buff 的每条都得是局外的
static func _check_tech_alts(def: TechDef, ctx: Context, report: ImportReport) -> void:
	var seen := {}
	for i in def.alts.size():
		var alt := def.alts[i]
		var at := "alts[%d]" % i
		if alt == null:
			report.error(at, "空的一种")
			continue
		if alt.id == &"" or seen.has(alt.id):
			report.error(at + ".id", "得有自己的 id：%s" % alt.id)
		seen[alt.id] = true
		if alt.display_name.strip_edges() == "":
			report.error(at + ".display_name", "得有名字")
		if alt.from_level < 1 or alt.from_level > def.tiers.size():
			report.error(at + ".from_level", "科技一共 %d 级" % def.tiers.size())
		if alt.effect == null and alt.description.strip_edges() == "":
			report.error(at, "effect 和 description 至少写一样")
		check_text_refs(alt.description, at + ".description", ctx, report)
		var buffs: Array[StringName] = []
		if alt.effect is TechRunBuff:
			buffs = (alt.effect as TechRunBuff).buffs
			if buffs.size() != def.tiers.size():
				report.error(at + ".effect.buffs", "每一级给一条 buff：写了 %d 条，科技有 %d 级" % [buffs.size(), def.tiers.size()])
		elif alt.effect is TechRunMode:
			buffs = (alt.effect as TechRunMode).buffs
			if not TechRunMode.MODES.has((alt.effect as TechRunMode).mode):
				report.error(at + ".effect.mode", "没有这种规则：%s" % (alt.effect as TechRunMode).mode)
			if (alt.effect as TechRunMode).amounts.is_empty():
				report.error(at + ".effect.amounts", "至少写一个数")
		for id in buffs:
			var b: RunBuffDef = ctx.run_buffs.get(id, null)
			if not ctx.run_buffs.is_empty() and (b == null or not b.is_meta()):
				report.error(at + ".effect.buffs", "没有局外 buff %s（data/authoring/run_buffs）" % id)


## 118：全部科技导完后查树：前置存在、没有环；同列同深度撞位只警告（按 order 左右排）
static func validate_techs(ctx: Context, report: ImportReport) -> void:
	var defs: Array = ctx.techs.values()
	for def in defs:
		var d := def as TechDef
		for i in d.requires.size():
			if not ctx.techs.has(d.requires[i]):
				report.error("techs/%s.requires[%d]" % [d.id, i], "前置科技 %s 不存在" % d.requires[i])
			elif (ctx.techs[d.requires[i]] as TechDef).tree != d.tree:
				report.error("techs/%s.requires[%d]" % [d.id, i], "前置科技 %s 在另一棵树上（两棵树互不做前置）" % d.requires[i])     # 319
		for id in d.needs:     # TECH-FOLD-01：条件里的科技得有、级数够
			for one in TechService.gate_techs(String(id)):
				var other := ctx.techs.get(one, null) as TechDef
				if other != null and other.max_level() >= int(d.needs[id]):
					continue
				report.error("techs/%s.needs.%s" % [d.id, id], "没有这项科技，或者它没有 %d 级" % int(d.needs[id]))
	var loop := TechService.cycle_members(defs)
	if not loop.is_empty():
		report.error("techs", "科技的前置成环：%s" % ", ".join(loop))
		return
	var slots := {}
	var lay := TechService.layout(defs)
	var ids: Array = lay.keys()
	ids.sort()
	for id in ids:
		var at: Vector2i = lay[id]
		var key := "%s/%d/%d" % [(ctx.techs[id] as TechDef).tree, at.x, at.y]     # 319：两棵树分开画，各查各的
		if slots.has(key):
			report.warn("techs/%s" % id, "和 %s 撞位（第 %d 列、深度 %d）：按 order 左右排" % [slots[key], at.x, at.y])
		else:
			slots[key] = id


## 160 补一：随身技能（不是道具）—— 要有名字、至少一个效果、价格不为负
static func import_belt_skill(data: Dictionary, ctx: Context, report: ImportReport) -> BeltSkillDef:
	var def := BeltSkillDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "随身技能", report)
	if def.display_name == "":
		report.error("display_name", "随身技能要有名字")
	if def.effects.is_empty():
		report.warn("effects", "能用却什么都不做")
	if def.price < 0:
		report.error("price", "价格不能为负")
	ctx.register_belt_skill(def)
	return def


## 引用随身技能的地方（章节 / 角色的开局发放、经济规则的「随身」一排、事件、科技）：批量导入时对着登记表查
static func check_belt_ref(skill_id: StringName, at: String, ctx: Context, report: ImportReport) -> void:
	if skill_id == &"":
		report.error(at, "没写随身技能 id")
	elif not ctx.belt_skills.is_empty() and not ctx.belt_skills.has(skill_id):
		report.error(at, "找不到随身技能 '%s'（已知：%s）" % [skill_id, ", ".join(ctx.belt_skills.keys())])


## 154：宝箱屏的皮肤。缺的键、缺的图都画占位，所以图找不到只提醒；开锁动画的帧率得为正
static func import_chest_skin(data: Dictionary, ctx: Context, report: ImportReport) -> ChestSkinDef:
	var def := ChestSkinDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "宝箱皮肤", report)
	for path in def.all_paths():
		if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
			report.warn("", "图不存在：%s（画占位）" % path)
	for key in ["unlock_fps", "trying_fps", "open_fps"]:
		if float(def.get(key)) <= 0.0:
			report.error(key, "帧率应为正")
	if def.ring_radius <= 0.0 or def.ring_width <= 0.0:
		report.error("ring_radius", "进度环的半径与粗细应为正")
	ctx.register_chest_skin(def)
	return def


## 114：百科的一页机制说明。分类在固定清单里、有标题有正文、相关道具是真道具、文本里的引用存在。
## 「相关」指到的页要等全部导完才查得全（[method validate_help_pages]）
static func import_help_page(data: Dictionary, ctx: Context, report: ImportReport) -> HelpPageDef:
	var def := HelpPageDef.new()
	_fill(def, data, "", ctx, report)
	if _require_id(def.id, "百科页", report) and String(def.id).contains(":"):
		report.error("id", "百科页的 id 不能带冒号（冒号留给自动生成的词条页）")
	if def.display_name.strip_edges() == "":
		report.error("display_name", "百科页得有标题")
	if def.text.strip_edges() == "":
		report.error("text", "百科页得有正文")
	if not HelpPageDef.CATEGORIES.has(String(def.category)):
		report.error("category", "分类 %s 不在 %s 里" % [def.category, str(HelpPageDef.CATEGORIES)])
	for i in def.see_items.size():
		if not ctx.items.is_empty() and not ctx.items.has(def.see_items[i]):
			report.error("see_items[%d]" % i, "道具库里没有 %s" % def.see_items[i])
	check_text_refs(def.text, "text", ctx, report)
	for lang in def.texts:
		check_text_refs(String(def.texts[lang]), "texts.%s" % lang, ctx, report)
	check_text_refs(def.where, "where", ctx, report)
	if def.met != &"" and not CodexMet.ALL.has(def.met):
		report.error("met", "不认识 %s（只认 %s）" % [def.met, ", ".join(CodexMet.ALL)])
	if def.met != &"" and def.where == "":
		report.error("where", "没遇到过时只给看「在哪遇到」，不能空着")
	if def.pace != &"" and Pace.row_of(String(def.pace)).is_empty():
		report.error("pace", "分批表里没有 %s" % def.pace)
	for i in def.shots.size():     # 377：截图中英各一套（tools/help_shots.gd 出）
		for lang in ["zh", "en"]:
			if not ResourceLoader.exists(def.shot_paths(lang)[i]) or not def.shot_paths(lang)[i].contains("/%s/" % lang):
				report.error("shots[%d]" % i, "缺 %s 的截图 %s%s/%s.png（跑 tools/help_shots.gd）" % [lang, HelpPageDef.SHOT_DIR, lang, def.shots[i]])
	# 467：正文里插的图得在（中文那张必须有，英文没有就用中文的）。看的是文件在不在：编辑器里刚插进来的图还没导入
	for body_key in ["text"] + Array(def.texts.keys()):
		var body := def.text if body_key == "text" else String(def.texts[body_key])
		for img in HelpPageDef.image_names(body):
			var zh := "%szh/%s.png" % [HelpPageDef.SHOT_DIR, img]
			if not FileAccess.file_exists(zh):
				report.error("text" if body_key == "text" else "texts.%s" % body_key, "插图 %s 不在（应放在 %s）" % [img, zh])
	ctx.register_help_page(def)
	return def


## 114：全部导完后查百科页的「相关」：得是另一页的 id，或固定词条名
static func validate_help_pages(ctx: Context, report: ImportReport) -> void:
	var ids: Array = ctx.help_pages.keys()
	ids.sort()
	for pid in ids:
		var def := ctx.help_pages[pid] as HelpPageDef
		report.source = "help_pages/%s.json" % pid
		for i in def.related.size():
			var r := def.related[i]
			if not ctx.help_pages.has(StringName(r)) and not Glossary.TERMS.has(r):
				report.error("related[%d]" % i, "「%s」既不是百科页 id 也不是词条名" % r)
		# 467：正文里 `{link:页 id}` 指到的页得在
		for body in [def.text] + Array(def.texts.values()):
			for m in TextTemplate.cached_regex(HelpPageDef.LINK_PATTERN).search_all(String(body)):
				if not ctx.help_pages.has(StringName(m.get_string(1))):
					report.error("text", "链接指到的页 %s 不存在" % m.get_string(1))


## 猎手（069 / 071）：数全得合理；行动逻辑可空（= 不动）；战败后果不能是空的；指定的敌人池得存在（批量导入时）
static func import_hunter(data: Dictionary, ctx: Context, report: ImportReport) -> HunterDef:
	var def := HunterDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "猎手", report)
	if def.level < 0:
		report.error("level", "等级不能为负")
	if def.speed < 0:
		report.error("speed", "速度不能为负")
	if def.sense_range < 0.0 or def.engage_range < 0.0 or def.near_range < 0.0:
		report.error("sense_range", "距离不能为负")
	if def.drop_mult < 0.0:
		report.error("drop_mult", "掉落倍数不能为负")
	if def.flee_chance < 0.0 or def.flee_chance > 1.0:
		report.error("flee_chance", "逃跑成功率应在 0～1 之间")
	if def.flee_fail_vitality < 0 or def.flee_cooldown < 0:
		report.error("flee_fail_vitality", "逃跑的代价与冷却不能为负")
	if def.loss_cost < -2:
		report.error("loss_cost", "战败代价只能是 -1（按规则）、-2（必死）、0（无代价）或正数")
	# 134：战败结果档。至少一档；档名不空、不重，权重不为负，后果不空
	if def.loss_options.is_empty():
		report.error("loss_options", "至少写一档战败结果（loss_options）")
	var seen_opts := {}
	for i in def.loss_options.size():
		var o := def.loss_options[i] as HunterLossOption
		var at := "loss_options[%d]" % i
		if o == null:
			report.error(at, "空的战败结果档")
			continue
		if o.id == &"":
			report.error(at + ".id", "结果档要有 id（如 repel / expel）")
		elif seen_opts.has(o.id):
			report.error(at + ".id", "结果档 id '%s' 重复" % o.id)
		seen_opts[o.id] = true
		if o.weight < 0.0:
			report.error(at + ".weight", "权重不能为负")
		for j in o.outcomes.size():
			if o.outcomes[j] == null:
				report.error("%s.outcomes[%d]" % [at, j], "空的战败后果")
	if def.loss_pick is LossPickFixed and ((def.loss_pick as LossPickFixed).index < 0 or (def.loss_pick as LossPickFixed).index >= maxi(1, def.options().size())):
		report.error("loss_pick.index", "固定选第 %d 档，可这个猎手只有 %d 档" % [(def.loss_pick as LossPickFixed).index, def.options().size()])
	for i in def.strength_by_bracket.size():
		if def.strength_by_bracket[i] < 0:
			report.error("strength_by_bracket[%d]" % i, "档位不能为负")
	if def.enemy_pool != &"" and not ctx.pools.is_empty() and not ctx.pools.has(def.enemy_pool):
		report.error("enemy_pool", "找不到敌人池 '%s'" % def.enemy_pool)
	ctx.register_hunter(def)
	return def


## buff（059）：局外的或一局里的。战斗效果得带扳机、放 rules；effects 里只能是掉落或一局规则的效果
static func import_run_buff(data: Dictionary, ctx: Context, report: ImportReport) -> RunBuffDef:
	var def := RunBuffDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "buff", report)
	if def.duration_steps < 0:
		report.error("duration_steps", "时限不能为负（0 = 整局）")
	for i in def.effects.size():
		var e := def.effects[i] as Effect
		if e == null:
			report.error("effects[%d]" % i, "空的效果")
		elif e.scope() != EffectScope.LOOT and e.scope() != EffectScope.RUN:
			report.error("effects[%d]" % i, "buff 的 effects 只放掉落或一局规则的效果；战斗效果要带扳机，写进 rules")
	if def.effects.is_empty() and def.mods.is_empty() and def.rules.is_empty() and def.tags.is_empty():
		report.warn("effects", "这个 buff 什么都不改、也没有标记 —— 要当标记用至少给一个 tag")
	ctx.register_run_buff(def)
	return def


## 事件（063）：至少一个选项、选项得有字；给的道具得存在、给的地图 buff 得存在且是地图作用域（对着别的东西查的只在批量导入时生效）
## 事件方案 2026-11-11：这个事件里有没有 key 为 [param key] 的池奖励
static func _event_has_reward(def: EventDef, key: StringName) -> bool:
	for opt in def.options:
		if opt == null:
			continue
		for o in (opt as EventOption).outcomes:
			if o is GivePoolItem and (o as GivePoolItem).reward_key() == key:
				return true
	return false


## 事件方案 2026-11-11 §2.6：失去指定道具（BY_ID）的选项得有同一道具、takeable 的 has_item；别的挑法（随机 / 最值钱）得有一条 takeable 的 has_item
static func _option_checks_takeable(opt: EventOption, lose: LoseItem) -> bool:
	for c in opt.requires:
		if c is HasItem and (c as HasItem).takeable and not (c as HasItem).missing:
			if lose.pick != LoseItem.Pick.BY_ID or (c as HasItem).item == lose.item:
				return true
	return false


static func import_event(data: Dictionary, ctx: Context, report: ImportReport) -> EventDef:
	var def := EventDef.new()
	_fill(def, data, "", ctx, report)
	_require_id(def.id, "事件", report)
	if not EventDef.SCENES.has(def.scene):
		report.error("scene", "场景只写空（通用事件屏）或 rest_camp（营地），不认得「%s」" % def.scene)
	if def.options.is_empty():
		report.error("options", "事件至少一个选项，不然关不掉")
	else:
		# 作者定的：至少一个不带条件的选项 —— 否则条件全没过时玩家被困在这一屏
		var has_free := false
		for o in def.options:
			var free_opt := o as EventOption
			if free_opt != null and free_opt.requires.is_empty():
				has_free = true
		if not has_free:
			report.error("options", "至少一个不带条件的选项：条件全没过时玩家得有路走")
	for i in def.options.size():
		var opt := def.options[i] as EventOption
		if opt == null:
			report.error("options[%d]" % i, "空的选项")
			continue
		if opt.label.strip_edges() == "":
			report.error("options[%d].label" % i, "选项得有字")
		for k in opt.outcomes.size():
			var o := opt.outcomes[k] as EventOutcome
			var at := "options[%d].outcomes[%d]" % [i, k]
			if o == null:
				report.error(at, "空的后果")
			elif o is GrantBelt:
				check_belt_ref((o as GrantBelt).skill, at, ctx, report)
			elif o is GivePickItem:     # CHAIN-02
				if (o as GivePickItem).slot < 0 or (o as GivePickItem).key == &"":
					report.error(at, "几件里挑一件：要有 key，第几件从 0 数")
				if o is GiveTripItem:     # ROLE-EVENT-01
					var odds := (o as GiveTripItem).weights
					if odds.is_empty() or odds.keys().any(func(id: Variant) -> bool: return float(odds[id]) <= 0.0 or not ctx.items.is_empty() and not ctx.items.has(StringName(String(id)))):
						report.error(at, "借一件：至少写一件认得的道具，权重要大于 0")
				if o is GiveHeavyItem:     # ROLE-EVENT-01-BRUTUS
					var share := (o as GiveHeavyItem).odds
					if share.is_empty() or share.keys().any(func(r: Variant) -> bool: return not String(r).is_valid_int() or int(String(r)) not in range(6) or float(share[r]) <= 0.0):
						report.error(at, "重武器：各稀有度的机会至少写一档，稀有度 0 到 5，机会要大于 0")
				if o is GivePoolPick and (not ctx.reward_pools.is_empty() or (o as GivePoolPick).from_pool == &"") and not ctx.reward_pools.has((o as GivePoolPick).from_pool):     # ROLE-EVENT-01-MARCUS
					report.error(at, "找不到奖励池 '%s'" % (o as GivePoolPick).from_pool)
			elif o is GivePoolItem:
				var gp := o as GivePoolItem
				if gp.count < 1:
					report.error(at, "至少抽 1 次")
				if not ctx.reward_pools.is_empty() and not ctx.reward_pools.has(gp.pool):
					report.error(at, "找不到奖励池 '%s'" % gp.pool)
			elif o is ChangeMoney and (o as ChangeMoney).reward_key != &"" and not _event_has_reward(def, (o as ChangeMoney).reward_key):
				report.error(at, "按奖励定价的钱：这个事件里没有 key 为 '%s' 的池奖励" % (o as ChangeMoney).reward_key)
			elif o is LoseItem and (o as LoseItem).even_kept:
				if (o as LoseItem).pick != LoseItem.Pick.BY_ID or not ctx.items.is_empty() and not ctx.items.has((o as LoseItem).item):
					report.error(at, "连锁着的也交，只能指定一件认得的道具")     # CHAIN-02
			elif o is LoseItem and not _option_checks_takeable(opt, o as LoseItem):
				report.error(at, "失去道具前得有一条 takeable 的 has_item 挡着（锁定、独一的拿不走，条件和扣除要看同一批）")
			elif o is ChangeReputation:     # EVENT-MORE-02
				if (o as ChangeReputation).amount == 0:
					report.error(at, "声望加减不能是 0")
				if Commissions.faction((o as ChangeReputation).faction) == null:
					report.error(at, "找不到阵营 '%s'" % (o as ChangeReputation).faction)
			elif o is TakeSide:     # DISPUTE-01
				var ts := o as TakeSide
				if ts.gain < 1 or ts.lose < 1:
					report.error(at, "帮一边：加的、减的都至少 1")
				if Sides.event_of(ts.faction, ts.against) != def.id:
					report.error(at, "这一则争的不是 '%s' 和 '%s'（core/run/sides.gd 的 ABOUT）" % [ts.faction, ts.against])
			elif o is GiveItem and not ctx.items.is_empty() and not ctx.items.has((o as GiveItem).item):
				report.error(at, "找不到道具 '%s'" % (o as GiveItem).item)
			elif o is GiveItem and not ctx.items.is_empty() and (ctx.items[(o as GiveItem).item] as ItemDef).is_sealed():
				report.error(at, "'%s' 已封存，事件不能给它" % (o as GiveItem).item)
			elif (o is GrantMapBuff or o is RemoveMapBuff) and not ctx.run_buffs.is_empty():
				var bid: StringName = (o as GrantMapBuff).buff if o is GrantMapBuff else (o as RemoveMapBuff).buff
				var b: RunBuffDef = ctx.run_buffs.get(bid, null)
				if b == null:
					report.error(at, "找不到 buff '%s'" % bid)
				elif not b.is_map():
					report.error(at, "'%s' 是局外 buff，事件只能给地图 buff" % bid)
			elif o is Teleport:
				var tp := o as Teleport
				if tp.action_cost < 0:
					report.error(at, "传送的代价不能是负的")
				if tp.max_steps >= 0 and tp.max_steps < tp.min_steps:
					report.error(at, "传送的步数区间反了：%d～%d" % [tp.min_steps, tp.max_steps])
				for nt in tp.node_types:
					if not MapNodeTypes.has(nt):
						report.error(at, "认不得的节点类型 '%s'" % nt)
			elif o is ChangeNodeType:
				var ct := (o as ChangeNodeType).node_type
				if not MapNodeTypes.has(ct):
					report.error(at, "认不得的节点类型 '%s'" % ct)
				elif MapNodeTypes.STRUCTURAL.has(ct):
					report.error(at, "'%s' 是结构性的类型（由拓扑定），事件不能把点变成它" % ct)
			elif o is LoseItem and (o as LoseItem).pick == LoseItem.Pick.BY_ID \
					and not ctx.items.is_empty() and not ctx.items.has((o as LoseItem).item):
				report.error(at, "找不到道具 '%s'" % (o as LoseItem).item)
			elif o is PassTime and (o as PassTime).actions <= 0:
				report.error(at, "耗时得是正数")
		# 8-3：同一个选项里挪人和留在这里的事撞车 —— 传送走了，搜索 / 商店 / 下一个事件就没了；给的东西离开时也清掉
		var teleports := false
		var stays := false
		var gives := false
		for o in opt.outcomes:
			teleports = teleports or o is Teleport
			stays = stays or o is OpenSearch or o is OpenShop or o is NextEvent
			gives = gives or o is GiveItem or o is GiveRandomItem
		if teleports and stays:
			report.error("options[%d].outcomes" % i, "传送不能和搜索 / 开店 / 接下一个事件放在同一个选项里：人走了会话就断了")
		if teleports and gives:
			report.error("options[%d].outcomes" % i, "传送不能和给道具放在同一个选项里：离开发生过事的点地上会清空，给的东西立刻没了")
		for k in opt.requires.size():
			var cond := opt.requires[k] as EventCondition
			var cat := "options[%d].requires[%d]" % [i, k]
			if cond == null:
				report.error(cat, "空的条件")
			elif cond is HasItem and (cond as HasItem).item != &"" and not ctx.items.is_empty() and not ctx.items.has((cond as HasItem).item):
				report.error(cat, "找不到道具 '%s'" % (cond as HasItem).item)
			elif cond is CharacterIs:
				if (cond as CharacterIs).character == &"" or (not ctx.characters.is_empty() and not ctx.characters.has((cond as CharacterIs).character)):
					report.error(cat, "找不到角色 '%s'" % (cond as CharacterIs).character)
				if not opt.hide_when_locked:
					report.error(cat, "角色专属的选项要勾「条件不满足时隐藏」：换了人不该看见它")
			elif cond is NodeTypeIs:
				if (cond as NodeTypeIs).types.is_empty():
					report.error(cat, "节点类型名单是空的：永远不满足")
				for nt in (cond as NodeTypeIs).types:
					if not MapNodeTypes.has(nt):
						report.error(cat, "认不得的节点类型 '%s'" % nt)
			elif cond is StepsWithin and (cond as StepsWithin).max_steps >= 0 and (cond as StepsWithin).max_steps < (cond as StepsWithin).min_steps:
				report.error(cat, "步数区间反了")
			elif cond is BracketWithin and (cond as BracketWithin).max_bracket >= 0 and (cond as BracketWithin).max_bracket < (cond as BracketWithin).min_bracket:
				report.error(cat, "段位区间反了")
			elif cond is ErosionDepthWithin and (cond as ErosionDepthWithin).max_depth >= 0 and (cond as ErosionDepthWithin).max_depth < (cond as ErosionDepthWithin).min_depth:
				report.error(cat, "侵蚀深度区间反了")
	ctx.register_event(def)
	return def


## 局外规则（058 第 6 条）：仓库多大
static func import_meta_rules(data: Dictionary, ctx: Context, report: ImportReport) -> MetaRules:
	var rules := MetaRules.new()
	_fill(rules, data, "", ctx, report)
	_require_id(rules.id, "局外规则", report)
	if rules.warehouse_size.x < 1 or rules.warehouse_size.y < 1:
		report.error("warehouse_size", "仓库至少 1×1")
	if rules.vault_per_chance < 0:
		report.error("vault_per_chance", "宝库门槛不能为负")
	if rules.first_kit != &"" and not ctx.loadouts.is_empty() and not ctx.loadouts.has(rules.first_kit):
		report.error("first_kit", "找不到开局装备 '%s'" % rules.first_kit)
	ctx.register_meta_rules(rules)
	return rules


## 清单不能空；每件得存在；至少一个包 —— 棋盘上只有包里的东西参战（3.2），没有包一格都用不了
static func _validate_loadout_def(def: LoadoutDef, ctx: Context, report: ImportReport) -> void:
	_require_id(def.id, "开局装备", report)
	if not LoadoutDef.TIERS.has(def.tier):
		report.error("tier", "只能是 free / paid / advanced（285）")
	elif def.tier != LoadoutDef.TIER_FREE and not def.preset:
		report.error("tier", "收费 / 高级只给预设套（preset=true）")
	if def.is_advanced() and def.ticket == &"":
		report.error("ticket", "高级预设得写要哪张券（285 第二版）")
	elif not def.is_advanced() and def.ticket != &"":
		report.error("ticket", "只有高级预设要券")
	elif def.ticket != &"" and not ctx.items.is_empty():
		var tk: ItemDef = ctx.items.get(def.ticket, null)
		if tk == null or not tk.is_ticket():
			report.error("ticket", "'%s' 不是券（得是带 ticket 标签的道具）" % def.ticket)
	if def.items.is_empty():
		report.error("items", "开局装备至少带一件")
		return
	if ctx.items.is_empty():
		return
	var has_bag := false
	for i in def.items.size():
		var item: ItemDef = ctx.items.get(def.items[i], null)
		if item == null:
			report.error("items[%d]" % i, "找不到道具 '%s'" % def.items[i])
		elif item.is_sealed():
			report.error("items[%d]" % i, "'%s' 已封存（现代道具，世界观见 docs/worldview.md），不能进开局装备" % def.items[i])
		elif item.is_bag:
			has_bag = true
	if not has_bag and not def.preset:
		report.error("items", "开局至少带一个包：棋盘上只有包里的东西参战（3.2），没有包一格都用不了（预设套 preset=true 例外：角色的初始包装它）")


## 钱的数全得非负；商店至少一件、至少有一档稀有度能上架
static func _validate_economy_rules(rules: EconomyRules, report: ImportReport) -> void:
	_require_id(rules.id, "经济规则", report)
	for pair in [["reward_base", rules.reward_base],
			["reward_per_strength", rules.reward_per_strength], ["shop_purse_base", rules.shop_purse_base],
			["shop_purse_depth", rules.shop_purse_depth], ["paid_extracts", rules.paid_extracts], ["extract_fee", rules.extract_fee]]:
		if int(pair[1]) < 0:
			report.error(String(pair[0]), "不能为负")
	for pair in [["reward_depth_gain", rules.reward_depth_gain], ["reward_difficulty_gain", rules.reward_difficulty_gain],
			["shop_depth_gain", rules.shop_depth_gain]]:
		if float(pair[1]) < 0.0:
			report.error(String(pair[0]), "不能为负 —— 越深越少、越难越少不是这个字段的意思")
	if rules.shop_price_mult <= 0.0:
		report.error("shop_price_mult", "售价倍数应为正")
	if rules.shop_stock < 1:
		report.error("shop_stock", "商店至少摆一件")
	var any_weight := false
	for i in rules.shop_rarity_weights.size():
		if rules.shop_rarity_weights[i] < 0.0:
			report.error("shop_rarity_weights[%d]" % i, "权重不能为负")
		elif rules.shop_rarity_weights[i] > 0.0:
			any_weight = true
	if not any_weight:
		report.error("shop_rarity_weights", "没有一档稀有度能上架")


static func import_node_rules(data: Dictionary, ctx: Context, report: ImportReport) -> NodeRules:
	var rules := NodeRules.new()
	_fill(rules, data, "", ctx, report)
	_validate_node_rules(rules, ctx, report)
	ctx.register_node_rules(rules)
	return rules


## 154：宝箱规则 —— 每行六个非负权重、不全为零；六档时长为正；件数范围合法；下限在 0～5
static func _validate_chest_rules(c: ChestRules, report: ImportReport) -> void:
	for i in c.rarity_by_tier.size():
		var row = c.rarity_by_tier[i]
		if not (row is Array) or (row as Array).is_empty():
			report.error("chest.rarity_by_tier[%d]" % i, "每一行是六档稀有度的权重")
			continue
		var total := 0.0
		for w in row:
			if float(w) < 0.0:
				report.error("chest.rarity_by_tier[%d]" % i, "权重不能为负")
			total += maxf(0.0, float(w))
		if total <= 0.0:
			report.error("chest.rarity_by_tier[%d]" % i, "这一档的宝箱总得能是点什么（权重全是 0）")
	for i in c.hold_seconds.size():
		if c.hold_seconds[i] <= 0.0:
			report.error("chest.hold_seconds[%d]" % i, "开锁时长应为正")
	if c.release_decay < 0.0:
		report.error("chest.release_decay", "回退倍速不能为负（0 = 一松手归零）")
	for i in c.items_by_rarity.size():
		var r := c.items_by_rarity[i]
		if r.x < 1 or r.y < r.x:
			report.error("chest.items_by_rarity[%d]" % i, "件数 [min, max] 至少一件、min ≤ max")
	for i in c.floor_by_rarity.size():
		if c.floor_by_rarity[i] < 0 or c.floor_by_rarity[i] > 5:
			report.error("chest.floor_by_rarity[%d]" % i, "下限是稀有度 0～5")
	if c.elite_random_items.x < 0 or c.elite_random_items.y < c.elite_random_items.x:     # 404
		report.error("chest.elite_random_items", "精英宝箱随机件数 [min, max] 不能为负、min ≤ max")
	if c.item_rarity_weights.any(func(w: float) -> bool: return w < 0.0):
		report.error("chest.item_rarity_weights", "权重不能为负")
	if c.haul_board.x < 1 or c.haul_board.y < 1:
		report.error("chest.haul_board", "收获容器至少 1×1")


## 随机点只能变成 A/S/R/V/Q（5.4：不会变成精英或 BOSS）；遭遇曲线非递减、在 0～1；件数范围合法；扣的体力非负。
static func _validate_node_rules(rules: NodeRules, ctx: Context, report: ImportReport) -> void:
	_require_id(rules.id, "节点规则", report)
	if rules.random_weights.is_empty():
		report.error("random_weights", "随机点得能变成点什么")
	for key in rules.random_weights:
		if not NodeRules.RANDOM_ALLOWED.has(StringName(String(key))):
			report.error("random_weights", "随机点不能变成 '%s'（只能是 %s）" % [key, ", ".join(NodeRules.RANDOM_ALLOWED)])
		if float(rules.random_weights[key]) < 0.0:
			report.error("random_weights", "'%s' 的权重不能为负" % key)
	for key in rules.loss_cost:
		if int(rules.loss_cost[key]) < 0:
			report.error("loss_cost", "'%s' 扣的体力不能为负" % key)
		if String(key) == "core":
			report.error("loss_cost", "core 不在这里：BOSS 输了直接战败，那是规则不是数值（7.1）")
	for type in rules.events_by_type:
		var table = rules.events_by_type[type]
		if not (table is Dictionary):
			report.error("events_by_type", "'%s' 下该是 {事件 id: 权重}" % type)
			continue
		for eid in table:
			if float(table[eid]) < 0.0:
				report.error("events_by_type", "'%s' 里 '%s' 的权重不能为负" % [type, eid])
			if not ctx.events.is_empty() and not ctx.events.has(StringName(String(eid))):
				report.error("events_by_type", "'%s' 里找不到事件 '%s'（已知：%s）" % [type, eid, ", ".join(ctx.events.keys())])
	for eid in rules.event_max_per_map:     # 303
		if int(rules.event_max_per_map[eid]) < 1:
			report.error("event_max_per_map", "'%s' 的上限至少 1（不想出现就别写进 events_by_type）" % eid)
		if not ctx.events.is_empty() and not ctx.events.has(StringName(String(eid))):
			report.error("event_max_per_map", "找不到事件 '%s'" % eid)
	for eid in rules.event_factions:     # EVENT-MORE-02
		if not ctx.events.is_empty() and not ctx.events.has(StringName(String(eid))):
			report.error("event_factions", "找不到事件 '%s'" % eid)
		for who in NodeRules.factions_of(rules.event_factions[eid]):
			if Commissions.faction(who) == null:
				report.error("event_factions", "找不到阵营 '%s'" % who)
	for gname in rules.event_groups:
		var g = rules.event_groups[gname]
		if not (g is Dictionary) or not ((g as Dictionary).get("events", null) is Dictionary):
			report.error("event_groups", "'%s' 下该是 {max_per_map, early, chance, events: {事件 id: 权重}}" % gname)
			continue
		for eid in (g as Dictionary)["events"]:
			if not ctx.events.is_empty() and not ctx.events.has(StringName(String(eid))):
				report.error("event_groups", "'%s' 里找不到事件 '%s'" % [gname, eid])
	for key in rules.event_weights:
		if not NodeRules.EVENT_OUTCOMES.has(StringName(String(key))):
			report.error("event_weights", "认不得的事件结果 '%s'（只能是 %s）" % [key, ", ".join(NodeRules.EVENT_OUTCOMES)])
	if rules.rest_restore < 0 or rules.event_restore < 0:
		report.error("rest_restore", "回的体力不能为负")
	if rules.flee_chance() < 0.0 or rules.flee_chance() > 1.0:
		report.error("flee.chance", "逃跑成功率应在 0～1 之间")
	if rules.flee_fail_vitality() < 0:
		report.error("flee.fail_vitality", "逃跑失败扣的体力不能为负")
	if rules.chest != null:
		_validate_chest_rules(rules.chest, report)
	if rules.battle_time_limit <= 0.0:
		report.error("battle_time_limit", "战斗时限应为正")
	if rules.overtime != null:
		for pr in rules.overtime.problems():
			report.error("overtime." + String(pr[0]), String(pr[1]))
	if rules.search == null:
		report.error("search", "没有搜索规则，搜索点不知道怎么搜")
		return
	var s := rules.search
	if s.max_searches < 1:
		report.error("search.max_searches", "至少能搜一次")
	if s.encounter_curve.is_empty():
		report.error("search.encounter_curve", "没有遭遇曲线")
	for i in s.encounter_curve.size():
		var p := s.encounter_curve[i]
		if p < 0.0 or p > 1.0:
			report.error("search.encounter_curve[%d]" % i, "概率应在 0～1 之间")
		if i > 0 and p < s.encounter_curve[i - 1]:
			report.error("search.encounter_curve[%d]" % i, "第 %d 次的遭遇概率 %.2f 低于第 %d 次的 %.2f —— 每搜一次该更险"
				% [i, p, i - 1, s.encounter_curve[i - 1]])
	if s.items_per_search.x < 0 or s.items_per_search.y < s.items_per_search.x:
		report.error("search.items_per_search", "件数范围应为 [min, max] 且 min ≥ 0")
	if s.rarity_weights.is_empty():
		report.error("search.rarity_weights", "没有稀有度权重")
	for i in s.rarity_weights.size():
		if s.rarity_weights[i] < 0.0:
			report.error("search.rarity_weights[%d]" % i, "权重不能为负")
	if s.haul_board.x < 1 or s.haul_board.y < 1:
		report.error("search.haul_board", "容器至少 1×1")
	if s.reveal_seconds.is_empty():
		report.error("search.reveal_seconds", "没有揭示耗时表")
	for i in s.reveal_seconds.size():
		if s.reveal_seconds[i] < 0.0:
			report.error("search.reveal_seconds[%d]" % i, "耗时不能为负")
		if i > 0 and s.reveal_seconds[i] < s.reveal_seconds[i - 1]:
			report.error("search.reveal_seconds[%d]" % i, "稀有度 %d 的耗时 %.2f 低于稀有度 %d 的 %.2f —— 越稀有搜得越久" % [i, s.reveal_seconds[i], i - 1, s.reveal_seconds[i - 1]])
	# 127：保底阶梯 —— 每行是逐件稀有度下限（0～5）；JSON 的数读回来是小数，还原成整数
	s.search_floors = _floor_rows(s.search_floors, "search.search_floors", report)


## 127：逐件稀有度下限的表（几行）—— 每行非空、每项 0～5，统一成整数
static func _floor_rows(rows: Array, at: String, report: ImportReport) -> Array:
	var out: Array = []
	for i in rows.size():
		var row: Variant = rows[i]
		if not (row is Array) or (row as Array).is_empty():
			report.error("%s[%d]" % [at, i], "每行得是非空的稀有度下限表，比如 [1, 0]")
			out.append([])
			continue
		var clean: Array = []
		for v in row:
			var r := int(v)
			if r < 0 or r > 5:
				report.error("%s[%d]" % [at, i], "稀有度下限得在 0～5（现在 %d）" % r)
			clean.append(r)
		out.append(clean)
	return out


## 作者定的形状写成校验：概率在 0～1，**稀有度越高基础掉落率越低**（非递增），珍宝的稀有度得是真的稀有度、权重为正。
const BOUNTY_NODE_TYPES := ["elite", "core"]


static func _validate_drop_rule(rule: DropRule, report: ImportReport) -> void:
	_require_id(rule.id, "掉落规则", report)
	if rule.base_chance.is_empty():
		report.error("base_chance", "没有基础掉落率表")
	for i in rule.base_chance.size():
		var p := rule.base_chance[i]
		if p < 0.0 or p > 1.0:
			report.error("base_chance[%d]" % i, "概率应在 0～1 之间")
		if i > 0 and p > rule.base_chance[i - 1]:
			report.error("base_chance[%d]" % i, "稀有度 %d 的掉落率 %.2f 高于稀有度 %d 的 %.2f —— 越稀有该越难掉"
				% [i, p, i - 1, rule.base_chance[i - 1]])
	if rule.treasure_chance < 0.0 or rule.treasure_chance > 1.0:
		report.error("treasure_chance", "概率应在 0～1 之间")
	if rule.treasure_weights.is_empty():
		report.warn("treasure_weights", "没有珍宝档位，永远不掉珍宝")
	for key in rule.treasure_weights:
		var text := String(key)
		if not text.is_valid_int() or int(text) < 0:
			report.error("treasure_weights", "键 '%s' 不是稀有度（应为非负整数的字符串）" % text)
		elif not _canon_rarity_key(text):     # MOD-490：运行时按 str(档位) 查键，04 这类写法查不到
			report.error("treasure_weights", "键 '%s' 得写成 '%s'（不带前导零或正号）" % [text, str(int(text))])
		if float(rule.treasure_weights[key]) <= 0.0:
			report.error("treasure_weights", "稀有度 %s 的权重应为正" % text)
	if rule.treasure_tag == &"":
		report.error("treasure_tag", "珍宝得有个标签，不然不知道哪些道具算珍宝")
	for kind in rule.bounty_weights:     # 319：科技的额外奖励（合格道具够不够由测试按道具库查）
		var at := "bounty_weights.%s" % String(kind)
		if not BOUNTY_NODE_TYPES.has(String(kind)):
			report.error(at, "只认 elite / core")
		var w: Variant = rule.bounty_weights[kind]
		if not (w is Dictionary) or (w as Dictionary).is_empty():
			report.error(at, "得是「稀有度: 权重」，至少一档")
			continue
		for key in w:
			var text := String(key)
			if not text.is_valid_int() or int(text) < 0 or int(text) > 4:
				report.error(at, "键 '%s' 得是 0～4 的稀有度（首版不出神话）" % text)
			elif not _canon_rarity_key(text):     # MOD-492：同上，04 / 03 查不到，和 3 并存时那份权重悄悄失效
				report.error(at, "键 '%s' 得写成 '%s'（不带前导零或正号）" % [text, str(int(text))])
			elif float((w as Dictionary)[key]) <= 0.0:
				report.error(at, "稀有度 %s 的权重应为正" % text)


## MOD-490、492：稀有度键得是规范十进制（[method DropRule.treasure_weight] 等按 str(档位) 查）
static func _canon_rarity_key(text: String) -> bool:
	return text.is_valid_int() and str(int(text)) == text


## 比引擎严格：流派没有道具就组不出来，招牌道具得存在，档位不能为负。
static func _validate_enemy(def: EnemyDef, ctx: Context, report: ImportReport) -> void:
	_require_id(def.id, "敌人", report)
	if def.strength < 0:
		report.error("strength", "档位不能为负")
	if def.schools.is_empty():
		report.warn("schools", "没有流派，只会背通用道具")
	if def.loadout != null:
		_validate_loadout(def.loadout, "loadout", report)
	if not EnemyDef.SPECIES.has(def.species):
		report.error("species", "种族 '%s' 不认识（%s）" % [def.species, " / ".join(PackedStringArray(EnemyDef.SPECIES))])     # 212
	if def.element_body != &"" and not EnemyDef.ELEMENT_BODIES.has(def.element_body):
		report.error("element_body", "元素之躯 '%s' 不认识（%s）" % [def.element_body, " / ".join(PackedStringArray(EnemyDef.ELEMENT_BODIES))])     # 426
	if def.element_body_taken < 1.0:
		report.warn("element_body_taken", "元素之躯的倍率小于 1：另外两种元素反而打得少")
	for b in def.halved_buffs:     # AILMENT-01
		if def.immune_buffs.has(b):
			report.error("halved_buffs", "状态 '%s' 已经免疫，不用再减半" % b)
	for b in def.immune_buffs + def.halved_buffs:     # 210
		if not ctx.buffs.is_empty() and not ctx.buffs.has(b):
			report.error("immune_buffs", "找不到状态 '%s'" % b)
	for b in def.traits:     # HOUR-ENEMY-01
		if not ctx.run_buffs.is_empty() and not ctx.run_buffs.has(b):
			report.error("traits", "找不到一局 buff '%s'" % b)
	if not def.loot_filler.is_empty() and not def.is_wild():
		report.warn("loot_filler", "只有不是人的（魔兽 / 机关）才用替身；人照旧掷携带品")
	# 165：相邻组合 —— 每组至少两件道具 id
	for k in def.combos.size():
		if not (def.combos[k] is Array) or (def.combos[k] as Array).size() < 2:
			report.error("combos[%d]" % k, "一组相邻组合得是至少两件道具 id 的列表")
	if def.main_damage <= 0.0:
		report.error("main_damage", "主武器伤害倍率要大于 0")
	if def.carry_mult < 0.0:
		report.error("carry_mult", "携带倍率不能为负")
	_validate_builds(def, ctx, report)
	if ctx.items.is_empty():
		return
	for k in def.combos.size():
		if not (def.combos[k] is Array):
			continue
		var members: Array[ItemDef] = []
		for raw in def.combos[k]:
			var cid := StringName(String(raw))
			var at := "combos[%d]" % k
			if not ctx.items.has(cid):
				report.error(at, "找不到道具 '%s'" % cid)
			elif (ctx.items[cid] as ItemDef).is_bag:
				report.error(at, "'%s' 是个包 —— 包不进相邻组合" % cid)
			elif not def.allows_item(ctx.items[cid]):
				report.error(at, "'%s' 不带这个身份的任何标签（item_tags），挑不出来" % cid)
			else:
				members.append(ctx.items[cid])
		var linked := members.size() < 2
		for a in members:
			for b in members:
				if a != b and (EnemyPlacer._gives(a, b)):
					linked = true
		if not linked:
			report.warn("combos[%d]" % k, "这几件互相没有相邻加成：摆成一组只是挨着放")
	for s in def.schools:
		if ctx.items_tagged(s) == 0:
			report.error("schools", "流派 '%s' 没有任何道具带这个标签，组不出流派道具" % s)
	var sigs: Array = []
	for sid in def.signature:
		sigs.append(["signature", sid])
	for key in def.signature_by_strength:
		if not String(key).is_valid_int() or int(String(key)) < 0:
			report.error("signature_by_strength", "档位键 '%s' 得是非负整数" % String(key))
		var list = def.signature_by_strength[key]
		if not (list is Array):
			report.error("signature_by_strength.%s" % String(key), "得是道具 id 列表")
			continue
		for raw in list:
			sigs.append(["signature_by_strength.%s" % String(key), StringName(String(raw))])
	for sid in def.gold_signature:     # 365
		sigs.append(["gold_signature", sid])
	for fid in def.loot_filler:     # 210
		if not ctx.items.has(fid):
			report.error("loot_filler", "找不到道具 '%s'" % fid)
	for bid in def.loot_bonus:     # 388
		if not ctx.items.has(bid):
			report.error("loot_bonus", "找不到道具 '%s'" % bid)
	if def.trick != &"" and not FoeTrick.ALL.has(def.trick):     # HUNTER-02
		report.error("trick", "认不得的本事 '%s'（只认 %s）" % [def.trick, ", ".join(PackedStringArray(FoeTrick.ALL.keys()))])
	for oid in def.loot_chance:     # 394
		if not ctx.items.has(StringName(String(oid))):
			report.error("loot_chance", "找不到道具 '%s'" % oid)
		var ch: Variant = def.loot_chance[oid]
		if not (ch is float or ch is int) or float(ch) <= 0.0 or float(ch) > 1.0:
			report.error("loot_chance.%s" % oid, "几率得在 0～1 之间（不含 0）")
	for pair in sigs:
		var at: String = pair[0]
		var sid: StringName = pair[1]
		if not ctx.items.has(sid):
			report.error(at, "找不到招牌道具 '%s'" % sid)
		elif (ctx.items[sid] as ItemDef).is_bag:
			report.error(at, "招牌道具 '%s' 是个包 —— 敌人的棋盘不放包" % sid)
		elif (ctx.items[sid] as ItemDef).is_sealed():
			report.error(at, "招牌道具 '%s' 已封存" % sid)
		elif not def.allows_item(ctx.items[sid]):
			report.error(at, "招牌道具 '%s' 不带这个身份的任何标签（item_tags）" % sid)
	# 087：身份标签得真的圈得住东西，而且圈里得有会打的
	if not def.item_tags.is_empty():
		var any := 0
		var weapons := 0
		for id in ctx.items:
			var d := ctx.items[id] as ItemDef
			if d == null or d.is_bag or d.is_sealed() or not def.allows_item(d):
				continue
			any += 1
			if d.tags.has(&"weapon") or (def.is_wild() and _wild_attacks(d)):     # 212：魔兽的器官自己出手
				weapons += 1
		if any == 0:
			report.error("item_tags", "没有任何道具带这些身份标签，组不出东西")
		elif weapons == 0:
			report.warn("item_tags", "身份标签圈住的道具里没有武器：这个敌人不会出手")


## 211：套路 —— id 不空不重、档位区间合法、quality 只认 good / bad；有道具库时每件得存在、不是包、没封存、身份圈得住
static func _validate_builds(def: EnemyDef, ctx: Context, report: ImportReport) -> void:
	var seen := {}
	for k in def.builds.size():
		var b := def.builds[k]
		var at := "builds[%d]" % k
		if b == null:
			report.error(at, "套路为空")
			continue
		if b.id == &"":
			report.error(at + ".id", "套路得有 id")
		elif seen.has(b.id):
			report.error(at + ".id", "套路 '%s' 重复" % b.id)
		seen[b.id] = true
		if b.strength.x < 0 or b.strength.y < b.strength.x:
			report.error(at + ".strength", "档位区间应为 [min, max] 且 0 ≤ min ≤ max")
		if not EnemyBuild.QUALITIES.has(b.quality):
			report.error(at + ".quality", "只认 good / bad，写的是 '%s'" % b.quality)
		if b.weight <= 0.0:
			report.error(at + ".weight", "权重应为正")
		if b.items.is_empty():
			report.error(at + ".items", "套路至少一件道具")
		if ctx.items.is_empty():
			continue
		for bid in b.items:
			if not ctx.items.has(bid):
				report.error(at + ".items", "找不到道具 '%s'" % bid)
				continue
			var d := ctx.items[bid] as ItemDef
			if d.is_bag:
				report.error(at + ".items", "'%s' 是个包 —— 包由档位表给" % bid)
			elif d.is_sealed():
				report.error(at + ".items", "'%s' 已封存" % bid)
			elif not def.allows_item(d):
				report.error(at + ".items", "'%s' 不带这个身份的任何标签（item_tags）" % bid)


## 212：这件在魔兽身上会不会自己出手（wild 面里有直接伤害）
static func _wild_attacks(d: ItemDef) -> bool:
	var profile := BattleCompiler.profile_of(d, true)
	if profile == null:
		return false
	for r in profile.rules:
		for e in (r as AbilityRule).effects if r != null else []:
			if e is DealDamage:
				return true
	return false


static func _validate_loadout(rule: EnemyLoadout, at: String, report: ImportReport) -> void:
	if rule.school_share < 0.0 or rule.school_share > 1.0:
		report.error(at + ".school_share", "份额应在 0～1 之间")
	if rule.min_school < 0:
		report.error(at + ".min_school", "不能为负")
	if rule.build_chance < 0.0 or rule.build_chance > 1.0:
		report.error(at + ".build_chance", "概率应在 0～1 之间")
	if rule.bad_build_mult < 0.0:
		report.error(at + ".bad_build_mult", "不能为负")


## 池：条目指向存在的敌人、档位表不空不重、每条规则都在。
static func _validate_enemy_pool(pool: EnemyPool, ctx: Context, report: ImportReport) -> void:
	_require_id(pool.id, "敌人池", report)
	if pool.entries.is_empty():
		report.error("entries", "池里一个敌人都没有")
	if pool.tiers.is_empty():
		report.error("tiers", "没有档位表，不知道该背几件")
	if pool.strength_rule == null:
		report.error("strength_rule", "没有档位规则，不知道哪个点该多强")
	if pool.loadout == null:
		report.error("loadout", "没有默认组装规则")
	else:
		_validate_loadout(pool.loadout, "loadout", report)
	if pool.combat_types.is_empty():
		report.error("combat_types", "没有一种节点类型放敌人")
	var seen := {}
	for i in pool.tiers.size():
		var t := pool.tiers[i]
		var at := "tiers[%d]" % i
		if t == null:
			report.error(at, "档位为空")
			continue
		if seen.has(t.strength):
			report.error(at, "档位 %d 重复" % t.strength)
		seen[t.strength] = true
		if t.item_count.x < 1 or t.item_count.y < t.item_count.x:
			report.error(at + ".item_count", "件数范围应为 [min, max] 且 min ≥ 1")
		if t.board.x < 1 or t.board.y < 1:
			report.error(at + ".board", "棋盘至少 1×1")
	for i in pool.entries.size():
		var e := pool.entries[i]
		var at := "entries[%d]" % i
		if e == null:
			report.error(at, "条目为空")
			continue
		if e.weight <= 0.0:
			report.error(at + ".weight", "权重应为正")
		if e.hunter_hp <= 0.0:
			report.error(at + ".hunter_hp", "倍数应为正")
		for nt in e.node_types:
			if not pool.combat_types.has(nt):
				report.error(at + ".node_types", "'%s' 不在池的 combat_types 里，永远不会出现" % nt)
		if not ctx.enemies.is_empty() and not ctx.enemies.has(e.enemy):
			report.error(at + ".enemy", "找不到敌人 '%s'（已知：%s）" % [e.enemy, ", ".join(ctx.enemies.keys())])
		elif ctx.enemies.has(e.enemy) and not ctx.items.is_empty():
			_warn_build_caps(ctx.enemies[e.enemy] as EnemyDef, pool, at, ctx, report)


## 211（4.5）：套路里超出档位稀有度上限的件照样带（套路是设计者写的），这里提醒一句
static func _warn_build_caps(def: EnemyDef, pool: EnemyPool, at: String, ctx: Context, report: ImportReport) -> void:
	var rule := def.loadout if def.loadout != null else pool.loadout
	for b in def.builds:
		if b == null:
			continue
		for st in range(b.strength.x, b.strength.y + 1):
			var tier := pool.tier_of(st)
			var cap := EnemyPlacer.rarity_cap_of(rule, tier)
			if cap < 0:
				continue
			for bid in b.items:
				var d := ctx.items.get(bid) as ItemDef
				if d != null and d.rarity > cap:
					report.warn(at + ".enemy", "%s 的套路 %s 在档位 %d 带了 '%s'（稀有度 %d > 上限 %d）：照样带" % [def.id, b.id, st, bid, d.rarity, cap])


## 批量导入完才能查跨文件引用。只从明确的首图沿后继走，孤立环也不能漏。
static func validate_main_route(chapters: Dictionary, report: ImportReport) -> void:
	var route := {}
	var start := &""
	for ch: ChapterDef in chapters.values():
		if ch.main_role == &"" and ch.main_successor == &"":
			continue
		if ch.profile != &"" or ch.hidden_by_unlock != &"" or ch.main_role not in [&"entry", &"stage"]:
			report.error("main_role", "%s 不是合法的正式主图" % ch.id)
			continue
		route[ch.id] = ch.main_successor
		if ch.main_role == &"entry":
			if start != &"":
				report.error("main_role", "正式主图只能有一个入口")
			start = ch.id
	if route.is_empty():
		return
	var seen := {}
	while start != &"":
		if seen.has(start) or not route.has(start):
			report.error("main_successor", "主图后继成环或不存在：%s" % start)
			return
		seen[start] = true
		start = route[start]
	if seen.size() != route.size():
		report.error("main_role", "存在没有入口的正式主图")


## 章节（M3-5）。结构和道具完全不同，走的却是同一条 _fill ——
## 这是「导入器不认识具体类型」的第一次真实检验。
static func import_chapter(data: Dictionary, ctx: Context, report: ImportReport) -> ChapterDef:
	var def := ChapterDef.new()
	_fill(def, data, "", ctx, report)
	_validate_chapter(def, ctx, report)
	ctx.chapters[def.id] = def
	for type in def.chapter_events:     # 303：章节另加的事件
		var table = def.chapter_events[type]
		if not (table is Dictionary):
			report.error("chapter_events", "'%s' 下该是 {事件 id: 权重}" % type)
			continue
		for eid in table:
			if float(table[eid]) < 0.0:
				report.error("chapter_events", "'%s' 里 '%s' 的权重不能为负" % [type, eid])
			if not ctx.events.is_empty() and not ctx.events.has(StringName(String(eid))):
				report.error("chapter_events", "'%s' 里找不到事件 '%s'" % [type, eid])
	for i in def.rules.size():     # 112：规则卡也认 {item:} {enemy:}
		check_text_refs(def.rules[i], "rules[%d]" % i, ctx, report)
	for lang in UiText.LANGS:
		if lang == "zh" or def.rules.is_empty():
			continue
		var lines: Variant = def.rule_texts.get(lang, null)
		if not lines is Array or (lines as Array).size() != def.rules.size() or not (lines as Array).all(func(x: Variant) -> bool: return x is String and x != ""):
			report.warn("rule_texts", "本图规则卡缺 '%s'：得和中文一样 %d 条" % [lang, def.rules.size()])
			continue
		for i in def.rules.size():
			check_text_refs(lines[i], "rule_texts.%s[%d]" % [lang, i], ctx, report)
	return def


## 比引擎严格：地图来源得真的能拿出图来。生成器没登记、预设文件不在，都是内容错误。
## 283：每章（随机图）的材料节点总数下限
const MIN_MATERIAL_NODES := 2


static func _validate_chapter(def: ChapterDef, ctx: Context, report: ImportReport) -> void:
	_require_id(def.id, "章节", report)
	for k in def.coaches:
		if not ChapterDef.COACH_KINDS.has(StringName(String(k))):
			report.error("coaches", "认不得的教程屏「%s」（只认 %s）" % [k, ", ".join(ChapterDef.COACH_KINDS)])
	if def.difficulty < 0:
		report.error("difficulty", "难度不能为负")
	if def.enemy_pool != &"" and not ctx.pools.is_empty() and not ctx.pools.has(def.enemy_pool):
		report.error("enemy_pool", "找不到敌人池 '%s'（已知：%s）" % [def.enemy_pool, ", ".join(ctx.pools.keys())])
	if def.drop_rule != &"" and not ctx.drop_rules.is_empty() and not ctx.drop_rules.has(def.drop_rule):
		report.error("drop_rule", "找不到掉落规则 '%s'（已知：%s）" % [def.drop_rule, ", ".join(ctx.drop_rules.keys())])
	if def.bag_pool != &"" and not ctx.bag_pools.is_empty() and not ctx.bag_pools.has(def.bag_pool):
		report.error("bag_pool", "找不到包池 '%s'（已知：%s）" % [def.bag_pool, ", ".join(ctx.bag_pools.keys())])     # 209
	if def.boss_ticket != &"" and not ctx.items.is_empty():     # 285：核心 BOSS 必掉的券
		var tk: ItemDef = ctx.items.get(def.boss_ticket, null)
		if tk == null or not tk.is_ticket():
			report.error("boss_ticket", "'%s' 不是券（得是带 ticket 标签的道具）" % def.boss_ticket)
	for raw in def.map_drops:     # UNIQUE-01：专属掉落
		if not ctx.items.is_empty() and not ctx.items.has(StringName(String(raw))):
			report.error("map_drops", "找不到道具 '%s'" % raw)
		var row = def.map_drops[raw]
		if not (row is Dictionary):
			report.error("map_drops.%s" % raw, "得是 {elite / core: 概率}")
			continue
		for k in row:
			if String(k) not in ["elite", "core"] or float(row[k]) < 0.0 or float(row[k]) > 1.0:
				report.error("map_drops.%s.%s" % [raw, k], "只认 elite / core，概率 0～1")
	if def.carry_rule != &"" and not ctx.carry_rules.is_empty() and not ctx.carry_rules.has(def.carry_rule):
		report.error("carry_rule", "找不到携带规则 '%s'（已知：%s）" % [def.carry_rule, ", ".join(ctx.carry_rules.keys())])
	if def.encumbrance_rules != &"" and not ctx.encumbrance_rules.is_empty() and not ctx.encumbrance_rules.has(def.encumbrance_rules):
		report.error("encumbrance_rules", "找不到负重规则 '%s'（已知：%s）" % [def.encumbrance_rules, ", ".join(ctx.encumbrance_rules.keys())])
	if def.node_rules != &"" and not ctx.node_rules.is_empty() and not ctx.node_rules.has(def.node_rules):
		report.error("node_rules", "找不到节点规则 '%s'（已知：%s）" % [def.node_rules, ", ".join(ctx.node_rules.keys())])
	if def.chest_skin != &"" and not ctx.chest_skins.is_empty() and not ctx.chest_skins.has(def.chest_skin):
		report.warn("chest_skin", "找不到宝箱皮肤 '%s'（画占位；已知：%s）" % [def.chest_skin, ", ".join(ctx.chest_skins.keys())])
	if def.map_skin != &"" and not FileAccess.file_exists("res://assets/maps/%s.png" % def.map_skin):
		report.warn("map_skin", "找不到地图底图 assets/maps/%s.png（照旧石板底）" % def.map_skin)
	if def.economy_rules != &"" and not ctx.economy_rules.is_empty() and not ctx.economy_rules.has(def.economy_rules):
		report.error("economy_rules", "找不到经济规则 '%s'（已知：%s）" % [def.economy_rules, ", ".join(ctx.economy_rules.keys())])
	for i in def.presets.size():     # 切片 v6.14 B02：点名的预设套得是预设
		var lo: LoadoutDef = ctx.loadouts.get(def.presets[i], null)
		if not ctx.loadouts.is_empty() and (lo == null or not lo.preset):
			report.error("presets[%d]" % i, "找不到预设套 '%s'" % def.presets[i])
	for i in def.characters.size():
		if not ctx.characters.is_empty() and not ctx.characters.has(def.characters[i]):
			report.error("characters[%d]" % i, "找不到角色 '%s'（已知：%s）" % [def.characters[i], ", ".join(ctx.characters.keys())])
	if def.local_hunter != &"" and not ctx.enemies.is_empty() and not ctx.enemies.has(def.local_hunter):     # HUNTER-02
		report.error("local_hunter", "找不到敌人 '%s'" % def.local_hunter)
	for i in def.local_items.size():     # HOUR-ITEM-01：章节特产得存在、得标「不进随机来源」（没标的本来就到处出，写这里没意义）
		var lid := def.local_items[i]
		if not ctx.items.is_empty() and not ctx.items.has(lid):
			report.error("local_items[%d]" % i, "找不到道具 '%s'" % lid)
		elif ctx.items.has(lid) and not (ctx.items[lid] as ItemDef).is_no_random_source():
			report.error("local_items[%d]" % i, "'%s' 没标 no_random_source，本来就进所有随机来源" % lid)
	# 088：开局发的特殊道具得存在、得是特殊道具
	for i in def.starting_belt.size():
		check_belt_ref(def.starting_belt[i], "starting_belt[%d]" % i, ctx, report)
	for i in def.starting_keepsakes.size():
		var kid := def.starting_keepsakes[i]
		if not ctx.items.is_empty() and not ctx.items.has(kid):
			report.error("starting_keepsakes[%d]" % i, "找不到特殊道具 '%s'" % kid)
		elif ctx.items.has(kid) and not (ctx.items[kid] as ItemDef).is_keepsake():
			report.error("starting_keepsakes[%d]" % i, "'%s' 不是特殊道具（没有 keepsake 标签）" % kid)
	# 091：本图规则卡最多三条（作者定：≤ 3 条，一页看完）
	if def.rules.size() > 3:
		report.warn("rules", "本图规则卡写了 %d 条，作者定的是最多 3 条" % def.rules.size())
	if def.map_source == null:
		report.error("map_source", "章节必须有地图来源（随机生成或载入预设）")
		return
	var src := def.map_source
	match src.mode:
		MapSource.Mode.PRESET:
			if src.preset_path == "" or not FileAccess.file_exists(src.preset_path):
				report.error("map_source.preset_path", "找不到预设地图 '%s'" % src.preset_path)
		_:
			if not MapGeneratorRegistry.has(src.generator_id):
				report.error("map_source.generator_id", "没有登记过的生成器 '%s'（已登记：%s）"
					% [src.generator_id, ", ".join(MapGeneratorRegistry.ids())])
			elif src.generator_config == null:
				report.error("map_source.generator_config", "随机生成得有一份生成器配置")
			else:
				# 造一个生成器看它认不认这份配置 —— 装错类的配置到开局才炸，那时离文件已经很远了
				var gen := MapGeneratorRegistry.create(src.generator_id)
				var probe := gen.default_config() if gen != null else null
				if probe != null and ContentSchema.class_name_of(probe) != ContentSchema.class_name_of(src.generator_config):
					report.error("map_source.generator_config", "生成器 '%s' 要的是 %s，给的是 %s"
						% [src.generator_id, ContentSchema.class_name_of(probe),
							ContentSchema.class_name_of(src.generator_config)])
				# 283：地图就是倾向 —— 每章（随机图）都得写自己的材料节点，至少 MIN_MATERIAL_NODES 个
				# 414：稀有资源点（符文堆）不保底，不算数
				var rules := ContentPaths.load_asset("node_rules", String(def.node_rules)) as NodeRules if def.node_rules != &"" else null
				var skip: Array = RareNodes.rare_kinds(rules)
				var mats := int(src.generator_config.call("material_node_count", skip)) if src.generator_config.has_method("material_node_count") else 0
				if mats < MIN_MATERIAL_NODES:
					report.warn("map_source.generator_config", "材料节点一共 %d 个，每章至少 %d 个（283：地图自带材料，出征页不再选倾向）" % [mats, MIN_MATERIAL_NODES])


## BAG-PACK-01：[member ItemDef.pack] 的字段、格子和档位
static func _check_pack(def: ItemDef, report: ImportReport) -> void:
	var kind := String(def.pack.get("kind", ""))
	if not PackRules.KINDS.has(kind):
		report.error("pack.kind", "认不得的包（%s）" % " / ".join(PackRules.KINDS))
		return
	if not def.is_bag:
		report.error("pack.kind", "得是包")
	for k in def.pack:
		if String(k) != "kind" and not (PackRules.FIELDS[kind] as Array).has(String(k)):
			report.error("pack.%s" % k, "%s 没有这个字段" % kind)
	var cells: Array = def.pack.get("cells", [])
	if kind == PackRules.MIRROR:
		for pair in def.pack.get("pairs", []):
			if not pair is Array or (pair as Array).size() != 2:
				report.error("pack.pairs", "每对写两格")
				return
			cells = cells + (pair as Array)
	if kind in [PackRules.MIRROR, PackRules.RIFT]:
		if cells.is_empty():
			report.error("pack.cells", "至少指定一格")
		for c in cells:
			if not c is Array or (c as Array).size() != 2 or def.shape == null or not def.shape.cells_rotated(0).has(Vector2i(int(c[0]), int(c[1]))):
				report.error("pack.cells", "%s 不在这只包上" % str(c))
		if int(def.pack.get("haste", 0)) < 0:
			report.error("pack.haste", "不能是负数")
	elif kind == PackRules.PATCH:
		var steps: Array = def.pack.get("steps", [])
		if steps.is_empty() or steps.any(func(s: Variant) -> bool: return not s is Array or (s as Array).size() != 2 or int(s[0]) < 1 or int(s[1]) < 1):
			report.error("pack.steps", "每档写 [几类, 护甲]，都是正数")
	elif kind == PackRules.SHUTTLE:
		if def.shape == null or def.shape.size_rotated(0) != Vector2i(3, 2) or def.cell_count() != 6:
			report.error("pack.kind", "穿梭匣得是 3×2（左一列、右两列）")
	elif kind == PackRules.RACK:
		if def.shape == null:
			report.error("pack.kind", "轮转架得有形状")
	elif kind == OddBags.WELL:
		var hole: Variant = def.pack.get("hole")
		if not hole is Array or (hole as Array).size() != 4 or int(hole[2]) < 1 or int(hole[3]) < 1 or def.shape == null:
			report.error("pack.hole", "写 [x, y, 宽, 高]")
		else:
			var box := Rect2i(int(hole[0]), int(hole[1]), int(hole[2]), int(hole[3])).grow(1)
			for y in range(box.position.y, box.end.y):
				for x in range(box.position.x, box.end.x):
					if not def.shape.cells.has(Vector2i(x, y)):
						report.error("pack.hole", "洞和它外面一圈都得在包上")
						return
		if int(def.pack.get("sides", 0)) < 1 or int(def.pack.get("sides", 0)) > OddBags.SIDES:
			report.error("pack.sides", "一到四边")
	else:
		for k: String in PackRules.FIELDS[kind]:
			if int(def.pack.get(k, 0)) < 1:
				report.error("pack.%s" % k, "得是正整数")


## 比引擎严格（10.3）：引擎能接受的半成品，这里一律拒绝。
static func _validate_item(def: ItemDef, report: ImportReport) -> void:
	_require_id(def.id, "物品", report)
	if def.shape == null:
		report.error("shape", "物品必须有形状")
	elif not def.shape.is_valid():
		report.error("shape", "形状非法：为空或有重复格")
	if def.rarity < 0:
		report.error("rarity", "稀有度不能为负")

	if not def.is_bag:
		if not def.bag_accept_tags.is_empty():
			report.warn("bag_accept_tags", "不是包，准入标签不会生效")
		if not def.bag_mods.is_empty():
			report.warn("bag_mods", "不是包，包体效果不会生效")
		if def.bag_wear_free or def.bag_wear_save_chance > 0.0 or def.bag_value_mult != 1.0 or def.bag_weight_mult != 1.0 or def.bag_amount_mult != 1.0 or def.bag_give_mult != 1.0 or def.bag_extra_uses != 0 or def.bag_entrust_uses != 0 or def.bag_sacrifice or def.bag_homing or not def.bag_target_tags.is_empty() or not def.bag_solo.is_empty() or def.bag_exhibit or def.bag_new_place_every != 0:
			report.warn("bag_wear_free", "不是包，包体效果不会生效")     # 209：三个包体字段同一句
	elif def.bag_value_mult < 0.0 or def.bag_weight_mult < 0.0 or def.bag_amount_mult < 0.0 or def.bag_give_mult < 0.0:
		report.error("bag_value_mult", "倍率不能为负")
	if def.bag_new_place_every < 0 or def.bag_new_place_every == 1:
		report.error("bag_new_place_every", "写 0（没有）或至少 2")     # PAGES-01
	if def.bag_extra_uses < 0:
		report.error("bag_extra_uses", "多用次数不能为负")
	if def.bag_entrust_uses < 0:
		report.error("bag_entrust_uses", "远程托付次数不能为负")     # P06-1
	if def.bag_homing and not def.is_unique():
		report.error("bag_homing", "回包架的包要带 unique（每档唯一、不卖、不当材料）")     # P06-2
	if def.bag_escape and not def.is_bag:
		report.error("bag_escape", "只有包能当逃生袋")     # ESCAPE-BAG-01
	if not def.haul.is_empty():     # BAG-HAUL-01
		var hk := String(def.haul.get("kind", ""))
		if not HaulRelief.KINDS.has(hk):
			report.error("haul.kind", "认不得的搬货器具（rack / strap / return / escort）")
		elif (hk == HaulRelief.STRAP) == def.is_bag:
			report.error("haul.kind", "运输架、折返包、护送夹袋得是包；肩带不能是包")
		for k in def.haul:
			if String(k) == "kind":
				continue
			var v = def.haul[k]
			if not ["cut", "count", "tolerance", "free"].has(String(k)):
				report.error("haul.%s" % k, "认不得的字段（cut / count / tolerance / free）")
			elif not (v is int or v is float) or float(v) != floorf(float(v)) or float(v) < 0.0:
				report.error("haul.%s" % k, "得是非负整数")
	if not def.pack.is_empty():     # BAG-PACK-01
		_check_pack(def, report)
	for k in def.bag_solo:     # P04 孤王行囊
		if not ItemAffixes.STATS.has(StringName(String(k))):
			report.error("bag_solo.%s" % k, "认不得的主属性（damage / block / max_armor）")
		elif not (def.bag_solo[k] is int or def.bag_solo[k] is float) or float(def.bag_solo[k]) != floorf(float(def.bag_solo[k])) or float(def.bag_solo[k]) < 0.0:
			report.error("bag_solo.%s" % k, "每格的量得是非负整数")
	if def.bag_wear_save_chance < 0.0 or def.bag_wear_save_chance > 1.0:
		report.error("bag_wear_save_chance", "概率要在 0 到 1 之间")

	if def.combat != null:
		for i in def.combat.rules.size():
			var r := def.combat.rules[i] as AbilityRule
			var at := "combat.rules[%d]" % i
			if r == null:
				report.error(at, "规则为空")
				continue
			if r.trigger == null:
				report.error(at + ".trigger", "规则必须有时机")
			if r.cadence == null:
				report.error(at + ".cadence", "规则必须有频率")
			if r.effects.is_empty():
				report.warn(at + ".effects", "规则没有任何效果，触发了也什么都不做")

	if def.adjacency != null:
		var ap := def.adjacency
		if not ap.grant_cells.is_empty() and ap.grant_mods.is_empty() and ap.grant_rules.is_empty() and ap.grant_push <= 0.0 and ap.grant_early <= 0.0 and not ap.grant_link:
			report.warn("adjacency.grant", "标了增益格却没有加成也没有附加规则，不会点亮任何东西")
		if not ap.grant_rules.is_empty() and ap.grant_cells.is_empty():
			report.warn("adjacency.grant_rules", "写了附加规则却没有增益格，挂不到任何邻居身上")
		validate_attached_rules(ap.grant_rules, "adjacency.grant_rules", report)
		# 171：晶石座是装载格（load_cells），受益格自己得给东西
		if not ap.receive_cells.is_empty() and ap.receive_mods.is_empty() and ap.receive_rules.is_empty():
			report.warn("adjacency.receive", "标了受益格却没有加成也没有受益规则（晶石座用装载格）")
		if not ap.receive_rules.is_empty() and ap.receive_cells.is_empty():
			report.warn("adjacency.receive_rules", "写了受益规则却没有受益格，永远挂不上")
		validate_attached_rules(ap.receive_rules, "adjacency.receive_rules", report, false)
		validate_attached_rules(ap.feed_rules, "adjacency.feed_rules", report, false)     # 148：供给的规则挂到宿主身上、跑在宿主身上，同受益规则（时机不限，不许 costs）
		if not ap.feed_filter.is_empty() and not ap.has_feed():
			report.warn("adjacency.feed_filter", "写了「只供给」却没有供给的加成或规则")
		_warn_overlapping_markers(def, report)
	_validate_wear(def, report)
	_validate_growth(def, report)


## 207（作者定）：生长是自然之神的东西 —— 只许写在带 `faith` + `faith:nature` 的道具上；至少一阶，每阶至少走 1 步，锁只能是那三种；
## 规则同信仰加成：不许 costs、要有频率
static func _validate_growth(def: ItemDef, report: ImportReport) -> void:
	var g := def.growth
	if g == null:
		return
	if g.runs_on_honor():
		# 256：靠军功长的（军功牌）不限信仰；各阶的 after 是累计军功点，一阶比一阶多
		for k in range(1, g.stages.size()):
			if g.stages[k] != null and g.stages[k - 1] != null and g.stages[k].after <= g.stages[k - 1].after:
				report.error("growth.stages[%d].after" % k, "军功是累计的：这一阶的点数得比上一阶多")
		for k in g.honor_by_type:
			if int(g.honor_by_type[k]) < 0:
				report.error("growth.honor_by_type", "军功点不能是负数")
	elif not def.has_faith() or def.faith_tag() != GrowthProfile.FAITH_TAG:
		report.error("growth", "生长是自然之神的东西：只许写在带 faith 与 %s 标签的道具上" % GrowthProfile.FAITH_TAG)
	if def.is_bag:
		report.error("growth", "包不会长")
	if g.stages.is_empty():
		report.error("growth.stages", "至少写一阶")
	for k in g.stages.size():
		var st := g.stages[k]
		var at := "growth.stages[%d]" % k
		if st == null:
			report.error(at, "空的一阶")
			continue
		if st.after < 1:
			report.error(at + ".after", "每阶至少要走 1 步")
		if not _string_choices(st, "lock").has(st.lock):
			report.error(at + ".lock", "锁只能是 %s" % " / ".join(_string_choices(st, "lock")))
		if st.bonus_count > st.bonus_pool.size():
			report.error(at + ".bonus_count", "额外效果池只有 %d 条，抽不出 %d 条" % [st.bonus_pool.size(), st.bonus_count])
		if not st.bonus_pool.is_empty() and st.bonus_count == 0:
			report.warn(at + ".bonus_count", "写了额外效果池却一条都不抽")
		var groups: Array = [[at + ".rules", st.rules]]
		for j in st.bonus_pool.size():
			var b := st.bonus_pool[j]
			if b == null:
				report.error("%s.bonus_pool[%d]" % [at, j], "空的额外效果")
			elif b.mods.is_empty() and b.rules.is_empty():
				report.error("%s.bonus_pool[%d]" % [at, j], "额外效果得有修饰或规则")
			else:
				groups.append(["%s.bonus_pool[%d].rules" % [at, j], b.rules])
		for gr in groups:
			var rules: Array = gr[1]
			for i in rules.size():
				var rule := rules[i] as AbilityRule
				var rat := "%s[%d]" % [gr[0], i]
				if rule == null:
					report.error(rat, "空的规则")
				elif not rule.costs.is_empty():
					report.error(rat + ".costs", "生长给的规则不能有消耗")
				elif rule.cadence == null:
					report.error(rat + ".cadence", "规则必须有频率")
		if k > 0 and st.locks_item() == false and g.stages[k - 1] != null and g.stages[k - 1].locks_item():
			report.warn(at + ".lock", "上一阶扎了根，这一阶不锁：长到这一阶根会松开，确定吗")


## 148：耐久要有正的次数（147 的随身道具 160 补一搬出了道具库，校验跟着搬到 [method import_belt_skill]）
## 212：wild 写在包上没意义（包不进魔兽的棋盘：魔兽没有包）
static func _validate_wild(def: ItemDef, report: ImportReport) -> void:
	if def.is_bag and (def.wild != null or not def.wild_applies.is_empty()):
		report.warn("wild", "「%s」是包：魔兽没有包，wild 不会用到" % def.id)


static func _validate_wear(def: ItemDef, report: ImportReport) -> void:
	if def.wear != null and def.wear.max_charges <= 0:
		report.error("wear.max_charges", "耐久至少 1 次")


## 标记格压在自己轮廓上时提醒。
##
## [b]不是错误，但一定是死数据。[/b] 编译器点亮邻居时会跳过 holder 自己
## （见 BattleCompiler._lit_neighbors 里的 `other == holder.uid`），
## 所以这种格子永远点不亮 —— 既不报错也不生效，是最难自查的一类配置。
##
## 画板已经不让点在自己身上了，但手写的 JSON 和早先存下来的数据还会有。
static func _warn_overlapping_markers(def: ItemDef, report: ImportReport) -> void:
	if def.shape == null or not def.shape.is_valid():
		return
	var own := {}
	for c in def.shape.cells_rotated(0):
		own[c] = true
	for pair in [["grant", def.adjacency.grant_cells], ["receive", def.adjacency.receive_cells], ["load", def.adjacency.load_cells]]:
		for c in pair[1]:
			if own.has(c):
				report.warn(
					"adjacency.%s_cells" % pair[0],
					"标记格 (%d, %d) 压在物品自己的格子上，永远点不亮 —— 标记格要在轮廓之外"
						% [(c as Vector2i).x, (c as Vector2i).y]
				)
#endregion


#region 通用填充
## 153 + 补充一：`armor` 这个键在两步改名前后意思不同（旧 = 固定减伤，新 = 防具给的那层资源），
## 所以 `base_stats.armor` / `stat_scale.armor` **报错**，不猜是哪个；旧名 `max_shield` 和资源键 `shield` 也报错
static func _reject_old_names(data: Dictionary, path: String, report: ImportReport) -> Dictionary:
	var out := data
	for key in ["base_stats", "stat_scale"]:
		var d = data.get(key, null)
		if not d is Dictionary or not ((d as Dictionary).has("armor") or (d as Dictionary).has("max_shield")):
			continue
		var kept := (d as Dictionary).duplicate()     # 报了错的键不留在表里
		if kept.erase("armor"):
			report.error(_join(path, key + ".armor"), "armor 不能写在这里：原来的固定减伤改写 block（格挡，只给盾）；防具给的那层写 max_armor（护甲上限，153 补充一）")
		if kept.erase("max_shield"):
			report.error(_join(path, key + ".max_shield"), "max_shield 已改名 max_armor（护盾改叫护甲，153 补充一）")
		out = out.duplicate()
		out[key] = kept
	for key in data:
		var v = data[key]
		if v is String and (v == "max_shield" or (v == "shield" and String(key) in ["resource_key", "resource", "res"])):
			report.error(_join(path, String(key)), "%s 已改名 %s（护盾改叫护甲，153 补充一）" % [v, "max_armor" if v == "max_shield" else "armor"])
		elif v is String and v == "armor" and String(key) == "stat":
			report.error(_join(path, String(key)), "armor 不是属性：固定减伤写 block（格挡，只给盾），护甲上限写 max_armor（153 补充一）")
	return out


## 按反射把 [param data] 的每个键写进 [param obj]。
##
## 未知键**报错而不是忽略** —— 打错一个字段名却静默生效为默认值，
## 是内容作者最难自查的一类问题，报出来才有得改。
static func _fill(
	obj: Object, data: Dictionary, path: String, ctx: Context, report: ImportReport
) -> void:
	var props := {}
	for p in ContentSchema.properties_of(obj):
		props[String(p["name"])] = p
	# 146：记住正在填 buff / 构件，里面的规则不许引用构件
	var in_buff := obj is BuffDef and ctx != null
	var in_part := obj is RulePartDef and ctx != null
	if in_buff:
		ctx.buff_depth += 1
	if in_part:
		ctx.part_depth += 1
	data = _reject_old_names(data, path, report)

	for key in data:
		var at := _join(path, String(key))
		if key == "type":
			continue  # 由调用方消费，用来决定造哪个类
		if not props.has(String(key)):
			report.error(at, "未知字段（可用：%s）" % ", ".join(props.keys()))
			continue
		var prop: Dictionary = props[String(key)]
		var coerced = _coerce(prop, obj.get(prop["name"]), data[key], at, ctx, report)
		if coerced != null:
			obj.set(prop["name"], coerced)
	if in_buff:
		ctx.buff_depth -= 1
	if in_part:
		ctx.part_depth -= 1
	# 104（作者定）：暴击的加成一律加算 —— 作用于它们的修饰只能是 ADD
	if obj is StatModifier and BattleStats.additive_only((obj as StatModifier).stat) and (obj as StatModifier).is_mult():
		report.error(path, "%s 只接受加算（mode = ADD）；不能写乘算" % (obj as StatModifier).stat)
	_percent_in(obj, path, report)


## 作者反馈：暴击率 / 暴击伤害这类百分比属性，作者数据按百分数写（20 = 20%），导入时 ÷100 存成运行时的小数。
## 管两处：加算的属性修饰的 amount、基础属性表（`base_stats`）里这类键的值。导出时 [ContentExporter] 乘回去
static func _percent_in(obj: Object, path: String, report: ImportReport) -> void:
	if obj is StatModifier:
		var m := obj as StatModifier
		if not m.is_mult() and BattleStats.is_percent(m.stat):
			_warn_tiny_percent(m.amount, _join(path, "amount"), m.stat, report)
			m.amount = BattleStats.from_percent(m.amount)
		return
	var stats = obj.get("base_stats") if "base_stats" in obj else null
	if not (stats is Dictionary):
		return
	for key in (stats as Dictionary).keys():
		var v = stats[key]
		if (v is float or v is int) and BattleStats.is_percent(StringName(String(key))):
			_warn_tiny_percent(float(v), _join(path, "base_stats." + String(key)), StringName(String(key)), report)
			stats[key] = BattleStats.from_percent(float(v))


static func _warn_tiny_percent(v: float, at: String, stat: StringName, report: ImportReport) -> void:
	if v != 0.0 and absf(v) < 1.0:
		report.warn(at, "%s 按百分数写（20 = 20%%）：%s 只有 %s%%，是不是写成了小数" % [stat, str(v), str(v)])


static func _join(path: String, key: String) -> String:
	return key if path == "" else path + "." + key


static func _coerce(
	prop: Dictionary, current: Variant, value: Variant,
	path: String, ctx: Context, report: ImportReport
) -> Variant:
	var type := int(prop["type"])
	match type:
		TYPE_BOOL:
			if value is bool:
				return value
			report.error(path, "应为布尔值")
		TYPE_INT:
			if value is String:
				var resolved = ContentSchema.enum_value(prop, value)
				if resolved == null:
					var opts := ContentSchema.enum_options(prop)
					report.error(path, "认不得的取值 '%s'%s" % [
						value, ("（可用：%s）" % ", ".join(opts)) if not opts.is_empty() else ""
					])
					return null
				return resolved
			if value is float or value is int:
				return int(value)
			report.error(path, "应为整数")
		TYPE_FLOAT:
			if value is float or value is int:
				return float(value)
			report.error(path, "应为数字")
		TYPE_STRING, TYPE_STRING_NAME, TYPE_VECTOR2I, TYPE_VECTOR2:
			return _coerce_scalar(type, value, path, report)
		TYPE_DICTIONARY:
			if value is Dictionary:
				# JSON 没有整数：{"shop": [0, 1]} 读回来是 [0.0, 1.0]。还原成整数，
				# 不然导出再导入的文本就变了（约定见 MapGraph.normalize）
				return MapGraph.normalize((value as Dictionary).duplicate(true))
			report.error(path, "应为对象")
		TYPE_ARRAY:
			return _coerce_array(current as Array, value, path, ctx, report)
		TYPE_OBJECT:
			return _make_object(StringName(prop["hint_string"]), value, path, ctx, report)
		_:
			report.error(path, "暂不支持的字段类型 %d" % type)
	return null


## 字符串 / StringName / 向量这几种标量：字段值与数组元素同一套转法。
## int / float **不在这里**：字段值认枚举名、类型不对就报错（[method _coerce]），数组元素直接强转（[method _coerce_array]），两边本来就不同，各留各的
static func _coerce_scalar(builtin: int, value: Variant, path: String, report: ImportReport) -> Variant:
	match builtin:
		TYPE_STRING:
			return str(value)
		TYPE_STRING_NAME:
			return StringName(str(value))
		TYPE_VECTOR2I:
			return _to_vec(value, path, report, true)
		TYPE_VECTOR2:
			return _to_vec(value, path, report, false)
	return null


## `[x, y]` → Vector2i（[param as_int]）/ Vector2；不是两个数的数组报错给 null
static func _to_vec(value: Variant, path: String, report: ImportReport, as_int: bool) -> Variant:
	if value is Array and (value as Array).size() == 2:
		if as_int:
			return Vector2i(int(value[0]), int(value[1]))
		return Vector2(float(value[0]), float(value[1]))
	report.error(path, "应为 [x, y]")
	return null


static func _coerce_array(
	current: Array, value: Variant, path: String, ctx: Context, report: ImportReport
) -> Variant:
	if not (value is Array):
		report.error(path, "应为数组")
		return null
	var out := ContentSchema.empty_like(current)
	var element_class := ContentSchema.array_element_class(current)
	var builtin := current.get_typed_builtin()
	var i := -1
	for raw in value:
		i += 1
		var at := "%s[%d]" % [path, i]
		var item: Variant = null
		match builtin:
			TYPE_OBJECT:
				item = _make_object(element_class, raw, at, ctx, report)
			TYPE_STRING_NAME, TYPE_STRING, TYPE_VECTOR2I, TYPE_VECTOR2:
				item = _coerce_scalar(builtin, raw, at, report)
			TYPE_INT:
				item = int(raw)
			TYPE_FLOAT:
				item = float(raw)
			TYPE_DICTIONARY:     # 310：`Array[Dictionary]`（铁匠配方的材料格）—— 数字还原成整数，同字段值的对象
				item = MapGraph.normalize((raw as Dictionary).duplicate(true)) if raw is Dictionary else null
				if item == null:
					report.error(at, "应为对象")
			_:
				item = raw
		if item != null:
			out.append(item)
	return out
#endregion


#region 造对象
## 造一个 [param class_id] 类型（或其子类）的实例。
static func _make_object(
	class_id: StringName, value: Variant, path: String, ctx: Context, report: ImportReport
) -> Object:
	if value == null:
		return null

	# --- 例外一：形状。JSON 里是 0/1 数字串，和 ItemShape 的字段不同构，
	#     硬要作者写 {"cells": [[0,0],[1,0]]} 是在为难人。
	if class_id == &"ItemShape":
		return _make_shape(value, path, report)

	# --- 例外二：增益可以按 id 引用先前导入的那一份。
	#     内联也允许 —— 只被一件道具用到的 buff 没必要单开一个文件。
	if class_id == &"BuffDef" and value is String:
		var found := ctx.find_buff(StringName(value))
		if found == null:
			report.error(path, "找不到增益 '%s'（已知：%s）" % [
				value, ", ".join(ctx.buffs.keys())
			])
		return found

	# --- 例外三（146）：规则构件按 `"@id"` 引用，复制一份
	if value is String and String(value).begins_with("@") and RulePartDef.SLOTS.values().has(class_id):
		return _resolve_part(class_id, String(value).substr(1), path, ctx, report)

	if not (value is Dictionary):
		report.error(path, "应为对象")
		return null
	var data := value as Dictionary

	var inst: Object = null
	if ContentSchema.ABSTRACT_ROOTS.has(class_id):
		inst = _from_registry(class_id, data, path, report)
	else:
		var script := ContentSchema.script_of(class_id)
		# 字段声明成引擎基类（`generator_config: Resource`）时，JSON 里的 type 说造哪个脚本类。
		# 只认 class_name 过的类，而且造出来得真是那个基类的东西
		if script == null and data.has("type"):
			var wanted := StringName(str(data["type"]))
			script = ContentSchema.script_of(wanted)
			if script == null:
				report.error(path, "认不得的 type '%s'" % wanted)
				return null
		if script == null:
			report.error(path, "认不得的类型 %s" % class_id)
			return null
		inst = script.new()
		if data.has("type") and String(class_id) != "" and not ContentSchema.instance_is(inst, class_id) \
				and not ClassDB.is_parent_class(inst.get_class(), String(class_id)):
			report.error(path, "'%s' 不是 %s" % [data["type"], class_id])
			return null

	if inst == null:
		return null
	_fill(inst, data, path, ctx, report)
	return inst


## 抽象基类按 `type` 去注册表查。**这是导入器唯一认识「效果」的地方**，
## 而它认识的也只是一张名字到脚本路径的表。
static func _from_registry(
	class_id: StringName, data: Dictionary, path: String, report: ImportReport
) -> Object:
	if not data.has("type"):
		report.error(path, "%s 必须写明 type" % class_id)
		return null
	var type_name := StringName(str(data["type"]))
	var tables: Array = ContentSchema.ABSTRACT_ROOTS[class_id]

	for table in tables:
		if ContentRegistries.has_type(table, type_name):
			var inst := ContentRegistries.instantiate(table, type_name)
			# 同名可能落在别的作用域里，确认它真的是要的那一支
			if not ContentSchema.instance_is(inst, class_id):
				report.error(path, "'%s' 不是 %s" % [type_name, class_id])
				return null
			return inst

	var known: Array[String] = []
	for table in tables:
		for n in ContentRegistries.type_names(table):
			known.append(String(n))
	known.sort()
	report.error(path, "认不得的 type '%s'（可用：%s）" % [type_name, ", ".join(known)])
	return null


## 形状：接受 "11\n10" 或 ["11", "10"]，1 为占格、0 为空。
static func _make_shape(value: Variant, path: String, report: ImportReport) -> ItemShape:
	var text := ""
	if value is String:
		text = value
	elif value is Array or value is PackedStringArray:
		var rows: Array[String] = []
		for r in value:
			rows.append(str(r))
		text = "\n".join(rows)
	else:
		report.error(path, "形状应为 0/1 数字串，或每行一个的字符串数组")
		return null

	var shape := ItemShape.from_bits(text)
	if not shape.is_valid():
		report.error(path, "形状为空 —— 至少要有一个 1")
		return null
	return shape
#endregion

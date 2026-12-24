## 251：基地铁匠铺（作者 2026-10-24：「有特定配方，可以通过素材和金钱合成武器、防具」）—— 262 起默认 1 级、科技「高级配方」再升，级数 = 能打哪一档配方（[member SmithRecipeDef.level]）。
##
## 只吃**仓库**里的素材（不碰保险箱、包架），锁住的（230）不算有；产物进仓库按页序第一处空位，放不下不打（不扣素材、不扣钱）；包进包架，不占仓库（MAP07-E）。
## 扣素材按仓库顺序先扣前面的。产物是局外号段的新实例，图鉴点亮。纯逻辑，存盘由 [GameFlow] 做
class_name Smithy
extends RefCounted

const ID := &"smithy"


static func level(meta: MetaState) -> int:
	return meta.facility_level(ID) if meta != null else 0


## 252：配方要的科技点到了没有（不要科技的总是会）
static func knows(meta: MetaState, recipe: SmithRecipeDef) -> bool:
	return revealed(meta, recipe) and (recipe.tech == &"" or TechService.level(meta, recipe.tech) >= recipe.tech_level)


## GEAR-01：这张配方出现了没有 —— [member SmithRecipeDef.needs_brought] 每样都带回过，或者以前打过它。
## 带回过 = 撤离认证过（[member MetaState.extracted_defs]），或者仓库里就有一件（托付、委托给的也算见过实物）
static func revealed(meta: MetaState, recipe: SmithRecipeDef) -> bool:
	if recipe.needs_brought.is_empty():
		return true
	if meta == null:
		return false
	if meta.has_forged(recipe.id):
		return true
	return recipe.needs_brought.all(func(id: StringName) -> bool: return brought(meta, id))


static func brought(meta: MetaState, id: StringName) -> bool:
	return meta.extracted_defs.has(String(id)) or meta.warehouse.items().any(func(it: ItemInstance) -> bool: return it.def != null and it.def.id == id)


## 252：「要先点出「秘银冶炼」」—— 科技一级的不写级数
static func need_tech_text(recipe: SmithRecipeDef, meta: MetaState = null) -> String:
	if meta != null and not revealed(meta, recipe):
		return UiText.t("smithy.need_brought") % UiText.t("tip.list_sep").join(recipe.needs_brought.filter(func(id: StringName) -> bool: return not brought(meta, id)).map(
			func(id: StringName) -> String: return Names.of(ResourceLoader.load(ContentPaths.asset_file("items", String(id))))))
	var path := ContentPaths.asset_file("techs", String(recipe.tech))
	var def := ResourceLoader.load(path) as TechDef if ResourceLoader.exists(path) else null
	var name := Names.of(def) if def != null else String(recipe.tech)
	if recipe.tech_level <= 1:
		return UiText.t("smithy.need_tech") % name
	return UiText.t("smithy.need_tech_level") % [name, recipe.tech_level]


## 仓库里每样素材有几件（锁住的不算）：道具 id 字符串 → 件数，只列配方要的；
## 材料格（[method SmithRecipeDef.slots]）记在 `"slot:<序号>"` 下：这一格分得到几件（不超过要的件数）
static func have(meta: MetaState, recipe: SmithRecipeDef) -> Dictionary:
	var out := {}
	if recipe == null:
		return out
	for key in recipe.inputs:
		out[String(key)] = 0
	var picks := slot_picks(meta, recipe)
	for i in picks.size():
		out[SLOT_KEY % i] = (picks[i] as Array).size()
	if meta == null:
		return out
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		var key := String(it.def.id)
		if out.has(key) and not it.is_locked_for(recipe.id):
			out[key] = int(out[key]) + 1
	var taken := {}
	for slot in picks:
		for it: ItemInstance in slot:
			taken[it.uid] = true
	for it in stand_ins(meta, recipe):     # NIGHT-01：点名的还缺，就拿顶得上的补
		if taken.has(it.uid):
			continue
		for key in recipe.inputs:
			if int(out[String(key)]) < int(recipe.inputs[key]) and names(String(key), it.def):
				out[String(key)] = int(out[String(key)]) + 1
				break
	return out


## 仓库里能当别的材料用的（[member ItemDef.stands_for]），没锁的
static func stand_ins(meta: MetaState, recipe: SmithRecipeDef) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it: ItemInstance in meta.warehouse.items():
		if it.def.stands_for != &"" and not it.is_locked_for(recipe.id) and not recipe.inputs.has(it.def.id) and not recipe.inputs.has(String(it.def.id)):
			out.append(it)
	return out


## 点名要 [param key] 的那一行，[param def] 能不能顶上
static func names(key: String, def: ItemDef) -> bool:
	return def.stands_for != &"" and SmithRecipeDef.stands_in(ContentPaths.load_asset("items", key) as ItemDef, def)


const SLOT_KEY := "slot:%d"


## 310（方案 §5.1）：每个材料格会扣仓库里哪几件：序号 → `Array[ItemInstance]`（分不够就少几件）。
## 先把要求高的格排前面，候选按稀有度从低到高（好材料留着）、同档按仓库顺序；一件只顶一格；
## 用增广路找最大分配 —— 不会因为先占了稀缺的那件而「明明够料却打不了」。不拿 [member SmithRecipeDef.inputs] 点名的那几样、不拿锁住的
static func slot_picks(meta: MetaState, recipe: SmithRecipeDef) -> Array:
	var out: Array = []
	if recipe == null:
		return out
	var slots := recipe.slots()
	for i in slots.size():
		out.append([] as Array[ItemInstance])
	if meta == null:
		return out
	var pool: Array[ItemInstance] = []
	for inst in meta.warehouse.items():
		var it := inst as ItemInstance
		if it.is_locked_for(recipe.id) or recipe.inputs.has(it.def.id) or recipe.inputs.has(String(it.def.id)):
			continue
		pool.append(it)
	var order := range(pool.size())
	order.sort_custom(func(x: int, y: int) -> bool:
		if pool[x].is_prepped() != pool[y].is_prepped():
			return pool[x].is_prepped()     # TECH-LAB-01：给这张留的先用
		if (pool[x].def.stands_for == &"") != (pool[y].def.stands_for == &""):
			return pool[x].def.stands_for == &""     # NIGHT-01：什么都能顶的最后用
		return pool[x].def.rarity < pool[y].def.rarity or (pool[x].def.rarity == pool[y].def.rarity and x < y))
	var units: Array[int] = []     # 一件一个位：所属格的序号
	for i in slots.size():
		for _n in maxi(0, int(slots[i]["count"])):
			units.append(i)
	units.sort_custom(func(x: int, y: int) -> bool: return int(slots[x]["min"]) > int(slots[y]["min"]) or (int(slots[x]["min"]) == int(slots[y]["min"]) and x < y))
	var owner := {}     # 候选下标 → 位下标
	for u in units.size():
		_augment(u, units, slots, pool, order, owner, {})
	var taken: Array = owner.keys()
	taken.sort()
	for k in taken:
		(out[units[int(owner[k])]] as Array).append(pool[int(k)])
	return out


static func _augment(u: int, units: Array[int], slots: Array[Dictionary], pool: Array[ItemInstance], order: Array, owner: Dictionary, seen: Dictionary) -> bool:
	for k in order:
		if seen.has(k) or not (SmithRecipeDef.slot_fits(slots[units[u]], pool[k].def) or SmithRecipeDef.stands_in_slot(slots[units[u]], pool[k].def)):
			continue
		seen[k] = true
		if not owner.has(k) or _augment(int(owner[k]), units, slots, pool, order, owner, seen):
			owner[k] = u
			return true
	return false


## 作者 2026-11-27（待确认 77「要」）：打造的料由玩家自己挑。材料行的键：点名的那几样按 id 排在前（键 = id），材料格跟在后（键 = `slot:<序号>`），
## 和打造界面上的格同一顺序
static func line_keys(recipe: SmithRecipeDef) -> Array[String]:
	var out: Array[String] = []
	if recipe == null:
		return out
	var keys: Array = recipe.inputs.keys()
	keys.sort()
	for k in keys:
		out.append(String(k))
	for i in recipe.slots().size():
		out.append(SLOT_KEY % i)
	return out


## 这一行要几件真材料（用尘补的那几件不用挑）
static func line_need(recipe: SmithRecipeDef, key: String, dust: Dictionary = {}) -> int:
	if recipe == null:
		return 0
	var n := 0
	if key.begins_with("slot:"):
		var i := int(key.substr(5))
		var slots := recipe.slots()
		n = int(slots[i]["count"]) if i >= 0 and i < slots.size() else 0
	else:
		n = int(recipe.inputs.get(key, recipe.inputs.get(StringName(key), 0)))
	return maxi(0, n - maxi(0, int(dust.get(key, 0))))


## 这件能不能顶这一行
static func line_fits(recipe: SmithRecipeDef, key: String, inst: ItemInstance) -> bool:
	if recipe == null or inst == null or inst.def == null or inst.is_locked_for(recipe.id) or P07ExpeditionBags.is_loan(inst):     # P07-L1-19：借包本体不加工
		return false
	if key.begins_with("slot:"):
		var i := int(key.substr(5))
		var slots := recipe.slots()
		if i < 0 or i >= slots.size() or recipe.inputs.has(inst.def.id) or recipe.inputs.has(String(inst.def.id)):
			return false
		return SmithRecipeDef.slot_fits(slots[i], inst.def) or SmithRecipeDef.stands_in_slot(slots[i], inst.def)
	return String(inst.def.id) == key or names(key, inst.def)


## 这一行能挑的：仓库里合格、没锁的，价值低的在前（同价稀有度低的在前）
static func line_choices(meta: MetaState, recipe: SmithRecipeDef, key: String) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if meta == null or recipe == null:
		return out
	for inst in meta.warehouse.items():
		if line_fits(recipe, key, inst as ItemInstance):
			out.append(inst as ItemInstance)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		if a.is_prepped() != b.is_prepped():
			return a.is_prepped()     # TECH-LAB-01：给这张留的先用
		if (a.def.stands_for == &"") != (b.def.stands_for == &""):
			return a.def.stands_for == &""     # NIGHT-01：什么都能顶的最后用
		var va := ItemValue.of_instance(a)
		var vb := ItemValue.of_instance(b)
		if va != vb:
			return va < vb
		if a.def.rarity != b.def.rarity:
			return a.def.rarity < b.def.rarity
		return a.uid < b.uid)
	return out


## 玩家挑的料（键 → uid 数组）对不对：每一行件数正好、件件合格、一件只顶一行
static func picks_ok(meta: MetaState, recipe: SmithRecipeDef, picks: Dictionary, dust: Dictionary = {}) -> bool:
	if meta == null or recipe == null:
		return false
	var seen := {}
	for key in line_keys(recipe):
		var uids: Array = picks.get(key, [])
		if uids.size() != line_need(recipe, key, dust):
			return false
		for u in uids:
			if seen.has(int(u)) or not line_fits(recipe, key, meta.warehouse.get_item(int(u))):
				return false
			seen[int(u)] = true
	return true


## 【填满】：已挑的留着，每一行按价值最低补满（别的行挑了的不重复拿；要求高的格先补）
static func fill_picks(meta: MetaState, recipe: SmithRecipeDef, picks: Dictionary, dust: Dictionary = {}) -> Dictionary:
	var out := {}
	var used := {}
	for key in line_keys(recipe):
		out[key] = (picks.get(key, []) as Array).duplicate()
		for u in out[key]:
			used[int(u)] = true
	var order := line_keys(recipe)
	var slots := recipe.slots() if recipe != null else [] as Array[Dictionary]
	order.sort_custom(func(a: String, b: String) -> bool:
		var ma := int(slots[int(a.substr(5))]["min"]) if a.begins_with("slot:") else 99
		var mb := int(slots[int(b.substr(5))]["min"]) if b.begins_with("slot:") else 99
		return ma > mb)
	for key in order:
		var need := line_need(recipe, key, dust)
		for it in line_choices(meta, recipe, key):
			if (out[key] as Array).size() >= need:
				break
			if not used.has(it.uid):
				(out[key] as Array).append(it.uid)
				used[it.uid] = true
	return out


## 能不能打：空串 = 行；否则是说给玩家听的那一句（科技没点 / 级不够 / 缺素材 / 钱不够 / 仓库放不下）。
## 354：[param dust] = 哪几项用万物之尘补几件（键同 [method have]；[method Alchemy.why_not_dust] 管能不能这样补），不给就是原来的行为
## P05-3：[param standard] = 标准制作调用（[StandardCraft]）—— 尘补不要求先真料打造过；
## 但白绿准入（档开着、在名单里，[method StandardCraft.why_closed]）在这里也查一遍，直接调铁匠铺绕不过（Codex #1319 静查）
static func can_forge(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase, dust: Dictionary = {}, standard: bool = false) -> String:
	if meta == null or recipe == null or items == null or items.get_def(recipe.output) == null:
		return UiText.t("smithy.no_recipe")
	if standard:
		var closed := StandardCraft.why_closed(meta, recipe, items)
		if closed != "":
			return closed
		for key in StandardCraft.real_keys(recipe):     # 蓝档（二）：必须实物的行，直接调铁匠铺也不能尘补
			if int(dust.get(key, 0)) > 0:
				return UiText.t("craft.need_real") % StandardCraft.line_name(recipe, key, items)
	if not knows(meta, recipe):
		return need_tech_text(recipe, meta)
	if recipe.level > level(meta):
		return UiText.t("smithy.need_level") % recipe.level
	var got := have(meta, recipe)
	var dust_why := Alchemy.why_not_dust(meta, recipe, items, dust, {} if standard else got, standard)     # P05-3：标准制作的尘不限「只补缺的」，挑料表另管
	if dust_why != "":
		return dust_why
	for key in recipe.inputs:
		if int(got.get(String(key), 0)) + int(dust.get(String(key), 0)) < int(recipe.inputs[key]):
			return UiText.t("smithy.missing")
	var slots := recipe.slots()
	for i in slots.size():
		if int(got.get(SLOT_KEY % i, 0)) + int(dust.get(SLOT_KEY % i, 0)) < int(slots[i]["count"]):
			return UiText.t("smithy.missing")
	if meta.funds < LogisticsDeals.fee(meta, recipe, items):
		return UiText.t("smithy.no_funds")
	if not BagRack.holds(items.get_def(recipe.output)) and meta.warehouse.room_for(items.get_def(recipe.output), maxi(1, recipe.output_count)) < maxi(1, recipe.output_count):     # MAP04-D：一次出几件就得放得下几件
		return UiText.t("smithy.full")
	return ""


## 打一件：扣素材（仓库顺序在前的先扣）、扣钱、产物进仓库、图鉴点亮。不能打返回 null，什么也不动。
## 354：[param dust] 那几项先用尘补（只补缺的，真材料有几件扣几件），尘和钱、料同一次扣；补的那一格不升品质
## 作者 2026-11-27：[param picks] 给了（键 → uid 数组，[method picks_ok]）就只扣挑的那几件；空 = 原来的默认挑法
## P05-3：[param standard] = 标准制作（必须带 [param picks]，只扣挑的）：产物记新品质；用了尘的不记「真料打造过」
static func forge(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase, dust: Dictionary = {}, picks: Dictionary = {}, standard: bool = false) -> ItemInstance:
	if can_forge(meta, recipe, items, dust, standard) != "":
		return null
	if standard and picks.is_empty():
		return null
	if not picks.is_empty():
		return _forge_picked(meta, recipe, items, dust, picks, standard)
	var out := ItemInstance.create(items.get_def(recipe.output), 0)
	out.uid = meta.allocate_uid()
	ItemStory.begin(out, ItemStory.FORGE)
	var q := _material_quality(meta, recipe)     # 279 补充二：材料比要求高几档，产物就几档品质；和吃掉的那把取较高，不累加
	meta.warehouse.begin_batch()
	for used in slot_picks(meta, recipe):
		for inst in used:
			meta.warehouse.remove((inst as ItemInstance).uid)
	var left := {}
	for key in recipe.inputs:
		left[String(key)] = int(recipe.inputs[key]) - maxi(0, int(dust.get(String(key), 0)))
	var swapped := false
	var stock: Array = meta.warehouse.items().duplicate()
	if recipe.id == meta.prep:     # TECH-LAB-01：给这张留的先用
		stock = stock.filter(func(it: ItemInstance) -> bool: return it.is_prepped()) + stock.filter(func(it: ItemInstance) -> bool: return not it.is_prepped())
	for inst in stock:
		var it := inst as ItemInstance
		var key := String(it.def.id)
		if int(left.get(key, 0)) > 0 and not it.is_locked_for(recipe.id):
			swapped = swapped or it.state.has(ItemInstance.SWAPPED_KEY)
			meta.warehouse.remove(it.uid)
			left[key] = int(left[key]) - 1
			q = maxi(q, it.quality())
	for it in stand_ins(meta, recipe):     # NIGHT-01
		for key in left:
			if int(left[key]) > 0 and names(key, it.def):
				meta.warehouse.remove(it.uid)
				left[key] = int(left[key]) - 1
				break
	_stamp_quality(out, q, recipe, items)
	var placed := (meta.rack.insert(out) if BagRack.holds(out.def) else meta.warehouse.try_add(out, true)) and _add_extras(meta, recipe, out)
	meta.warehouse.end_batch()
	if not placed:
		push_warning("Smithy.forge: %s 放不进仓库（can_forge 查过，不该到这里）" % recipe.output)
		return null
	LogisticsDeals.pay(meta, recipe, items)     # FACTION-03：开着拼单就少收，并用掉这次机会
	meta.dust -= Alchemy.dust_cost(recipe, items, dust)
	meta.light_codex(out.def)
	if not swapped:     # TECH-LAB-01：抵了料的不算真料首制
		meta.mark_forged(recipe.id)     # 354：打造过（以后能用万物之尘补料）
	PrepList.on_forged(meta, recipe)
	meta.changed.emit()
	return out


## 照玩家挑的料打（[method forge] 带 picks）。品质：旧的一类一件格用的那件比要求高几档；点名的那几样取吃掉那把的品质；取较高
static func _forge_picked(meta: MetaState, recipe: SmithRecipeDef, items: ItemDatabase, dust: Dictionary, picks: Dictionary, standard: bool = false) -> ItemInstance:
	if not picks_ok(meta, recipe, picks, dust):
		return null
	var out := ItemInstance.create(items.get_def(recipe.output), 0)
	out.uid = meta.allocate_uid()
	ItemStory.begin(out, ItemStory.FORGE)
	var q := 0
	var swapped := false
	var slots := recipe.slots()
	meta.warehouse.begin_batch()
	for key in line_keys(recipe):
		for u in picks.get(key, []):
			var it := meta.warehouse.get_item(int(u))
			swapped = swapped or it.state.has(ItemInstance.SWAPPED_KEY)
			if key.begins_with("slot:"):
				var i := int(key.substr(5))
				if i < recipe.material_inputs.size():
					q = maxi(q, it.def.rarity - int(slots[i]["min"]))
			else:
				q = maxi(q, it.quality())
			meta.warehouse.remove(it.uid)
	if standard:
		out.set_new_quality(q)
	else:
		_stamp_quality(out, q, recipe, items)
	var placed := (meta.rack.insert(out) if BagRack.holds(out.def) else meta.warehouse.try_add(out, true)) and _add_extras(meta, recipe, out)
	meta.warehouse.end_batch()
	if not placed:
		push_warning("Smithy.forge: %s 放不进仓库（can_forge 查过，不该到这里）" % recipe.output)
		return null
	var dust_spent := Alchemy.dust_cost(recipe, items, dust)
	LogisticsDeals.pay(meta, recipe, items)     # FACTION-03：开着拼单就少收，并用掉这次机会
	meta.dust -= dust_spent
	meta.light_codex(out.def)
	if not swapped and (not standard or dust_spent <= 0):
		meta.mark_forged(recipe.id)     # P05-3：标准制作用了尘（尘制 / 混料）不算真料首制
	PrepList.on_forged(meta, recipe)
	meta.changed.emit()
	return out


## MAP04-D：[member SmithRecipeDef.output_count] 多出来的几件 —— 照第一件的状态（品质）复制、进仓库。放不下返回 false（[method can_forge] 查过房间）
static func _add_extras(meta: MetaState, recipe: SmithRecipeDef, first: ItemInstance) -> bool:
	for i in maxi(1, recipe.output_count) - 1:
		var more := ItemInstance.create(first.def, 0)
		more.uid = meta.allocate_uid()
		more.state = first.state.duplicate(true)
		if not meta.warehouse.try_add(more, true):
			return false
	return true


## P05-2：按品质开关记产物品质 —— legacy 照旧（享倍率）；p05 记新品质（只是打造结果，编译不加数，见 [method ItemInstance.set_new_quality]）
## P05-3c D1（Codex：会提前取消原收益的按开放范围控制，保留未开放路径）：开关是 p05 时，只有标准制作清单里开放的配方原路也记新品质
## （它们有真料初始词条替代旧品质加数）；清单外的照旧记旧品质。对照表 tools/p05/d1_switch.gd
static func _stamp_quality(out: ItemInstance, q: int, recipe: SmithRecipeDef = null, items: ItemDatabase = null) -> void:
	if ItemAffixes.quality_mode() == ItemAffixes.QUALITY_P05 and (recipe == null or items == null or StandardCraft.listed(recipe, items)):
		out.set_new_quality(q)
	else:
		out.set_quality(q)


## 279 补充二：旧的一类一件格（[member SmithRecipeDef.material_inputs]，排在 [method SmithRecipeDef.slots] 最前）用的那件比要求高几档；
## 310：带件数的新格（[member SmithRecipeDef.material_slots]）不升品质（方案 §5.3）
static func _material_quality(meta: MetaState, recipe: SmithRecipeDef) -> int:
	var q := 0
	var picks := slot_picks(meta, recipe)
	var slots := recipe.slots()
	for i in mini(recipe.material_inputs.size(), picks.size()):
		for inst in picks[i]:
			q = maxi(q, (inst as ItemInstance).def.rarity - int(slots[i]["min"]))
	return q


## 说明面板：到第 k 级会打哪一档
static func describe_level(lv: int) -> String:
	if lv <= 0:
		return ""
	return UiText.t("smithy.level_line") % UiText.t("tip.rarity_%d" % clampi(lv, 0, 4))

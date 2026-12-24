## 局外科技的逻辑（110）：看 [MetaState] 的等级 / 上交记录与 [TechDef] 算结果。纯逻辑，不存盘、不碰界面 ——
## 存盘由 [GameFlow] 的转发做（和 `store_all` 一样）。
##
## 规矩（作者定）：**上交即消耗**（交一件从仓库移除、记一件，没有取回，分批跨多局都认）；
## **钱在按【升级】时一次扣**；材料交齐且钱够才能升。
class_name TechService
extends RefCounted

## TECH-PAY-01：科技要这几种史诗兽材里的哪一种，交哪一种随机掉的史诗兽材都行（[method accepts]）
const ANY_PART: Array[StringName] = [&"molten_scale", &"permafrost_marrow", &"thunder_plume", &"bonesplit_claw", &"bone_dice"]
const EPIC := 3


## 当前级（没升过 = 0）
static func level(meta: MetaState, id: StringName) -> int:
	return int(meta.tech_levels.get(String(id), 0)) if meta != null else 0


## 下一级要什么；满级返回 null
static func next_tier(meta: MetaState, def: TechDef) -> TechTier:
	if def == null:
		return null
	var lv := level(meta, def.id)
	return def.tiers[lv] if lv < def.tiers.size() else null


## 这一项已交了几件某道具
static func deposited(meta: MetaState, id: StringName, item_id: StringName) -> int:
	var got: Dictionary = meta.tech_deposits.get(String(id), {})
	return int(got.get(String(item_id), 0))


## 道具 id（字符串）→ 还差几件（需要 − 已交，最低 0）。满级 / 只要钱的一级返回空
static func needed(meta: MetaState, def: TechDef) -> Dictionary:
	var out := {}
	var tier := next_tier(meta, def)
	if tier == null:
		return out
	for key in tier.items:
		out[String(key)] = maxi(0, int(tier.items[key]) - deposited(meta, def.id, StringName(String(key))))
	return out


## 要的是 [param key]，交 [param item_def] 算不算
static func accepts(key: String, item_def: ItemDef) -> bool:
	return item_def != null and (String(item_def.id) == key or is_any_part(key) and item_def.rarity == EPIC
		and item_def.has_tag(&"material") and item_def.has_tag(&"beast_part") and not item_def.is_no_random_source())


## 这种材料能不能拿别的史诗兽材抵
static func is_any_part(key: String) -> bool:
	return ANY_PART.has(StringName(key))


## 交这一件会算进哪一种还差的材料：先认同一种，再认能抵的；都不差 = 空
static func pays_for(meta: MetaState, def: TechDef, item_def: ItemDef) -> String:
	if item_def == null:
		return ""
	var left := needed(meta, def)
	if int(left.get(String(item_def.id), 0)) > 0:
		return String(item_def.id)
	for key: String in left:
		if int(left[key]) > 0 and accepts(key, item_def):
			return key
	return ""


## 仓库里能拿来交 [param key] 的，按先后：先原来那一种，再从便宜的到贵的。
## 封存的、给配方留着的、玩家锁住的不算。[param first] = 玩家点的那一种，排最前
static func payable(meta: MetaState, key: String, first: StringName = &"") -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for inst: ItemInstance in meta.warehouse.items():
		if accepts(key, inst.def) and not inst.is_locked_by_player() and not inst.def.is_sealed():
			out.append(inst)
	var rank := func(i: ItemInstance) -> Array: return [0 if i.def.id == first else 1, 0 if String(i.def.id) == key else 1, ItemValue.of(i.def), String(i.def.id), i.uid]
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return rank.call(a) < rank.call(b))
	return out


## 这件是不是下一级还差的材料
static func can_submit(meta: MetaState, def: TechDef, item_def: ItemDef) -> bool:
	return pays_for(meta, def, item_def) != ""


## 交一件：从仓库移除、计数 +1。不需要这件 / 仓库里没有返回 false
static func submit(meta: MetaState, def: TechDef, uid: int) -> bool:
	if meta == null or def == null:
		return false
	var inst := meta.warehouse.get_item(uid)
	if inst == null or inst.is_prepped() or not can_submit(meta, def, inst.def):     # TECH-LAB-01：给配方留着的不交
		return false
	meta.warehouse.remove(uid)
	return deposit(meta, def, inst.def)


## 记一件（东西已经离开仓库：拖进上交区的那一件）。不需要这件返回 false、什么也不记
static func deposit(meta: MetaState, def: TechDef, item_def: ItemDef) -> bool:
	var pays := pays_for(meta, def, item_def) if meta != null else ""
	if pays == "":
		return false
	var key := String(def.id)
	var got: Dictionary = meta.tech_deposits.get(key, {})
	got[pays] = int(got.get(pays, 0)) + 1     # 抵的也记在原来那一种上
	meta.tech_deposits[key] = got
	meta.changed.emit()
	return true


## 材料全齐（没缺的）
static func items_complete(meta: MetaState, def: TechDef) -> bool:
	var left := needed(meta, def)
	for key in left:
		if int(left[key]) > 0:
			return false
	return true


## 能不能升：不是满级、前置都点亮了（118）、材料全齐、钱够、见识够（319）
static func ready(meta: MetaState, def: TechDef) -> bool:
	var tier := next_tier(meta, def)
	return tier != null and prereqs_met(meta, def) and items_complete(meta, def) and meta.funds >= tier.funds \
		and meta.insight >= tier.insight


## 319：某一棵树的节点（保持 [param defs] 的先后）
static func of_tree(defs: Array, tree: StringName) -> Array[TechDef]:
	var out: Array[TechDef] = []
	for d in defs:
		if d is TechDef and (d as TechDef).tree == tree:
			out.append(d)
	return out


#region 树（118）
## 前置都满足：每一项至少 1 级（作者定，满级才开下一个会把六级仓库那一列堵死）
static func prereqs_met(meta: MetaState, def: TechDef) -> bool:
	if def == null:
		return false
	for req in def.requires:
		if level(meta, req) < 1:
			return false
	return gates_left(meta, def).is_empty()


## TECH-FOLD-01：还差的条件（[member TechDef.needs]、[member TechDef.deed]）：[code]{"tech": id, "level": n}[/code] 或 [code]{"deed": id}[/code]
static func gates_left(meta: MetaState, def: TechDef) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for id in def.needs:
		var any := gate_techs(String(id))
		if any.all(func(one: StringName) -> bool: return level(meta, one) < int(def.needs[id])):
			out.append({"tech": any[0], "level": int(def.needs[id])} if any.size() == 1 else {"tech": any[0], "any": any, "level": int(def.needs[id])})
	if def.deed != &"" and (meta == null or not meta.deeds.has(String(def.deed))):
		out.append({"deed": def.deed})
	return out


## 条件里写的是哪几项科技（`a|b` = 有一样就行）
static func gate_techs(id: String) -> Array[StringName]:
	var out: Array[StringName] = []
	for one in id.split("|"):
		out.append(StringName(one))
	return out


## 还没点亮的前置（按 [param defs] 查定义；查不到的 id 跳过）
static func missing_prereqs(meta: MetaState, def: TechDef, defs: Array) -> Array[TechDef]:
	var out: Array[TechDef] = []
	if def == null:
		return out
	for req in def.requires:
		if level(meta, req) >= 1:
			continue
		var d := find(defs, req)
		if d != null:
			out.append(d)
	return out


static func find(defs: Array, id: StringName) -> TechDef:
	for d in defs:
		if d is TechDef and (d as TechDef).id == id:
			return d
	return null


## 深度：根 0，其余 = 前置里最深的 + 1。前置不存在的当根看；成环返回 −1（导入器拦着，到不了这里）
static func depth_of(def: TechDef, defs: Array, _seen: Dictionary = {}) -> int:
	if def == null:
		return -1
	if _seen.has(def.id):
		return -1
	if def.requires.is_empty():
		return 0
	_seen[def.id] = true
	var deepest := -1
	for req in def.requires:
		var d := find(defs, req)
		if d == null:
			continue
		var dep := depth_of(d, defs, _seen)
		if dep < 0:
			_seen.erase(def.id)
			return -1
		deepest = maxi(deepest, dep)
	_seen.erase(def.id)
	return deepest + 1


## 成环的那几个科技 id（空 = 没有环）
static func cycle_members(defs: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	for d in defs:
		var def := d as TechDef
		if def != null and depth_of(def, defs) < 0:
			out.append(def.id)
	return out


## 319：画在第几层 —— 根在 0 层，其余在前置里最高那层的上一层；再按 [member TechDef.lift] 往上挪几层
## （同一列里两个节点上下摆、或一列里放两串小树时用）。成环返回 −1
static func row_of(def: TechDef, defs: Array, _seen: Dictionary = {}) -> int:
	if def == null or _seen.has(def.id):
		return -1
	var base := 0
	if not def.requires.is_empty():
		_seen[def.id] = true
		var top := -1
		for req in def.requires:
			var d := find(defs, req)
			if d == null:
				continue
			var r := row_of(d, defs, _seen)
			if r < 0:
				_seen.erase(def.id)
				return -1
			top = maxi(top, r)
		_seen.erase(def.id)
		base = top + 1
	return base + maxi(0, def.lift)


## 树的格位：科技 id → Vector2i(列, 层)（层见 [method row_of]）
static func layout(defs: Array) -> Dictionary:
	var out := {}
	for d in defs:
		var def := d as TechDef
		if def != null:
			out[def.id] = Vector2i(def.column, maxi(0, row_of(def, defs)))
	return out
#endregion


## 升一级：扣钱（机制树扣见识）、清这一项的上交记录、等级 +1、按新级数推算效果（120：和读档同一条路）。不 [method ready] 什么也不动
static func upgrade(meta: MetaState, def: TechDef) -> bool:
	if not ready(meta, def):
		return false
	var tier := next_tier(meta, def)
	meta.funds -= tier.funds
	meta.spend_insight(tier.insight)     # 319：机制树只花见识
	meta.tech_deposits.erase(String(def.id))
	meta.tech_levels[String(def.id)] = level(meta, def.id) + 1
	derive_one(meta, def)
	meta.changed.emit()
	return true


## 120：由进度表（`tech_levels`）推算全部科技派生值 —— 每项科技按已到的级数 [method TechEffect.derive]（仓库行数、保险箱、局外 buff）。
## 读档时在仓库装东西之前、新建空档时、开发区改级数后都调它；存档里不存这些数
static func derive(meta: MetaState, defs: Array) -> void:
	if meta == null:
		return
	meta.tech_alts_on.clear()
	meta.tech_run_modes.clear()
	for d in defs:
		var def := d as TechDef
		if def != null:
			derive_one(meta, def)
	# 118：科技给的 buff 里不属于任何科技的（科技删了 / 改了 buff id）清掉，免得一局悄悄多一条
	var owned := {}
	for d in defs:
		var def := d as TechDef
		if def == null:
			continue
		var effects: Array = [def.effect]
		for alt in def.alts:
			effects.append(alt.effect)
		for e in effects:
			if e is TechRunBuff or e is TechRunMode:
				for id in e.buffs:
					owned[id] = true
	for id in meta.tech_buffs.duplicate():
		if not owned.has(id):
			meta.tech_buffs.erase(id)


#region 另一种选法（TECH-TREE-02）
## 一项科技按现在的级数和选法推算一遍：先把每一种都清掉，再按在用的那一种来
static func derive_one(meta: MetaState, def: TechDef) -> void:
	var lv := level(meta, def.id)
	meta.tech_alts_on.erase(String(def.id))
	var alt := alt_of(meta, def)
	if not def.alts.is_empty():
		if def.effect != null:
			def.effect.derive(meta, 0)
		for a in def.alts:
			if a.effect != null:
				a.effect.derive(meta, 0)
	if alt != null:
		meta.tech_alts_on[String(def.id)] = String(alt.id)
	var used := effect_of(def, alt)
	if used != null:
		used.derive(meta, lv)


## 换了选法、级数也够的那一种；用的是标准的返回 null。[param at_level] 给了就按那一级看（下一级会怎样）
static func alt_of(meta: MetaState, def: TechDef, at_level: int = -1) -> TechAlt:
	if meta == null or def == null:
		return null
	var picked := String(meta.tech_modes.get(String(def.id), ""))
	var lv := at_level if at_level >= 0 else level(meta, def.id)
	for a in def.alts:
		if String(a.id) == picked and lv >= a.from_level:
			return a
	return null


static func effect_of(def: TechDef, alt: TechAlt) -> TechEffect:
	return alt.effect if alt != null and alt.effect != null else def.effect


## 这项科技现在用的是不是另一种（[param alt] 空 = 哪一种都算）。不用拿到定义，规则里直接问
static func alt_on(meta: MetaState, id: StringName, alt: StringName = &"") -> bool:
	if meta == null:
		return false
	var on := String(meta.tech_alts_on.get(String(id), ""))
	return on != "" and (alt == &"" or on == String(alt))


## 换选法，[param alt] 空 = 换回标准的。没这一种、级数不够返回 false。推算和存盘由 [method GameFlow.choose_tech] 做
static func choose(meta: MetaState, def: TechDef, alt: StringName) -> bool:
	if meta == null or def == null:
		return false
	if alt == &"":
		return meta.tech_modes.erase(String(def.id))
	for a in def.alts:
		if a.id == alt and level(meta, def.id) >= a.from_level and meta.tech_modes.get(String(def.id), "") != String(alt):
			meta.tech_modes[String(def.id)] = String(alt)
			return true
	return false
#endregion

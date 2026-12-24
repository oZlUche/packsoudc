## 铸炉与附魔（175 第三批，作者定）：三件道具放进【时机】【效果】【数值】三个槽，各按【材质】【用途】【稀有度】查表（[ForgeTable]），
## 铸成一枚 1×1 的**铸牌**；铸牌拖到武器上就是附魔（永存，后来者覆盖前者）。所有附魔都视为铸牌附魔 ——
## 道具的 `state.enchant`（铸牌附上的）覆盖定义里预置的 [member ItemDef.enchant]。
##
## 附魔记的是**三张表里各落到哪一行**（[EnchantDef] 同构的字典），不是规则本身：规则在编译时由 [method rule_of] 现拼，
## 经 108 的附加入口（[method BattleCompiler._attach]）挂到武器上，同一把只挂一条。表里查不到了（行被删）→ 规则拼不出、
## 存档对账（[SaveReconcile]）把附魔摘掉并报告一行
class_name Forge
extends RefCounted

## 道具实例 `state` 里附魔的键（铸牌、被附魔的武器都用它）
const KEY := "enchant"
## 铸牌的价值记在实例上
const VALUE_KEY := "value"
## 175 补充二（作者定）：铸牌固定价，几乎总是亏 —— 低于任何三件材料之和
const TOKEN_VALUE := 3
## 铸牌的定义 id 与标签（不进图鉴、掉落、商店，[method ItemDatabase.ids] 按标签拦）
const TOKEN_ID := &"forge_token"
const TOKEN_TAG := &"token"
## 「每次都触发」落到不许的时机上时换成的冷却（秒）
const MIN_COOLDOWN := 1.0
## 175 补充五（待定 补 5.2 A）：元素行一次最多施加几层
const MAX_ELEMENT_STACKS := 5
## 附魔规则挂到武器上时记的来源（[member CompiledItem.attached] 的 origin）
const ORIGIN := &"enchant"
## 槽的中文名
const SLOT_NAMES := {&"timing": {"zh": "时机", "en": "Timing"}, &"effect": {"zh": "效果", "en": "Effect"}, &"value": {"zh": "数值", "en": "Value"}}

static var _tables: Dictionary = {}
static var _loaded: bool = false


#region 表
static func _ensure() -> void:
	if _loaded:
		return
	_loaded = true
	for res in ContentPaths.load_resources(ContentPaths.FORGE):
		if res is ForgeTable:
			register(res as ForgeTable)


## 登记一张表（测试注入；同一槽后登记的覆盖）
static func register(t: ForgeTable) -> void:
	if t != null and ForgeTable.SLOTS.has(t.id):
		_tables[t.id] = t


static func table(slot: StringName) -> ForgeTable:
	_ensure()
	return _tables.get(slot, null)


static func reset() -> void:
	_tables.clear()
	_loaded = false


static func slot_name(slot: StringName, lang: String = "") -> String:
	var n: Dictionary = SLOT_NAMES.get(slot, {})
	return Names.pick(n, String(n.get("zh", slot)), lang) if not n.is_empty() else String(slot)
#endregion


#region 铸
## 三件道具（时机、效果、数值槽各一件）铸成的附魔字典；表缺了返回空。
## 194 §2：[param preview] = 试算 —— 空槽（null）按三张表的 default 行补齐（稀有度也落 default 行），给「两槽满时」的灰字预览用
static func forge(timing: ItemDef, effect: ItemDef, value: ItemDef, preview: bool = false) -> Dictionary:
	var t := table(&"timing")
	var e := table(&"effect")
	var v := table(&"value")
	if t == null or e == null or v == null:
		return {}
	if not preview and (timing == null or effect == null or value == null):
		return {}
	var tm := t.by_material(timing)
	var tp := t.by_purpose(timing)
	var em := e.by_material(effect)
	var ep := e.by_purpose(effect)
	var vm := v.by_material(value)
	var vp := v.by_purpose(value)
	var vr := v.by_rarity(_rarity(value))
	if tm == null or em == null:
		return {}
	var mag := maxi(1, roundi(_base(em, _guard(em, ep)) * (vr.size if vr != null else 1.0) * (vm.mult if vm != null else 1.0) * (vp.mult if vp != null else 1.0)))
	return {
		"trigger": String(tm.key), "direction": String(tp.key if tp != null else ForgeTable.DEFAULT), "rate": _rarity(timing),
		"effect": String(em.key), "target": String(ep.key if ep != null else ForgeTable.DEFAULT), "tier": _rarity(effect),
		"magnitude": mag, "element": String(_element_for(em, effect)),
		"from": [_id(timing), _id(effect), _id(value)],
	}


## 194：空槽的稀有度 —— -1 查不到具体档，落 default 行
static func _rarity(def: ItemDef) -> int:
	return def.rarity if def != null else -1


static func _id(def: ItemDef) -> String:
	return String(def.id) if def != null else ""


## 晶石这类按元素换：这件道具自己施加的元素（供给规则、战斗规则里施加的状态；补充五：不看伤害类型），表里有的第一个；没有就表里第一个
static func _element_for(em: ForgeEntry, def: ItemDef) -> StringName:
	if em.by_element.is_empty():
		return &""
	var rules: Array = []
	if def != null and def.adjacency != null:
		rules.append_array(def.adjacency.feed_rules)
	if def != null and def.combat != null:
		rules.append_array(def.combat.rules)
	for el in ReactionResolver.elements_of_rules(rules):
		if em.by_element.has(String(el)):
			return el
	var keys: Array = em.by_element.keys()
	keys.sort()
	return StringName(String(keys[0]))


## 一枚铸牌：1×1、带附魔、价值固定 [constant TOKEN_VALUE]（补充二）。铸牌的定义没导进来返回 null
static func make_token(db: ItemDatabase, timing: ItemInstance, effect: ItemInstance, value: ItemInstance) -> ItemInstance:
	if db == null or not db.has_def(TOKEN_ID) or timing == null or effect == null or value == null:
		return null
	var ench := forge(timing.def, effect.def, value.def)
	if ench.is_empty():
		return null
	var inst := ItemInstance.create(db.get_def(TOKEN_ID))
	inst.state[KEY] = ench
	inst.state[VALUE_KEY] = TOKEN_VALUE
	return inst


static func is_token(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.tags.has(TOKEN_TAG)


## 铸牌能附给它吗（待定 7 A：只武器）
static func accepts(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.tags.has(&"weapon") and not is_token(inst) \
		and not inst.def.is_unique() and not inst.def.is_lesser() and not inst.def.is_ticket() and not inst.def.is_commission() and not inst.is_bonded()     # 281：红武与劣化版不附魔
#endregion


#region 读附魔
## 这件道具身上的附魔（实例的覆盖定义预置的；没有 = 空）。铸牌自己的那份也从这里读
static func enchant_of(inst: ItemInstance) -> Dictionary:
	if inst == null:
		return {}
	var own: Variant = inst.state.get(KEY, null)
	if own is Dictionary and not (own as Dictionary).is_empty():
		return own
	if inst.def != null and inst.def.enchant != null:
		return inst.def.enchant.to_dict()
	return {}


## 附魔哪里坏了（表里查不到的行）；好的返回空串
static func problem(ench: Dictionary) -> String:
	if ench.is_empty():
		return "空的附魔"
	var t := table(&"timing")
	var e := table(&"effect")
	if t == null or e == null:
		return "铸炉映射表没导入"
	if ForgeTable.find(t.material, StringName(String(ench.get("trigger", "")))) == null:
		return "时机表里没有「%s」" % ench.get("trigger", "")
	if ForgeTable.find(e.material, StringName(String(ench.get("effect", "")))) == null:
		return "效果表里没有「%s」" % ench.get("effect", "")
	return ""


## 拼成一条规则（以宿主身份跑，108）；坏了返回 null
static func rule_of(ench: Dictionary) -> AbilityRule:
	if problem(ench) != "":
		return null
	var t := table(&"timing")
	var e := table(&"effect")
	var tm := ForgeTable.find(t.material, StringName(String(ench["trigger"])))
	var tp := ForgeTable.find(t.purpose, StringName(String(ench.get("direction", ForgeTable.DEFAULT))))
	var tr_ := t.by_rarity(int(ench.get("rate", 0)))
	var em := ForgeTable.find(e.material, StringName(String(ench["effect"])))
	var ep := ForgeTable.find(e.purpose, StringName(String(ench.get("target", ForgeTable.DEFAULT))))
	var er := e.by_rarity(int(ench.get("tier", 0)))
	if tm.trigger == null or em.effect == null:
		return null
	var rule := _timing_rule(tm, tp, tr_)
	var tier := er.tier if er != null else 0
	var guard := _guard(em, ep)
	# 195：攻式 / 守式按用途选；升阶、附带是**追加**的句子（不再替换基础句）；数值只写进基础句（再乘稀有度的 main_mult）
	var main := _stance_effect(em, guard, 0).duplicate(true) as CombatEffect
	_shape_effect(main, em, ep, ench, guard, er.main_mult if er != null else 1.0)
	rule.effects.append(main)
	if not guard:
		var app := _element_apply(em, ep, ench, tier)
		if app != null:
			rule.effects.append(app)
	for step in [1, 2]:
		var extra := _stance_effect(em, guard, step)
		if tier < step or extra == null:
			continue
		var more := extra.duplicate(true) as CombatEffect
		if not guard and more is DealDamage:
			_element_type(more, em, ench)     # 宝石的追加伤害随元素换类型
		rule.effects.append(more)
	return rule


## 时机槽三行拼成的半条规则（扳机 + 节奏，没有效果）：[method rule_of] 与 194 的逐槽显示共用
static func _timing_rule(tm: ForgeEntry, tp: ForgeEntry, p_tr: ForgeEntry) -> AbilityRule:
	var rule := AbilityRule.new()
	rule.trigger = tm.trigger.duplicate(true) as Trigger
	if tp != null:
		_set_props(rule.trigger, tp.trigger_props)
	if rule.trigger is OnItemFired:     # 附魔的「出手时」= 这把武器自己出手（编译挂上时 108 入口也会再绑一次宿主）
		(rule.trigger as OnItemFired).self_only = true
	var cad: Cadence = tm.fixed_cadence if tm.fixed_cadence != null else (p_tr.cadence if p_tr != null else null)
	rule.cadence = (cad.duplicate(true) if cad != null else Always.new()) as Cadence
	# 195：用途的节奏系数乘在冷却上（固定节奏、每次触发不乘），乘完不低于 MIN_COOLDOWN
	if tm.fixed_cadence == null and tp != null and rule.cadence is CooldownCadence:
		var cc := rule.cadence as CooldownCadence
		cc.seconds = maxf(MIN_COOLDOWN, cc.seconds * tp.cadence_mult)
	# 每次都触发只许给「宿主出手时」「开战时」：别的时机（受伤、造成伤害、施加状态、按节拍）每次都触发会自己点燃自己
	if rule.cadence is Always and not (rule.trigger is OnItemFired or rule.trigger is OnBattleStart):
		var cd := CooldownCadence.new()
		cd.seconds = MIN_COOLDOWN
		rule.cadence = cd
	return rule


## 175 补充五：元素行的施加 —— 伤害只是伤害，元素要另写一句施加（`by_element.<元素>.applies: {"buff": "scorch"}`）。
## 待定 补 5.2 A：一阶 1 层，每高一阶多 1 层，最多 [constant MAX_ELEMENT_STACKS] 层。给谁跟主效果一样（用途定）
static func _element_apply(em: ForgeEntry, ep: ForgeEntry, ench: Dictionary, tier: int) -> ApplyStatus:
	var el := String(ench.get("element", ""))
	if el == "" or not em.by_element.has(el):
		return null
	var row: Dictionary = em.by_element[el]
	var spec: Variant = row.get("applies", null)
	if not (spec is Dictionary):
		return null
	var b: BuffDef = ContentLibrary.buffs().get(StringName(String((spec as Dictionary).get("buff", ""))), null)
	if b == null:
		return null
	var eff := ApplyStatus.new()
	eff.buff = b
	eff.stacks = mini(MAX_ELEMENT_STACKS, 1 + maxi(0, tier))
	if not em.self_only and ep != null and ep.target >= 0:
		eff.target = ep.target as CombatEffect.Target
	return eff


## 数值、给谁、按元素换的伤害类型（元素的施加另成一个效果，[method _element_apply]）。
## 195：数值写到这一式的那一项（攻式 `amount_field`、守式 `guard_amount_field`；空 = 不写），原值是负的照负号写（减速 −N）；
## [param mult] 是稀有度的 main_mult。守式的给谁由效果自己写，用途不改；元素只换攻式
static func _shape_effect(eff: CombatEffect, em: ForgeEntry, ep: ForgeEntry, ench: Dictionary, guard: bool = false, mult: float = 1.0) -> void:
	var mag := maxi(1, roundi(maxi(1, int(ench.get("magnitude", 1))) * mult))
	var field := em.guard_amount_field if guard else em.amount_field
	if field != &"" and field in eff:
		var cur: Variant = eff.get(field)
		var sign_ := -1 if (cur is float or cur is int) and cur < 0 else 1
		if cur is float:
			eff.set(field, float(mag * sign_))
		else:
			eff.set(field, mag * sign_)
	if guard:
		return
	if not em.self_only and ep != null and ep.target >= 0 and "target" in eff:
		eff.set("target", ep.target)
	var el := String(ench.get("element", ""))
	if el == "" or not em.by_element.has(el):
		return
	var row: Dictionary = em.by_element[el]
	for k in row:
		var key := String(k)
		if key == "prefix" or key == "prefixes" or key == "applies" or not (key in eff):
			continue
		if key == "buff":
			var b: BuffDef = ContentLibrary.buffs().get(StringName(String(row[k])), null)
			if b != null:
				eff.set(key, b)
		elif typeof(eff.get(key)) == TYPE_STRING_NAME:
			eff.set(key, StringName(String(row[k])))
		else:
			eff.set(key, row[k])


## 195：宝石的追加伤害跟着元素换伤害类型
static func _element_type(eff: CombatEffect, em: ForgeEntry, ench: Dictionary) -> void:
	var el := String(ench.get("element", ""))
	if el == "" or not em.by_element.has(el) or not ("damage_type" in eff):
		return
	var dt: Variant = (em.by_element[el] as Dictionary).get("damage_type", null)
	if dt != null:
		eff.set("damage_type", StringName(String(dt)))


## 195：效果槽这一行用守式吗 —— 用途行写了 guard 且这一行有守式
static func _guard(em: ForgeEntry, ep: ForgeEntry) -> bool:
	return em != null and ep != null and ep.stance == &"guard" and em.guard_effect != null


## 195：这一式的第 [param step] 句（0 基础、1 升阶、2 附带）
static func _stance_effect(em: ForgeEntry, guard: bool, step: int) -> CombatEffect:
	if guard:
		return [em.guard_effect, em.guard_upgraded, em.guard_bonus][step]
	return [em.effect, em.upgraded, em.bonus][step]


static func _base(em: ForgeEntry, guard: bool) -> float:
	return em.guard_base if guard else em.base


## 用途给扳机写的几项：扳机有这一项才写；枚举可以写名字（"DEALT"）
static func _set_props(obj: Object, props: Dictionary) -> void:
	for k in props:
		var key := String(k)
		if not (key in obj):
			continue
		var v: Variant = props[k]
		if v is String and typeof(obj.get(key)) == TYPE_INT:
			v = _enum_value(obj, String(v))
			if v == null:
				continue
		obj.set(key, v)


static func _enum_value(obj: Object, name: String) -> Variant:
	var script: Script = obj.get_script()
	while script != null:
		for c in script.get_script_constant_map().values():
			if c is Dictionary and (c as Dictionary).has(name):
				return int((c as Dictionary)[name])
		script = script.get_base_script()
	return null


## 附魔前缀（「嗜血的」）：按元素换印的用元素那一行的前缀
static func prefix(ench: Dictionary, lang: String = "") -> String:
	var e := table(&"effect")
	if e == null or ench.is_empty():
		return ""
	var em := ForgeTable.find(e.material, StringName(String(ench.get("effect", ""))))
	if em == null:
		return ""
	if _guard(em, ForgeTable.find(e.purpose, StringName(String(ench.get("target", ForgeTable.DEFAULT))))):
		return Names.pick(em.guard_prefixes, em.guard_prefix, lang)
	var el := String(ench.get("element", ""))
	if el != "" and em.by_element.has(el):
		var row: Dictionary = em.by_element[el]
		var by_lang: Dictionary = row.get("prefixes", {})
		return Names.pick(by_lang, String(row.get("prefix", em.prefix)), lang)
	return Names.pick(em.prefixes, em.prefix, lang)


## 附魔的那一句（171 的句子生成）：「出手时 对手施加 2 层流血」
static func sentence(ench: Dictionary) -> String:
	var rule := rule_of(ench)
	return AdjacencyText.rule_phrase(rule) if rule != null else ""
#endregion


#region 逐槽显示（194 §2）
## 一件道具放进 [param slot] 槽贡献的三行（放进去立刻显示，不等三槽满）：
## 时机槽「什么时候 / 方向 / 多久一次」，效果槽「做什么 / 给谁 / 阶」，数值槽「档 / 材质 × 用途 / 合计」。表缺了返回空
static func slot_summary(slot: StringName, def: ItemDef) -> Array[String]:
	var out: Array[String] = []
	var t := table(slot)
	if t == null or def == null:
		return out
	match slot:
		&"timing":
			_timing_summary(t, def, out)
		&"effect":
			_effect_summary(t, def, out)
		&"value":
			_value_summary(t, def, out)
	return out


static func _timing_summary(t: ForgeTable, def: ItemDef, out: Array[String]) -> void:
	var tm := t.by_material(def)
	if tm == null or tm.trigger == null:
		return
	var tp := t.by_purpose(def)
	var rule := _timing_rule(tm, tp, t.by_rarity(def.rarity))
	out.append(UiText.t("forge.sum_when") % Glossary.trigger_text(rule.trigger))
	var said := String((tp.trigger_props if tp != null else {}).get("direction", ""))
	var way := {"DEALT": UiText.t("forge.dir_dealt"), "TAKEN": UiText.t("forge.dir_taken")}.get(said, "—") as String
	if rule.trigger is DamageTrigger:
		way = UiText.t("forge.dir_dealt") if (rule.trigger as DamageTrigger).direction == DamageTrigger.Direction.DEALT else UiText.t("forge.dir_taken")
		out.append(UiText.t("forge.sum_dir") % way)
	else:
		out.append(UiText.t("forge.sum_dir_any") % way)
	var how := UiText.t("forge.every_time")
	if rule.cadence is CooldownCadence:
		how = UiText.t("forge.cooldown") % TextTemplate.num((rule.cadence as CooldownCadence).seconds)
	if tm.fixed_cadence != null:
		how = UiText.t("forge.fixed_cadence") % (UiText.t("forge.once") if rule.trigger is OnBattleStart else how)
	out.append(UiText.t("forge.sum_how") % how)


static func _effect_summary(t: ForgeTable, def: ItemDef, out: Array[String]) -> void:
	var em := t.by_material(def)
	if em == null or em.effect == null:
		return
	var ep := t.by_purpose(def)
	var er := t.by_rarity(def.rarity)
	var guard := _guard(em, ep)
	var ench := {"effect": String(em.key), "target": String(ep.key if ep != null else ForgeTable.DEFAULT), "element": String(_element_for(em, def)),
		"magnitude": maxi(1, roundi(_base(em, guard)))}
	var main := _stance_effect(em, guard, 0).duplicate(true) as CombatEffect
	_shape_effect(main, em, null, ench, guard)
	var pre := prefix(ench)
	out.append(UiText.t("forge.sum_what") % [Glossary.effects_text([main]), UiText.t("forge.prefix_note") % pre if pre != "" else ""])
	out.append(UiText.t("forge.sum_stance") % (UiText.t("forge.guard") if guard else UiText.t("forge.attack")))
	var tier := er.tier if er != null else 0
	var parts: Array[String] = [UiText.t("forge.base")]
	for step in [1, 2]:
		var extra := _stance_effect(em, guard, step)
		if tier >= step and extra != null:
			parts.append(UiText.t("forge.tier_extra") % [UiText.t("forge.tier_up") if step == 1 else UiText.t("forge.tier_bonus"), Glossary.effects_text([extra])])
	var mult := er.main_mult if er != null else 1.0
	out.append(UiText.t("forge.sum_tier") % [UiText.t("repair.sep").join(parts), UiText.t("forge.base_mult") % TextTemplate.num(mult) if mult != 1.0 else ""])


static func _value_summary(t: ForgeTable, def: ItemDef, out: Array[String]) -> void:
	var vr := t.by_rarity(def.rarity)
	var vm := t.by_material(def)
	var vp := t.by_purpose(def)
	var size := vr.size if vr != null else 1.0
	var m := vm.mult if vm != null else 1.0
	var p := vp.mult if vp != null else 1.0
	out.append(UiText.t("forge.sum_size") % [TextTemplate.num(size), def.rarity])
	out.append(UiText.t("forge.sum_mults") % [TextTemplate.num(m), TextTemplate.num(p)])
	out.append(UiText.t("forge.sum_total") % TextTemplate.num(size * m * p))
#endregion


#region 百科对照表（作者 12-05「也要列表」）
## 「铸炉」百科页正文下面的三张对照表：每个槽按材质 / 用途 / 稀有度各一组，一行一条「名字：查到什么」。
## 全按表算，改 data/authoring/forge 跟着变；表缺了返回空
static func codex_lines() -> Array[String]:
	var out: Array[String] = []
	for slot in ForgeTable.SLOTS:
		var t := table(slot)
		if t == null:
			continue
		out.append("")
		out.append(UiText.t("forge.codex_slot") % slot_name(slot))
		for col in ["material", "purpose", "rarity"]:
			var rows: Array[String] = []
			for e in t.get(col) as Array[ForgeEntry]:
				if col == "rarity" and e != null and e.key == ForgeTable.DEFAULT:     # 稀有度只有 0..5，兜底行不给人看
					continue
				var said := _codex_cell(slot, col, e)
				if said != "":
					rows.append(UiText.t("forge.codex_row") % [_codex_key(col, e.key), said])
			if not rows.is_empty():
				out.append(UiText.t("forge.codex_col_" + col))
				out.append_array(rows)
	return out


## 一行的名字：材质（本源三行是标签）、用途标签、稀有度；default = 「其它」
static func _codex_key(col: String, key: StringName) -> String:
	if key == ForgeTable.DEFAULT:
		return UiText.t("forge.codex_default")
	if col == "rarity":
		return UiText.t("tip.rarity_%s" % key)
	var n := ItemMaterials.name_of(key)
	return n if n != "" else TagRegistry.name_of(key)


static func _codex_cell(slot: StringName, col: String, e: ForgeEntry) -> String:
	if e == null:
		return ""
	match [String(slot), col]:
		["timing", "material"]:
			if e.trigger == null:
				return ""
			var s := Glossary.trigger_text(_timing_rule(e, null, null).trigger)
			return s + (UiText.t("forge.codex_fixed") if e.fixed_cadence != null else "")
		["timing", "purpose"]:
			var d := String(e.trigger_props.get("direction", ""))
			var way := {"DEALT": UiText.t("forge.dir_dealt"), "TAKEN": UiText.t("forge.dir_taken")}.get(d, UiText.t("forge.codex_any")) as String
			return UiText.t("forge.codex_dir") % [way, TextTemplate.num(e.cadence_mult)]
		["timing", "rarity"]:
			if e.cadence is CooldownCadence:
				return UiText.t("forge.cooldown") % TextTemplate.num((e.cadence as CooldownCadence).seconds)
			return UiText.t("forge.every_time") if e.cadence != null else ""
		["effect", "material"]:
			var parts: Array[String] = []
			for guard in [false, true]:
				if _stance_effect(e, guard, 0) == null:
					continue
				var ench := {"effect": String(e.key), "magnitude": maxi(1, roundi(_base(e, guard)))}
				var main := _stance_effect(e, guard, 0).duplicate(true) as CombatEffect
				_shape_effect(main, e, null, ench, guard)
				var pre := Names.pick(e.guard_prefixes, e.guard_prefix) if guard else Names.pick(e.prefixes, e.prefix)
				parts.append(UiText.t("forge.codex_stance") % [UiText.t("forge.codex_guard" if guard else "forge.codex_attack"),
					Glossary.strip_bbcode(Glossary.effects_text([main])), UiText.t("forge.prefix_note") % pre if pre != "" else ""])
			return UiText.t("forge.codex_sep").join(parts) + (UiText.t("forge.codex_element") if not e.by_element.is_empty() else "")
		["effect", "purpose"]:
			return UiText.t("forge.codex_guard" if e.stance == &"guard" else "forge.codex_attack")
		["effect", "rarity"]:
			var steps: Array[String] = [UiText.t("forge.base")]
			if e.tier >= 1:
				steps.append(UiText.t("forge.tier_up"))
			if e.tier >= 2:
				steps.append(UiText.t("forge.tier_bonus"))
			return "+".join(steps) + (UiText.t("forge.base_mult") % TextTemplate.num(e.main_mult) if e.main_mult != 1.0 else "")
		["value", "material"], ["value", "purpose"]:
			return "×" + TextTemplate.num(e.mult)
		["value", "rarity"]:
			return "×" + TextTemplate.num(e.size)
	return ""
#endregion

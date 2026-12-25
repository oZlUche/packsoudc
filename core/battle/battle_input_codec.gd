## 平衡检测方案（2026-11-10）§5.1：[CombatantSpec] 和普通值之间来回换，给战斗诊断包（[BattleDiagPack]）用。
##
## 只编结算内核读的东西：生命、属性（基础 / 加算 / 乘算三份）、规则、标签、连结、装载、调用关系（calls / stopped）、轴层数、免疫、只吃哪种伤害、坚持秒数、套装规则。
## 回放用的棋盘与常驻格说明（[member CombatantSpec.board]、[member CombatantSpec.passives]）不编：结算内核不读。
## 规则是资源（[AbilityRule] 及其触发、频率、效果子资源）：编的时候按实例去重、深拷贝内置的子资源，放进 [param rules] 那张表，
## 物品只记下标；外部资源文件（buff 定义等）照旧按路径引用 —— 换了构建、那份文件改了，复现就该对不上，这是想要的
class_name BattleInputCodec
extends RefCounted

const FORMAT := 1


## 编一方。[param rules] 是两方共用的规则表（会往里加）；[param index] 是规则实例 → 下标（去重用，会往里加）
static func encode(spec: CombatantSpec, rules: Array[AbilityRule], index: Dictionary) -> Dictionary:
	var items: Array = []
	for it in spec.items:
		var row := {
			"uid": it.source_uid, "def_id": it.def_id, "tags": it.tags.duplicate(), "stats": stats_to(it.stats),
			"rules": _rule_ids(it.rules, rules, index), "linked": it.linked_uids.duplicate(), "attached": it.attached.duplicate(true),
			"loaded": it.loaded.duplicate(true), "power_mult": it.power_mult,
		}
		if it.calls != 0:     # P04-4 调用关系（MOD-290）：没有调用的包字节不变
			row["calls"] = it.calls
		if it.stopped:
			row["stopped"] = true
		if not it.push.is_empty():     # WEAPON-01：没有的包字节不变
			row["push"] = it.push.duplicate(true)
		if it.early > 0:     # MINE-BOSS-03：同上
			row["early"] = it.early
		if it.late != 0:     # STAGGER-01：没调过的包字节不变
			row["late"] = it.late
		if not it.above.is_empty():     # FLASK-01：同上
			row["above"] = it.above.duplicate()
		items.append(row)
	var out := {
		"format": FORMAT, "max_hp": spec.max_hp, "undying_sec": spec.undying_sec, "immune_buffs": spec.immune_buffs.duplicate(),
		"only_damage_type": spec.only_damage_type, "element_body": String(spec.element_body), "element_body_taken": spec.element_body_taken,
		"axes": spec.axes.duplicate(true), "faith": String(spec.faith),
		"baseline": (stats_to(spec.baseline) as Variant) if spec.baseline != null else null,
		"items": items, "set_rules": _rule_ids(spec.set_rules, rules, index),
		"fed_uids": spec.fed_uids.duplicate(), "loads": spec.loads.duplicate(true),
	}
	if spec.meal_regen_hp != 0.0 or spec.meal_regen_hp_pct != 0.0:     # 355：没吃饭的局字节不变
		out["meal_regen_hp"] = spec.meal_regen_hp
		out["meal_regen_hp_pct"] = spec.meal_regen_hp_pct
	if not spec.halved_buffs.is_empty():     # AILMENT-01：没有减半的局字节不变
		out["halved_buffs"] = spec.halved_buffs.duplicate()
	if spec.taken_pct != 0.0:     # 395：没吃器官的局字节不变
		out["taken_pct"] = spec.taken_pct
	if not spec.taken_by_type.is_empty():     # RAIN-SNOW-02：晴天字节不变
		out["taken_by_type"] = spec.taken_by_type.duplicate()
	if spec.first_cost_pct > 0:     # GARDENER-02
		out["first_cost_pct"] = spec.first_cost_pct
	if spec.guardian_reserve > 0:
		out["guardian_reserve"] = spec.guardian_reserve
		out["guardian_reserve_due"] = spec.guardian_reserve_due
	if spec.magus_mirror:
		out["magus"] = spec.magus_short
	if spec.mother_revive:
		out["mother_revive"] = true
	if not spec.breakers.is_empty():     # UNIQUE-01：没带的局字节不变
		out["breakers"] = spec.breakers.duplicate(true)
	if spec.throws != null:     # THROW-01：同上
		out["throws"] = spec.throws.data()
	if not spec.shuttle.is_empty():     # BAG-PACK-03：同上
		out["shuttle"] = spec.shuttle.duplicate()
	if not spec.racks.is_empty():     # 轮转架：同上
		out["racks"] = spec.racks.duplicate(true)
	if spec.colossus:
		out["colossus_load"] = spec.colossus_load
	if spec.thunder_damage > 0:     # MAP03-C
		out["thunder"] = spec.thunder_damage
	if spec.top_metal > 0:
		out["top_metal"] = spec.top_metal
	if spec.trick != &"":     # HUNTER-02
		out["trick"] = String(spec.trick)
		out["trick_value"] = spec.trick_value
		out["trick_uids"] = spec.trick_uids.duplicate()
		if not spec.trick_rows.is_empty():
			out["trick_rows"] = spec.trick_rows.duplicate()     # MAP07-D
		if not spec.trick_blocks.is_empty():
			out["trick_blocks"] = spec.trick_blocks.duplicate(true)     # MINE-BOSS-03
	if spec.role is EliteOriginBattle:     # ELITE-MOD-01
		out["origin"] = String((spec.role as EliteOriginBattle).id)
	if spec.snatcher:     # RIDGE-BOSS-02
		out["snatcher"] = true
	if not spec.snatch_plan.is_empty():
		out["snatch_plan"] = spec.snatch_plan.duplicate(true)
	if not spec.terrain.is_empty():     # TERRAIN-01
		out["terrain"] = spec.terrain.duplicate(true)
	if not spec.catalog_plan.is_empty():     # RUINS-BOSS-03
		out["catalog_plan"] = spec.catalog_plan.duplicate(true)
	if spec.role != null:
		out.merge(spec.role.data())     # 478
	if spec.stars != null:     # STAR-LINES-01：没有星轨的局字节不变
		out["stars"] = spec.stars.data()
	if spec.elk_antler >= 0:
		out["elk_antler"] = spec.elk_antler
	if spec.frost_crown:
		out["frost_crown"] = true
	if spec.snares:     # MAP06-D
		out["snares"] = true
	if spec.snare_target > 0:
		out["snare_target"] = spec.snare_target
	if spec.hive_sting > 0:
		out["hive_sting"] = spec.hive_sting
	if spec.beat:     # ELITE-01
		out["beat"] = true
	if spec.ore_cart > 0:
		out["ore_cart"] = spec.ore_cart
	if not spec.clock_vent_valves.is_empty():
		out["clock_vent_valves"] = spec.clock_vent_valves.duplicate()
		if spec.clock_vent_vented:
			out["clock_vent_vented"] = true
	return out


## 解一方。[param rules] 是编的时候那张规则表
static func decode(d: Dictionary, rules: Array[AbilityRule]) -> CombatantSpec:
	var spec := CombatantSpec.new()
	spec.max_hp = int(d.get("max_hp", 0))
	spec.undying_sec = float(d.get("undying_sec", 0.0))
	spec.meal_regen_hp = float(d.get("meal_regen_hp", 0.0))     # 355
	spec.meal_regen_hp_pct = float(d.get("meal_regen_hp_pct", 0.0))
	spec.taken_pct = float(d.get("taken_pct", 0.0))     # 395
	spec.taken_by_type = (d.get("taken_by_type", {}) as Dictionary).duplicate()     # RAIN-SNOW-02
	spec.first_cost_pct = int(d.get("first_cost_pct", 0))
	spec.guardian_reserve = int(d.get("guardian_reserve", 0))
	spec.role = RoleBattle.from_data(d)     # 478
	if d.has("stars"):
		spec.stars = StarLines.from_data(d["stars"])
	spec.guardian_reserve_due = int(d.get("guardian_reserve_due", -1))
	if d.get("magus") is bool:
		spec.magus_mirror = true
		spec.magus_short = d.magus
	spec.mother_revive = bool(d.get("mother_revive", false))
	spec.breakers = (d.get("breakers", {}) as Dictionary).duplicate(true)
	Charms.restore(spec.breakers)     # CHARM-01
	if d.has("throws"):
		spec.throws = ThrowPlan.from_data(d["throws"])
	var shuttle: Dictionary = d.get("shuttle", {})
	for k in shuttle:
		spec.shuttle[int(k)] = int(shuttle[k])
	for on: Array in d.get("racks", []):
		spec.racks.append(on.map(func(u: Variant) -> int: return int(u)))
	if d.has("colossus_load"):
		spec.colossus = true
		spec.colossus_load = int(d["colossus_load"])
	spec.thunder_damage = int(d.get("thunder", 0))
	spec.top_metal = int(d.get("top_metal", 0))
	spec.elk_antler = int(d.get("elk_antler", -1))
	spec.frost_crown = bool(d.get("frost_crown", false))
	spec.snares = bool(d.get("snares", false))
	spec.snare_target = int(d.get("snare_target", 0))
	spec.hive_sting = int(d.get("hive_sting", 0))
	if d.has("origin"):
		spec.role = EliteOriginBattle.make(StringName(String(d["origin"])))
	spec.trick = StringName(String(d.get("trick", "")))
	spec.trick_value = int(d.get("trick_value", 0))
	for u in d.get("trick_uids", []):
		spec.trick_uids.append(int(u))
	for u in d.get("trick_rows", []):
		spec.trick_rows.append(int(u))
	for b: Array in d.get("trick_blocks", []):     # 最后一格是 uid，前面是数
		spec.trick_blocks.append(b.slice(0, -1).map(func(n: Variant) -> int: return int(n)) + [(b[-1] as Array).map(func(n: Variant) -> int: return int(n))])
	spec.snatcher = bool(d.get("snatcher", false))
	spec.snatch_plan = (d.get("snatch_plan", {}) as Dictionary).duplicate(true)
	spec.terrain = (d.get("terrain", {}) as Dictionary).duplicate(true)
	if spec.terrain.has("uids"):
		spec.terrain["uids"] = (spec.terrain["uids"] as Array).map(func(u: Variant) -> int: return int(u))
	for one: Dictionary in d.get("catalog_plan", []):
		spec.catalog_plan.append(one.duplicate(true))
	spec.beat = bool(d.get("beat", false))
	spec.ore_cart = int(d.get("ore_cart", 0))
	for u in d.get("clock_vent_valves", []):
		spec.clock_vent_valves.append(int(u))
	spec.clock_vent_vented = bool(d.get("clock_vent_vented", false))
	for b in d.get("immune_buffs", []):
		spec.immune_buffs.append(StringName(b))
	for b in d.get("halved_buffs", []):     # AILMENT-01
		spec.halved_buffs.append(StringName(b))
	spec.only_damage_type = StringName(d.get("only_damage_type", &""))
	spec.element_body = StringName(String(d.get("element_body", "")))     # 426：老诊断包没有 = 空
	spec.element_body_taken = float(d.get("element_body_taken", 1.5))
	spec.axes = (d.get("axes", {}) as Dictionary).duplicate(true)
	spec.faith = StringName(String(d.get("faith", "")))     # 信仰重构 A：老诊断包没有 = 空（只是说明，结算内核不读）
	var base: Variant = d.get("baseline", null)
	spec.baseline = stats_from(base) if base is Dictionary else null
	for e in d.get("items", []):
		var row := e as Dictionary
		var it := CompiledItem.new()
		it.source_uid = int(row.get("uid", 0))
		it.def_id = StringName(row.get("def_id", &""))
		for t in row.get("tags", []):
			it.tags.append(StringName(t))
		it.stats = stats_from(row.get("stats", {}))
		it.rules = _rules_at(row.get("rules", []), rules)
		for u in row.get("linked", []):
			it.linked_uids.append(int(u))
		for a in row.get("attached", []):
			it.attached.append((a as Dictionary).duplicate(true))
		for l in row.get("loaded", []):
			it.loaded.append((l as Dictionary).duplicate(true))
		it.power_mult = int(row.get("power_mult", StatMath.ONE))
		it.calls = int(row.get("calls", 0))     # P04-4（MOD-290）：老诊断包没有 = 不调用、不停手（不猜丢掉的关系）
		it.stopped = bool(row.get("stopped", false))
		it.push = (row.get("push", {}) as Dictionary).duplicate(true)
		it.early = int(row.get("early", 0))
		it.late = int(row.get("late", 0))
		for u in row.get("above", []):
			it.above.append(int(u))
		spec.add(it)
	spec.set_rules = _rules_at(d.get("set_rules", []), rules)
	for u in d.get("fed_uids", []):
		spec.fed_uids.append(int(u))
	spec.loads = (d.get("loads", {}) as Dictionary).duplicate(true)
	return spec


## 属性 → {键: [基础, 加算, 乘算]}（都是定点整数）
static func stats_to(s: StatSet) -> Dictionary:
	var out := {}
	if s == null:
		return out
	for key in s.keys():
		var v := s.ensure(key)
		out[key] = [v.base, v.flat, v.percent]
	return out


static func stats_from(d: Dictionary) -> StatSet:
	var s := StatSet.new()
	for key in d:
		var a: Array = d[key]
		var v := s.ensure(StringName(key))
		v.base = int(a[0])
		v.flat = int(a[1])
		v.percent = int(a[2])
	return s


## 一串规则 → 下标；第一次见的规则深拷贝进表（内置子资源一起拷，外部文件照旧引用）
static func _rule_ids(list: Array[AbilityRule], rules: Array[AbilityRule], index: Dictionary) -> Array[int]:
	var out: Array[int] = []
	for r in list:
		var key := r.get_instance_id()
		if not index.has(key):
			index[key] = rules.size()
			rules.append(r.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL) as AbilityRule)
		out.append(int(index[key]))
	return out


static func _rules_at(ids: Array, rules: Array[AbilityRule]) -> Array[AbilityRule]:
	var out: Array[AbilityRule] = []
	for i in ids:
		var k := int(i)
		if k >= 0 and k < rules.size() and rules[k] != null:
			out.append(rules[k])
	return out

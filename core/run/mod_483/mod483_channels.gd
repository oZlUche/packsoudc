## MOD-483：混合增益列表在局内、掉落和战斗的实际贡献。
## 原 RunBuffs：context 逐个定义、逐个效果，只施加局内效果（RunEffect）；apply_loot 只施加掉落效果（LootEffect）；
## combat_mods / combat_rules 把每个定义的 mods / rules 按列表顺序接起来；不是定义的槽（空、别的资源）跳过。
## 这里从资产目录取真实的通用增益（加一件拼出来的、带掉落效果的通用定义——实装增益里没有掉落效果），独立按定义与子项顺序分列四路，
## 逐项记来源、顺序与次数；局内与掉落分别在新建上下文和有初值的同一上下文上连续施加，单项增量与合计对照；改动返回数组后重读，核定义未被改动。
## 不动激活来源和抽选；只读，不改宿主。
class_name Mod483Channels
extends RefCounted

## 用到的实装增益（避开信仰卡）
const REAL := [&"guard_mainspring", &"card_weapon_damage", &"tech_hauling_1", &"marked", &"weakened"]


static func real_defs() -> Dictionary:
	var all := RunBuffs.load_all()
	var out := {}
	for id: StringName in REAL:
		if all.has(id):
			out[id] = all[id]
	return out


## 拼出来的通用定义：两次额外抽取、稀有度 3 偏好 +10、负重 +2、一条加算伤害
static func mixed_def() -> RunBuffDef:
	var d := RunBuffDef.new()
	d.id = &"mod483_mixed"
	var er := ExtraRolls.new()
	er.rolls = 2
	var rb := RarityBias.new()
	rb.rarity = 3
	rb.amount = 10
	var cc := CarryCapacityBonus.new()
	cc.amount = 2
	var effs: Array[Effect] = [er, cc, rb]
	d.effects = effs
	var mods: Array[StatModifier] = [StatModifier.make(&"damage", StatModifier.Mode.ADD, 3.0)]
	d.mods = mods
	return d


static func lists(defs: Dictionary) -> Array:
	var mixed := mixed_def()
	var mix := [mixed, defs[&"guard_mainspring"], defs[&"card_weapon_damage"], defs[&"tech_hauling_1"]]
	var rev := mix.duplicate()
	rev.reverse()
	return [
		{"name": "混合效果", "defs": mix},
		{"name": "仅标签", "defs": [defs[&"marked"]]},
		{"name": "空定义槽", "defs": [null, defs[&"tech_hauling_1"], StatModifier.new(), RunBuffDef.new(), defs[&"weakened"]]},
		{"name": "重复定义", "defs": [defs[&"tech_hauling_1"], defs[&"tech_hauling_1"], mixed, mixed]},
		{"name": "反向排列", "defs": rev},
	]


# ---------- 独立分列 ----------

static func _kind(e: Variant) -> String:
	if e is RunEffect:
		return "局内"
	if e is LootEffect:
		return "掉落"
	return "其他"


static func _cls(o: Object) -> String:
	var s: Variant = o.get_script()
	return String((s as Script).resource_path.get_file().get_basename()) if s is Script else o.get_class()


static func slot_name(d: Variant) -> String:
	if d == null:
		return "空"
	if not (d is RunBuffDef):
		return "非定义（%s）" % _cls(d as Object)
	var id := String((d as RunBuffDef).id)
	return id if id != "" else "无名定义"


## 四路分列：[{slot, src, kind, what}]
static func split(defs: Array) -> Dictionary:
	var run: Array = []
	var loot: Array = []
	var other: Array = []
	var mods: Array = []
	var rules: Array = []
	var tags: Array = []
	for i in defs.size():
		var d: Variant = defs[i]
		if not (d is RunBuffDef):
			continue
		var def := d as RunBuffDef
		for j in def.effects.size():
			var e: Variant = def.effects[j]
			var row := {"slot": i, "src": slot_name(def), "n": j, "obj": e, "what": _cls(e as Object) if e != null else "空效果"}
			match _kind(e):
				"局内":
					run.append(row)
				"掉落":
					loot.append(row)
				_:
					other.append(row)
		for j in def.mods.size():
			mods.append({"slot": i, "src": slot_name(def), "n": j, "obj": def.mods[j]})
		for j in def.rules.size():
			rules.append({"slot": i, "src": slot_name(def), "n": j, "obj": def.rules[j]})
		for t in def.tags:
			tags.append("%s:%s" % [slot_name(def), t])
	return {"run": run, "loot": loot, "other": other, "mods": mods, "rules": rules, "tags": tags}


# ---------- 读数 ----------

static func dump(o: Object) -> Dictionary:
	var out := {}
	for p: Dictionary in o.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE == 0:
			continue
		var v: Variant = o.get(String(p["name"]))
		if v is Array:
			out[p["name"]] = "[%d 项]" % (v as Array).size() if (v as Array).any(func(x: Variant) -> bool: return x is Object) else str(v)
		elif v is Object:
			out[p["name"]] = _cls(v as Object)
		else:
			out[p["name"]] = str(v)
	return out


static func diff(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for k: Variant in b:
		if str(a.get(k)) != str(b[k]):
			out[k] = [a.get(k), b[k]]
	return out


static func loot_seed() -> LootContext:
	var c := LootContext.new()
	c.rolls = 2
	c.luck = 4
	c.rarity_bias = {3: 5}
	return c


static func run_list(spec: Dictionary) -> Dictionary:
	var defs: Array = spec["defs"]
	var sp := split(defs)
	var bad: Array = []
	# 战斗：顺序与同一对象
	var mods := RunBuffs.combat_mods(defs)
	var rules := RunBuffs.combat_rules(defs)
	if mods.size() != (sp["mods"] as Array).size():
		bad.append("战斗属性 %d 条 != %d" % [mods.size(), (sp["mods"] as Array).size()])
	else:
		for i in mods.size():
			if not is_same(mods[i], sp["mods"][i]["obj"]):
				bad.append("战斗属性第 %d 条不同" % i)
	if rules.size() != (sp["rules"] as Array).size():
		bad.append("规则 %d 条 != %d" % [rules.size(), (sp["rules"] as Array).size()])
	else:
		for i in rules.size():
			if not is_same(rules[i], sp["rules"][i]["obj"]):
				bad.append("规则第 %d 条不同" % i)
	# 局内：原 context 与按自己的次序逐项施加
	var base := dump(RunContext.new())
	var host := dump(RunBuffs.context(defs))
	var mine_ctx := RunContext.new()
	var singles: Array = []
	for row: Dictionary in sp["run"]:
		(row["obj"] as RunEffect).modify(mine_ctx)
		var one := RunContext.new()
		(row["obj"] as RunEffect).modify(one)
		singles.append({"src": row["src"], "what": row["what"], "delta": diff(base, dump(one))})
	if str(dump(mine_ctx)) != str(host):
		bad.append("局内合计不同：%s" % [diff(dump(mine_ctx), host)])
	# 掉落：新建上下文、有初值的上下文、同一上下文连施两次
	var fresh := LootContext.new()
	RunBuffs.apply_loot(defs, fresh)
	var mine_fresh := LootContext.new()
	var loot_singles: Array = []
	for row: Dictionary in sp["loot"]:
		(row["obj"] as LootEffect).modify(mine_fresh)
		var one := LootContext.new()
		(row["obj"] as LootEffect).modify(one)
		loot_singles.append({"src": row["src"], "what": row["what"], "delta": diff(dump(LootContext.new()), dump(one))})
	if str(dump(fresh)) != str(dump(mine_fresh)):
		bad.append("掉落（新建）不同")
	var seeded := loot_seed()
	RunBuffs.apply_loot(defs, seeded)
	var once := dump(seeded)
	RunBuffs.apply_loot(defs, seeded)
	var twice := dump(seeded)
	var mine_seed := loot_seed()
	for _k in 2:
		for row: Dictionary in sp["loot"]:
			(row["obj"] as LootEffect).modify(mine_seed)
	if str(twice) != str(dump(mine_seed)):
		bad.append("掉落（有初值连施两次）不同")
	# 串改：改返回数组后重读
	var before_mods := str(mods.map(func(m: StatModifier) -> String: return "%s/%s/%s" % [m.stat, m.mode, m.amount]))
	var sizes_before: Array = defs.map(func(d: Variant) -> int: return (d as RunBuffDef).mods.size() if d is RunBuffDef else -1)
	mods.append(StatModifier.make(&"damage", StatModifier.Mode.ADD, 99.0))
	mods.reverse()
	rules.clear()
	var again := RunBuffs.combat_mods(defs)
	var sizes_after: Array = defs.map(func(d: Variant) -> int: return (d as RunBuffDef).mods.size() if d is RunBuffDef else -1)
	var polluted := str(again.map(func(m: StatModifier) -> String: return "%s/%s/%s" % [m.stat, m.mode, m.amount])) != before_mods or sizes_before != sizes_after \
		or RunBuffs.combat_rules(defs).size() != (sp["rules"] as Array).size()
	if polluted:
		bad.append("改返回数组后定义被改动")
	var shared := not again.is_empty() and is_same(again[0], sp["mods"][0]["obj"])
	return {"name": spec["name"], "slots": defs.map(func(d: Variant) -> String: return slot_name(d)), "split": sp,
		"mods": mods.size() - 1, "rules": (sp["rules"] as Array).size(), "run_total": diff(base, host), "run_singles": singles,
		"loot_fresh": diff(dump(LootContext.new()), dump(fresh)), "loot_singles": loot_singles,
		"loot_once": diff(dump(loot_seed()), once), "loot_twice": diff(dump(loot_seed()), twice),
		"polluted": polluted, "shared": shared, "tags": RunBuffs.has_tag(defs, &"marked"), "bad": bad}


## 去掉对象引用的读数（两轮重放比对、证据表用）
static func digest(res: Dictionary) -> Dictionary:
	var out := res.duplicate(true)
	for r: Dictionary in out.get("rows", []):
		for k: String in r["split"]:
			if r["split"][k] is Array:
				for row: Variant in r["split"][k]:
					if row is Dictionary:
						(row as Dictionary).erase("obj")
	return out


static func look(cfg: Mod483Config = null) -> Dictionary:
	var c := cfg if cfg != null else Mod483Config.from({})
	if c.why() != "":
		return {"stopped": c.why()}
	var defs := real_defs()
	if defs.size() != REAL.size():
		return {"stopped": "缺实装增益 %s" % [REAL.filter(func(x: StringName) -> bool: return not defs.has(x))]}
	var rows: Array = []
	for spec: Dictionary in lists(defs):
		rows.append(run_list(spec))
	return {"rows": rows}

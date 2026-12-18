## MOD-290：战斗诊断输入的双侧还原核对（只读）。对照 [BattleInputCodec] 的 encode / decode 和两方共用的规则表：
##   [method check_specs] 拿开打前的双方，另起一张规则表编一遍、解回来，逐项比原来和还原的，报第一处不一致
##   （哪一方、单位字段 / 第几件物品 / 规则下标 / 属性键和基础、加算、乘算哪一份）；
##   [method check_pack] 核一份诊断包：构建对不对、格式和规则表空位、每件物品引用的下标在不在表里、
##   两方解回来再编一遍是不是同一份；给了原来的双方就再逐项比，认得出两方装反了；
##   [method duel] 原来的双方和还原的双方各打一场（同一个随机数状态，各自深拷贝），逐事件比，报第一处不同。
## 按原协议不比棋盘展示（[member CombatantSpec.board]）和常驻说明（[member CombatantSpec.passives]）。
## 规则按内容比（[method fingerprint]：内置子资源展开、外部文件按路径），共享关系另比：
## 原来是同一个规则实例的，还原后也得是同一个；原来是内容相同的两个实例，还原后也得是两个。
## 不写文件、不改原规则表和原诊断包，也不接 MOD-170 的写入。
class_name Mod290InputCheck
extends RefCounted

const OK := ""
const BUILD := "mod290:build"            # 不是本构建抓的包：不当可信输入
const FORMAT := "mod290:format"          # 格式不认得、不是两方
const RULE_MISSING := "mod290:rule_missing"   # 规则表有空位 / 读不出来，或下标指到表外（漏规则）
const RULE_INDEX := "mod290:rule_index"  # 下标指到了内容不同的规则（错索引）
const RULE_SHARE := "mod290:rule_share"  # 同一实例 / 独立实例的共享关系变了
const SIDE := "mod290:side"              # 两方装反了（错侧）
const UNIT := "mod290:unit"              # 单位字段
const ITEM := "mod290:item"              # 物品字段（件数、uid、标签、连结、装载……）
const STAT := "mod290:stat"              # 属性分量
const RULE := "mod290:rule"              # 规则条数 / 内容
const ROUNDTRIP := "mod290:roundtrip"    # 包里的一方解了再编不是同一份
const EVENT := "mod290:event"            # 对打：事件 / 胜方 / 时长 / 最终资源不同

## 单位上比的字段（结算内核读的；棋盘、常驻说明不比）
const UNIT_FIELDS: Array[String] = ["max_hp", "undying_sec", "taken_pct", "immune_buffs", "only_damage_type", "element_body",
	"element_body_taken", "faith", "meal_regen_hp", "meal_regen_hp_pct", "axes", "fed_uids", "loads"]
## 物品上比的字段（属性、规则另比）
const ITEM_FIELDS: Array[String] = ["source_uid", "def_id", "tags", "linked_uids", "attached", "loaded", "power_mult", "calls", "stopped"]
const PARTS: Array[String] = ["base", "flat", "percent"]
const DEPTH := 12


## 一条规则（或任何资源）按内容的摘要：它自己总是展开（编码时拷进表的那份没有路径），存盘属性逐个展开，内置子资源递归，外部文件按路径
static func fingerprint(r: Resource) -> String:
	return JSON.stringify(_flat(r, 0, true), "", true).sha256_text().substr(0, 16)


static func _flat(v: Variant, depth: int, top: bool = false) -> Variant:
	if depth > DEPTH:
		return "<deep>"
	if v is Resource:
		var res := v as Resource
		var path := res.resource_path
		if not top and path != "" and not path.contains("::"):
			return {"@path": path}
		var out := {"@class": res.get_class(), "@script": (res.get_script() as Script).resource_path if res.get_script() != null else ""}
		for p in res.get_property_list():
			var usage := int(p["usage"])
			var pname := String(p["name"])
			if usage & PROPERTY_USAGE_STORAGE == 0 or pname in ["resource_path", "resource_name", "resource_local_to_scene", "resource_scene_unique_id", "script"]:
				continue
			out[pname] = _flat(res.get(pname), depth + 1)
		return out
	if v is Array:
		var arr: Array = []
		for e in v:
			arr.append(_flat(e, depth + 1))
		return arr
	if v is Dictionary:
		var d := {}
		for k in v:
			d[str(k)] = _flat(v[k], depth + 1)
		return d
	if v is Object:
		return "<obj>"
	if v is float:
		return var_to_str(v)
	return JSON.from_native(v)


## 开打前的双方 → 另起一张规则表编、解，逐项比。返回 [code]{ok, why, rules, first}[/code]（first：第一处不一致，没有 = 空）
static func check_specs(a: CombatantSpec, b: CombatantSpec) -> Dictionary:
	var rules: Array[AbilityRule] = []
	var index := {}
	var sides := [BattleInputCodec.encode(a, rules, index), BattleInputCodec.encode(b, rules, index)]
	var back: Array[CombatantSpec] = [BattleInputCodec.decode(sides[0], rules), BattleInputCodec.decode(sides[1], rules)]
	var first := compare_specs([a, b] as Array[CombatantSpec], back)
	return {"ok": first.is_empty(), "why": String(first.get("kind", OK)), "rules": rules.size(), "first": first}


## 两组双方逐项比：一样返回空；不一样返回第一处 [code]{kind, side, item?, uid?, field, key?, part?, rule?, want, got}[/code]。
## 两方各自不一样、但交叉对上了 → 报错侧
static func compare_specs(want: Array[CombatantSpec], got: Array[CombatantSpec]) -> Dictionary:
	if want.size() != 2 or got.size() != 2 or got[0] == null or got[1] == null:
		return {"kind": FORMAT, "side": -1, "field": "sides", "want": want.size(), "got": got.size()}
	var d0 := _side(want[0], got[0], 0)
	if d0.is_empty():
		var d1 := _side(want[1], got[1], 1)
		if d1.is_empty():
			return _shares(want, got)
		return d1
	if _side(want[0], got[1], 0).is_empty() and _side(want[1], got[0], 1).is_empty():
		return {"kind": SIDE, "side": 0, "field": "sides", "want": "我方在 0", "got": "两方对调"}
	return d0


static func _side(w: CombatantSpec, g: CombatantSpec, side: int) -> Dictionary:
	for f in UNIT_FIELDS:
		if not _same(w.get(f), g.get(f)):
			return {"kind": UNIT, "side": side, "field": f, "want": w.get(f), "got": g.get(f)}
	var sd := _stats(w.baseline, g.baseline)
	if not sd.is_empty():
		sd.merge({"kind": STAT, "side": side, "field": "baseline"})
		return sd
	var rd := _rules(w.set_rules, g.set_rules)
	if not rd.is_empty():
		rd.merge({"side": side, "field": "set_rules"})
		return rd
	if w.items.size() != g.items.size():
		return {"kind": ITEM, "side": side, "field": "items", "want": w.items.size(), "got": g.items.size()}
	for i in w.items.size():
		var wi := w.items[i]
		var gi := g.items[i]
		for f in ITEM_FIELDS:
			if not _same(wi.get(f), gi.get(f)):
				return {"kind": ITEM, "side": side, "item": i, "uid": wi.source_uid, "field": f, "want": wi.get(f), "got": gi.get(f)}
		var s := _stats(wi.stats, gi.stats)
		if not s.is_empty():
			s.merge({"kind": STAT, "side": side, "item": i, "uid": wi.source_uid, "field": "stats"})
			return s
		var r := _rules(wi.rules, gi.rules)
		if not r.is_empty():
			r.merge({"side": side, "item": i, "uid": wi.source_uid, "field": "rules"})
			return r
	return {}


static func _same(x: Variant, y: Variant) -> bool:
	return JSON.stringify(_flat(x, 0), "", true) == JSON.stringify(_flat(y, 0), "", true)


## 属性逐键逐份：第一处不同 [code]{key, part, want, got}[/code]
static func _stats(w: StatSet, g: StatSet) -> Dictionary:
	if (w == null) != (g == null):
		return {"key": "", "part": "", "want": w != null, "got": g != null}
	var a := BattleInputCodec.stats_to(w)
	var b := BattleInputCodec.stats_to(g)
	var keys: Array = a.keys()
	for k in b.keys():
		if not keys.has(k):
			keys.append(k)
	keys.sort_custom(func(x, y): return String(x) < String(y))
	for k in keys:
		var va: Array = a.get(k, [0, 0, 0])
		var vb: Array = b.get(k, [0, 0, 0])
		for p in 3:
			if int(va[p]) != int(vb[p]):
				return {"key": String(k), "part": PARTS[p], "want": int(va[p]), "got": int(vb[p])}
	return {}


static func _rules(w: Array[AbilityRule], g: Array[AbilityRule]) -> Dictionary:
	if w.size() != g.size():
		return {"kind": RULE_MISSING if g.size() < w.size() else RULE, "rule": mini(w.size(), g.size()), "want": w.size(), "got": g.size()}
	for k in w.size():
		var fw := fingerprint(w[k]) if w[k] != null else "<null>"
		var fg := fingerprint(g[k]) if g[k] != null else "<null>"
		if fw != fg:
			return {"kind": RULE_INDEX, "rule": k, "want": fw, "got": fg}
	return {}


## 共享关系：原来哪几处引用的是同一个规则实例，还原后也得一样
static func _shares(want: Array[CombatantSpec], got: Array[CombatantSpec]) -> Dictionary:
	var wl := _refs(want)
	var gl := _refs(got)
	var wseen := {}
	var gseen := {}
	for n in wl.size():
		var wid: int = (wl[n]["rule"] as Object).get_instance_id()
		var gid: int = (gl[n]["rule"] as Object).get_instance_id()
		var wfirst: int = wseen.get(wid, n)
		var gfirst: int = gseen.get(gid, n)
		wseen[wid] = wfirst
		gseen[gid] = gfirst
		if wfirst != gfirst:
			var at: Dictionary = wl[n]
			return {"kind": RULE_SHARE, "side": at["side"], "item": at["item"], "rule": at["at"], "field": "share",
				"want": wfirst != n, "got": gfirst != n}
	return {}


## 两方所有规则引用（先物品后套装），[code]{side, item（-1 = 套装）, at, rule}[/code]
static func _refs(specs: Array[CombatantSpec]) -> Array:
	var out: Array = []
	for side in specs.size():
		var s := specs[side]
		for i in s.items.size():
			for k in s.items[i].rules.size():
				out.append({"side": side, "item": i, "at": k, "rule": s.items[i].rules[k]})
		for k in s.set_rules.size():
			out.append({"side": side, "item": -1, "at": k, "rule": s.set_rules[k]})
	return out


## 核一份诊断包（只读）。[param origin] 给了（开打前的双方）就再逐项比。
## 返回 [code]{ok, why, trusted, problems, first}[/code]
static func check_pack(pack: BattleDiagPack, origin: Array = []) -> Dictionary:
	var out := {"ok": false, "why": OK, "trusted": false, "problems": [] as Array[String], "first": {}}
	if pack == null:
		out["why"] = FORMAT
		return out
	var build := String(pack.meta.get(ExperimentManifest.K_BUILD, ""))
	out["trusted"] = build == BuildInfo.id()
	if not bool(out["trusted"]):
		out["why"] = BUILD
		out["first"] = {"kind": BUILD, "side": -1, "field": "build", "want": BuildInfo.id(), "got": build}
		return out
	out["problems"] = pack.problems()
	if pack.format != BattleDiagPack.FORMAT or pack.sides.size() != 2:
		return _fail(out, {"kind": FORMAT, "side": -1, "field": "format", "want": [BattleDiagPack.FORMAT, 2], "got": [pack.format, pack.sides.size()]})
	for side in 2:
		var d: Dictionary = pack.sides[side]
		var rows: Array = d.get("items", [])
		for i in rows.size():
			var bad := _bad_ids((rows[i] as Dictionary).get("rules", []), pack.rules)
			if bad >= 0:
				return _fail(out, {"kind": RULE_MISSING, "side": side, "item": i, "uid": int((rows[i] as Dictionary).get("uid", 0)),
					"field": "rules", "rule": bad, "want": pack.rules.size(), "got": (rows[i] as Dictionary).get("rules", [])})
		var sbad := _bad_ids(d.get("set_rules", []), pack.rules)
		if sbad >= 0:
			return _fail(out, {"kind": RULE_MISSING, "side": side, "field": "set_rules", "rule": sbad, "want": pack.rules.size(), "got": d.get("set_rules", [])})
	var specs := pack.specs()
	var rules: Array[AbilityRule] = []
	var index := {}
	for side in 2:
		var again := BattleInputCodec.encode(specs[side], rules, index)
		var diff := _roundtrip(pack.sides[side], again, pack.rules, rules)
		if diff != "":
			return _fail(out, {"kind": ROUNDTRIP, "side": side, "field": diff, "want": pack.sides[side].get(diff), "got": again.get(diff)})
	if origin.size() == 2:
		var first := compare_specs([origin[0], origin[1]] as Array[CombatantSpec], specs)
		if not first.is_empty():
			return _fail(out, first)
	out["ok"] = (out["problems"] as Array).is_empty()
	return out


static func _fail(out: Dictionary, first: Dictionary) -> Dictionary:
	out["first"] = first
	out["why"] = String(first.get("kind", OK))
	return out


## 下标串里第一个读不出来的位置（表外 / 空位）；都好返回 -1
static func _bad_ids(ids: Array, rules: Array[AbilityRule]) -> int:
	for n in ids.size():
		var k := int(ids[n])
		if k < 0 or k >= rules.size() or rules[k] == null:
			return n
	return -1


## 包里的一方和解了再编的那一份比：规则下标换成内容摘要再比（新表的下标可以不同）。一样返回空，不一样返回第一个不同的键
static func _roundtrip(old: Dictionary, again: Dictionary, old_rules: Array[AbilityRule], new_rules: Array[AbilityRule]) -> String:
	var a := _by_print(old, old_rules)
	var b := _by_print(again, new_rules)
	var keys: Array = a.keys()
	for k in b.keys():
		if not keys.has(k):
			keys.append(k)
	keys.sort()
	for k in keys:
		if JSON.stringify(a.get(k), "", true) != JSON.stringify(b.get(k), "", true):
			return String(k)
	return ""


static func _by_print(d: Dictionary, rules: Array[AbilityRule]) -> Dictionary:
	var out: Dictionary = _flat(d, 0)
	var items: Array = []
	for row in d.get("items", []):
		var r: Dictionary = _flat(row, 0)
		r["rules"] = _prints((row as Dictionary).get("rules", []), rules)
		items.append(r)
	out["items"] = items
	out["set_rules"] = _prints(d.get("set_rules", []), rules)
	return out


static func _prints(ids: Array, rules: Array[AbilityRule]) -> Array:
	var out: Array = []
	for i in ids:
		var k := int(i)
		out.append(fingerprint(rules[k]) if k >= 0 and k < rules.size() and rules[k] != null else "<missing>")
	return out


## 原来的双方和还原的双方各打一场：同一个随机数状态；两边都先各自编解一份再打，不动传进来的。
## [param restored] 不给就用 [method check_specs] 那样另起一张表还原；给了（比如诊断包解出来的）就用它。
## 返回 [code]{ok, why, first, origin, restored}[/code]（origin / restored 是 [method BattleDiagPack.summary]）
static func duel(a: CombatantSpec, b: CombatantSpec, rng_seed: int, rng_state: int, limit: float, overtime: OvertimeRules = null,
		restored: Array = []) -> Dictionary:
	var mine := _copy([a, b])
	var back: Array[CombatantSpec] = []
	if restored.size() == 2:
		back = _copy(restored)
	else:
		var rules: Array[AbilityRule] = []
		var index := {}
		var sides := [BattleInputCodec.encode(a, rules, index), BattleInputCodec.encode(b, rules, index)]
		back = [BattleInputCodec.decode(sides[0], rules), BattleInputCodec.decode(sides[1], rules)]
	_keep_unencoded([a, b], mine)
	var want := BattleDiagPack.summary(BattleSim.run(mine[0], mine[1], _rng(rng_seed, rng_state), limit, overtime))
	var got := BattleDiagPack.summary(BattleSim.run(back[0], back[1], _rng(rng_seed, rng_state), limit, overtime))
	var diff := BattleDiagPack.compare(want, got)
	if not diff.is_empty():
		diff["kind"] = EVENT
	return {"ok": diff.is_empty(), "why": String(diff.get("kind", OK)), "first": diff, "origin": want, "restored": got}


static func _rng(s: int, state: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = s
	r.state = state
	return r


## 各自深拷贝一份（经编解，规则实例照原样各拷一份）
static func _copy(specs: Array) -> Array[CombatantSpec]:
	var rules: Array[AbilityRule] = []
	var index := {}
	var sides := [BattleInputCodec.encode(specs[0], rules, index), BattleInputCodec.encode(specs[1], rules, index)]
	return [BattleInputCodec.decode(sides[0], rules), BattleInputCodec.decode(sides[1], rules)] as Array[CombatantSpec]


## 「原来的」那一场要带上编解码不带的字段（调用关系），不然两边一样不出差别
static func _keep_unencoded(src: Array, dst: Array[CombatantSpec]) -> void:
	for side in 2:
		var s := src[side] as CombatantSpec
		for i in mini(s.items.size(), dst[side].items.size()):
			dst[side].items[i].calls = s.items[i].calls
			dst[side].items[i].stopped = s.items[i].stopped

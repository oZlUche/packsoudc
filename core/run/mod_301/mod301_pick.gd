## MOD-301：敌人招牌、套路和保底武器选取，只读明细。
##
## 沿原 EnemyPlacer.choose_items 的次序，在随机流复制上逐段记：招牌（收下 / 无定义 / 件数满）、套路骨架（无定义跳过）、
## 固定段长度、流派池与通用池（招牌已有杖就各去掉杖）、流派件数与原因、两次抽取各抽到什么、信仰统一（定下的信仰、换掉与去掉的）、
## 保底武器（坏套路不补、池里没有武器、已有几把、换掉的位置）。每段都调原函数，只比前后。
## 另在同起点的第二条流上跑原 choose_items，比清单与下一随机值；固定段与敌人定义不变。不选敌人、不排棋盘。
class_name Mod301Pick
extends RefCounted

const K := preload("res://core/run/mod_301/mod301_keys.gd")
const P := preload("res://core/enemies/enemy_placer.gd")


static func _rng(seed_: int, state: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = seed_
	g.state = state
	return g


static func _s(ids: Array) -> Array:
	return ids.map(func(x: StringName) -> String: return String(x))


## 敌人定义里本卡读到的部分（用来核「原定义不变」）
static func def_mark(def: EnemyDef, strength: int) -> Array:
	return [_s(def.signature), _s(def.signature_at(strength)), _s(def.schools), def.builds.size(), def.loadout]


## 位置上前后不同的：[{at, was, now}]；长度变了另记 removed
static func _changes(before: Array[StringName], after: Array[StringName]) -> Array:
	var out: Array = []
	for i in mini(before.size(), after.size()):
		if before[i] != after[i]:
			out.append({"at": i, "was": String(before[i]), "now": String(after[i])})
	return out


static func explain(def: EnemyDef, rule: EnemyLoadout, items: ItemDatabase, count: int, seed_: int, state: int,
		rarity_cap: int = -1, strength: int = -1, build: EnemyBuild = null, weapon_cap: int = -1, no_true: bool = false,
		cfg: Variant = {}) -> Dictionary:
	var k := K.resolve(cfg)
	if not bool(k["on"]):
		return {"on": false, "why": k["why"]}
	if def == null or rule == null or items == null:
		return {"on": true, "why": "no_input"}
	var mark := def_mark(def, strength if strength >= 0 else def.strength)
	var rng := _rng(seed_, state)
	var picks: Array[StringName] = []
	var sig_rows: Array = []
	for sid in def.signature_at(strength if strength >= 0 else def.strength):
		var why := "ok"
		if not items.has_def(sid):
			why = "no_def"
		elif picks.size() >= count:
			why = "no_room"
		sig_rows.append({"id": String(sid), "why": why})
		if why == "ok":
			picks.append(sid)
	var build_rows: Array = []
	if build != null:
		for bid in build.items:
			var ok := items.has_def(bid)
			build_rows.append({"id": String(bid), "why": "ok" if ok else "no_def"})
			if ok:
				picks.append(bid)
	var fixed := picks.size()
	var fixed_ids: Array = _s(picks)
	var school_pool := P.school_items(def.schools, items, rarity_cap, def, weapon_cap, no_true)
	var common_pool := P.common_items(def.schools, rule, items, rarity_cap, def, weapon_cap, no_true)
	var staff := P._has_tag(picks, items, P.STAFF)
	if staff:
		school_pool = P._without_tag(school_pool, items, P.STAFF)
		common_pool = P._without_tag(common_pool, items, P.STAFF)
	var room := maxi(0, count - picks.size())
	var n_school := 0
	var school_why := "empty"
	if not school_pool.is_empty():
		n_school = clampi(maxi(rule.min_school, roundi(float(count) * rule.school_share)), 0, room)
		school_why = "share"
	if common_pool.is_empty():
		n_school = room if not school_pool.is_empty() else 0
		school_why = "common_empty" if not school_pool.is_empty() else "both_empty"
	var a := picks.size()
	P._draw(picks, school_pool, n_school, rule.allow_repeat, rng)
	var drawn_school: Array = _s(picks.slice(a))
	var rest := count - picks.size()
	var rest_from := "common"
	a = picks.size()
	if not common_pool.is_empty():
		P._draw(picks, common_pool, rest, rule.allow_repeat, rng)
	elif not school_pool.is_empty():
		rest_from = "school"
		P._draw(picks, school_pool, rest, rule.allow_repeat, rng)
	else:
		rest_from = "none"
	var drawn_rest: Array = _s(picks.slice(a))
	var faith := {"on": rule.single_faith}
	if rule.single_faith:
		var before := picks.duplicate()
		var tag := P._unify_faith(picks, fixed, items, rng, school_pool, common_pool, def.schools)
		school_pool = P._same_faith(school_pool, tag, items)
		common_pool = P._same_faith(common_pool, tag, items)
		faith.merge({"tag": String(tag), "before": _s(before), "removed": before.size() - picks.size(), "changed": _changes(before, picks) if before.size() == picks.size() else []})
	var weapons := {"bad_build": build != null and build.is_bad(), "min": rule.min_weapons}
	if build == null or not build.is_bad():
		var pool_weapons := 0
		var seen := {}
		for id in school_pool + common_pool:
			if items.get_def(id).tags.has(rule.weapon_tag) and not seen.has(id):
				seen[id] = true
				pool_weapons += 1
		var have := 0
		for id in picks:
			if items.get_def(id).tags.has(rule.weapon_tag):
				have += 1
		var before_w := picks.duplicate()
		P._ensure_weapons(picks, fixed, school_pool, common_pool, rule, items, rng)
		weapons.merge({"pool": pool_weapons, "have": have, "changed": _changes(before_w, picks)})
	var real_rng := _rng(seed_, state)
	var real := P.choose_items(def, rule, items, count, real_rng, rarity_cap, strength, build, weapon_cap, no_true)
	var fixed_kept: bool = _s(picks.slice(0, fixed)) == fixed_ids
	return {"on": true, "why": "ok", "signature": sig_rows, "build": build_rows, "fixed": fixed, "fixed_ids": fixed_ids, "fixed_kept": fixed_kept,
		"pools": {"school": school_pool.size(), "common": common_pool.size(), "staff_cut": staff}, "school": {"n": n_school, "why": school_why, "room": room},
		"drawn_school": drawn_school, "rest": {"n": rest, "from": rest_from}, "drawn_rest": drawn_rest, "faith": faith, "weapons": weapons,
		"picks": _s(picks), "real": _s(real), "state": rng.state, "real_state": real_rng.state,
		"same": _s(picks) == _s(real) and rng.state == real_rng.state, "def_same": def_mark(def, strength if strength >= 0 else def.strength) == mark}

## MOD-366：难度实验的倍率顺序和副本隔离。照原 BalanceMutation.foe_mults / foe_content / scale_hp，
## 从同一份敌人内容分出对照组（原件编译）与实验组（改数副本编译再乘生命），逐项手算倍率与取整；
## 两轮交换执行顺序看结果；分开「没命中回原引用」与「命中回独立副本」，核原内容、档位表、原编译件不变
class_name Mod366Copy
extends RefCounted

const BM := preload("res://core/run/calibration/balance_mutation.gd")
const EK := preload("res://core/enemies/enemy_kit.gd")


## 独立展开倍率：先通配 * 再点名，同一属性相乘。{factors: [{from, stat, k}], product: {stat: 积}}
static func plan(m: Dictionary, enemy_id: String) -> Dictionary:
	var factors: Array = []
	var product := {}
	var table: Variant = m.get("foe", {})
	if table is Dictionary:
		for from in ["*", enemy_id]:
			var row: Variant = (table as Dictionary).get(from, null)
			if row is Dictionary:
				for stat in row:
					factors.append({"from": from, "stat": String(stat), "k": float(row[stat])})
					product[String(stat)] = float(product.get(String(stat), 1.0)) * float(row[stat])
	return {"factors": factors, "product": product}


## 一份内容按改数改：{why, same_ref, out, hand: {stat: {base, k, want, got}}, others_same, src_same, tier_same}
## why：hit / empty_plan / no_enemy / no_db / miss（原入口的哪条路）
static func mutate(content: Dictionary, m: Dictionary, enemies: EnemyDatabase, pool: EnemyPool) -> Dictionary:
	var src := JSON.stringify(content, "", true)
	var tier := pool.tier_of(int(content.get("strength", 0))) if pool != null else null
	var tier_before := JSON.stringify(tier.stat_scale, "", true) if tier != null else ""
	var p := plan(m, String(content.get("enemy", "")))
	var def := enemies.enemy(StringName(String(content.get("enemy", "")))) if enemies != null else null
	var base := EK.baseline_of(def, tier, content) if def != null else null
	var out := BM.foe_content(content, m, enemies, pool)
	var why := "hit"
	if (p["product"] as Dictionary).is_empty():
		why = "empty_plan" if not (m.get("foe", null) is Dictionary) or (m["foe"] as Dictionary).is_empty() else "miss"
	elif enemies == null:
		why = "no_db"
	elif def == null:
		why = "no_enemy"
	var hand := {}
	if why == "hit":
		var got := EK.baseline_of(def, tier, out)
		for stat in p["product"]:
			var b := base.value_of(StringName(stat), 0.0)
			var k := float(p["product"][stat])
			hand[stat] = {"base": b, "k": k, "want": b * k, "got": got.value_of(StringName(_alias(stat)), 0.0),
				"written": (out.get("base_stats", {}) as Dictionary).get(stat)}
	var others_same := true
	for key in content:
		if String(key) != "base_stats" and JSON.stringify(content[key], "", true) != JSON.stringify(out.get(key), "", true):
			others_same = false
	if content.get("base_stats", null) is Dictionary:
		for key in content["base_stats"]:
			if not (String(key) in (p["product"] as Dictionary)) and why == "hit" and (out["base_stats"] as Dictionary).get(key) != content["base_stats"][key]:
				others_same = false
	return {"why": why, "same_ref": is_same(out, content), "out": out, "hand": hand, "others_same": others_same,
		"src_same": JSON.stringify(content, "", true) == src,
		"tier_same": tier == null or JSON.stringify(tier.stat_scale, "", true) == tier_before}


## 节点内容的旧键在基线里换了名（armor → block，max_shield → max_armor）
static func _alias(stat: String) -> String:
	if stat == "armor":
		return String(BattleStats.BLOCK)
	if stat == "max_shield":
		return String(BattleStats.MAX_ARMOR)
	return stat


## 编译件按 hp 乘：{same_ref（原地改）, before, k, want（手算 roundi）, got}
static func hp(spec: CombatantSpec, m: Dictionary) -> Dictionary:
	var before := spec.max_hp
	var k := float(m.get("hp", 1.0))
	var want := roundi(float(before) * k) if k != 1.0 else before
	var keep := spec
	BM.scale_hp(spec, m)
	return {"same_ref": is_same(keep, spec), "before": before, "k": k, "want": want, "got": spec.max_hp}


## 对照组与实验组：同一份原件，对照 = 原件编译；实验 = foe_content 副本编译再 scale_hp。
## 返回 {control, test, control_after（实验做完后对照件的生命）, why, hand_hp, src_same, tier_same}
static func pair(content: Dictionary, m: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> Dictionary:
	var control := EK.spec_of(content, enemies, pool, items)
	var c_hp := control.max_hp if control != null else -1
	var mu := mutate(content, m, enemies, pool)
	var test := EK.spec_of(mu["out"], enemies, pool, items)
	var mid := test.max_hp if test != null else -1
	if test != null:
		BM.scale_hp(test, m)
	var k := float(m.get("hp", 1.0))
	return {"control": c_hp, "control_after": control.max_hp if control != null else -1, "test_before_hp": mid,
		"test": test.max_hp if test != null else -1, "hand_hp": roundi(float(mid) * k) if k != 1.0 else mid,
		"why": mu["why"], "same_ref": mu["same_ref"], "src_same": mu["src_same"], "tier_same": mu["tier_same"],
		"same_spec": is_same(control, test)}


## 两轮交换顺序：A 后 B 与 B 后 A 在同一份原件上各走一遍（内容改数接着改上一轮的副本、生命接着乘上一轮的编译件）。
## {ab: {base_stats 各键: v, spec_hp: 编译件生命（定点）}, ba: {...}, same: bool, diff: [键]}
static func swap(content: Dictionary, a: Dictionary, b: Dictionary, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> Dictionary:
	var ab := _chain(content, [a, b], enemies, pool, items)
	var ba := _chain(content, [b, a], enemies, pool, items)
	var diff: Array = []
	for key in ab:
		if not is_equal_approx(float(ab[key]), float(ba.get(key, -1.0))) or (key == "spec_hp" and int(ab[key]) != int(ba[key])):
			diff.append(key)
	return {"ab": ab, "ba": ba, "same": diff.is_empty(), "diff": diff}


static func _chain(content: Dictionary, steps: Array, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase) -> Dictionary:
	var c := content
	for s in steps:
		c = BM.foe_content(c, s, enemies, pool)
	var spec := EK.spec_of(c, enemies, pool, items)
	for s in steps:
		BM.scale_hp(spec, s)
	var out := {"spec_hp": spec.max_hp if spec != null else -1}
	var bs: Variant = c.get("base_stats", {})
	if bs is Dictionary:
		for k in bs:
			out[String(k)] = float(bs[k])
	return out


## 一次看全：[param cases] 每条 {tag, content, m}。关 / 非布尔只照原入口改，不对照
static func look(cases: Array, enemies: EnemyDatabase, pool: EnemyPool, items: ItemDatabase, cfg: Variant = {}) -> Dictionary:
	var c := Mod366Config.from(cfg)
	var why := c.why()
	var rows: Array = []
	for cs in cases:
		var d := cs as Dictionary
		if why != "":
			rows.append({"tag": d["tag"], "out": BM.foe_content(d["content"], d["m"], enemies, pool)})
		else:
			var r := pair(d["content"], d["m"], enemies, pool, items)
			r["tag"] = d["tag"]
			r["plan"] = plan(d["m"], String((d["content"] as Dictionary).get("enemy", "")))
			rows.append(r)
	return {"why": why, "rows": rows}

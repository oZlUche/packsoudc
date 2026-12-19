## MOD-366 证据表：照原 BalanceMutation 对同一原件分对照组与实验组，列倍率展开、手算与读回、取整、原引用 / 副本、换序两轮。
## godot --headless --path . --script res://tools/mod_366_mutation_copy.gd
extends SceneTree

const BM := preload("res://core/run/calibration/balance_mutation.gd")
const EK := preload("res://core/enemies/enemy_kit.gd")
const X := preload("res://core/run/mod_366/mod366_copy.gd")


func _init() -> void:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var c := {"enemy": "brute", "strength": 3, "board": [4, 3], "items": []}
	var bear := {"enemy": "cave_bear", "strength": 3, "board": [4, 3], "items": [{"id": "beast_hide"}]}
	var cases := [
		["空方案", c, {}],
		["未命中", c, {"foe": {"raider": {"max_hp": 2.0}}}],
		["缺敌人", {"enemy": "no_such", "strength": 3}, {"foe": {"*": {"max_hp": 2.0}}}],
		["通配", c, {"foe": {"*": {"max_hp": 1.2}}}],
		["通配×点名", c, {"foe": {"*": {"max_hp": 1.2}, "brute": {"max_hp": 0.5, "block": 2.0}}, "hp": 1.3}],
		["节点覆盖 500", c.merged({"base_stats": {"max_hp": 500.0}}), {"foe": {"brute": {"max_hp": 0.9}}}],
		["节点生命倍率 1.1 + hp 1.3", c.merged({"hp_mult": 1.1}), {"hp": 1.3}],
		["洞熊带生兽皮 hp 1.3", bear, {"hp": 1.3}],
		["老键 armor ×2", c.merged({"base_stats": {"armor": 4.0}}), {"foe": {"brute": {"armor": 2.0}}}],
	]
	var out: Array[String] = ["# MOD-366 改数手算与副本", "", "生命为定点（×10000）。", "",
		"| 情形 | 路径 | 回原引用 | 倍率（手算积） | 属性：基线 × 积 = 手算 / 读回 | 对照生命 | 改数后编译 | 实验生命 / 手算 | 原件、档位不变 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	for cs in cases:
		var mu := X.mutate(cs[1], cs[2], enemies, pool)
		var hand: Array = []
		for st in mu["hand"]:
			var h: Dictionary = mu["hand"][st]
			hand.append("%s：%.3f × %.3f = %.3f / %.3f" % [st, float(h["base"]), float(h["k"]), float(h["want"]), float(h["got"])])
		var p := X.pair(cs[1], cs[2], enemies, pool, items) if String(mu["why"]) != "no_enemy" else {}
		out.append("| %s | %s | %s | `%s` | %s | %s | %s | %s | %s |" % [cs[0], mu["why"], "是" if bool(mu["same_ref"]) else "否（副本）",
			JSON.stringify(X.plan(cs[2], String((cs[1] as Dictionary).get("enemy", "")))["product"], "", true), "<br>".join(hand),
			str(p.get("control", "—")), str(p.get("test_before_hp", "—")), "%s / %s" % [str(p.get("test", "—")), str(p.get("hand_hp", "—"))],
			"是" if bool(mu["src_same"]) and bool(mu["tier_same"]) else "否"])
	out.append("")
	var a := {"foe": {"brute": {"max_hp": 0.9, "block": 1.5}}, "hp": 1.3}
	var b := {"foe": {"*": {"max_hp": 1.1}}, "hp": 0.77}
	out.append("## 两轮交换顺序（A = brute 生命 ×0.9 格挡 ×1.5、hp 1.3；B = 通配生命 ×1.1、hp 0.77）")
	out.append("")
	for i in 2:
		var sw := X.swap(c, a, b, enemies, pool, items)
		out.append("第 %d 轮：A→B `%s`；B→A `%s`；不同 %s" % [i + 1, JSON.stringify(sw["ab"], "", true), JSON.stringify(sw["ba"], "", true), JSON.stringify(sw["diff"])])
		out.append("")
	var found: Array = []
	for base in range(1000000, 1001000):
		if roundi(roundi(base * 1.3) * 0.77) != roundi(roundi(base * 0.77) * 1.3):
			found.append(base)
	out.append("定点生命 1000000～1000999 中两种顺序取整不同的有 %d 个，首个 %s（差 1 个定点单位 = 0.0001 生命）" % [found.size(), str(found[0]) if not found.is_empty() else "—"])
	print("\n".join(out))
	quit(0)

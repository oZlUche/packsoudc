extends RefCounted
## MOD-301：敌人招牌、套路和保底武器选取。实际有套路（狂战士双锤、拾破烂的坏套路）与无套路的敌人；招牌带杖、通用池空、流派池空、
## 不可重复、武器上限、禁真伤、件数偏紧、保底武器拉满；逐段与原 choose_items 同清单、同下一随机值，固定段不被换，原定义不变。

const K := preload("res://core/run/mod_301/mod301_keys.gd")
const M := preload("res://core/run/mod_301/mod301_pick.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["carry"])


static func _state(s: int) -> int:
	var g := RandomNumberGenerator.new()
	g.seed = s
	return g.state


static func _rule(c: TestSupport.Content, d: EnemyDef) -> EnemyLoadout:
	return (d.loadout if d.loadout != null else c.pool.loadout).duplicate()


static func _forced(c: TestSupport.Content, d: EnemyDef, build_id: StringName) -> Array:
	var out: EnemyDef = d.duplicate()
	var rule := _rule(c, d)
	rule.build_chance = 1.0
	out.loadout = rule
	return [out, rule, d.build_of(build_id)]


static func _ok(t: TestCase, r: Dictionary, label: String) -> void:
	t.check(r["same"], "%s：与原 choose_items 相同（%s / %s）" % [label, r["picks"], r["real"]])
	t.check(r["fixed_kept"], "%s：固定段不被换" % label)
	t.check(r["def_same"], "%s：原定义不变" % label)
	for ch in r["weapons"].get("changed", []):
		t.check(int(ch["at"]) >= int(r["fixed"]), "%s：保底换的是第 %d 件，在固定段之后" % [label, ch["at"]])


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-301 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var c := _content()
	var d := c.enemies.enemy(&"berserker")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: [true]}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.explain(d, _rule(c, d), c.items, 4, 1, _state(1), -1, 1, null, -1, false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.explain(null, null, c.items, 4, 1, _state(1))["why"], "no_input", "缺输入")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-301 · 实际敌人：有套路、坏套路、无套路，逐种子与原版相同")
	var c := _content()
	var zerk := c.enemies.enemy(&"berserker")
	var f := _forced(c, zerk, &"twin_hammers")
	for s in 5:
		var r := M.explain(f[0], f[1], c.items, 5, s, _state(s), -1, 1, f[2])
		_ok(t, r, "狂战士双锤 种子 %d" % s)
		t.eq(r["build"].map(func(x: Dictionary) -> String: return x["why"]), ["ok", "ok"], "骨架两件都收")
		t.eq(r["fixed"], 3, "招牌 + 两锤 = 固定 3 件")
	var rag := c.enemies.enemy(&"ragpicker")
	var bad := _forced(c, rag, &"rags")
	for s in 3:
		var r := M.explain(bad[0], bad[1], c.items, 4, s, _state(s), 1, 0, bad[2])
		_ok(t, r, "拾破烂坏套路 种子 %d" % s)
		t.check(r["weapons"]["bad_build"] and not r["weapons"].has("changed"), "坏套路：不补保底武器")
	var plain := 0
	for id in [&"centurion", &"cave_bear", &"clock_keeper", &"arc_coil"]:
		var d := c.enemies.enemy(id)
		if d == null or not d.builds.is_empty():
			continue
		var r := M.explain(d, _rule(c, d), c.items, 4, 7, _state(7), 1, d.strength)
		_ok(t, r, "无套路 %s" % id)
		t.eq(r["build"], [], "%s：没有骨架" % id)
		plain += 1
	t.check(plain >= 2, "至少两个无套路敌人（%d）" % plain)


static func run_shapes(t: TestCase) -> void:
	t.begin("MOD-301 · 招牌带杖、通用池空、流派池空、不可重复、武器上限、禁真伤、件数偏紧、保底拉满")
	var c := _content()
	var mage := c.enemies.enemy(&"apprentice_mage")
	var rm := M.explain(mage, _rule(c, mage), c.items, 5, 3, _state(3), -1, mage.strength)
	_ok(t, rm, "学徒法师")
	t.eq(rm["signature"][0], {"id": "magic_staff", "why": "ok"}, "招牌是杖")
	t.check(rm["pools"]["staff_cut"], "招牌带杖：两个池都去掉杖")
	var staves := 0
	for id in rm["picks"]:
		if c.items.get_def(StringName(id)).tags.has(&"staff"):
			staves += 1
	t.eq(staves, 1, "只有招牌那一把杖")

	var zerk := c.enemies.enemy(&"berserker")
	var no_common := _rule(c, zerk)
	no_common.common_tags = [] as Array[StringName]
	var rc := M.explain(zerk, no_common, c.items, 5, 4, _state(4), -1, 1)
	_ok(t, rc, "通用池空")
	t.eq([rc["pools"]["common"], rc["school"]["why"], rc["rest"]["n"]], [0, "common_empty", 0], "通用池空：余数全给流派")
	var no_school: EnemyDef = zerk.duplicate()
	no_school.schools = [] as Array[StringName]
	var rs := M.explain(no_school, _rule(c, zerk), c.items, 5, 4, _state(4), -1, 1)
	_ok(t, rs, "流派池空")
	t.eq([rs["pools"]["school"], rs["school"]["why"], rs["drawn_school"], rs["rest"]["from"]], [0, "empty", [], "common"], "流派池空：全从通用抽")

	var once := _rule(c, zerk)
	once.allow_repeat = false
	var ro := M.explain(zerk, once, c.items, 8, 5, _state(5), 0, 1)
	_ok(t, ro, "不可重复")
	var drawn: Array = ro["drawn_school"] + ro["drawn_rest"]
	var uniq := {}
	for id in drawn:
		uniq[id] = true
	t.eq(uniq.size(), drawn.size(), "不可重复：抽到的没有重复")

	var rw := M.explain(zerk, _rule(c, zerk), c.items, 5, 6, _state(6), -1, 1, null, 0)
	_ok(t, rw, "武器上限 0")
	for id in rw["drawn_school"] + rw["drawn_rest"]:
		var d := c.items.get_def(StringName(id))
		t.check(not (d.tags.has(&"weapon") and d.rarity > 0), "武器上限 0：%s 不是高于普通的武器" % id)
	var rt := M.explain(zerk, _rule(c, zerk), c.items, 5, 6, _state(6), -1, 1, null, -1, true)
	_ok(t, rt, "禁真伤")
	for id in rt["drawn_school"] + rt["drawn_rest"]:
		var d := c.items.get_def(StringName(id))
		t.check(not (d.tags.has(&"weapon") and EnemyPlacer.deals_true_damage(d)), "禁真伤：%s 不带真实伤害" % id)

	var tight := M.explain(mage, _rule(c, mage), c.items, 1, 8, _state(8), -1, mage.strength)
	_ok(t, tight, "件数 1")
	t.eq([tight["school"]["room"], tight["school"]["n"], tight["picks"]], [0, 0, ["magic_staff"]], "件数 1：只剩招牌")
	var zero := M.explain(mage, _rule(c, mage), c.items, 0, 8, _state(8), -1, mage.strength)
	t.eq([zero["signature"][0]["why"], zero["picks"]], ["no_room", []], "件数 0：招牌也放不下")
	t.check(zero["same"], "件数 0：与原版相同")

	var greedy := _forced(c, zerk, &"twin_hammers")
	(greedy[1] as EnemyLoadout).min_weapons = 99
	var rg := M.explain(greedy[0], greedy[1], c.items, 6, 9, _state(9), -1, 1, greedy[2])
	_ok(t, rg, "保底拉满")
	t.eq(rg["weapons"]["min"], 99, "保底要 99 把")
	var tail_weapons := true
	for i in range(rg["fixed"], (rg["picks"] as Array).size()):
		if not c.items.get_def(StringName(rg["picks"][i])).tags.has(&"weapon"):
			tail_weapons = false
	t.check(tail_weapons, "固定段之后全换成武器")
	t.eq(rg["picks"].slice(0, rg["fixed"]), rg["fixed_ids"], "固定段原样")

extends RefCounted
## MOD-315：敌人掉落预估与实际统计口径。构造清单：开关、空配置、必掉、重复物、珍宝（全中 / 一半）、额外掉落与首领保底计入、
## 打赢后另算的额外奖励不计入；真实敌人（free_mode 局种 7）普通 / 精英 / 首领：复演与原 expected_count 相同、重复打开同值、
## 预览前后真掉落相同，主随机流、内容与正式 UID 不变。

const K := preload("res://core/run/mod_315/mod315_keys.gd")
const M := preload("res://core/run/mod_315/mod315_expect.gd")


static func _rule(base: float, treasure: float) -> DropRule:
	var r := DropRule.new()
	r.base_chance = [base] as Array[float]
	r.difficulty_bonus = 0.0
	r.luck_bonus = 0.0
	r.treasure_chance = treasure
	r.min_drops = 0
	r.boss_rarity = -1
	return r


static func _enemy(ids: Array, carried: bool = false) -> Dictionary:
	var items: Array = []
	for id in ids:
		items.append({"id": id, "carried": carried})
	return {"enemy": "x", "items": items}


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-315 · 明细开关：缺省开、布尔照用、非布尔只停这一项；空配置")
	var c := TestSupport.load_content("free_mode")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.explain(_enemy(["knife"]), _rule(1.0, 0.0), null, c.items, false, false, false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	var none := M.explain(_enemy(["knife"]), null, null, c.items)
	t.eq([none["why"], none["mean"], none["original"], none["same"]], ["no_rule", 0.0, 0.0, true], "没有规则：原预估 0，这里也 0")
	var empty := M.explain({}, _rule(1.0, 0.0), null, c.items)
	t.eq([empty["samples"], empty["total"], empty["mean"], empty["same"], empty["zero_rounds"]], [64, 0, 0.0, true, 64], "空敌人：64 轮全 0 件")


static func run_rules(t: TestCase) -> void:
	t.begin("MOD-315 · 构造清单：必掉、重复物、珍宝、额外掉落与首领保底计入，打赢后另算的额外奖励不计")
	var c := TestSupport.load_content("free_mode")
	var must := M.explain(_enemy(["knife"], true), _rule(0.0, 0.0), null, c.items)
	t.eq([must["dropped_sum"], must["min"], must["max"], must["mean"], must["same"]], [64, 1, 1, 1.0, true], "携带品必掉：每轮 1 件")
	var g := _enemy(["knife"])
	g["guaranteed_drops"] = ["knife", "knife"]
	var gd := M.explain(g, _rule(0.0, 0.0), null, c.items)
	t.eq([gd["mean"], gd["rows"][0]["dropped_ids"]], [1.0, ["knife"]], "必掉写两遍也只掉一件")
	var two := M.explain(_enemy(["knife", "knife"]), _rule(1.0, 0.0), null, c.items)
	t.eq([two["mean"], two["rows"][0]["dropped_ids"]], [2.0, ["knife", "knife"]], "同名两件各掷各的：每轮 2 件")
	var ctx := LootContext.new()
	ctx.rolls = 2
	var all := M.explain(_enemy(["knife"]), _rule(0.0, 1.0), ctx, c.items)
	t.eq([all["dropped_sum"], all["treasure_mean"], all["missing_sum"], all["same"]], [0, 2.0, 0, true], "珍宝两次全中：每轮 2 件珍宝")
	var half := M.explain(_enemy(["knife"]), _rule(0.0, 0.5), ctx, c.items)
	t.check(int(half["min"]) < int(half["max"]) and half["same"], "珍宝一半：单轮 %d～%d 件，均值 %.3f 与原预估同" % [half["min"], half["max"], half["mean"]])
	var hsum := 0
	for k in half["hist"]:
		hsum += int(half["hist"][k])
	t.eq(hsum, 64, "分布合计 64 轮")
	var ex := LootContext.new()
	ex.extra_drop_rarity = 2
	var extra := M.explain(_enemy(["knife"]), _rule(0.0, 0.0), ex, c.items)
	t.eq([extra["treasure_mean"], extra["same"]], [1.0, true], "额外掉落（ctx.extra_drop_rarity）在原 roll 里：计入")
	var br := _rule(0.0, 0.0)
	br.boss_rarity = 4
	var boss := M.explain(_enemy(["knife"]), br, null, c.items, true)
	t.eq([boss["treasure_mean"], boss["same"]], [1.0, true], "首领保底：计入")
	var std: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var plain := M.explain(_enemy(["knife", "battle_axe"]), std, null, c.items, false, false, false)
	var elite := M.explain(_enemy(["knife", "battle_axe"]), std, null, c.items, false, true, false)
	t.eq([elite["mean"], elite["extra_counted"]], [plain["mean"], false], "精英标记不改均值：打赢后另算的额外奖励不在预估里")
	t.check(DropResolver.bounty_pick(std, c.items, &"elite", RandomNumberGenerator.new()) != &"", "原版精英确有一件额外奖励（不计入）")


static func _ctx(run: RunState) -> LootContext:
	var ctx := LootContext.new()
	ctx.difficulty = run.chapter.difficulty
	if run.difficulty != null:
		ctx.apply_difficulty(run.difficulty)
	return ctx


static func run_real(t: TestCase) -> void:
	t.begin("MOD-315 · 真实敌人：普通 / 精英 / 首领；复演同原预估，重复打开同值，预览不动真掉落、主随机流、内容与 UID")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	var rule := run.drop_rule if run.drop_rule != null else load(ContentPaths.asset_file("drop_rules", "standard")) as DropRule
	var seen := {}
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not EnemyKit.has_enemy(node.content):
			continue
		var type := NodeEvents.effective_type(node)
		var kind := "core" if type == &"core" else ("elite" if type == &"elite" else ("regular" if NodeEvents.is_regular(type) else ""))
		if kind == "" or seen.has(kind):
			continue
		seen[kind] = id
		var boss := type == &"core"
		var el := type == &"elite"
		var reg := NodeEvents.is_regular(type)
		var ctx := _ctx(run)
		var keep := JSON.stringify(run.to_dict())
		var content_keep: Dictionary = node.content.duplicate(true)
		var uid_keep := ItemInstance._next_uid
		var sd := M.node_seed(node.content_seed)
		var before := DropResolver.roll(node.content, rule, ctx, c.items, _seeded(sd), boss, el, reg)
		var v := M.explain(node.content, rule, ctx, c.items, boss, el, reg)
		t.check(v["same"], "节点 %d（%s，%s）：均值 %.3f 与原 expected_count %.3f 同" % [id, kind, node.content.get("enemy", ""), v["mean"], v["original"]])
		t.eq([(v["rows"] as Array).size(), v["total"]], [64, int(v["dropped_sum"]) + int(v["treasure_sum"])], "节点 %d：64 轮，合计 = 持有物 + 珍宝" % id)
		t.eq(M.explain(node.content, rule, ctx, c.items, boss, el, reg), v, "节点 %d：再打开一次同值" % id)
		var one := M.single(node.content, rule, ctx, c.items, sd, boss, el, reg, v)
		var after := DropResolver.roll(node.content, rule, ctx, c.items, _seeded(sd), boss, el, reg)
		t.eq([one["dropped_ids"], one["treasure_ids"]], [M._plain(before["dropped"]), M._plain(before["treasure"])], "节点 %d：单场 = 节点种子的真掉落（%d 件，均值差 %.2f，样本里出现 %d 次）" % [id, one["total"], one["vs_mean"], one["seen"]])
		t.eq([M._plain(after["dropped"]), M._plain(after["treasure"])], [M._plain(before["dropped"]), M._plain(before["treasure"])], "节点 %d：预览前后真掉落相同" % id)
		t.eq(JSON.stringify(run.to_dict()), keep, "节点 %d：局（含主随机流）不变" % id)
		t.eq(node.content, content_keep, "节点 %d：内容不变" % id)
		t.eq(ItemInstance._next_uid, uid_keep, "节点 %d：正式 UID 计数不变" % id)
	t.check(seen.has("regular") and seen.has("core"), "取到普通与首领（%s）" % [seen])
	t.check(seen.has("elite"), "取到精英")


static func _seeded(sd: int) -> RandomNumberGenerator:
	var g := RandomNumberGenerator.new()
	g.seed = sd
	return g

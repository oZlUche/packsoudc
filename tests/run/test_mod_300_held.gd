extends RefCounted
## MOD-300：敌方持有物掉落与最低件数补足。真实敌人（free_mode 局种 7 的地图）同种子对照原 roll；构造清单：同名两件、保底键不在身上、
## 已掉同件、禁掉物（劣化 / 红武）、只带包、名额不足、最低占比刚跨界、BOSS 与额外掉落不计入持有物保底、spoils 计入保底；珍宝与下一随机值。

const K := preload("res://core/run/mod_300/mod300_keys.gd")
const M := preload("res://core/run/mod_300/mod300_held.gd")
const SEED := 300


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


static func _enemy(ids: Array, extra: Dictionary = {}) -> Dictionary:
	var items: Array = []
	for id in ids:
		items.append({"id": id} if id is String else id)
	var out := {"items": items}
	out.merge(extra, true)
	return out


static func _silent() -> DropRule:
	var r := DropRule.new()
	r.base_chance = [0.0] as Array[float]
	r.difficulty_bonus = 0.0
	r.luck_bonus = 0.0
	r.treasure_chance = 0.0
	r.min_drops = 0
	return r


static func _ctx(share: float) -> LootContext:
	var c := LootContext.new()
	c.held_floor = share
	return c


static func _state() -> int:
	var g := RandomNumberGenerator.new()
	g.seed = SEED
	return g.state


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-300 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var c := _content()
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: 0}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(M.explain(_enemy(["knife"]), _silent(), null, c.items, SEED, _state(), false, false, {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.eq(M.explain({}, null, null, c.items, SEED, _state())["why"], "no_rule", "没有规则")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-300 · 真实敌人：同种子与原 roll 的掉落顺序、多重集合、珍宝、下一随机值都相同；内容不动")
	var c := TestSupport.load_content("free_mode", ["buffs"])
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [] as Array[StringName], c.buffs)
	var rule: DropRule = load(ContentPaths.asset_file("drop_rules", "standard"))
	var n := 0
	var floors := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if not node.content.has("enemy") or (node.content.get("items", []) as Array).is_empty():
			continue
		var content: Dictionary = node.content.duplicate(true)
		var keep := content.duplicate(true)
		var boss := node.type == &"core"
		var regular := NodeEvents.is_regular(node.type)
		for share in [0.2, 0.8]:
			var r := M.explain(content, rule, _ctx(share), c.items, SEED + id, _state(), boss, regular)
			t.check(r["same"], "节点 %d（%s，%s，下限 %.1f）：与原 roll 相同（%s / %s）" % [id, node.type, content["enemy"], share, r["result"], r["real"]])
			t.check(r["same_multiset"], "节点 %d：多重集合相同" % id)
			if regular and int(r["floor"].get("added", 0)) > 0:
				floors += 1
		t.eq(content, keep, "节点 %d：内容不动" % id)
		n += 1
	t.check(n >= 3, "至少三个真实敌人（%d）" % n)
	t.check(floors > 0, "有补足发生的场次（%d）" % floors)


static func run_lists(t: TestCase) -> void:
	t.begin("MOD-300 · 构造清单：同名两件、保底键不在身上、已掉同件、禁掉物、只带包、名额不足")
	var c := _content()
	var st := _state()
	# 同名两件，下限 100%：两把都补上
	var twin := M.explain(_enemy(["knife", "knife", "ration"]), _silent(), _ctx(1.0), c.items, SEED, st, false, true)
	t.eq([twin["floor"]["m"], twin["floor"]["kept"], twin["floor"]["need"], twin["floor"]["added"]], [3, 0, 3, 3], "同名两件：M 3、K 0、补 3")
	t.eq(twin["result"]["dropped"].count("knife"), 2, "两把小刀都掉")
	t.check(twin["same"], "与原 roll 相同")
	# 保底键：不在身上、已掉同件、禁掉物
	var g := M.explain(_enemy([{"id": "knife", "carried": true}, "chana_lesser"], {"guaranteed_drops": ["longsword", "knife", "chana_lesser"]}),
		_silent(), null, c.items, SEED, st)
	t.eq(g["guaranteed"], [{"id": "longsword", "why": "not_carried"}, {"id": "knife", "why": "already"}, {"id": "chana_lesser", "why": "lesser"}], "三条保底键各自说明")
	t.eq(g["held"][0]["step"], "carried", "随身的小刀必掉")
	t.eq([g["held"][1]["step"], g["held"][1]["why"]], ["skip", "lesser"], "劣化版不参与")
	t.eq(g["result"]["dropped"], ["knife"], "只掉小刀一次")
	t.check(g["same"], "与原 roll 相同")
	var red := M.explain(_enemy(["chana"]), _silent(), _ctx(1.0), c.items, SEED, st, false, true)
	t.eq([red["held"][0]["why"], red["floor"]["m"], red["result"]["dropped"]], ["unique", 0, []], "红武不参与、不算持有件数")
	# 只带包
	var bag_rule := _silent()
	bag_rule.min_drops = 1
	var only := M.explain(_enemy(["bag_small"]), bag_rule, _ctx(1.0), c.items, SEED, st, false, true)
	t.eq([only["held"][0]["step"], only["held"][0]["drop"]], ["bag", false], "包不掷骰，开关关着不掉")
	t.eq([only["min"]["left"], only["min"]["added"], only["floor"]["m"]], [[], [], 0], "只带包：最低件数与占比都无候选")
	t.check(only["same"], "与原 roll 相同")
	bag_rule.bags_always_drop = true
	var bag_on := M.explain(_enemy(["bag_small"]), bag_rule, null, c.items, SEED, st)
	t.eq(bag_on["result"]["dropped"], ["bag_small"], "包必掉开着：掉包，不算最低件数")
	# 名额不足
	var short_rule := _silent()
	short_rule.min_drops = 3
	var short := M.explain(_enemy(["knife", "ration"]), short_rule, null, c.items, SEED, st)
	t.eq(short["min"]["added"].size(), 2, "要 3 件只有 2 件：补完两件就停")
	t.eq(short["result"]["dropped"].size(), 2, "掉两件")
	t.check(short["same"], "与原 roll 相同")


static func run_floor(t: TestCase) -> void:
	t.begin("MOD-300 · 最低占比刚跨界；BOSS 与额外掉落不计入持有物保底；spoils 计入；珍宝与下一随机值")
	var c := _content()
	var st := _state()
	var five := ["knife", "ration", "bandage", "salve", "whetstone"]
	for pair in [[0.19, 1], [0.2, 1], [0.21, 2], [0.4, 2], [0.41, 3]]:
		var r := M.explain(_enemy(five), _silent(), _ctx(pair[0]), c.items, SEED, st, false, true)
		t.eq([r["floor"]["target"], r["floor"]["added"]], [pair[1], pair[1]], "5 件 × %.2f：目标 %d" % [pair[0], pair[1]])
		t.check(r["same"], "下限 %.2f：与原 roll 相同" % pair[0])
	var notreg := M.explain(_enemy(five), _silent(), _ctx(1.0), c.items, SEED, st, false, false)
	t.eq([notreg["floor"]["regular"], notreg["result"]["dropped"]], [false, []], "不是普通敌人：不补")
	# BOSS 保底与日神额外：进珍宝，不计入持有物保底
	var ctx := _ctx(0.5)
	ctx.extra_drop_rarity = 1
	var boss := M.explain(_enemy(["knife", "ration"]), _silent(), ctx, c.items, SEED, st, true, true)
	t.eq(boss["extra"].size(), 2, "BOSS 保底与额外掉落各一条")
	t.eq(boss["result"]["treasure"].size(), 2, "两件都在珍宝里")
	t.eq([boss["floor"]["kept"], boss["floor"]["added"]], [0, 1], "持有物保底照算：K 0、补 1")
	t.check(boss["same"], "与原 roll 相同（含珍宝与下一随机值）")
	# spoils 与持有物同名：原规则把它当成已掉的持有物
	var sp := M.explain(_enemy(["knife", "ration"], {"spoils": ["knife"]}), _silent(), _ctx(1.0), c.items, SEED, st, false, true)
	t.eq(sp["floor"]["kept_src"], {"spoils": 1}, "spoils 那件被算进 K")
	t.eq([sp["floor"]["kept"], sp["floor"]["added"]], [1, 1], "K 1、只补 1")
	t.eq(sp["result"]["dropped"].count("knife"), 1, "小刀只出现一次（spoils 那件）")
	t.check(sp["same"], "与原 roll 相同")
	# 珍宝段与下一随机值
	var rich := _silent()
	rich.treasure_chance = 1.0
	var tre := M.explain(_enemy(["knife"]), rich, _ctx(0.0), c.items, SEED, st)
	t.eq(tre["result"]["treasure"].size() + int(tre["result"]["treasure_missing"]), 1, "珍宝一次尝试：要么一件要么记缺")
	t.eq(tre["result"]["state"], tre["real"]["state"], "下一随机值相同")
	t.check(tre["same"], "与原 roll 相同")
	var g := RandomNumberGenerator.new()
	g.seed = SEED
	var before := g.state
	M.explain(_enemy(five), _silent(), _ctx(1.0), c.items, SEED, g.state, false, true)
	t.eq(g.state, before, "调用方的随机流不动")

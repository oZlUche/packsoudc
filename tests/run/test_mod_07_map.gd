extends RefCounted
## MOD-07 A2：地图开关（MOD-06）接进 GameFlow 正式开局与续玩。

const S := preload("res://tests/run/flow_support.gd")
const P := preload("res://tests/run/test_mod_06_policy.gd")


static func _types(run: RunState) -> Dictionary:
	var out := {}
	for id in run.map.node_ids():
		out[String(run.map.get_node(id).type)] = true
	return out


static func _fees(run: RunState) -> int:
	var n := 0
	for id in run.map.node_ids():
		if run.map.get_node(id).content.has("fee"):
			n += 1
	return n


static func run_default_path(t: TestCase) -> void:
	t.begin("MOD-07 · 没写 map.* 键走原路，同种子与原版一致")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, "mod07_map_default")
	t.is_null(f.mod06_config(), "无地图键不建配置")
	var a := f.begin(c.chapter, null, 11)
	var map_a := a.map.to_dict()
	var g := S.flow(c, "mod07_map_default2")
	g.module_switches = {"countdown": false}
	t.is_null(g.mod06_config(), "只写旧键也走原路")
	S.cleanup("mod07_map_default")
	S.cleanup("mod07_map_default2")
	var h := S.flow(c, "mod07_map_default3")
	var b := h.begin(c.chapter, null, 11)
	t.check(JSON.stringify(b.map.to_dict()) == JSON.stringify(map_a), "同种子原版地图一致")
	t.check(not b.to_dict().has("mod06") or (b.to_dict().mod06 as Dictionary).is_empty(), "存档不写地图快照")
	S.cleanup("mod07_map_default3")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-07 · 关商店 / 付费撤离 / 箱：正式开局套用，续玩按快照")
	var c := TestSupport.load_content("free_mode")
	var prefix := "mod07_map"
	var f := S.flow(c, prefix)
	f.module_switches = {"map.shop": false, "map.paid_extract": false, "map.chest": false}
	t.check(f.save_settings(), "写设置")
	var s := f.begin(c.chapter, null, 11)
	t.not_null(s, "开局")
	if s == null:
		return
	t.eq(f.mod06_refusal, [], "生成图不拒绝")
	var types := _types(s)
	t.check(not types.has("shop") and not types.has("chest"), "无商店、无宝箱点")
	t.eq(_fees(s), 0, "撤离都免费")
	t.check(s.map.node_ids().any(func(id): return s.map.get_node(id).type == &"extract"), "普通撤离保留")
	t.check(not s.node_rules.random_weights.has("shop") and not s.node_rules.random_weights.has(&"shop"), "随机点不揭成商店")
	t.eq((s.module_inputs[Mod06Run.INPUT] as Dictionary).get("version", 0), Mod06Keys.VERSION, "快照带版本")
	s.pick_spawn(s.map.entry_ids[0])
	var map_before := JSON.stringify(JSON.parse_string(JSON.stringify(s.map.to_dict())))
	t.check(f.save(), "存档")
	f.module_switches = {}
	t.check(f.save_settings(), "设置清空（下一趟才采新配置）")
	var g := S.flow(c, prefix, 10000.0, null, true)
	g.settings = GameSettings.load_from(g.settings_path)
	t.check(g.continue_run(), "正式续玩")
	if g.run != null:
		t.check(JSON.stringify(JSON.parse_string(JSON.stringify(g.run.map.to_dict()))) == map_before, "图跟存档")
		t.check(not g.run.node_rules.random_weights.has("shop") and not g.run.node_rules.random_weights.has(&"shop"), "读档后规则副本按快照重新套上")
		t.eq(_fees(g.run), 0, "读档后仍免费")
		t.check(g.save(), "再存")
		var h := S.flow(c, prefix, 10000.0, null, true)
		h.settings = GameSettings.load_from(h.settings_path)
		t.check(h.continue_run() and not h.run.node_rules.random_weights.has("shop") and not h.run.node_rules.random_weights.has(&"shop"), "第二次读档仍按快照")
	S.cleanup(prefix)


static func run_encumbrance(t: TestCase) -> void:
	t.begin("MOD-07 · 关负重：开局和读档都不带负重规则")
	var c := TestSupport.load_content("free_mode")
	var prefix := "mod07_enc"
	var f := S.flow(c, prefix)
	f.module_switches = {"map.encumbrance": false}
	var s := f.begin(c.chapter, null, 11)
	t.not_null(s, "开局")
	if s == null:
		return
	t.is_null(s.encumbrance, "开局无负重规则")
	s.pick_spawn(s.map.entry_ids[0])
	t.check(f.save(), "存档")
	var g := S.flow(c, prefix, 10000.0, null, true)
	t.check(g.continue_run(), "续玩")
	t.is_null(g.run.encumbrance, "读档后仍无负重规则")
	t.eq(g.run.travel.action_cost_mult, 1, "移动倍率 1")
	S.cleanup(prefix)


static func run_refusal(t: TestCase) -> void:
	t.begin("MOD-07 · 必经点关掉且无替代：开局前拒绝，不扣钱")
	var c := TestSupport.load_content("free_mode")
	var prefix := "mod07_refuse"
	var f := S.flow(c, prefix)
	f.module_switches = {"map.chest": false}
	var funds := f.meta.funds
	var s := f.begin(P._line_chapter(), null, P.SEED)
	t.is_null(s, "拒绝开局")
	t.eq(f.mod06_refusal.size(), 1, "列出一个点")
	if not f.mod06_refusal.is_empty():
		t.eq(String(f.mod06_refusal[0].key), "map.chest", "拒绝的键")
	t.eq(f.meta.funds, funds, "不扣钱")
	t.is_null(f.run, "没有进行中的一局")
	f.module_switches = {"map.shop": false}
	t.not_null(f.begin(P._line_chapter(), null, P.SEED), "同图关无关项照开")
	S.cleanup(prefix)


static func run_elite_chest_a10(t: TestCase) -> void:
	t.begin("MOD-07 · A10 难度自带精英箱：关 map.elite_chest 抽箱前就不留，读档后同样")
	var c := TestSupport.load_content("free_mode")
	var a10: DifficultyDef = load("res://data/difficulties/ascension_10.tres")
	t.not_null(a10, "A10 难度")
	for off in [false, true]:
		var prefix := "mod07_elite_%s" % off
		var f := S.flow(c, prefix)
		f.module_switches = {"map.elite_chest": false} if off else {"map.shop": true}
		if a10.requires_unlock != &"":
			f.meta.grant_unlock(a10.requires_unlock)
		var s := f.begin(c.chapter, null, 11, [] as Array[int], null, [], a10)
		t.not_null(s, "A10 开局")
		if s == null:
			continue
		var elite: MapNode = null
		for id in s.map.node_ids():
			if s.map.get_node(id).type == &"elite":
				elite = s.map.get_node(id)
				break
		t.not_null(elite, "图上有精英")
		if elite == null:
			continue
		var ctx := s.hooks.loot_context()
		t.check(DropResolver.elite_rarity_of(s.events.drop_rule, ctx) >= 0, "难度带精英箱稀有度")
		t.eq(s.events._gets_elite_chest(elite, &"elite", ctx), not off, "关了不留箱 / 开着照留" if off else "开着照留")
		s.pick_spawn(s.map.entry_ids[0])
		t.check(f.save(), "存档")
		var g := S.flow(c, prefix, 10000.0, null, true)
		t.check(g.continue_run(), "续玩")
		t.eq(g.run.events._gets_elite_chest(g.run.map.get_node(elite.id), &"elite", g.run.hooks.loot_context()), not off, "读档后同样")
		S.cleanup(prefix)

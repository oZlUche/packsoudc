## MOD-06 A2：固定图（slice_ruins）与生成图（free_mode）各跑全部场景，原版与候选同种子对照；
## 再走真实节点事件与旅程：过路点无命令、关倒计时行动时钟照走、存读两次快照不变。
extends RefCounted

const SEED := 7


static func _content() -> Dictionary:
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var sets := SetDatabase.new()
	sets.load_dir()
	return {"items": items, "enemies": enemies, "sets": sets}


static func _ch(id: String) -> ChapterDef:
	return load(ContentPaths.asset_file("chapters", id)) as ChapterDef


static func run_matrix(t: TestCase) -> void:
	t.begin("MOD-06 A2 同种子对照：只改预期的点、点边不变、不相干的流一致，逐项关的效果")
	var c := _content()
	var diff_def := load(ContentPaths.asset_file("difficulties", "ascension_10")) as DifficultyDef
	var who := load(ContentPaths.asset_file("characters", "marcus")) as CharacterDef
	for cid in ["free_mode", "slice_ruins"]:
		var ch := _ch(cid)
		for pair in _pairs():
			var scene: Dictionary = pair[0]
			var sd: int = pair[1]
			var tag := "%s/%s/%d" % [cid, scene.name, sd]
			var r := Mod06Matrix.run_scene(c, ch, sd, scene, diff_def, who)
			var refuse_expected: bool = cid == "slice_ruins" and (scene.name == "search_off" or scene.name == "all_off")
			if refuse_expected:
				t.is_null(r.cand, "%s：预设图必经搜索点，开局前拒绝" % tag)
				t.check(not (r.rejected as Array).is_empty() and (r.rejected as Array).all(func(x: Dictionary) -> bool: return x.key == "map.search" and x.reason == "must_pass"), "%s：拒绝原因 = 必经搜索点" % tag)
				continue
			t.not_null(r.cand, "%s：候选开局" % tag)
			if r.get("cand") == null or r.get("base") == null:
				continue
			var base: RunState = r.base
			var cand: RunState = r.cand
			var cfg := Mod06Config.from(scene.raw)
			var d: Dictionary = r.diff
			var want_ids := Mod06Matrix.expected_changes(base, cfg, cand)
			t.check(d.same_ids and d.same_edges, "%s：点号与边不变（原图可达）" % tag)
			t.eq((d.changed as Array).filter(func(i: int) -> bool: return not want_ids.has(i)), [], "%s：没有预期外改动" % tag)
			var sb: Dictionary = (r.streams_base as Dictionary).duplicate()
			var sc: Dictionary = (r.streams_cand as Dictionary).duplicate()
			var ev_b: int = sb.events
			var ev_c: int = sc.events
			sb.erase("events")
			sc.erase("events")
			t.eq(sc, sb, "%s：实例号、随机流、钱、棋盘道具号一致" % tag)
			if cfg.on(Mod06Keys.EVENTS) and cfg.on(Mod06Keys.SEARCH):
				t.eq(ev_c, ev_b, "%s：事件点数不变" % tag)
			else:
				t.check(ev_c < ev_b, "%s：可见内容池按预期变小（事件点 %d → %d）" % [tag, ev_b, ev_c])
			_scene_checks(t, tag, scene, base, cand, r)
			_no_dead(t, tag, cand)


static func _pairs() -> Array:
	var out: Array = []
	for scene in Mod06Matrix.SCENES:
		for sd in [SEED, 11]:
			out.append([scene, sd])
	return out


static func _no_dead(t: TestCase, tag: String, run: RunState) -> void:
	var bad: Array = []
	for row in Mod06Actions.table(run):
		var ty := String(row.type)
		if ty in ["battle", "elite", "core", "search", "shop", "chest", "event", "extract", "random", "rest"] and (row.commands as Array).is_empty():
			bad.append(row.id)
		if String(row.off_key) != "" and not (row.commands as Array).is_empty():
			bad.append(row.id)
	t.eq(bad, [], "%s：没有死按钮（有类型就有命令，过路点没有命令）" % tag)


static func _count(run: RunState, pred: Callable) -> int:
	var n := 0
	for id in run.map.node_ids():
		if pred.call(run.map.get_node(id)):
			n += 1
	return n


static func _scene_checks(t: TestCase, tag: String, scene: Dictionary, base: RunState, cand: RunState, r: Dictionary) -> void:
	var cb: Dictionary = r.clock_base
	var cc: Dictionary = r.clock_cand
	match String(scene.name):
		"default":
			t.eq(r.diff.changed, [], "%s：全开逐点一致" % tag)
			t.eq(cc, cb, "%s：全开耗时一致" % tag)
		"chest_off":
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.type == &"chest" or n.content.has("chest")), 0, "%s：图上没有宝箱" % tag)
			t.check(not cand.node_rules.random_weights.has("chest") and not cand.node_rules.random_weights.has(&"chest"), "%s：随机点不揭成宝箱" % tag)
		"paid_extract_off":
			var fees := _count(base, func(n: MapNode) -> bool: return n.content.has("fee"))
			if tag.begins_with("free_mode"):
				t.check(fees > 0, "%s：原版有付费撤离（A0）" % tag)
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.content.has("fee")), 0, "%s：候选没有收费撤离" % tag)
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.type == &"extract"), _count(base, func(n: MapNode) -> bool: return n.type == &"extract"), "%s：撤离点数不变，都能免费走" % tag)
		"resource_merge_off":
			t.eq(_count(cand, func(n: MapNode) -> bool: return ResourceNodes.is_resource(n) and ResourceNodes.kinds_of(n).size() != 1), 0, "%s：每个资源点只剩自己的种类" % tag)
			t.eq(_count(cand, func(n: MapNode) -> bool: return ResourceNodes.is_resource(n)), _count(base, func(n: MapNode) -> bool: return ResourceNodes.is_resource(n)), "%s：资源点数不变" % tag)
		"rare_off":
			var rare := RareNodes.rare_kinds(base.node_rules)
			t.eq(_count(cand, func(n: MapNode) -> bool: return rare.has(String(n.content.get("search_kind", "")))), 0, "%s：没有稀有点" % tag)
		"search_off":
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.type == &"search"), 0, "%s：没有搜索点" % tag)
		"search_risk_off":
			t.check(cand.events.rules.search.encounter_curve.all(func(p: float) -> bool: return p == 0.0), "%s：节点事件拿到的遭遇曲线全 0" % tag)
		"events_off":
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.content.has("event") or n.type == &"event"), 0, "%s：没有事件" % tag)
		"shop_off":
			t.eq(_count(cand, func(n: MapNode) -> bool: return n.type == &"shop"), 0, "%s：没有商店" % tag)
		"hunters_off":
			t.check(cb.hunters and not cc.hunters and cc.erosion, "%s：关猎手，侵蚀还在" % tag)
		"erosion_off":
			t.check(cb.erosion and not cc.erosion and cc.hunters, "%s：关侵蚀，猎手还在" % tag)
		"encumbrance_off":
			if tag.begins_with("free_mode"):
				t.check(int(cb.travel_mult) > 1 and int(r.enc_base) > 0, "%s：原版超重走路加倍（%d 倍，%d 级）" % [tag, cb.travel_mult, r.enc_base])
			t.check(int(cc.travel_mult) == 1 and int(r.enc_cand) == 0 and cand.encumbrance == null, "%s：候选走路与战斗修正回基础值" % tag)
		"budget_off":
			t.check(int(cb.penalty) > 0 and int(cc.penalty) == 0, "%s：原版超带扣步 %d，候选不扣" % [tag, cb.penalty])
			t.eq(int(cc.limit), int(cb.limit) + int(cb.penalty), "%s：倒计时回到不算超带的值" % tag)
			t.check(cc.time_out, "%s：倒计时还在" % tag)
		"countdown_off":
			t.check(cb.time_out and not cc.time_out and int(cc.limit) == 0 and int(cc.closing_extract) == -1, "%s：无倒计时、无超时、无关点" % tag)
		"elite_chest_off":
			_elite(t, tag, base, cand)


static func _elite(t: TestCase, tag: String, base: RunState, cand: RunState) -> void:
	var node := MapNode.new()
	node.id = 99999
	var ctx := LootContext.new()
	t.check(base.events._gets_elite_chest(node, &"elite", ctx) == (base.events.drop_rule.elite_rarity >= 0), "%s：原版按掉落规则判断" % tag)
	t.check(not cand.events._gets_elite_chest(node, &"elite", ctx), "%s：A0 候选精英不留箱" % tag)


static func run_live(t: TestCase) -> void:
	t.begin("MOD-06 A2 候选实局：踩过路点只记到过、不出事件不收钱；关倒计时行动时钟照走；存读两次快照与图不变")
	var c := _content()
	var ch := _ch("free_mode")
	var cfg := Mod06Config.from({"map.chest": false, "map.shop": false, "map.countdown": false, "map.paid_extract": false})
	var res := Mod06Run.start(ch, SEED, c.items, c.enemies, c.sets, cfg)
	var run: RunState = res.run
	t.not_null(run, "开局")
	if run == null:
		return
	run.pick_spawn(run.map.entry_ids[0])
	var pass_ids: Array[int] = []
	for id in run.map.node_ids():
		if Mod06MapSource.is_pass_through(run.map.get_node(id)):
			pass_ids.append(id)
	t.check(not pass_ids.is_empty(), "有过路点 %s" % str(pass_ids))
	var coins := run.wallet.balance
	var rng_before := run.rng.to_dict()
	for id in pass_ids:
		var node := run.map.get_node(id)
		run.events.handle(node)
		t.is_null(run.events.pending_event(), "点 %d：不出事件" % id)
		t.check(node.is_visited(), "点 %d：记为到过" % id)
	t.eq(run.wallet.balance, coins, "不收钱")
	t.eq(run.rng.to_dict(), rng_before, "不动局内随机流")
	var clock0: int = run.travel.clock.total
	var moves := run.travel.available_moves()
	t.check(not moves.is_empty() and run.travel.step_to(moves[0]), "能走一步")
	t.check(run.travel.clock.total > clock0, "行动时钟照走（%d → %d）" % [clock0, run.travel.clock.total])
	t.check(run.phase == RunState.Phase.ON_MAP, "没有超时失败")
	var snap: Dictionary = run.module_inputs[Mod06Run.INPUT]
	var map_before := run.map.to_dict()
	var d1 := run.to_dict()
	var back := RunState.from_dict(d1, ch, c.items, c.enemies, c.sets)
	t.not_null(back, "读回一次")
	if back == null:
		return
	var cfg1 := Mod06Run.restore(back, snap)
	var d2 := back.to_dict()
	var back2 := RunState.from_dict(d2, ch, c.items, c.enemies, c.sets)
	var cfg2 := Mod06Run.restore(back2, cfg1.to_dict())
	t.eq(cfg2.to_dict(), cfg.to_dict(), "快照存读两次不变")
	t.eq(back2.map.to_dict(), map_before, "图存读两次不变（过路点跟着存档）")
	t.check(not back2.node_rules.random_weights.has("shop") and not back2.node_rules.random_weights.has(&"shop"), "读档后规则副本重新套上")
	t.check(CountdownModule.of(back2) == null, "读档后倒计时仍不装")
	t.eq(Mod06Run.plant_trial(back2, Mod06Config.from({"map.trials": false})), -1, "关试炼不种")

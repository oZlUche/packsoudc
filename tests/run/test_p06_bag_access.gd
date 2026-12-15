## P06-2A（docs/collaboration/推进/发布/P06-2A.md，C3、C4、C10～C12）：三只包怎么拿到，出发前看懂牺牲匣。
## 探索：开了候选来源的 P06 新局，魔法废墟普通搜索把信使背囊、牺牲匣按蓝档加进孤王行囊、铆钉挎包那一组，四包等权；
## 旧局、资源点、发掘、关着的开关都不新增。包架：旅人的旧背包每档免费领一只，复查占用、写档失败整笔退回。
## 出发：整备棋盘上按结算的认法预告生效的匣与能保几件。
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Protect := preload("res://tests/run/test_p06_protection.gd")
const Entrust := preload("res://tests/run/test_p06_entrust.gd")
const PREFIX := "p06_bag_access"
const MESSENGER := &"messenger_pack"
const BOX := &"sacrifice_box"
const OLD := &"travelers_old_pack"
const P04_BAGS: Array[StringName] = [&"lone_king_pack", &"studded_satchel"]
const ON := {"search_source": true, "search_tier": 2, "search_ids": ["messenger_pack", "sacrifice_box"]}
## 自然路线（tools/p06/bag_seeds.gd，种子 1～60 实测）：正式废墟新局、第一个出生点、按节点顺序搜
const ROUTES := {&"sacrifice_box": [28, 27, 1], &"messenger_pack": [21, 10, 3]}     # QA-Bag-Access 后重跑：牺牲匣原路线 5/41/2 出在保底位，已不放行


static func _on() -> void:
	P06BagAccess.set_rules_for_test(ON)


static func _reset() -> void:
	P06BagAccess.set_rules_for_test({})


static func run_config(t: TestCase) -> void:
	t.begin("P06-2A · 来源配置：默认关；名单是信使背囊、牺牲匣、蓝档；配错一项整份当关；不改道具本身的稀有度和标签")
	_reset()
	var c := Base._content()
	var r := P06BagAccess.load_rules(P06BagAccess.PATH)
	t.eq([r["on"], r["tier"], r["ids"], (r["errors"] as Array).size()], [false, 2, [MESSENGER, BOX] as Array[StringName], 0], "文件：关、蓝档、两只、没错")
	t.check(not P06BagAccess.source_on() and P06BagAccess.search_tiers(c.items).is_empty(), "默认关着：不放行")
	t.eq(P06BagAccess.search_tiers(c.items, P06BagAccess.parse(ON)), {MESSENGER: 2, BOX: 2}, "开着：两只都按蓝档放行")
	for bad in [{"search_source": "yes"}, {"search_tier": 5}, {"search_tier": 2.5}, {"search_ids": "messenger_pack"},
			{"search_ids": ["messenger_pack", "messenger_pack"]}, {"search_ids": ["messenger_pack", 3]}, {"search_ids": [" sacrifice_box"]}]:
		var raw := ON.duplicate(true)
		raw.merge(bad, true)
		var got := P06BagAccess.parse(raw)
		t.check(not got["on"] and not (got["errors"] as Array).is_empty(), "配错（%s）→ 当关、记原因" % JSON.stringify(bad))
	var odd := ON.duplicate(true)
	odd["search_ids"] = ["messenger_pack", "travelers_old_pack"]
	t.eq(P06BagAccess.search_tiers(c.items, P06BagAccess.parse(odd)), {}, "名单里混进独有的旧背包：整份不放行")
	odd["search_ids"] = ["messenger_pack", "knife"]
	t.eq(P06BagAccess.search_tiers(c.items, P06BagAccess.parse(odd)), {}, "混进不是包的：整份不放行")
	var m := c.items.get_def(MESSENGER)
	var b := c.items.get_def(BOX)
	t.eq([m.rarity, b.rarity, m.is_no_random_source(), b.is_no_random_source()], [1, 2, true, true], "信使背囊仍是绿、牺牲匣仍是蓝，都还不进随机来源")
	t.check(not c.items.ids().has(MESSENGER) and not c.items.ids().has(BOX), "共享随机池照旧没有")


static func _blue_sum(ids: Array[StringName], w: Array[float], db: ItemDatabase, tier: Dictionary, r: int) -> float:
	var sum := 0.0
	for j in ids.size():
		if int(tier.get(ids[j], db.get_def(ids[j]).rarity)) == r:
			sum += w[j]
	return sum


static func run_weights(t: TestCase) -> void:
	t.begin("P06-2A · 权重：只多这两只；各档总权重不变；其他候选相对权重不变；四包等权；信使背囊算蓝档不算绿档；资源点那一次不放行")
	var c := Base._content()
	var s := RunState.start(c.chapter, 52, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	var rules := s.node_rules.search
	var tier := P06BagAccess.search_tiers(c.items, P06BagAccess.parse(ON))
	var p04 := SearchSession.candidates(rules, c.items, -1, P04_BAGS)
	var with := SearchSession.candidates(rules, c.items, -1, P04_BAGS, tier)
	t.eq(with.size(), p04.size() + 2, "比 P04 名单只多两只")
	t.check(with.has(MESSENGER) and with.has(BOX) and not p04.has(MESSENGER) and not p04.has(BOX), "两只在新名单里、原名单没有")
	var produce := {"leather": 3.0, "plant": 2.0}
	var w0 := SearchSession.item_weights(p04, rules, c.items, 0.5, 1, produce, P04_BAGS)
	var w1 := SearchSession.item_weights(with, rules, c.items, 0.5, 1, produce, P04_BAGS, tier)
	for r in 6:
		t.check(absf(_blue_sum(p04, w0, c.items, {}, r) - _blue_sum(with, w1, c.items, tier, r)) < 0.0001, "稀有度 %d 档总权重不变" % r)
	var bags: Array[float] = []
	for id in [MESSENGER, BOX, P04_BAGS[0], P04_BAGS[1]]:
		bags.append(w1[with.find(id)])
	t.check(bags[0] > 0.0 and bags.all(func(v: float) -> bool: return absf(v - bags[0]) < 0.000001), "四包等权（%s）" % str(bags))
	var ratio_ok := true
	var compared := 0
	for j in p04.size():
		var id := p04[j]
		if c.items.get_def(id).rarity != 2 or P04_BAGS.has(id):
			continue
		var k := with.find(id)
		for j2 in p04.size():
			var id2 := p04[j2]
			if j2 == j or c.items.get_def(id2).rarity != 2 or P04_BAGS.has(id2) or w0[j2] <= 0.0 or w1[with.find(id2)] <= 0.0:
				continue
			ratio_ok = ratio_ok and absf(w0[j] / w0[j2] - w1[k] / w1[with.find(id2)]) < 0.0001
			compared += 1
			break
	t.check(compared > 5 and ratio_ok, "蓝档其他候选两两相对权重不变（比了 %d 对）" % compared)
	# QA-Bag-Access：只有下限为 0（任意）的主抽位能出两只新包（free_mode normal 行 [0, 0] 也是）；正数保底位哪怕降档也不出
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var at0 := 0
	var at2 := 0
	for _i in 4000:
		for slot in _slots(rules, c.items, rng, [0] as Array[int], produce, tier):
			at0 += 1 if slot["floor"] == 0 and [MESSENGER, BOX].has(slot["id"]) else 0
		for slot in _slots(rules, c.items, rng, [2] as Array[int], produce, tier):
			at2 += 1 if slot["floor"] == 2 and [MESSENGER, BOX].has(slot["id"]) else 0
	t.check(at0 > 0 and at2 == 0, "下限 0 的位能抽到（%d 次）、下限蓝的保底位抽不到（%d 次）" % [at0, at2])
	# 资源点选了材料类的那一次：硬塞名单也不放行
	var res: MapNode = null
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and ResourceNodes.is_resource(n):
			res = n
			break
	t.not_null(res, "图上有资源点")
	if res != null:
		t.eq(_hits_in(s, res, tier, [&"mineral"], 1.0), 0, "选了材料类、每件都回落普通候选：200 次不出两只包")
		t.check(_hits_in(s, res, tier, [], 0.0) > 0, "对照：同一点不选材料类、带名单 200 次能出")
	s.dispose()


## 普通搜索那一次抽取（P04 两包 + [param tier]），返回洗牌前逐位的来源
static func _slots(rules: SearchRules, db: ItemDatabase, rng: RandomNumberGenerator, p_floor: Array[int], produce: Dictionary, tier: Dictionary) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	SearchSession.draw_items(rules, db, 0.5, 1, rng, -1, p_floor, produce, [], 0.0, P04_BAGS, tier, slots)
	return slots


static func _hits_in(s: RunState, node: MapNode, tier: Dictionary, tags: Array, share: float) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	var session := SearchSession.new(node, s.node_rules.search, s.items, rng, 0.5)
	session.extra_tier = tier
	session.extra_searches = 400
	session.only_tags = tags
	session.other_share = share
	var hits := 0
	for _i in 200:
		if not session.can_search():
			break
		for id in session.search().get("found", []):
			hits += 1 if tier.has(StringName(id)) else 0
	session.leave()
	return hits


## 开一局（试验开关 [param p06]、来源 [param source]、章节构筑小样 [param sample]），站上出生点
static func _flow_run(c: TestSupport.Content, p06: bool, source: bool, sample: bool = true, seed_: int = 1) -> Dictionary:
	if source:
		_on()
	else:
		_reset()
	var f := Support.flow(c, PREFIX)
	f.settings.p06_entrust = p06
	var ch := c.chapter if sample else (c.chapter.duplicate() as ChapterDef)
	if not sample:
		ch.build_sample = false
		f.chapters = [ch] as Array[ChapterDef]
	var run := f.begin(ch, null, seed_, [] as Array[int], f.characters_for(ch)[0] if not f.characters_for(ch).is_empty() else null)
	if run != null and run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	return {"f": f, "run": run}


static func _trial_on_ground(run: RunState) -> int:
	return run.storage.items().filter(func(i): return GameFlow.TRIAL_BAGS.has((i as ItemInstance).def.id)).size()


static func run_flow_switch(t: TestCase) -> void:
	t.begin("P06-2A · 开局：P06 开 + 来源开 + 正式废墟新局才放行，同时不再发试验包；来源关照旧发；旧局、读档、资源点、发掘不新增")
	var c := Base._content()
	var on := _flow_run(c, true, true)
	var run: RunState = on["run"]
	if run == null:
		t.check(false, "开局")
		_reset()
		return
	t.eq(run.p06_bags, {MESSENGER: 2, BOX: 2}, "这一局记下放行名单")
	t.eq(_trial_on_ground(run), 0, "关试验配发：地上没有试验包")
	t.eq(run.to_dict().get("p06_bags", {}), {"messenger_pack": 2, "sacrifice_box": 2}, "存进局内档")
	var back := RunState.from_dict(run.to_dict(), run.chapter, c.items, c.enemies, c.sets)
	t.eq(back.p06_bags if back != null else {}, {MESSENGER: 2, BOX: 2}, "读档按存档里的名单")
	_reset()
	var back2 := RunState.from_dict(run.to_dict(), run.chapter, c.items, c.enemies, c.sets)
	t.eq(back2.p06_bags if back2 != null else {}, {MESSENGER: 2, BOX: 2}, "读档后关了来源：这一局照旧（按开局时）")
	var legacy := run.to_dict()
	legacy.erase("p06_bags")
	var old := RunState.from_dict(legacy, run.chapter, c.items, c.enemies, c.sets)
	t.check(old != null and old.p06_bags.is_empty(), "缺键的旧局不补开")
	t.eq(RunState.read_p06_bags({"messenger_pack": 9, "": 2, "sacrifice_box": 2.5, "lone_king_pack": 2}, true), {&"lone_king_pack": 2}, "存档里格式不对的条目不认")
	t.eq(RunState.read_p06_bags({"messenger_pack": 2}, false), {}, "不是构筑小样的局不认")
	_on()
	var normal: MapNode = null
	var res: MapNode = null
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type != &"search":
			continue
		if ResourceNodes.is_resource(n):
			res = n if res == null else res
		elif normal == null:
			normal = n
	if normal != null:
		run.events._open_search(normal)
		t.eq(run.events.current_search.extra_tier, {MESSENGER: 2, BOX: 2}, "普通搜索会话带上名单")
		t.eq(run.events.current_search.extra_ids, P04_BAGS, "P04 两包照旧")
		run.events.current_search.leave()
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var dig := run.events.open_dig(normal, [], rng)
		t.check(dig != null and dig.extra_tier.is_empty(), "发掘不放行")
		if dig != null and dig.active:
			dig.leave()
	if res != null:
		run.events._open_search(res)
		t.check(run.events.current_search.extra_tier.is_empty(), "资源点不放行")
		run.events.current_search.leave()
	t.check(normal != null and res != null, "图上有普通搜索点和资源点")
	Support.cleanup(PREFIX)
	for spec in [[true, false, true, "来源关"], [false, true, true, "P06 开关关"], [true, true, false, "章节没开构筑小样"]]:
		var s := _flow_run(c, spec[0], spec[1], spec[2])
		var r2: RunState = s["run"]
		t.check(r2 != null and r2.p06_bags.is_empty() and not r2.to_dict().has("p06_bags"), "%s：不放行、不写键" % spec[3])
		if spec[3] == "来源关" and r2 != null:
			t.eq(_trial_on_ground(r2), 3, "来源关：试验包照旧各发一只")
		Support.cleanup(PREFIX)
	_reset()


## 按 [constant ROUTES] 的路线搜：返回 {node, k, found}
static func _walk_route(s: RunState, id: StringName) -> Dictionary:
	var route: Array = ROUTES[id]
	for nid in s.map.node_ids():
		var node := s.map.get_node(nid)
		if node.type != &"search":
			continue
		s.events._open_search(node)
		var session := s.events.current_search
		var k := 0
		while session != null and session.active and session.can_search():
			session.search()
			k += 1
			for raw in session.last_new:
				if (raw as ItemInstance).def.id == id:
					var out := {"node": nid, "k": k, "res": ResourceNodes.is_resource(node)}
					session.leave()
					return out
		if session != null and session.active:
			session.leave()
		if nid == int(route[1]):
			break
	return {}


static func run_natural_route(t: TestCase) -> void:
	t.begin("P06-2A · 自然路线：开来源的新局普通搜索点照路线搜到信使背囊、牺牲匣；同种子旧局搜不到")
	var c := Base._content()
	var tier := P06BagAccess.search_tiers(c.items, P06BagAccess.parse(ON))
	for id: StringName in ROUTES:
		var route: Array = ROUTES[id]
		for on in [true, false]:
			var s := RunState.start(c.chapter, int(route[0]), c.items, c.enemies, c.sets)
			if s == null:
				t.check(false, "%s：开局" % id)
				continue
			if on:
				s.p06_bags = tier.duplicate()
			if s.phase == RunState.Phase.PICK_SPAWN:
				s.pick_spawn(s.map.entry_ids[0])
			var got := _walk_route(s, id)
			if on:
				t.eq([got.get("node", -1), got.get("k", -1), got.get("res", true)], [route[1], route[2], false], "%s：种子 %d · 普通搜索点 %d · 第 %d 次搜" % [id, route[0], route[1], route[2]])
			else:
				t.check(got.is_empty(), "%s：同种子旧局（不放行）同一段路搜不到" % id)
			s.dispose()


## 在 [param run] 的普通搜索点（不遇敌）一直搜，直到翻出 [param id]；拿到地上。返回那件或 null
static func _find_in_run(run: RunState, id: StringName) -> ItemInstance:
	var rules := run.node_rules.search
	var curve := rules.encounter_curve.duplicate()
	rules.encounter_curve = [0.0] as Array[float]
	var hit: ItemInstance = null
	for nid in run.map.node_ids():
		var node := run.map.get_node(nid)
		if node.type != &"search" or ResourceNodes.is_resource(node) or hit != null:
			continue
		run.events._open_search(node)
		var session := run.events.current_search
		while hit == null and session != null and session.active and session.can_search():
			session.search()
			for raw in session.last_new:
				if (raw as ItemInstance).def.id == id:
					hit = raw
		if hit != null and session.haul_box.has_item(hit.uid):
			InventoryService.transfer_auto(session.haul_box, hit.uid, run.storage)
		if session != null and session.active:
			session.leave()
	rules.encounter_curve = curve
	return hit


static func run_carry_loop(t: TestCase) -> void:
	t.begin("P06-2A · C10：两只新包自然搜到 → 背上撤离带回 → 进包架 → 下一局带入；来源记「搜到」；牺牲匣带进去就生效")
	var c := Base._content()
	for id in [MESSENGER, BOX]:
		var inst: ItemInstance = null
		var f: GameFlow = null
		var run: RunState = null
		var used_seed := -1
		for seed_ in range(1, 13):
			var s := _flow_run(c, true, true, true, seed_)
			f = s["f"]
			run = s["run"]
			if run == null:
				continue
			inst = _find_in_run(run, id)
			if inst != null:
				used_seed = seed_
				break
		if inst == null:
			t.check(false, "%s：前 12 个种子的普通搜索都没翻到" % id)
			Support.cleanup(PREFIX)
			continue
		t.eq(String(run.item_sources.get(str(inst.uid), {}).get("source", "")), "search", "%s：种子 %d 普通搜索翻到，来源记普通搜索" % [id, used_seed])
		t.check(Protect._wear(run, inst), "%s：背上" % id)
		var uid := inst.uid
		t.check(run.force_extract(), "%s：撤离" % id)
		f.resume()
		t.eq(String(f.result.destinations.get(uid, {}).get("target", "")), "carried", "%s：带出" % id)
		f.store_all()
		t.eq(f.meta.rack.count_of(id), 1, "%s：进包架" % id)
		f.finish_result()
		var ch := f.characters_for(c.chapter)[0]
		var staged := GridInventory.new(f.character_board_size(ch), RunState.BOARD_ID, true)
		var bag := f.meta.rack.first_of(id)
		f.meta.rack.remove(bag.uid)
		t.check(staged.try_add(bag, true), "%s：开局屏从包架拿上棋盘" % id)
		var again := f.begin(c.chapter, null, used_seed + 1, [] as Array[int], ch, RunState.layout_of(staged))
		t.check(again != null and again.board.items().any(func(i): return (i as ItemInstance).def.id == id), "%s：下一局带进来了" % id)
		if id == BOX and again != null:
			t.check(P06Protection.active_box(again.board) != null, "牺牲匣：带进来就生效")
		Support.cleanup(PREFIX)
	_reset()


static func _claim_flow(c: TestSupport.Content, keep: bool = false) -> GameFlow:
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	f.settings.p06_entrust = true
	return f


static func run_claim(t: TestCase) -> void:
	t.begin("P06-2A · C4：旧背包包架免费领一只 —— 新旧档首领、领过不再领、已有不发第二只、待领 / 远征中 / 别处占着说原因保资格、写档失败整笔退回、读档不发")
	var c := Base._content()
	_reset()
	var f := _claim_flow(c)
	f.settings.p06_entrust = false
	t.eq(f.old_pack_why(), P06BagAccess.WHY_OFF, "试验开关关着：不开放")
	f.settings.p06_entrust = true
	t.eq(f.old_pack_why(), "", "新档：能领")
	var next_before := f.meta._next_uid
	t.eq(f.claim_old_pack(), "", "领")
	t.eq([f.meta.rack.count_of(OLD), f.meta.old_pack_claimed], [1, true], "包架上一只、记下领过")
	t.check(f.meta._next_uid == next_before + 1, "局外号段只走一格")
	var disk := MetaSave.read(c.items, String(Support.paths(PREFIX)["meta"]), c.meta_rules)
	t.check(disk != null and disk.rack.count_of(OLD) == 1 and disk.old_pack_claimed, "落架和领取记号同次存盘")
	t.eq(f.old_pack_why(), P06BagAccess.WHY_CLAIMED, "领过：不再开放")
	t.eq(f.claim_old_pack(), P06BagAccess.WHY_CLAIMED, "再按也不发")
	t.eq(f.meta.rack.count_of(OLD), 1, "还是一只")
	# 重启：读回来照旧领过，不重复发
	var f2 := _claim_flow(c, true)     # 重启 = 新的 GameFlow 从盘上读
	t.eq([f2.old_pack_why(), f2.meta.rack.count_of(OLD)], [P06BagAccess.WHY_CLAIMED, 1], "重启读档：领过、一只")
	var plain := MetaState.new(c.meta_rules)
	t.check(not plain.to_dict().has("old_pack_claimed"), "没领过不写键")
	var odd := plain.to_dict()
	odd["old_pack_claimed"] = "true"
	var odd_meta := MetaState.from_dict(odd, c.items, c.meta_rules)
	t.check(odd_meta != null and not odd_meta.old_pack_claimed, "存档里不是 true 的值不认")
	odd["old_pack_claimed"] = true
	var yes_meta := MetaState.from_dict(odd, c.items, c.meta_rules)
	t.check(yes_meta != null and yes_meta.old_pack_claimed, "true 读回来是领过")
	Support.cleanup(PREFIX)
	# 旧档：没有这个键、包架上已有一只（试验期带回的）→ 不发第二只，也不算领过
	f = _claim_flow(c)
	var kept := ItemInstance.create(c.items.get_def(OLD))
	kept.uid = f.meta.allocate_uid()
	f.meta.put_bag(kept)
	t.eq(f.old_pack_why(), P06BagAccess.WHY_OWNED, "旧档包架已有：不发第二只")
	t.check(not f.meta.old_pack_claimed, "也不算领过（领取机会还在）")
	f.meta.rack.remove(kept.uid)
	t.eq(f.old_pack_why(), "", "包没了：能领")
	# 待领：带回来的棋盘上 / 待入库里有一只
	f.meta.board = GridInventory.new(Vector2i(6, 4), MetaState.BOARD_ID, false)
	f.meta.board.try_add(kept, true)
	t.eq(f.old_pack_why(), P06BagAccess.WHY_PENDING, "带回来的棋盘上有：先收")
	f.meta.board = null
	f.meta.reward_pending.append(kept)
	t.eq(f.old_pack_why(), P06BagAccess.WHY_PENDING, "待入库里有：先收")
	f.meta.reward_pending.clear()
	# 别处占着：集市货架上
	f.meta.market_stock.append({"id": String(OLD), "sold": false, "locked": false})
	t.eq(f.old_pack_why(), P06BagAccess.WHY_OCCUPIED, "集市货架上有：说原因、保资格")
	f.meta.market_stock.pop_back()
	# 远征中：出了发还没结算
	f.meta.departed_run = "run_x"
	t.eq(f.old_pack_why(), P06BagAccess.WHY_IN_RUN, "有出了发没结算的远征")
	f.meta.settled_runs.append("run_x")
	t.eq(f.old_pack_why(), "", "结算过了就能领")
	# 写档失败：整笔退回
	var uid_before := f.meta._next_uid
	f.newer_slot = 1
	t.eq(f.claim_old_pack(), P06BagAccess.WHY_SAVE_FAILED, "写不进去")
	t.eq([f.meta.rack.count_of(OLD), f.meta.old_pack_claimed, f.meta._next_uid], [0, false, uid_before], "包撤回、没记领过、号段退回")
	f.newer_slot = 0
	t.eq(f.claim_old_pack(), "", "能写了再领就成")
	Support.cleanup(PREFIX)
	# 局内：手上有一局没结束
	var s := _flow_run(c, true, true)
	var fr: GameFlow = s["f"]
	if s["run"] != null:
		t.eq(fr.old_pack_why(), P06BagAccess.WHY_IN_RUN, "局内：领不了")
		t.eq(fr.claim_old_pack(), P06BagAccess.WHY_IN_RUN, "局内按了也不发")
		t.check(not fr.meta.old_pack_claimed and fr.meta.rack.count_of(OLD) == 0, "资格保留、没发")
		(s["run"] as RunState).fail(&"p06_test")
		fr.resume()
		fr.finish_result()
		t.eq(fr.old_pack_why(), "", "结算回基地后能领")
	Support.cleanup(PREFIX)
	_reset()


static func run_claimed_loop(t: TestCase) -> void:
	t.begin("P06-2A · C4：领到的旧背包带进局 → 丢在地上战败 → 包体回包架；空仓出发照常；再进基地仍是领过、只有一只")
	var c := Base._content()
	_on()
	var f := _claim_flow(c)
	t.eq(f.claim_old_pack(), "", "领")
	var ch := f.characters_for(c.chapter)[0]
	var staged := GridInventory.new(f.character_board_size(ch), RunState.BOARD_ID, true)
	var bag := f.meta.rack.first_of(OLD)
	f.meta.rack.remove(bag.uid)
	t.check(staged.try_add(bag, true), "开局屏拿上棋盘")
	var run := f.begin(c.chapter, null, 3, [] as Array[int], ch, RunState.layout_of(staged))
	if run == null:
		t.check(false, "带着它出发")
		Support.cleanup(PREFIX)
		_reset()
		return
	if run.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(run.map.entry_ids[0])
	var worn: ItemInstance = null
	for raw in run.board.items():
		if (raw as ItemInstance).def.id == OLD:
			worn = raw
	t.not_null(worn, "棋盘上是它")
	if worn != null:
		InventoryService.transfer_auto(run.board, worn.uid, run.storage)
		var uid := worn.uid
		t.check(run.fail(&"p06_test"), "丢在地上战败")
		f.resume()
		t.eq(String(f.result.destinations.get(uid, {}).get("target", "")), "homed", "包体回包架")
		f.finish_result()
	t.eq([f.meta.rack.count_of(OLD), f.meta.old_pack_claimed, f.old_pack_why()], [1, true, P06BagAccess.WHY_CLAIMED], "包架一只、领过")
	var empty := f.begin(c.chapter, null, 4, [] as Array[int], ch, [])
	t.not_null(empty, "不带旧背包、空手也能出发")
	Support.cleanup(PREFIX)
	_reset()


## 1×1、仓库收得下、不是包的定义（编号排序第一个）
static func _small(c: TestSupport.Content) -> ItemDef:
	return Protect._small(c)


static func run_box_preview(t: TestCase) -> void:
	t.begin("P06-2A · C11：出发前预告按结算认法 —— 空匣 0 件仍消耗；装一件 1 件；再移空回 0；双匣只认编号小的；件数等于战败时实际送回的件数")
	var c := Base._content()
	_reset()
	var d1 := _small(c)
	var board := GridInventory.new(Vector2i(9, 6), RunState.BOARD_ID, true)
	t.eq(P06BagAccess.box_preview(board), {"box": null, "boxes": 0, "protect": 0}, "没有匣：什么都不报")
	var box := ItemInstance.create(c.items.get_def(BOX))
	box.uid = 10
	t.check(board.try_add(box, true), "放一只匣")
	var pre := P06BagAccess.box_preview(board)
	t.eq([pre["box"], pre["boxes"], pre["protect"]], [box, 1, 0], "空匣：生效、0 件")
	var item := ItemInstance.create(d1)
	item.uid = 20
	var cell := box.absolute_cells(box.def.shape.cells_rotated(box.rotation))[0]
	t.check(board.place(item, cell, 0), "匣里放一件")
	t.eq(P06BagAccess.box_preview(board)["protect"], 1, "装一件：1 件")
	board.remove(item.uid)
	t.eq(P06BagAccess.box_preview(board)["protect"], 0, "再移空：0 件")
	var second := ItemInstance.create(c.items.get_def(BOX))
	second.uid = 5
	t.check(board.try_add(second, true), "再放一只编号更小的匣")
	pre = P06BagAccess.box_preview(board)
	t.eq([pre["box"], pre["boxes"]], [second, 2], "两只：认编号小的那只")
	t.check(board.place(item, cell, 0), "东西放回原来那只（不生效）")
	t.eq(P06BagAccess.box_preview(board)["protect"], 0, "不生效那只里的不算")
	var old := ItemInstance.create(c.items.get_def(OLD))
	t.check(not P06BagAccess.protectable(old), "旧背包自己回包架，不算匣保的")
	# 和真实战败对照：预告的件数 = 送回的件数
	var s := Protect._start(c)
	if s["f"] == null or not s.has("box"):
		t.check(false, "开局、地上有匣")
		Support.cleanup("p06_protect")
		return
	var f: GameFlow = s["f"]
	var run: RunState = s["run"]
	var live: ItemInstance = s["box"]
	t.check(Protect._wear(run, live), "匣放上棋盘")
	var a := Entrust._on_ground(run, d1)
	t.check(Protect._into(run, a, live), "放一件进匣")
	var said := int(P06BagAccess.box_preview(run.board)["protect"])
	t.check(run.fail(&"p06_test"), "战败")
	f.resume()
	t.eq([said, f.result.sacrifice_items.size(), f.result.box_used], [1, 1, BOX], "预告 1 件，实际送回 1 件、匣消耗")
	Support.cleanup("p06_protect")

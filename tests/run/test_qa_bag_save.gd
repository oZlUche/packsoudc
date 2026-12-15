## QA-Bag-Save（docs/collaboration/qa/未解决区/QA-Bag-Save.md）：局内存档里的 P06-2A 放行名单被改过（加进刹那、旅人的旧背包，
## 或把信使背囊的档位改成 4），读档后不能把这些塞进普通搜索。只认配置名单里的包、配置档位；任何一项不认，整份不认。
## 合法开局快照在来源关掉后照样读；旧局缺键不补开；P04 两包、资源点照旧。
extends RefCounted

const Base := preload("res://tests/run/test_p00_baseline.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Bag := preload("res://tests/run/test_p06_bag_access.gd")
const MESSENGER := &"messenger_pack"
const BOX := &"sacrifice_box"
const CHANA := &"chana"
const OLD := &"travelers_old_pack"
const LEGIT := {MESSENGER: 2, BOX: 2}


## 存档改一处 → JSON 往返 → 读回来
static func _reload(run: RunState, c: TestSupport.Content, edit: Dictionary) -> RunState:
	var d := run.to_dict()
	var bags: Dictionary = (d.get("p06_bags", {}) as Dictionary).duplicate()
	for k in edit:
		if edit[k] == null:
			bags.erase(k)
		else:
			bags[k] = edit[k]
	d["p06_bags"] = bags
	var back: Variant = JSON.parse_string(JSON.stringify(d))
	return RunState.from_dict(back as Dictionary, run.chapter, c.items, c.enemies, c.sets)


static func _search_node(run: RunState, nid: int) -> MapNode:
	var n := run.map.get_node(nid)
	return n if n != null and n.type == &"search" and not ResourceNodes.is_resource(n) else null


static func run_tampered_lists(t: TestCase) -> void:
	t.begin("QA-Bag-Save · 改过的名单读档后整份不认：刹那、旧背包、档位 4、混进合法项；真实普通点第一次搜不出它们")
	var c := Base._content()
	var on := Bag._flow_run(c, true, true)
	var run: RunState = on["run"]
	if run == null:
		t.check(false, "开局")
		Bag._reset()
		return
	t.eq(run.p06_bags, LEGIT, "合法开局：名单是两只包、蓝档")
	t.check(c.items.get_def(CHANA) != null and c.items.get_def(OLD) != null, "刹那、旅人的旧背包定义都在")
	var node := _search_node(run, 5)
	if node == null:
		for id in run.map.node_ids():
			node = _search_node(run, id)
			if node != null:
				break
	t.not_null(node, "图上有普通搜索点")
	var cases := [
		[{"chana": 2}, 404, "加刹那=2"],
		[{"travelers_old_pack": 2}, 322, "加旅人的旧背包=2"],
		[{"messenger_pack": 4}, 404, "信使背囊档位改 4"],
		[{"lone_king_pack": 2}, 322, "加 P04 的孤王行囊=2"],
	]
	for spec in cases:
		var back := _reload(run, c, spec[0])
		if back == null:
			t.check(false, "%s：读档" % spec[2])
			continue
		t.eq(back.p06_bags, {}, "%s：整份不认" % spec[2])
		t.check(not back.to_dict().has("p06_bags"), "%s：再存档不写回这个键" % spec[2])
		if node != null:
			back.events._open_search(back.map.get_node(node.id))
			var s := back.events.current_search
			t.eq([s.extra_tier, s.extra_ids], [{}, Bag.P04_BAGS], "%s：会话不放行新包，P04 两包照旧" % spec[2])
			s.rng.seed = int(spec[1])
			var found: Array = s.search().get("found", [])
			t.check(not found.has(CHANA) and not found.has(OLD), "%s：种子 %d 第一次搜没有刹那、旧背包（%s）" % [spec[2], spec[1], str(found)])
			if s.active:
				s.leave()
		back.dispose()
	# 对照：合法快照 JSON 往返后照旧；关掉来源再读也照旧（按开局时）
	var same := _reload(run, c, {})
	t.eq(same.p06_bags if same != null else {}, LEGIT, "合法快照 JSON 往返：照旧")
	Bag._reset()
	var off := _reload(run, c, {})
	t.eq(off.p06_bags if off != null else {}, LEGIT, "来源关掉后读合法快照：照旧")
	var legacy := run.to_dict()
	legacy.erase("p06_bags")
	var old_run := RunState.from_dict(legacy, run.chapter, c.items, c.enemies, c.sets)
	t.check(old_run != null and old_run.p06_bags.is_empty(), "缺键的旧局不补开")
	for r in [same, off, old_run]:
		if r != null:
			r.dispose()
	Support.cleanup(Bag.PREFIX)
	Bag._reset()


static func run_snapshot_rules(t: TestCase) -> void:
	t.begin("QA-Bag-Save · read_snapshot：只认配置名单与档位，非包、独有、名单外、格式不对、配置有错都整份不认；不看开关")
	var c := Base._content()
	var on := P06BagAccess.parse(Bag.ON)
	var off := P06BagAccess.parse({"search_source": false, "search_tier": 2, "search_ids": ["messenger_pack", "sacrifice_box"]})
	t.eq(P06BagAccess.read_snapshot({"messenger_pack": 2, "sacrifice_box": 2.0}, c.items, on), LEGIT, "合法（JSON 读回的 2.0 也认）")
	t.eq(P06BagAccess.read_snapshot({"messenger_pack": 2, "sacrifice_box": 2}, c.items, off), LEGIT, "开关关着：合法快照照认")
	t.eq(P06BagAccess.read_snapshot({"messenger_pack": 2}, c.items, on), {MESSENGER: 2}, "名单内的子集：认（只会少放行，不扩池）")
	var bad := [
		[{"messenger_pack": 2, "chana": 2}, "混进刹那"],
		[{"travelers_old_pack": 2}, "独有的旧背包"],
		[{"messenger_pack": 3}, "档位和配置不同"],
		[{"messenger_pack": 2.5}, "档位不是整数"],
		[{"messenger_pack": "2"}, "档位是字符串"],
		[{"": 2}, "空 id"],
		[{" messenger_pack": 2}, "id 带空格"],
		[{"no_such_item": 2}, "库里没有的定义"],
		[[["messenger_pack", 2]], "不是字典"],
	]
	for spec in bad:
		t.eq(P06BagAccess.read_snapshot(spec[0], c.items, on), {}, "%s：整份不认" % spec[1])
	var odd := Bag.ON.duplicate(true)
	odd["search_ids"] = ["messenger_pack", "chana"]
	t.eq(P06BagAccess.read_snapshot({"chana": 2}, c.items, P06BagAccess.parse(odd)), {}, "配置名单里混进不是包的：照样不认")
	var broken := Bag.ON.duplicate(true)
	broken["search_tier"] = 9
	t.eq(P06BagAccess.read_snapshot({"messenger_pack": 9}, c.items, P06BagAccess.parse(broken)), {}, "配置本身有错：不认")
	t.eq(P06BagAccess.read_snapshot({"messenger_pack": 2}, null, on), {}, "没有道具库：不认")


static func run_candidates_guard(t: TestCase) -> void:
	t.begin("QA-Bag-Save · 候选兜底：显式放行只收非独有的包；硬塞刹那、旧背包进 p_tier 也不进候选、抽不出")
	var c := Base._content()
	var s := RunState.start(c.chapter, 52, c.items, c.enemies, c.sets)
	if s == null:
		t.check(false, "开局")
		return
	var rules := s.node_rules.search
	var forced := {CHANA: 2, OLD: 2, MESSENGER: 2}
	var cands := SearchSession.candidates(rules, c.items, -1, Bag.P04_BAGS, forced)
	t.check(not cands.has(CHANA) and not cands.has(OLD), "刹那、旧背包不进候选")
	t.check(cands.has(MESSENGER), "对照：信使背囊进候选")
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	var hits := 0
	for _i in 600:
		for id in SearchSession.draw_items(rules, c.items, 0.5, 1, rng, -1, [0, 0] as Array[int], {}, [], 0.0, Bag.P04_BAGS, forced):
			hits += 1 if id == CHANA or id == OLD else 0
	t.eq(hits, 0, "600 次 [0, 0]：刹那、旧背包 0 次")
	s.dispose()

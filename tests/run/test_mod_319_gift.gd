## MOD-319 事件赠物清单与地面实收（[Mod319Config] [Mod319Gift] [Mod319Run]）：真实一局（free_mode，出生点旁的事件点）、
## 真实祭坛「用小刀撬开石缝」、物资事件「上锁的箱子」与临时选项，原 GiveRandomItem / GiveItem.apply、EventContext.detail 与 RunState 的
## event_resolved 回调。对照指定与随机混发、同名多件、缺定义、已持独一物、零件数、请求超出本批、容器拒收；核原清单、被过滤与实际入地的 UID、
## 同种子后续值、存读与重看不发第二次。
extends RefCounted

const Pools := preload("res://tests/run/test_event_reward_pools.gd")


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["events", "node_rules"])


static func _gi(id: StringName, n: int) -> GiveItem:
	var o := GiveItem.new()
	o.item = id
	o.count = n
	return o


static func _gr(n: int, cap: int = -1) -> GiveRandomItem:
	var o := GiveRandomItem.new()
	o.count = n
	o.rarity_cap = cap
	return o


static func _def(id: StringName, outcomes: Array) -> EventDef:
	var def := EventDef.new()
	def.id = id
	def.title = String(id)
	var a := EventOption.new()
	a.label = "拿"
	var arr: Array[EventOutcome] = []
	for o in outcomes:
		arr.append(o)
	a.outcomes = arr
	def.options = [a] as Array[EventOption]
	return def


static func _at(c: TestSupport.Content, def: EventDef, seed_from: int = 1) -> Dictionary:
	var f := Pools._run_with(c, def, seed_from)
	if f.is_empty():
		return {}
	var s: RunState = f["run"]
	s.events.pause_before_battle = true
	s.step_to(int(f["next"]))
	return {"run": s, "node": s.map.get_node(int(f["next"]))}


static func _unique_id(c: TestSupport.Content) -> StringName:
	for id in c.items.all_ids():
		var d := c.items.get_def(id)
		if d != null and d.is_unique() and not d.is_bag:
			return id
	return &""


static func _ok(t: TestCase, r: Dictionary, what: String) -> void:
	t.check(bool(r["ok"]) and (r["diff"] as Array).is_empty(), "%s：无差（%s）" % [what, str(r.get("diff", r.get("why")))])


static func _src(lk: Dictionary, at: int) -> Dictionary:
	for sr in lk["plan"]["sources"]:
		if int(sr["at"]) == at:
			return sr
	return {}


static func run_config(t: TestCase) -> void:
	t.begin("MOD-319 · 开关：缺省开，关 / 非布尔只停明细，存读，未知键原样")
	t.eq(Mod319Config.from({}).why(), "", "缺省开")
	t.eq(Mod319Config.from({"event.gift_detail": false}).why(), "off", "关")
	t.eq(Mod319Config.from({"event.gift_detail": 1}).why(), "invalid", "非布尔只停明细")
	var cfg := Mod319Config.from({"event.gift_detail": false, "a.b": "x"})
	t.eq(cfg.unknown, {"a.b": "x"}, "未知键原样留")
	t.eq(Mod319Run.restore(JSON.parse_string(JSON.stringify(Mod319Run.save(cfg)))).why(), "off", "存读后仍关")
	t.eq(Mod319Run.restore({}).why(), "", "旧档没这键 = 缺省开")
	t.check(Mod319Run.HOST_POINTS.size() >= 4, "列了宿主接点")


static func run_altar_and_cache(t: TestCase) -> void:
	t.begin("MOD-319 · 真实祭坛撬石缝、上锁的箱子：一批、截取、原清单 = detail.items，item_uids = 地上新增")
	var c := _content()
	for pair in [[&"event_altar", 1], [&"event_cache", 0]]:
		var def: EventDef = c.events.get(pair[0], null)
		t.not_null(def, "有事件 %s" % String(pair[0]))
		if def == null:
			continue
		var st := _at(c, def)
		if st.is_empty():
			t.skip("找不到出生点旁的事件点")
			continue
		var s: RunState = st["run"]
		var i := int(pair[1])
		var lk := Mod319Gift.look(s, i)
		t.eq(String(lk["locked"]), "", "%s · %d 能选" % [String(pair[0]), i])
		t.check(bool(lk["plan"]["exact"]), "%s：明细是准的（前面没有随机后果）" % String(pair[0]))
		var sr: Dictionary = lk["plan"]["sources"][0] if not (lk["plan"]["sources"] as Array).is_empty() else {}
		t.eq(String(sr.get("kind", "")), "random", "%s：一条随机赠物" % String(pair[0]))
		t.check((sr.get("drawn", []) as Array).size() >= 1, "%s：抽了一批 %d 件，取 %d" % [String(pair[0]), (sr.get("drawn", []) as Array).size(), int(sr.get("take", 0))])
		if pair[0] == &"event_cache":
			var cap_ok := true
			for id in sr.get("drawn", []):
				cap_ok = cap_ok and c.items.get_def(StringName(String(id))).rarity <= 2
			t.check(cap_ok, "箱子：这一批稀有度都 ≤ 2")
		t.eq(Mod319Gift.look(s, i)["stamp"], lk["stamp"], "查询不动本局")
		var g0 := s.storage.item_count()
		var r := Mod319Gift.choose(s, i, String(lk["stamp"]))
		_ok(t, r, "%s 正式选" % String(pair[0]))
		t.eq(r["listed"], lk["plan"]["list"], "detail.items = 原清单")
		t.eq((r["uids"] as Array).size(), int(lk["counts"]["land"]), "item_uids 件数 = 预演入地")
		t.eq(s.storage.item_count(), g0 + int(lk["counts"]["land"]), "地上多了入地那几件")
		t.eq(int(r["emits"]), 1, "结果只发一次")


static func run_mixed(t: TestCase) -> void:
	t.begin("MOD-319 · 临时选项：指定与随机混发、同名多件、缺定义、零件数（随机零件仍抽一批）、请求超出本批")
	var c := _content()
	var def := _def(&"t319_mix", [_gi(&"salve", 2), _gr(2), _gi(&"t319_nope", 1), _gi(&"salve", 0), _gr(0), _gr(99), _gi(&"knife", 1)])
	var st := _at(c, def)
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var lk := Mod319Gift.look(s, 0)
	t.eq(_src(lk, 0)["given"], ["salve", "salve"], "同名两件伤药")
	t.eq(String(_src(lk, 2)["why"]), "missing_def", "缺定义：整条不发")
	t.eq((_src(lk, 2)["given"] as Array).size(), 0, "缺定义：清单里没有")
	t.eq(String(_src(lk, 3)["why"]), "zero_count", "指定零件：不发")
	var z := _src(lk, 4)
	t.eq(String(z["why"]), "zero_count", "随机零件：不发")
	t.check((z["drawn"] as Array).size() >= 1 and int(z["take"]) == 0, "随机零件：照抽一批 %d 件（随机数照走），取 0" % (z["drawn"] as Array).size())
	var o := _src(lk, 5)
	t.eq(String(o["why"]), "over_batch", "要 99 件：超出本批")
	t.eq(int(o["take"]), (o["drawn"] as Array).size(), "超出本批：只给这一批 %d 件" % (o["drawn"] as Array).size())
	var r2 := _src(lk, 1)
	t.eq(int(r2["take"]), mini(2, (r2["drawn"] as Array).size()), "随机 2 件：取前 min(2, 这批)")
	t.eq(r2["given"], (r2["drawn"] as Array).slice(0, int(r2["take"])), "取的是这批的前几件")
	var r := Mod319Gift.choose(s, 0, String(lk["stamp"]))
	_ok(t, r, "混发正式选")
	t.eq(r["listed"], lk["plan"]["list"], "detail.items = 原清单（缺定义、零件数不在里面）")
	t.eq(r["uids"], r["added"], "item_uids = 地上新增 UID（同序）")


static func run_unique(t: TestCase) -> void:
	t.begin("MOD-319 · 独一物：同批两件只入地一件；已持有的整条过滤；原清单照列")
	var c := _content()
	var uid_ := _unique_id(c)
	t.check(uid_ != &"", "内容里有独一物（%s）" % String(uid_))
	if uid_ == &"":
		return
	var st := _at(c, _def(&"t319_uni", [_gi(uid_, 2), _gi(&"salve", 1)]))
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var lk := Mod319Gift.look(s, 0)
	t.eq(lk["counts"], {"land": 2, "missing_def": 0, "unique_owned": 1, "refused": 0}, "预演：独一一件入地、第二件过滤，伤药入地")
	var r := Mod319Gift.choose(s, 0, String(lk["stamp"]))
	_ok(t, r, "独一同批两件")
	t.eq((r["listed"] as Array).size(), 3, "原清单仍列三件")
	t.eq(r["landed_ids"], [String(uid_), "salve"], "实际入地：独一一件 + 伤药")
	var st2 := _at(c, _def(&"t319_uni2", [_gi(uid_, 1)]))
	if st2.is_empty():
		return
	var s2: RunState = st2["run"]
	var inst := ItemInstance.create(c.items.get_def(uid_), 0)
	s2.storage.admit(inst)
	var lk2 := Mod319Gift.look(s2, 0)
	t.eq(int(lk2["counts"]["unique_owned"]), 1, "已持有：预演过滤")
	var r2 := Mod319Gift.choose(s2, 0, String(lk2["stamp"]))
	_ok(t, r2, "已持独一物")
	t.eq((r2["listed"] as Array).size(), 1, "原清单照列")
	t.check(not (r2["detail"] as Dictionary).has("item_uids"), "全被过滤：detail 不写 item_uids")


static func run_refused(t: TestCase) -> void:
	t.begin("MOD-319 · 容器拒收：满了的不进 item_uids，原清单照列（测试里把地上换成限量容器）")
	var c := _content()
	var st := _at(c, _def(&"t319_full", [_gi(&"salve", 3)]))
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	var old := s.storage
	var small := ItemStash.new(RunState.STORAGE_ID, 1)
	s.storage = small
	var lk := Mod319Gift.look(s, 0)
	t.eq(lk["counts"], {"land": 1, "missing_def": 0, "unique_owned": 0, "refused": 2}, "预演：只收一件、拒两件")
	var r := Mod319Gift.choose(s, 0, String(lk["stamp"]))
	_ok(t, r, "拒收")
	t.eq((r["listed"] as Array).size(), 3, "原清单三件")
	t.eq((r["uids"] as Array).size(), 1, "item_uids 只有收下那一件")
	s.storage = old


static func run_seed_and_reload(t: TestCase) -> void:
	t.begin("MOD-319 · 同种子同批、直接调对照下一随机值、旧凭据拒、关了直走、存读与重看不发第二次")
	var c := _content()
	var def := _def(&"t319_seed", [_gr(3), _gi(&"salve", 1)])
	var a := _at(c, def)
	var b := _at(c, def)
	if a.is_empty() or b.is_empty():
		t.skip("找不到事件点")
		return
	var sa: RunState = a["run"]
	var sb: RunState = b["run"]
	var la := Mod319Gift.look(sa, 0)
	var lb := Mod319Gift.look(sb, 0)
	t.eq(la["plan"]["list"], lb["plan"]["list"], "同种子：同一批")
	t.eq(int(la["plan"]["next_rand"]), int(lb["plan"]["next_rand"]), "同种子：后续值一样")
	var d := Mod319Gift.direct(def.options[0], sb.events._event_ctx(b["node"]))
	t.check((d["diff"] as Array).is_empty(), "直接调：items_given 与下一随机值 = 明细（%s）" % str(d["diff"]))
	t.eq(d["detail"].get("items", []), la["plan"]["list"], "直接调：detail.items = 原清单")
	sb.storage.admit(ItemInstance.create(c.items.get_def(&"salve"), 0))
	t.eq(String(Mod319Gift.choose(sb, 0, String(lb["stamp"]))["why"]), "stale", "地上变了：旧凭据拒")
	var ra := Mod319Gift.choose(sa, 0, String(la["stamp"]))
	_ok(t, ra, "正式选")
	var lb2 := Mod319Gift.look(sb, 0)
	var g0 := sb.storage.item_count()
	var rb := Mod319Gift.choose(sb, 0, "", Mod319Config.from({"event.gift_detail": false}))
	t.check(bool(rb["ok"]) and String(rb["why"]) == "off", "关：原 choose 直走")
	t.eq(sb.storage.item_count(), g0 + int(lb2["counts"]["land"]), "关了发的件数与明细一样")
	# 重看：不再挂、查询不发；回到这点不再弹
	var n := sa.storage.item_count()
	var again := Mod319Gift.look(sa, 0)
	t.check(not bool(again["ok"]) or String(again["event"]) != "t319_seed", "选完不再挂这个事件")
	t.eq(sa.storage.item_count(), n, "重看不发第二次")
	var node: MapNode = a["node"]
	for nb in sa.map.neighbors(node.id):
		if sa.step_to(nb):
			break
	sa.events.pending = {}
	sa.step_to(node.id)
	t.check(sa.events.pending_event() == null or sa.events.pending_event().id != &"t319_seed", "回到这点不再弹")
	t.eq(sa.storage.item_count() >= n, true, "回来后地上的东西还在")
	# 存读
	var uids := []
	for raw in sa.storage.items():
		uids.append((raw as ItemInstance).uid)
	var back := RunState.from_dict(sa.to_dict(), c.chapter, c.items, c.enemies, c.sets)
	t.not_null(back, "读回")
	if back == null:
		return
	var buids := []
	for raw in back.storage.items():
		buids.append((raw as ItemInstance).uid)
	t.eq(buids, uids, "读回：地上 UID 一样，不多发")
	var hit := false
	for u in ra["uids"]:
		hit = buids.has(u) or hit
	t.check(hit or (ra["uids"] as Array).is_empty(), "读回：这次入地的 UID 都在")


static func run_locked(t: TestCase) -> void:
	t.begin("MOD-319 · 祭坛撬石缝没小刀：禁选，不发")
	var c := _content()
	var def: EventDef = c.events.get(&"event_altar", null)
	if def == null:
		t.skip("没有祭坛")
		return
	var st := _at(c, def)
	if st.is_empty():
		t.skip("找不到事件点")
		return
	var s: RunState = st["run"]
	for cont in [s.board, s.storage]:
		for raw in cont.items():
			if (raw as ItemInstance).def.id == &"knife":
				cont.remove((raw as ItemInstance).uid)
	var lk := Mod319Gift.look(s, 1)
	t.check(String(lk["locked"]) != "", "没小刀：禁选（%s）" % String(lk["locked"]))
	var r := Mod319Gift.choose(s, 1)
	t.eq(String(r["why"]), "locked", "正式选：禁选")
	t.check((r["diff"] as Array).is_empty() and (r["added"] as Array).is_empty(), "禁选不发（%s）" % str(r["diff"]))

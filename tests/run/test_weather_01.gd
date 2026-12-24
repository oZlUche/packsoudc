extends RefCounted
## WEATHER-01 四种天候：好处和坏处都照出发页写的来；读档、空跑、换角色换不掉；同一张图不连着两趟同一种；
## 起雾时首领和撤离点看得见；赶集来回倒不赚钱；晴天和以前一样；旧存档头一趟是晴天。

const S := preload("res://tests/run/flow_support.gd")
const PREFIX := "weather01"
const RUINS := &"free_mode"


static func run(t: TestCase) -> void:
	var c := TestSupport.load_content("free_mode", ["events", "loadouts", "characters", "meta_rules"])
	_roll(t, c)
	_after(t, c)
	_carry_over(t, c)
	_fog(t, c)
	_rain(t, c)
	_herds(t, c)
	_clear(t, c)
	_nodes(t)
	_words(t)
	S.cleanup(PREFIX)


static func _start(c: TestSupport.Content, kind: StringName, seed_: int = 7, chapter: ChapterDef = null) -> RunState:
	return RunState.start(chapter if chapter != null else c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather", &"shortsword"] as Array[StringName],
		{}, [] as Array[StringName], c.characters[0], [], null, {}, &"", {Weather.INPUT: String(kind)} if kind != &"" else {})


static func _roll(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 掷天候：一半晴天；不接着上一趟那种；没有野兽的图没有兽群")
	var seen := {}
	for i in 400:
		var k := Weather.roll(RUINS, i, "r", Weather.RAIN, true)
		seen[k] = int(seen.get(k, 0)) + 1
	t.check(not seen.has(Weather.RAIN), "上一趟下雨，这一趟不下")
	t.check(absi(int(seen.get(&"", 0)) - 200) < 45, "一半晴天（%s）" % seen)
	for k in [Weather.FOG, Weather.FAIR, Weather.HERDS]:
		t.check(absi(int(seen.get(k, 0)) - 50) < 30, "%s 等概率" % k)
	var none := {}
	for i in 100:
		none[Weather.roll(&"clockwork_hourglass", i, "r", &"", false)] = true
	t.check(not none.has(Weather.HERDS) and none.has(Weather.FOG), "没野兽就换下一种")
	t.eq([Weather.has_herds(c.enemies.pool(&"standard_ruins"), c.enemies), Weather.has_herds(c.enemies.pool(&"clockwork"), c.enemies)], [true, false], "废墟有野兽，沙漏没有")


static func _after(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 一趟结束只换去过的那张图；空跑不换；教学和固定地图不看")
	var hour := TestSupport.load_content("clockwork_hourglass").chapter
	var open: Array[ChapterDef] = [c.chapter, hour]
	var meta := MetaState.new()
	t.eq(Weather.of(meta, c.chapter), &"", "旧存档头一趟是晴天")
	meta.weather = {"free_mode": "fog", "clockwork_hourglass": "rain"}
	var r := _start(c, Weather.FOG)
	Weather.after_run(meta, r, 1, open, c.enemies)
	t.eq(meta.weather, {"free_mode": "fog", "clockwork_hourglass": "rain"}, "没走出起点，换不掉")
	Weather.after_run(meta, r, 2, open, c.enemies)
	t.check(meta.weather["free_mode"] != "fog", "去过的换了一种（%s）" % meta.weather["free_mode"])
	t.eq(meta.weather["clockwork_hourglass"], "rain", "没去的不变")
	var once := meta.weather.duplicate()
	meta.weather = {"free_mode": "fog", "clockwork_hourglass": "rain"}
	Weather.after_run(meta, r, 2, open, c.enemies)
	t.eq(meta.weather, once, "重新结算出来的一样")
	t.eq(MetaState.from_dict(meta.to_dict(), c.items).weather, once, "存读一样")
	t.check(not Weather.applies(TestSupport.on_map(c.chapter, "one_search")), "固定地图不看")
	t.check(not Weather.applies(TestSupport.load_content("prologue").chapter), "教学不看")
	r.dispose()


static func _carry_over(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 出发页写的就是进图后的；换角色、读档换不掉；出征回来才换")
	for who in [c.characters[0], c.characters[1]]:
		var f := S.flow(c, PREFIX)
		f.playtest_all_characters = true
		f.meta.weather = {"free_mode": "fog"}
		t.eq(Weather.of(f.meta, c.chapter), Weather.FOG, "出发页读到起雾")
		var rs := f.begin(c.chapter, c.loadouts[0], 5, [] as Array[int], who)
		t.eq(rs.weather, Weather.FOG, "%s 进去也是起雾" % who.id)
		f.pick_spawn(rs.map.entry_ids[0])
		var seen := rs.fog_seen.size()
		t.check(seen > 1, "看清了脚边的")
		var back := RunState.from_dict(JSON.parse_string(JSON.stringify(rs.to_dict())), c.chapter, c.items, c.enemies, c.sets)
		t.eq([back.weather, back.fog_seen.size()], [Weather.FOG, seen], "读档后还是起雾，看清过的还在")
		back.dispose()
		rs.dispose()


static func _fog(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 起雾：只看得清相邻的点；首领、撤离点、走过的照常；每个搜索点多搜一次")
	var r := _start(c, Weather.FOG)
	r.pick_spawn(r.map.entry_ids[0])
	var here := r.travel.current_id
	var dist := MapNavigator.distance_map(r.map, here)
	var near_ok := true
	var far_hidden := 0
	for id in r.map.node_ids():
		var n := r.map.get_node(id)
		var hid := Weather.hidden(r, id)
		if n.type in [&"core", &"extract", &"random"] or int(dist.get(id, 99)) <= 1:
			near_ok = near_ok and not hid
		elif int(dist[id]) > 3 and n.type in [&"battle", &"search", &"shop", &"rest", &"event"]:
			far_hidden += int(hid)
			near_ok = near_ok and hid and not r.intel_visible(id)
	t.check(near_ok, "近处和首领、撤离点看得见，远处看不清")
	t.check(far_hidden > 5, "远处 %d 个点看不清" % far_hidden)
	var some := -1
	for id in Weather.hidden_ids(r):
		some = id
	t.eq(NodeTooltip.text_for(r, r.chapter, r.map.get_node(some)), TextTemplate.render(UiText.t("weather.hidden"), {}), "浮窗只说看不清")
	var next := r.travel.available_moves()[0]
	var before := r.fog_seen.size()
	r.step_to(next)
	t.check(r.fog_seen.size() > before and r.fog_seen.has(here), "走一步看清新的，看过的记着")
	t.eq(r.buff_context().extra_searches, Weather.FOG_SEARCHES, "多搜一次")
	r.dispose()


static func _rain(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 下雨：搜到草木和食材多得一件，别的不多；负重少 15%")
	var dry := _start(c, &"")
	var wet := _start(c, Weather.RAIN)
	t.eq(wet.carry_capacity(), roundi(dry.character.weight_capacity * 0.85), "负重少 15%")
	var more := 0
	for id in dry.map.node_ids():
		if dry.map.get_node(id).type != &"search":
			continue
		var a := dry.events._search_session(dry.map.get_node(id))
		var b := wet.events._search_session(wet.map.get_node(id))
		var got: Array = a.search().get("found", [])
		var got2: Array = b.search().get("found", [])
		var hit := got.filter(func(i: StringName) -> bool: return Weather.RAIN_TAGS.any(func(tag: StringName) -> bool: return c.items.get_def(i).tags.has(tag)))
		var want := got.duplicate()
		if not hit.is_empty():
			want.append(hit[0])
			more += 1
		if want != got2:
			t.eq(got2, want, "%d 号点" % id)
	t.check(more > 0, "%d 个点多得了一件" % more)
	dry.dispose()
	wet.dispose()


static func _herds(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 兽群过境：一半普通战斗换成野兽，强度不变，精英和首领不动；打赢野兽多一份兽材")
	var a := _start(c, &"")
	var b := _start(c, Weather.HERDS)
	var total := 0
	var beasts := [0, 0]
	var rest_same := true
	for id in a.map.node_ids():
		var x := a.map.get_node(id)
		var y := b.map.get_node(id)
		if x.type != &"battle":
			rest_same = rest_same and str(x.content) == str(y.content)
			continue
		total += 1
		for i in 2:
			beasts[i] += int(c.enemies.enemy(StringName(String([x, y][i].content["enemy"]))).species == &"beast")
		rest_same = rest_same and x.content["strength"] == y.content["strength"]
	t.eq(beasts[1], mini(total, beasts[0] + ceili(total * 0.5)), "%d 个普通战斗里野兽 %d → %d" % [total, beasts[0], beasts[1]])
	t.check(rest_same, "别的点和强度都没动")
	var odd: Array = []
	for id in b.map.node_ids():
		var n := b.map.get_node(id)
		if n.type != &"battle":
			continue
		var with := b.events.won_rolled(n, &"battle", n.content)["treasure"] as Array
		var without := a.events.won_rolled(n, &"battle", n.content)["treasure"] as Array
		var beast := c.enemies.enemy(StringName(String(n.content["enemy"]))).species == &"beast"
		if with.size() - without.size() != int(beast) or (beast and not c.items.get_def(with[-1]).tags.has(&"beast_part")):
			odd.append("%d 号点 %s：%s / %s" % [id, n.content["enemy"], with, without])
	t.eq(odd, [], "野兽多一份兽材，人不多")
	a.dispose()
	b.dispose()


static func _clear(t: TestCase, c: TestSupport.Content) -> void:
	t.begin("WEATHER-01 · 晴天：存档里不写天候，什么都不加")
	var r := _start(c, &"")
	var ctx := r.buff_context()
	t.eq([ctx.extra_searches, ctx.fair_stock, ctx.fair_buy, ctx.fair_sell, ctx.search_echo.size(), ctx.herd_spoils], [0, 0, 1.0, 1.0, 0, false], "没有改动")
	t.check(not r.to_dict().has("weather") and Weather.hidden_ids(r).is_empty(), "不写键，没有雾")
	r.dispose()


## 单个环节：用试用台直接站到店里
static func _nodes(t: TestCase) -> void:
	t.begin("WEATHER-01 · 赶集：多三件货、买贵两成、卖贵一成半；来回倒不赚；货在晴天也有的照旧")
	var f := NodeTrial.new_flow("user://test_weather01_trial")
	t.eq(NodeTrial.enter(f, {"kind": "shop", "coins": 500}), "", "晴天进店")
	var plain := f.run.events.current_shop
	var had := plain.board.items().size()
	var price := {}
	var sell := {}
	for i in plain.board.items():
		price[i.def.id] = plain.goods_price(i)
		sell[i.def.id] = plain.sell_price_of(i.def, i)
	t.eq(NodeTrial.enter(f, {"kind": "shop", "coins": 500, "weather": "fair"}), "", "赶集进店")
	var fair := f.run.events.current_shop
	t.eq(fair.board.items().size(), had + 3, "多三件货")
	var ok := true
	var safe := true
	for i in fair.board.items():
		var buy := fair.goods_price(i)
		var back := fair.sell_price_of(i.def, i)
		safe = safe and back < buy * 0.84 * 0.9     # 行商议价和讨价科技都拿满
		if price.has(i.def.id) and not i.def.is_bullion() and not i.def.is_valuable():
			ok = ok and absf(buy - price[i.def.id] * 1.2) <= 1.0 and absf(back - sell[i.def.id] * 1.15) <= 1.0
	t.check(ok, "买价 ×1.2，收价 ×1.15")
	t.check(safe, "同一件在两家店来回倒不赚")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func _words(t: TestCase) -> void:
	t.begin("WEATHER-01 · 出发页的字：名字、一好、一坏，中英文都有")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for k in Weather.ALL:
			var lines := Weather.tip(k).split("\n")
			t.check(lines.size() == 3 and not Weather.tip(k).contains("%d") and not Weather.tip(k).contains("weather."), "%s %s：%s" % [lang, k, lines])
	UiText.lang = was

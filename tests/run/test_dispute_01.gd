## DISPUTE-01：两边都有道理（docs/plans/2026-12-24-two-sides.md）。
## 四则的每个选项用试用台各走一遍；一辈子一次；两方都到了才进池；选完的八种变化各进一次固定的图核对；图鉴一句；没选过时逐种子不变
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const ALL := [Sides.MEDICINE, Sides.PUMP, Sides.GROVE, Sides.STONE]


static func _flow(lang: String = "") -> GameFlow:
	var f := NodeTrial.new_flow("user://test_dispute_01" + lang)
	Support.pass_tutorials(f)
	return f


static func _chapter(event: StringName) -> String:
	return String(Sides.ABOUT[event]["chapter"])


static func _both(event: StringName) -> Array:
	return Sides.ABOUT[event]["sides"]


## 站到这张图的一个 [param kind] 点上，以前帮过 [param picks]
static func _enter(t: TestCase, f: GameFlow, chapter: String, kind: String, picks: Dictionary, more: Dictionary = {}) -> bool:
	f.meta.sides = picks.duplicate()
	var spec := {"kind": kind, "chapter": chapter, "items": "shortsword", "vitality": 2}
	spec.merge(more, true)
	var why := NodeTrial.enter(f, spec)
	t.eq(why, "", "%s 的 %s 站得上去" % [chapter, kind])
	return why == ""


static func _arrive(f: GameFlow, event: StringName, rep: int) -> void:
	f.meta.commissions.arrived.clear()
	for id: StringName in _both(event):
		f.meta.commissions.arrived[id] = 1
		f.meta.commissions.rep[id] = rep


## 直接生成一张正式的图，站上第一个出生点
static func _start(f: GameFlow, chapter: String, seed_: int, picks: Dictionary, more: Dictionary = {}) -> RunState:
	var inputs := {Sides.INPUT: picks}
	inputs.merge(more)
	return RunState.start(f.chapter_of(StringName(chapter)), seed_, f.items, f.enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], null, {}, &"", inputs)


static func _count(boxes: Array, id: StringName) -> int:
	var n := 0
	for box: ItemContainer in boxes:
		for inst: ItemInstance in box.items():
			if inst.def.id == id:
				n += inst.stack_count()
	return n


#region 事件
static func run_walks(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 四则的每个选项各走一遍：声望、记下的一边和按钮上写的一样；走开两边都不变")
	var f := _flow()
	for event: StringName in ALL:
		var both := _both(event)
		for i in 3:
			_arrive(f, event, 7)
			if not _enter(t, f, _chapter(event), "event", {}, {"id": String(event)}):
				continue
			var tag := "%s[%d]" % [event, i + 1]
			var book := f.meta.commissions
			t.eq(f.meta.sides, {String(event): ""}, "%s 一摆到面前就算遇到过" % tag)
			var opts := NodeTrial.options_of(f)
			t.eq([opts.size(), String(opts[i]["locked"])], [3, ""], "%s 三个选项，都能选" % tag)
			var label := String(opts[i]["label"])
			t.check(not label.contains("{"), "%s 没有剩下的占位符：%s" % [tag, label])
			t.check(f.choose_event(i), "%s 选得下去" % tag)
			var got := [book.rep_of(both[0]), book.rep_of(both[1])]
			if i == 2:
				t.eq([got, f.meta.sides], [[7, 7], {String(event): ""}], "%s 走开：两边都不变" % tag)
				continue
			t.check(label.contains("+4") and label.contains("−2"), "%s 按钮写着加减：%s" % [tag, label])
			t.eq([got[i], got[1 - i]], [11, 5], "%s 帮的 +4，另一方 −2" % tag)
			t.eq(f.meta.sides, {String(event): String(both[i])}, "%s 记下帮的是谁" % tag)
			var told := String((f.last_payload.get("detail", {}) as Dictionary).get("log", [""])[0])
			t.check(told.begins_with("从今往后") and told == UiText.t("side_after.%s.%s" % [event, both[i]]), "%s 结果页写着以后变了什么：%s" % [tag, told])
			t.eq(f.run.sides, {}, "%s 这一局不变，下一局起作用" % tag)
			t.eq(Sides.take(f.meta, both[1 - i], both[i], 4, 2, f.items), {}, "%s 选过就不能再选" % tag)
	NodeTrial.leave(f)


static func run_floor(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 声望减不到已经开放的节点以下；另一方照加")
	var f := _flow()
	for event: StringName in ALL:
		var both := _both(event)
		for k in 2:
			_arrive(f, event, 0)
			f.meta.sides = {}
			var lost: StringName = both[1 - k]
			var at := int(Commissions.nodes_of(Commissions.faction(lost))[0]["rep"])
			f.meta.commissions.rep[lost] = at + 1
			t.eq(Sides.take(f.meta, both[k], lost, 4, 2, f.items), {String(both[k]): 4, String(lost): -1}, "%s 帮 %s：%s 只减到 %d" % [event, both[k], lost, at])
			f.meta.sides = {}
			t.eq(Sides.take(f.meta, both[k], lost, 4, 2, f.items), {String(both[k]): 4}, "刚好在节点上：不减")
	NodeTrial.leave(f)


static func run_once(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 一辈子只遇到一次：没选就死、走开、选过，以后都不进池；读档不重来")
	var f := _flow()
	var event := Sides.MEDICINE
	_arrive(f, event, 7)
	if _enter(t, f, "free_mode", "event", {}, {"id": String(event)}):
		t.eq(MetaSave.read(f.items, f.meta_path).sides, {String(event): ""}, "遇到那一刻就写进局外的档")
		t.check(f.choose_event(0), "选")
		t.eq(MetaSave.read(f.items, f.meta_path).sides, {String(event): "legion"}, "选完也写了")
		var back := RunSave.read(f.items, f.enemies, null, f.save_path)
		t.check(back != null and back.events.pending.is_empty() and back.map.get_node(back.travel.current_id).is_visited(), "选完就存：读回来这一处已经过去")
		if back != null:
			back.dispose()
	var m := MetaState.from_dict(f.meta.to_dict(), f.items)
	t.eq(m.sides, {String(event): "legion"}, "局外存档读得回来")
	t.eq(Sides.read({"event_side_pump": "nobody", "event_x": "legion"}), {"event_side_pump": ""}, "不认识的一方当没选，不认识的事件不收")
	t.check(not MetaState.new().to_dict().has("sides"), "没遇到过不写键")
	t.check(not Sides.meet(m, event), "再摆出来也不是新遇到")
	NodeTrial.leave(f)


static func _events(s: RunState) -> Array:
	return s.map.node_ids().map(func(id: int) -> String: return String(s.map.get_node(id).content.get("event", "")))


static func run_pool(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 两方都到了营地才进池；遇到过就不再进；没到、没选过时整张图逐种子不变")
	var f := _flow()
	for event: StringName in ALL:
		var ch := _chapter(event)
		var both := _both(event).map(func(id: StringName) -> String: return String(id))
		var chapter := f.chapter_of(StringName(ch))
		t.eq((chapter.chapter_events["event"] as Dictionary).has(String(event)), true, "%s 在 %s" % [event, ch])
		t.eq(f.chapters.filter(func(c: ChapterDef) -> bool: return (c.chapter_events.get("event", {}) as Dictionary).has(String(event))).size(), 1, "只在这一张图")
		var old: Dictionary = chapter.chapter_events
		var plain := old.duplicate(true)
		(plain["event"] as Dictionary).erase(String(event))
		var seen := 0
		for seed_ in range(1, 41):
			if seed_ > 6 and seen > 0:
				break
			var here := _start(f, ch, seed_, {}, {RunState.GUEST_INPUT: both})
			var n := _events(here).count(String(event))
			t.check(n <= 1, "一图最多一处")
			seen += n
			here.dispose()
			if seed_ > 3:
				continue
			var maps: Array = []
			for row: Array in [[{}, []], [{}, [both[0]]], [{}, [both[1]]], [{String(event): ""}, both]]:
				var s := _start(f, ch, seed_, row[0], {RunState.GUEST_INPUT: row[1]})
				maps.append(JSON.stringify(s.map.to_dict()))
				s.dispose()
			chapter.chapter_events = plain
			for who: Array in [[], [both[0]], [both[1]], both]:
				var s := _start(f, ch, seed_, {}, {RunState.GUEST_INPUT: who})
				t.check(JSON.stringify(s.map.to_dict()) == maps.pop_front(), "%s 种子 %d、到了 %s：和没有这一则时一样" % [ch, seed_, who])
				s.dispose()
			chapter.chapter_events = old
		t.check(seen > 0, "%s 两方都到了就会出（%d 处）" % [event, seen])
	NodeTrial.leave(f)
#endregion


#region 八种变化
static func run_ruins_shop(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 让车过去：废墟的商店总有一件药品八折；换货、读档、别的图、随行商人")
	var f := _flow()
	var picks := {"event_side_medicine": "legion"}
	for seed_ in range(1, 9):
		if not _enter(t, f, "free_mode", "shop", picks, {"seed": seed_, "coins": 500}):
			continue
		var shop := f.run.events.current_shop
		var deal := shop.board.get_item(shop.deal_uid)
		t.check(deal != null and deal.def.tags.has(&"remedy"), "种子 %d：有一件药品" % seed_)
		if deal == null:
			continue
		var full := ShopSession.price_of_value(deal.def, ItemValue.unit_of(deal), shop.rules, shop.price_mult)
		t.eq(shop.tag_price(deal), maxi(1, roundi(full * 0.8)) * deal.stack_count(), "%s 八折（原价 %d）" % [deal.def.display_name, full])
		for inst: ItemInstance in shop.board.items():
			if inst != deal:
				t.eq(shop.tag_price(inst), ShopSession.price_of_value(inst.def, ItemValue.unit_of(inst), shop.rules, shop.price_mult) * inst.stack_count(), "别的照原价")
		var again := ShopSession.new(MapNode.from_dict(shop.node.to_dict()), shop.rules, shop.items, Wallet.new(0), shop.depth, shop.price_mult, null, false, Callable(), 0, false, true)
		t.eq([again.deal_uid, again.tag_price(again.board.get_item(again.deal_uid))], [shop.deal_uid, shop.tag_price(deal)], "读回来还是那一件、那个价")
		shop.first_mult = 0.7
		t.check(shop.first_price(deal) >= roundi(full * 0.7), "和【大单】不叠")
		shop.first_mult = 1.0
		shop.refreshes = 1
		t.check(shop.refresh(), "换货")
		t.check(shop.board.get_item(shop.deal_uid) != null and shop.board.get_item(shop.deal_uid).def.tags.has(&"remedy"), "换完还有一件药品打折")
	if _enter(t, f, "free_mode", "shop", {}):
		t.eq(f.run.events.current_shop.deal_uid, -1, "没选过：没有")
	if _enter(t, f, "frozen_ford", "shop", picks):
		t.eq(f.run.events.current_shop.deal_uid, -1, "别的图：没有")
	NodeTrial.leave(f)


static func run_ruins_rest(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 把药留下：废墟的休息点头一次休息多得纱布 ×1，掉在地上")
	var f := _flow()
	for row: Array in [["free_mode", {"event_side_medicine": "greylamp"}, 1], ["free_mode", {"event_side_medicine": "legion"}, 0], ["free_mode", {}, 0], ["sunken_mine", {"event_side_medicine": "greylamp"}, 0]]:
		if not _enter(t, f, row[0], "rest", row[1]):
			continue
		var s := f.run
		var node := s.map.get_node(NodeTrial.TARGET)
		s.events._proceed(node, &"rest")
		t.eq(_count([s.storage], &"bandage"), row[2], "%s %s：纱布" % [row[0], row[1]])
		s.events.rested.emit(node, 0)
		t.eq(_count([s.storage], &"bandage"), row[2], "同一处再休息不再给")
	NodeTrial.leave(f)


## 最深一层的 [资源点数, 搜索点数]，别的层的类型
static func _layers(s: RunState) -> Array:
	var row := Sides.deepest(s.map)
	var n := 0
	var rest := []
	for id in s.map.node_ids():
		var node := s.map.get_node(id)
		if int(node.layout["row"]) != row:
			rest.append([id, node.type, node.content])
		elif ResourceNodes.is_resource(node):
			n += 1
	return [n, JSON.stringify(rest)]


static func run_mine_map(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 矿井最深一层：接着抽多一处资源点，停了听听少一处；别的层不动")
	var f := _flow()
	var cut := 0
	for seed_ in range(1, 9):
		var base := _start(f, "sunken_mine", seed_, {})
		var more := _start(f, "sunken_mine", seed_, {"event_side_pump": "legion"})
		var less := _start(f, "sunken_mine", seed_, {"event_side_pump": "society"})
		var a := _layers(base)
		t.eq(_layers(more)[0], a[0] + 1, "种子 %d：多一处（原来 %d）" % [seed_, a[0]])
		t.eq(_layers(less)[0], maxi(0, a[0] - 1), "种子 %d：少一处" % seed_)
		cut += 1 if a[0] > 0 else 0
		var types := func(s: RunState) -> Array: return s.map.node_ids().map(func(id: int) -> Array: return [s.map.get_node(id).type, s.map.get_node(id).layout["row"]]).filter(func(p: Array) -> bool: return p[1] != Sides.deepest(s.map))
		t.eq(types.call(more), types.call(base), "别的层类型不变")
		for id in more.map.node_ids():
			var node := more.map.get_node(id)
			if ResourceNodes.is_resource(node):
				t.check(not ResourceNodes.kinds_of(node).is_empty() and not node.content.has("enemy"), "能搜，没有留下敌人")
		var back := RunState.from_dict(more.to_dict(), more.chapter, f.items, f.enemies, null)
		t.eq([_layers(back)[0], back.sides], [a[0] + 1, more.sides], "读档还是这么多")
		for s: RunState in [base, more, less, back]:
			s.dispose()
	t.check(cut > 0, "有减到的（%d 张）" % cut)
	NodeTrial.leave(f)


static func run_mine_search(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 停了听听：最深一层搜到的每一件高一档，浅的几层照旧")
	var f := _flow()
	var up := 0
	for seed_ in range(1, 6):
		var base := _start(f, "sunken_mine", seed_, {})
		var rich := _start(f, "sunken_mine", seed_, {"event_side_pump": "society"})
		var deep := Sides.deepest(rich.map)
		for id in rich.map.node_ids():
			var node := rich.map.get_node(id)
			if node.type != &"search" or ResourceNodes.is_resource(base.map.get_node(id)) != ResourceNodes.is_resource(node):
				continue
			var was := base.events._search_session(base.map.get_node(id))._draw_ids(0)["got"] as Array
			var now := rich.events._search_session(node)._draw_ids(0)["got"] as Array
			if int(node.layout["row"]) != deep:
				t.eq(now, was, "种子 %d 第 %d 点：浅层一样" % [seed_, id])
				continue
			t.eq(now.size(), was.size(), "件数一样")
			for i in mini(now.size(), was.size()):
				var a := f.items.get_def(was[i])
				var b := f.items.get_def(now[i])
				t.check(b.rarity == a.rarity + 1 or (b == a and a.rarity >= 3), "%s（%d）→ %s（%d）" % [a.id, a.rarity, b.id, b.rarity])
				up += b.rarity - a.rarity
		base.dispose()
		rich.dispose()
	t.check(up > 0, "真的有高一档的（%d 件）" % up)
	NodeTrial.leave(f)


static func run_wood_herbs(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 地该种：药圃的每个搜索点头一次搜到东西多一件干草药束，别的空地没有")
	var f := _flow()
	var gardens := 0
	for seed_ in range(1, 7):
		var s := _start(f, "tangled_wood", seed_, {"event_side_grove": "growers"})
		var base := _start(f, "tangled_wood", seed_, {})
		for id in s.map.node_ids():
			if s.map.get_node(id).type != &"search":
				continue
			var a := s.events._search_session(s.map.get_node(id))
			var b := base.events._search_session(base.map.get_node(id))
			a.encounter_builder = Callable()
			b.encounter_builder = Callable()
			var garden := Sides.in_garden(s.map, s.map.get_node(id))
			var want: Array = (b.search()["found"] as Array) + ([&"dried_herbs"] if garden else [])
			t.eq(a.search()["found"], want, "种子 %d 第 %d 点（%s）" % [seed_, id, "药圃" if garden else "别处"])
			if garden:
				gardens += 1
				var again := s.events._search_session(s.map.get_node(id))
				t.eq(again.gift, &"", "同一处只多给一回，重开也不再给")
		s.dispose()
		base.dispose()
	t.check(gardens > 0, "走到过药圃（%d 处）" % gardens)
	NodeTrial.leave(f)


static func run_wood_beasts(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 给它们留着：林海的野兽多掉一份兽材，每局头两场；别的敌人、别的图没有")
	var f := _flow()
	var beast := ""
	var other := ""
	for e: EnemyPoolEntry in f.enemies.pool(&"tangled_wood").entries:
		if f.enemies.enemy(e.enemy).species == &"beast":
			beast = String(e.enemy) if beast == "" else beast
		elif other == "":
			other = String(e.enemy)
	var picks := {"event_side_grove": "hunters"}
	for row: Array in [["tangled_wood", beast, picks, 1], ["tangled_wood", other, picks, 0], ["tangled_wood", beast, {}, 0], ["free_mode", beast, picks, 0]]:
		if not _enter(t, f, row[0], "battle", row[2], {"id": row[1]}):
			continue
		var s := f.run
		var node := s.map.get_node(NodeTrial.TARGET)
		var part := Weather.herd_drop(node.content, f.enemies, f.items)
		var treasure := func() -> int: return (s.events.won_rolled(node, &"battle", node.content)["treasure"] as Array).count(part)
		var now: int = treasure.call()
		s.tally[Sides.BEAST_TALLY] = 2
		var plain: int = treasure.call()
		s.tally.erase(Sides.BEAST_TALLY)
		t.eq(now - plain, row[3], "%s 的 %s：多 %d 份" % [row[0], row[1], row[3]])
		if int(row[3]) == 1:
			var left: Array = []
			for i in 3:
				left.append(treasure.call() - plain)
				s.events._settle_won(node, &"battle", node.content)
			t.eq([left, s.tally[Sides.BEAST_TALLY]], [[1, 1, 0], 2], "头两场有，第三场没有")
			var back := RunState.from_dict(s.to_dict(), s.chapter, f.items, f.enemies, null)
			t.eq(int(back.tally.get(Sides.BEAST_TALLY, 0)), 2, "读档还记得打过几场")
			back.dispose()
	NodeTrial.leave(f)


static func run_ford_look(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 挖出来：渡口开局看清对岸两个点，读档还在")
	var f := _flow()
	var total := 0
	for seed_ in range(1, 9):
		var s := _start(f, "frozen_ford", seed_, {"event_side_stone": "cartographers"}, {Weather.INPUT: "fog"} if seed_ > 6 else {})
		var base := _start(f, "frozen_ford", seed_, {}, {Weather.INPUT: "fog"} if seed_ > 6 else {})
		var entry: int = s.map.entry_ids[seed_ % 2]
		s.pick_spawn(entry)
		base.pick_spawn(entry)
		var river := int(s.map.layout_meta["walls"][0])
		var side := signi(int(s.map.get_node(entry).layout["col"]) - river)
		var seen: Array[int] = []
		var could := 0
		for id in s.map.node_ids():
			var was := base.map.get_node(id)
			var far := signi(int(was.layout["col"]) - river) == -side
			if far and (NodeEvents.is_unread(was) or Weather.hidden(base, id)):
				could += 1
			if NodeEvents.is_unread(was) != NodeEvents.is_unread(s.map.get_node(id)) or Weather.hidden(base, id) != Weather.hidden(s, id):
				seen.append(id)
				t.check(far, "种子 %d 第 %d 点在对岸" % [seed_, id])
		t.eq(seen.size(), mini(2, could), "种子 %d：看清 %d 个（看不清的有 %d 个）" % [seed_, seen.size(), could])
		total += seen.size()
		s.dispose()
		base.dispose()
	t.check(total >= 12, "八张图一共看清 %d 个" % total)
	NodeTrial.leave(f)


static func run_ford_shop(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 别动它：渡口的商店多摆 1 件货；别的图不多")
	var f := _flow()
	var sizes := {}
	for row: Array in [["frozen_ford", {}], ["frozen_ford", {"event_side_stone": "envoy"}], ["free_mode", {}], ["free_mode", {"event_side_stone": "envoy"}]]:
		var n := 0
		for seed_ in range(1, 6):
			if _enter(t, f, row[0], "shop", row[1], {"seed": seed_}):
				n += f.run.events.current_shop.board.item_count()
				t.eq(f.run.events.current_shop.more_stock, 1 if row[0] == "frozen_ford" and not (row[1] as Dictionary).is_empty() else 0, "多摆几件")
		sizes[[row[0], (row[1] as Dictionary).size()]] = n
	t.check(sizes[["frozen_ford", 1]] > sizes[["frozen_ford", 0]], "货真的多了：%s" % sizes)
	t.eq(sizes[["free_mode", 1]], sizes[["free_mode", 0]], "废墟不多")
	NodeTrial.leave(f)
#endregion


static func run_codex(t: TestCase) -> void:
	t.begin("DISPUTE-01 · 图鉴里选过的一则一句，走开的不写；中英文都有，也搜得到")
	var f := _flow()
	f.help_pages = GameFlow.load_help_pages()
	var keep := UiText.lang     # 别的套件按中文写断言，看完要还原
	for lang in ["", "en"]:
		UiText.lang = lang
		f.meta.sides = {}
		var plain := f.encyclopedia().render("commissions")
		f.meta.sides = {"event_side_pump": ""}
		t.eq(f.encyclopedia().render("commissions"), plain, "没选过不写")
		for event: StringName in ALL:
			for who: StringName in _both(event):
				f.meta.sides = {String(event): String(who)}
				var line := UiText.t("side.%s.%s" % [event, who])
				t.check(Sides.lines(f.meta) == [line] and not line.begins_with("side."), "%s" % line)
				t.check(TextTemplate.strip_bbcode(f.encyclopedia().render("commissions")).contains(line), "页上有这一句")
				t.check(f.encyclopedia().search(line).has("commissions"), "搜得到")
	UiText.lang = keep
	f.meta.sides = {"event_side_medicine": "legion"}
	t.eq(Sides.lines(f.meta), ["你让车过去了。"], "原话")
	for event: StringName in ALL:
		var def: EventDef = f.event_defs[event]
		t.check(def.titles.has("en") and def.texts.has("en") and def.options.all(func(o: EventOption) -> bool: return o.labels.has("en")), "%s 英文齐" % event)
	NodeTrial.leave(f)

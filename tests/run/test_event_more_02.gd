## EVENT-MORE-02：路上的事件里碰见猎盟和使团的人（docs/plans/2026-12-23-road-people-events.md）。
## 用试用台把四则的每个选项各走一遍；东西不够置灰；声望一局加一次减一次、不掉到开放过的节点以下；阵营没到不进池子，别的事件逐种子不变
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const HUNT := [&"event_guild_drying", &"event_guild_fire"]
const ENVOY := [&"event_envoy_seal", &"event_envoy_toast"]
## 事件 → 有它的图
const WHERE := {
	&"event_guild_drying": ["thunder_ridge", "tangled_wood", "free_mode"],
	&"event_guild_fire": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk", "post_road"],
	&"event_envoy_seal": ["clockwork_hourglass", "free_mode", "frozen_ford"],
	&"event_envoy_toast": ["free_mode", "clockwork_hourglass", "thunder_ridge", "sunken_mine", "frozen_ford", "tangled_wood", "stranded_hulk", "post_road"],
}
## [事件, 选项, 带什么, 要哪一方, 钱, 体力, 倒计时, 声望, 落地的东西, 按钮上写着]
const WALKS := [
	[&"event_guild_drying", 0, "", "hunters", 25, 0, 2, 0, [], ["−2", "+25"]],
	[&"event_guild_drying", 1, "", "hunters", 0, 0, 0, -1, ["beast_hide"], ["猎盟声望 −1", "生兽皮 ×1"]],
	[&"event_guild_drying", 2, "", "hunters", 0, 0, 0, 0, [], []],
	[&"event_guild_fire", 0, "ale", "hunters", 0, 1, 0, 1, [], ["麦酒 −1", "体力 +1", "猎盟声望 +1"]],
	[&"event_guild_fire", 1, "", "hunters", 0, 1, 2, 0, [], ["−2", "体力 +1"]],
	[&"event_guild_fire", 2, "", "hunters", 0, 0, 0, 0, [], []],
	[&"event_envoy_seal", 0, "", "envoy", 40, 0, 2, 1, [], ["−2", "+40", "使团声望 +1"]],
	[&"event_envoy_seal", 1, "", "envoy", 0, 0, 0, -1, ["copper_ingot", "copper_ingot"], ["使团声望 −1", "铜锭 ×2"]],
	[&"event_envoy_seal", 2, "", "envoy", 0, 0, 0, 0, [], []],
	[&"event_envoy_toast", 0, "", "envoy", 0, -1, 0, 0, ["?"], ["体力 −1", "稀有以上"]],
	[&"event_envoy_toast", 1, "ration", "envoy", 30, 0, 0, 0, [], ["口粮 −1", "+30"]],
	[&"event_envoy_toast", 2, "", "envoy", 0, 0, 0, 0, [], []],
]


static func _flow() -> GameFlow:
	var f := NodeTrial.new_flow("user://test_event_more_02")
	Support.pass_tutorials(f)
	return f


## 站到这则事件上。[param who] = 到了营地的那几方，声望都是 [param rep]
static func _enter(t: TestCase, f: GameFlow, eid: StringName, items: String, who: Array, rep: int = 7, more: Dictionary = {}) -> bool:
	f.meta.commissions.arrived.clear()
	for id in who:
		f.meta.commissions.arrived[id] = 1
		f.meta.commissions.rep[id] = rep
	var spec := {"kind": "event", "id": String(eid), "vitality": 2, "coins": 0, "items": items if items != "" else "shortsword"}
	spec.merge(more, true)
	var why := NodeTrial.enter(f, spec)
	t.eq(why, "", "%s 站得上去" % eid)
	return why == ""


static func _count(s: RunState) -> Dictionary:
	var out := {}
	for box: ItemContainer in [s.board, s.storage]:
		for inst in box.items():
			out[String(inst.def.id)] = int(out.get(String(inst.def.id), 0)) + 1
	return out


static func run_walks(t: TestCase) -> void:
	t.begin("EVENT-MORE-02 · 试用台：四则事件的每个选项各走一遍，钱、体力、倒计时、声望、东西和按钮上写的一样")
	var f := _flow()
	for w: Array in WALKS:
		if not _enter(t, f, w[0], w[2], [w[3]]):
			continue
		var s := f.run
		var tag := "%s[%d]" % [w[0], w[1] + 1]
		var opt: Dictionary = NodeTrial.options_of(f)[w[1]]
		t.eq(String(opt["locked"]), "", "%s 能选" % tag)
		for word: String in w[9]:
			t.check(String(opt["label"]).contains(word), "%s 按钮写着 %s：%s" % [tag, word, opt["label"]])
		var before := [s.wallet.balance, s.vitality.current, s.travel.clock.total, f.meta.commissions.rep_of(StringName(String(w[3])))]
		var had := _count(s)
		t.check(f.choose_event(w[1]), "%s 选得下去" % tag)
		t.eq([s.wallet.balance - before[0], s.vitality.current - before[1], s.travel.clock.total - before[2],
			f.meta.commissions.rep_of(StringName(String(w[3]))) - before[3]], [w[4], w[5], w[6], w[7]], "%s 钱、体力、倒计时、声望" % tag)
		var got: Array = []
		var now := _count(s)
		for id: String in now:
			for i in int(now[id]) - int(had.get(id, 0)):
				got.append(id)
		if w[8] == ["?"]:
			t.eq(got.size(), 1, "%s 一件" % tag)
			t.check(f.items.get_def(StringName(String(got[0]))).rarity >= 2, "%s 稀有以上：%s" % [tag, got])
		else:
			t.eq(got, w[8], "%s 落地的东西" % tag)
		if String(w[2]) != "":
			t.eq(int(now.get(w[2], 0)), int(had[w[2]]) - 1, "%s 交出一件 %s" % [tag, w[2]])
		if int(w[7]) != 0:
			t.eq(s.rep_moves.size(), 1, "%s 这一局记下动过一次" % tag)
	NodeTrial.leave(f)


static func run_grey(t: TestCase) -> void:
	t.begin("EVENT-MORE-02 · 没有麦酒、口粮、体力、倒计时：那一项置灰并写原因；最后一项总能走")
	var f := _flow()
	for row: Array in [[&"event_guild_fire", 0, {}], [&"event_envoy_toast", 1, {}], [&"event_envoy_toast", 0, {"vitality": 1}]]:
		if _enter(t, f, row[0], "", ["hunters", "envoy"], 7, row[2]):
			var opts := NodeTrial.options_of(f)
			t.check(String(opts[row[1]]["locked"]) != "", "%s[%d] 灰着：%s" % [row[0], row[1] + 1, opts[row[1]]["locked"]])
			t.eq(String(opts[2]["locked"]), "", "%s 走得开" % row[0])
			t.check(not f.choose_event(row[1]), "灰着的选不了")
	for row2: Array in [[&"event_guild_drying", 0], [&"event_guild_fire", 1], [&"event_envoy_seal", 0]]:
		if _enter(t, f, row2[0], "", ["hunters", "envoy"]):
			f.run.hooks.register(&"time_enough", func(_n: int) -> bool: return false)
			t.check(String(NodeTrial.options_of(f)[row2[1]]["locked"]) != "", "%s 倒计时不够就灰" % row2[0])
	NodeTrial.leave(f)


static func run_text(t: TestCase) -> void:
	t.begin("EVENT-MORE-02 · 中英文都齐、没有剩下的占位符；最后一项不花也不给；每图上限 1；图对得上")
	var f := _flow()
	for eid: StringName in WHERE:
		var def: EventDef = f.event_defs[eid]
		t.check(def.titles.has("en") and def.texts.has("en"), "%s 英文标题正文" % eid)
		var last := def.options[2] as EventOption
		t.check(last.requires.is_empty() and last.outcomes.is_empty(), "%s 最后一项" % eid)
		if _enter(t, f, eid, "", ["hunters", "envoy"]):
			var ctx := TextTemplate.context_for(f.run, f.run.events.pending_node())
			for i in 3:
				for lang in ["", "en"]:
					var words := TextTemplate.option_context(ctx, def.options[i], f.run.events.pending_node())
					words.merge(f.run.events.option_params(i), true)
					var line := TextTemplate.plain(def.options[i].label_for(lang), words)
					t.check(line != "" and not line.contains("{"), "%s[%d] %s" % [eid, i + 1, line])
		for ch in f.chapters:
			var c: ChapterDef = ch
			if c.node_rules != &"standard" or c.side_area != null:     # AREA-01：小型区域没有事件点
				continue
			var rules := (ContentPaths.load_asset("node_rules", "standard") as NodeRules).with_chapter_events(c.chapter_events)
			t.eq((rules.events_by_type["event"] as Dictionary).has(String(eid)), (WHERE[eid] as Array).has(String(c.id)), "%s 在不在 %s" % [eid, c.id])
			t.eq(int(rules.event_max_per_map.get(String(eid), -1)), 1, "%s 每图一处" % eid)
	NodeTrial.leave(f)


static func run_rep(t: TestCase) -> void:
	t.begin("EVENT-MORE-02 · 声望：一局加一次减一次；读档还记得；下一局重新算；减到开放过的节点、攒够的谢礼为止；没到营地的不动")
	var f := _flow()
	var book := f.meta.commissions
	if _enter(t, f, &"event_guild_drying", "", ["hunters"]):
		var s := f.run
		t.eq([s.move_rep(&"hunters", -1), s.move_rep(&"hunters", -1), book.rep_of(&"hunters")], [-1, 0, 6], "减过就不再减")
		var back: RunState = RunState.from_dict(s.to_dict(), s.chapter, s.items, s.enemies, s.sets)
		back.events.meta = f.meta
		t.eq([back.guests, back.rep_moves], [s.guests, s.rep_moves], "跟着存档")
		t.eq([back.move_rep(&"hunters", -1), back.move_rep(&"hunters", 1), back.move_rep(&"hunters", 1)], [0, 1, 0], "读档后不再减，还能加一次")
		back.dispose()
		t.eq(s.move_rep(&"envoy", 1), 0, "使团没到营地：不动")
	if _enter(t, f, &"event_guild_drying", "", ["hunters"]):
		t.eq(f.run.move_rep(&"hunters", -1), -1, "下一局重新算")
	var fac := Commissions.faction(&"hunters")
	for n in Commissions.nodes_of(fac):
		var at := int(n["rep"])
		book.rep["hunters"] = at
		t.eq([Commissions.move_rep(f.meta, &"hunters", -1, f.items), book.rep_of(&"hunters")], [0, at], "刚好开了 %d 的节点：不减" % at)
		book.rep["hunters"] = at + 1
		t.eq(Commissions.move_rep(f.meta, &"hunters", -3, f.items), -1, "多一点：只减到 %d" % at)
		t.check(Commissions.reached(book, fac, n), "节点还开着")
	var gift := Commissions.gift_every(fac) * 3
	book.rep["hunters"] = gift
	t.eq(Commissions.move_rep(f.meta, &"hunters", -1, f.items), 0, "刚攒够一份谢礼：不减")
	book.rep["hunters"] = 0
	t.eq(Commissions.move_rep(f.meta, &"hunters", -1, f.items), 0, "不会是负的")
	book.node_news.clear()
	var first := int(Commissions.nodes_of(fac)[0]["rep"])
	book.rep["hunters"] = first - 1
	Commissions.move_rep(f.meta, &"hunters", 1, f.items)
	t.eq(book.node_news.size(), 1, "加到节点：回营地照样通知")
	NodeTrial.leave(f)


static func _maps(chapter: ChapterDef, f: GameFlow, seed_: int, who: Array) -> Array:
	var s := RunState.start(chapter, seed_, f.items, f.enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], null, {}, &"",
		{RunState.GUEST_INPUT: who})
	var out: Array = []
	for id in s.map.node_ids():
		out.append(String(s.map.get_node(id).content.get("event", "")))
	s.dispose()
	return out


static func run_pool(t: TestCase) -> void:
	t.begin("EVENT-MORE-02 · 没到营地的不进池子、别的事件逐种子不变；到了就会出现，每图最多一处")
	var f := _flow()
	f.meta.commissions.arrived = {"hunters": 2}
	t.eq(Commissions.here(f.meta.commissions).has(&"hunters"), true, "到了的算在营地")
	t.eq(Commissions.here(f.meta.commissions).has(&"envoy"), false, "没到的不算")
	var old := (ContentPaths.load_asset("node_rules", "standard") as NodeRules).duplicate(true) as NodeRules
	for eid: StringName in WHERE:
		(old.events_by_type["event"] as Dictionary).erase(String(eid))
	var std := ContentPaths.load_asset("node_rules", "standard") as NodeRules
	t.eq(JSON.stringify(std.without_absent([] as Array[StringName]).events_by_type, "", false), JSON.stringify(old.events_by_type, "", false), "谁都没到：表和没有这四则时一字不差")
	t.eq(std.without_absent([&"hunters", &"envoy"] as Array[StringName]), std, "都到了：原样")
	for ch in ["free_mode", "tangled_wood"]:
		var chapter := f.chapter_of(StringName(ch))
		var plain := chapter.duplicate() as ChapterDef
		plain.chapter_events = chapter.chapter_events.duplicate(true)
		for eid: StringName in WHERE:
			(plain.chapter_events["event"] as Dictionary).erase(String(eid))
		var seen := {}
		for seed_ in range(1, 25):
			if seed_ <= 5:
				t.eq(_maps(chapter, f, seed_, []), _maps(plain, f, seed_, []), "%s 种子 %d：没人到时逐点不变" % [ch, seed_])
			var here := _maps(chapter, f, seed_, ["hunters"])
			for eid: StringName in HUNT:
				t.check(here.count(String(eid)) <= 1, "一图最多一处")
				seen[eid] = int(seen.get(eid, 0)) + here.count(String(eid))
			for eid: StringName in ENVOY:
				t.eq(here.count(String(eid)), 0, "使团没到，%s 不出" % eid)
		for eid: StringName in HUNT:
			t.check(int(seen[eid]) > 0, "%s 上出过 %s（24 张图 %d 处）" % [ch, eid, seen[eid]])
	NodeTrial.leave(f)

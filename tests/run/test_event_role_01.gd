## EVENT-ROLE-01 认得你的人：十一名角色各带着自己那一个选项走一遍（试用台），代价和所得对得上；换别的角色看不到也选不了；
## 安德烈乌斯听锁和撬开得的一样；猜拳约一半赢、读档不改；带对人平均多得的不超过 15 金；编辑器里能选「角色是谁」
extends RefCounted

## 事件、章节、角色、倒计时、钱、体力、经验、道具（id → 件数；空 id = 从奖励池来的）、句子开头
const ROWS := [
	["event_stuck_cart", "free_mode", "brutus", 2, 0, 0, 0, {"": 7}, "车主看着你把车放下来"],
	["event_ruin_armor", "free_mode", "marcus", 1, 25, 0, 0, {}, "你站直了"],
	["event_cache", "free_mode", "andreus", 1, 0, 0, 0, {"": 2}, "第三下就开了"],
	["event_rift", "free_mode", "astrologer", 2, 0, 1, 0, {}, "风停了一拍"],
	["event_clock_pinned", "clockwork_hourglass", "mechanist", 1, 0, 0, 0, {"brass_gear": 3}, "学徒掉下来"],
	["event_wood_ring", "tangled_wood", "gardener", 0, 0, 0, 0, {"glowcap": 2}, "圈子让开一个缺口"],
	["event_supply_bundle", "free_mode", "scavenger", 0, 0, 0, 0, {"": 4}, "你把补给重新码好"],
	["event_clock_vendor", "clockwork_hourglass", "gambler", 0, null, 0, 0, {}, "它出的总是同一样"],
	["event_altar", "free_mode", "collector", 0, 0, 0, 15, {}, "你写下一个数字"],
	["event_ruin_toll", "free_mode", "merchant", 1, 25, 0, 0, {}, "三个人都没卖出东西"],
	["event_ford_sled", "frozen_ford", "tamer", 1, 0, 1, 0, {"smoked_fish": 1}, "远处有东西应了一声"],
]


static func _enter(f: GameFlow, row: Array, more: Dictionary = {}) -> String:
	var spec := {"id": row[0], "chapter": row[1], "character": row[2], "coins": 50, "vitality": 2}
	spec.merge(more, true)
	return NodeTrial.enter(f, spec)


## 角色专属的那一项在第几个（离开的上一个）
static func _mine(f: GameFlow) -> int:
	return f.run.events.pending_event().options.size() - 2


static func _bag(box: ItemContainer) -> Dictionary:
	var out := {}
	for i: ItemInstance in box.items():
		out[String(i.def.id)] = int(out.get(String(i.def.id), 0)) + i.stack_count()
	return out


static func run_eleven(t: TestCase) -> void:
	t.begin("EVENT-ROLE-01 · 十一名角色各走一遍自己那则；换成别人就没有这个选项")
	var f := NodeTrial.new_flow("user://test_event_role")
	var all: Array = f.characters.map(func(c: CharacterDef) -> StringName: return c.id)
	t.eq(all.size(), ROWS.size(), "一名角色一行：以后有新角色，表里也要加")
	for row in ROWS:
		t.eq(_enter(f, row), "", "%s 站上 %s" % [row[2], row[0]])
		var run := f.run
		var e := run.events
		var at := _mine(f)
		var opt := e.pending_event().options[at] as EventOption
		t.check(opt.hide_when_locked and opt.requires[0] is CharacterIs, "%s：换人就藏" % row[0])
		var me := run.character_id
		for id in all:
			run.character_id = id
			t.eq(bool(e.option_state(at)["ok"]), id == me, "%s 走到 %s" % [id, row[0]])
			if id != me:
				t.check(not e.choose(at), "%s 选不了" % id)
		run.character_id = me
		for lang in ["zh", "en"]:
			UiText.lang = lang
			var label := String(NodeTrial.options_of(f)[at]["label"])
			t.check(label != "" and not label.contains("{"), "%s：%s" % [lang, label])
		UiText.lang = "zh"
		var clock := run.travel.clock.total
		var gold := run.wallet.balance
		var hp := run.vitality.current
		var before := _bag(run.storage)
		var said := {}
		e.event_resolved.connect(func(_n: MapNode, _o: StringName, detail: Dictionary) -> void: said["d"] = detail)
		t.check(e.choose(at), "%s：%s" % [row[2], opt.label])
		t.eq(run.travel.clock.total - clock, int(row[3]), "%s 倒计时" % row[2])
		if row[4] != null:
			t.eq(run.wallet.balance - gold, int(row[4]), "%s 金币" % row[2])
		else:
			t.check(run.wallet.balance - gold in [15, -10], "%s 赢 15 或输 10" % row[2])
		t.eq(run.vitality.current - hp, int(row[5]), "%s 体力" % row[2])
		var got := _bag(run.storage)
		var want: Dictionary = row[7]
		var n := 0
		for id in got:
			n += int(got[id]) - int(before.get(id, 0))
			if want.has(id):
				t.eq(int(got[id]) - int(before.get(id, 0)), int(want[id]), "%s 得到 %s" % [row[2], id])
		t.eq(n, want.values().reduce(func(a: int, b: int) -> int: return a + b, 0), "%s 一共几件" % row[2])
		var d: Dictionary = said.get("d", {})
		t.check(String((d.get("log", [""]) as Array)[0]).begins_with(row[8]), "%s 那一句" % row[2])
		t.eq(int(d.get("xp", 0)) > 0, int(row[6]) > 0, "%s 经验" % row[2])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_same_box(t: TestCase) -> void:
	t.begin("EVENT-ROLE-01 · 安德烈乌斯听锁开的箱子，和撬开的是同一件")
	var f := NodeTrial.new_flow("user://test_event_role")
	for p_seed in range(1, 13):
		var got := []
		for opt in [0, 1]:
			_enter(f, ROWS[2], {"seed": p_seed})
			f.run.events.choose(opt)
			got.append(_bag(f.run.storage))
		t.check(not (got[0] as Dictionary).is_empty() and got[0] == got[1], "种子 %d：%s" % [p_seed, got[0]])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_hand_game(t: TestCase) -> void:
	t.begin("EVENT-ROLE-01 · 猜拳约一半赢；读档重来还是同一个结果；不够 10 金时不出现")
	var f := NodeTrial.new_flow("user://test_event_role")
	var wins := 0
	for p_seed in range(1, 41):
		_enter(f, ROWS[7], {"seed": p_seed})
		var first := 0
		if p_seed <= 6:
			var text := RunSave.to_text(f.run)
			f.run.events.choose(_mine(f))
			first = f.run.wallet.balance
			var back := RunSave.from_text(text, f.items, f.enemies, f.sets)
			back.event_defs = f.event_defs
			back.events.choose(back.events.pending_event().options.size() - 2)
			t.eq(back.wallet.balance, first, "种子 %d 读档重来" % p_seed)
			back.dispose()
		else:
			f.run.events.choose(_mine(f))
		wins += int(f.run.wallet.balance == 65)
	t.check(wins >= 11 and wins <= 29, "40 次赢 %d 次" % wins)
	_enter(f, ROWS[7], {"coins": 9})
	t.check(not bool(f.run.events.option_state(_mine(f))["ok"]), "9 金猜不了")
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_editor(t: TestCase) -> void:
	t.begin("EVENT-ROLE-01 · 编辑器里能选「角色是谁」，角色从下拉里挑；写错角色、忘了勾隐藏时导入报错")
	t.check(RunRegistry.type_names(&"event_condition").has("character_is") or RunRegistry.type_names(&"event_condition").has(&"character_is"), "条件列表里有")
	t.eq(FieldText.type_label(&"character_is").contains("角色是谁"), true, "叫什么")
	var pick := PropertyForm._picker_source(CharacterIs.new(), "character")
	t.eq((pick[0] as Array).size(), ROWS.size(), "十一名都列着")
	t.eq((pick[1] as Callable).call("brutus"), "%s (brutus)" % EventCondition.content_name("characters", &"brutus"), "写着名字")
	var ctx := ContentImporter.Context.new()
	ctx.characters[&"brutus"] = load(ContentPaths.asset_file("characters", "brutus"))
	for case in [["brutus", true, 0], ["nobody", true, 1], ["brutus", false, 1]]:
		var rep := ImportReport.new()
		var opt := {"label": "走", "requires": [{"type": "character_is", "character": case[0]}]}
		if case[1]:
			opt["hide_when_locked"] = true
		ContentImporter.import_event({"id": "y", "title": "y", "options": [opt]}, ctx, rep)
		t.eq(rep.errors.filter(func(e: Dictionary) -> bool: return String(e["path"]).contains("requires")).size(), int(case[2]), "%s，隐藏 %s" % [case[0], case[1]])


## 一份奖励平均值多少金：池按几率加权，别的照价。随机搜索物、开打、传送不算（那几则另外比）
static func _worth(f: GameFlow, opt: EventOption, chapter: StringName) -> float:
	var out := 0.0
	for o in opt.outcomes:
		if o is GivePoolItem:
			var pool: RewardPool = f.run.events.reward_pools[(o as GivePoolItem).pool]
			var odds := pool.probabilities(f.items, chapter, 0.5, 0)
			for id in odds:
				out += float(odds[id]) * ItemValue.of(f.items.get_def(id)) * (o as GivePoolItem).count
		elif o is GiveItem:
			out += ItemValue.of(f.items.get_def((o as GiveItem).item)) * (o as GiveItem).count
		elif o is ChangeMoney:
			out += (o as ChangeMoney).amount
		elif o is WinMoney:
			out += (o as WinMoney).amount * (o as WinMoney).chance
	return out


static func run_worth(t: TestCase) -> void:
	t.begin("EVENT-ROLE-01 · 带对角色的人，平均多得的不超过 15 金")
	var f := NodeTrial.new_flow("user://test_event_role")
	for row in ROWS:
		_enter(f, row)
		var def := f.run.events.pending_event()
		var mine := _worth(f, def.options[-2], StringName(row[1]))
		var best := 0.0
		for i in def.options.size() - 2:
			best = maxf(best, _worth(f, def.options[i], StringName(row[1])))
		t.check(mine - best <= 15.0, "%s 多 %.0f" % [row[0], mine - best])
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)

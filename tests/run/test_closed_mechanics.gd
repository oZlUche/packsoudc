## 作者 12-24 关掉、去掉的几样：天候、错峰装填先关着（开关改回去就恢复），穿带、夹层、换柄的科技没了。
## 关着时哪里都看不到；旧存档照开，研究花掉的见识退回来，用过的留下的记号不再生效。
## 开关别的套件要用，每条用例最后都开回去
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const U1 := preload("res://tests/battle/test_unique_01.gd")
const H := preload("res://tests/battle/test_weapon_habits.gd")
const RUINS := &"free_mode"


static func _switch(on: bool) -> void:
	Weather.enabled = on
	Stagger.enabled = on


static func run_weather(t: TestCase) -> void:
	t.begin("天候关着：记着的天候不出现、不再换；成就、晴天事件都没有；带着天候走的那一局不变")
	var c := TestSupport.load_content("free_mode", ["characters", "meta_rules"])
	var meta := MetaState.new()
	meta.weather = {String(RUINS): "fog"}
	var run := RunState.start(c.chapter, 7, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {}, [] as Array[StringName],
		c.characters[0], [], null, {}, &"", {Weather.INPUT: "fog"})
	t.eq([Weather.of(meta, c.chapter), GameFlow.load_achievements().any(func(d: AchievementDef) -> bool: return d.target == Feats.WEATHERS)], [Weather.FOG, true], "开着时都在")
	_switch(false)
	t.check(range(50).all(func(i: int) -> bool: return not Weather.COMMON.has(RainSnow.roll(RUINS, str(i)))) and Weather.of(meta, c.chapter) != Weather.FOG, "通用的四种不出现")
	Weather.after_run(meta, run, 5, [c.chapter] as Array[ChapterDef], c.enemies)
	t.eq(meta.weather, {String(RUINS): "fog"}, "一趟结束不换")
	t.check(not GameFlow.load_achievements().any(func(d: AchievementDef) -> bool: return d.target == Feats.WEATHERS), "成就不列")
	var back := RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), c.chapter, c.items, c.enemies, c.sets)
	t.eq(back.weather, Weather.FOG, "正在走的那一局照旧")
	run.weather = &""
	t.eq(SkyEvents.fitting(run), [] as Array[StringName], "没有晴天才有的事件")
	_switch(true)


static func run_pages(t: TestCase) -> void:
	t.begin("关着时百科里没有错峰那一页（天候那页改写下雨和下雪），名字全显也没有；别的页连过去的那几条不会点空")
	var f := S.flow(TestSupport.load_content(), "closed_mech")
	f.help_pages = GameFlow.load_help_pages()
	f.settings.reveal_names = true
	var ids := func() -> Array: return f.visible_help_pages().map(func(h: HelpPageDef) -> StringName: return h.id)
	t.check(ids.call().has(&"weather") and ids.call().has(&"staggering"), "开着时有")
	_switch(false)
	t.check(ids.call().has(&"weather") and not ids.call().has(&"staggering"), "关着时没有")
	var book := f.encyclopedia()
	for id: String in ids.call():
		var said := book.render(id)
		t.check(not said.contains("[url=staggering]"), "%s 不连过去" % id)
	_switch(true)
	S.cleanup("closed_mech")


static func run_stagger(t: TestCase) -> void:
	t.begin("错峰关着：科技树没有这一项、没有按钮；调过的武器第一次照常出手，重开以后还认得")
	var db := U1._db()
	var g := U1._board()
	var sword := U1._put(g, db, &"shortsword", Vector2i(0, 0))
	var plain := JSON.stringify(BattleInputCodec.encode(H._steady(U1._spec(g, 1000.0, 1000.0, 100.0)), [] as Array[AbilityRule], {}))
	t.check(Stagger.put(g, sword, 2, 3), "关之前调过")
	_switch(false)
	t.check(not GameFlow.load_techs().any(func(d: TechDef) -> bool: return d.id == Stagger.TECH), "科技树没有")
	t.eq([Stagger.action(g, sword, 3), Stagger.steps_of(sword), Stagger.tuned(g).size()], [null, 0, 0], "没有按钮，当没调过")
	t.eq(JSON.stringify(BattleInputCodec.encode(H._steady(U1._spec(g, 1000.0, 1000.0, 100.0)), [] as Array[AbilityRule], {})), plain, "和没调过一样")
	t.check(not ItemTooltip.describe_full(sword, g)["text"].contains(UiText.t("stagger.tip") % "0.5"), "悬浮窗不写")
	var back := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(sword.to_dict())), db)
	_switch(true)
	t.eq(Stagger.steps_of(back), 2, "存读过，重开还认得")


static func run_refund(t: TestCase) -> void:
	t.begin("研究过的退见识：穿带 6、夹层 3、换柄 3；错峰关着退 6，开着不动")
	var db := U1._db()
	var m := MetaState.new()
	m.tech_levels = {"bag_strap": 3, "false_bottom": 2, "spare_handles": 1, "stagger": 3, "warehouse": 1}
	m.insight = 1
	m.insight_spent = 20
	var raw: Dictionary = JSON.parse_string(JSON.stringify(m.to_dict()))
	var open := MetaState.from_dict(raw.duplicate(true), db)
	t.eq([open.insight, open.insight_spent, open.tech_levels], [1 + 6 + 3 + 1, 20 - 10, {"stagger": 3, "warehouse": 1}], "三项没了")
	_switch(false)
	var shut := MetaState.from_dict(raw.duplicate(true), db)
	t.eq([shut.insight, shut.insight_spent, shut.tech_levels], [1 + 6 + 3 + 1 + 6, 20 - 16, {"warehouse": 1}], "错峰也退")
	var again := MetaState.from_dict(JSON.parse_string(JSON.stringify(shut.to_dict())), db)
	t.eq(again.insight, shut.insight, "只退一次")
	_switch(true)


static func run_marks(t: TestCase) -> void:
	t.begin("旧记号：系过的带子、装过的夹层读回来就没了，包的加成都在；已经改过长短的武器这一局照旧，回营变回原样")
	var db := U1._db()
	var bag := ItemInstance.create(db.get_def(&"treasure_satchel"), 0)
	var raw: Dictionary = JSON.parse_string(JSON.stringify(bag.to_dict()))
	raw["state"] = {"bottom": {"row": 0, "lv": 2}, "strap": {"to": 3}, "tune": "strap"}
	var back := ItemInstance.from_dict(raw, db)
	t.eq([back.state.has("bottom"), back.state.has("strap"), BagTune.kind_of(back)], [false, false, ""], "没了")
	t.eq([back.def.bag_value_mult, back.def.bag_weight_mult], [1.25, 0.5], "百宝囊的加成都在")
	var n := 0
	for id: StringName in db.ids():
		var was := db.get_def(id)
		if not HandleShape.def_ok(was):
			continue
		n += 1
		for by: int in [HandleShape.CUT, HandleShape.ADD]:
			var it := ItemInstance.create(was, 0)
			it.state[HandleShape.KEY] = {"by": by, "at": "1:1"}
			HandleShape.restore(it)
			t.eq([it.def.shape.cell_count(), it.def.shape.is_valid(), ItemValue.of(it.def)], [was.shape.cell_count() + by, true, ItemValue.of(was)], "%s %d" % [id, by])
			var read := ItemInstance.from_dict(JSON.parse_string(JSON.stringify(it.to_dict())), db)
			t.eq([read.cells(), JSON.stringify(read.state)], [it.cells(), JSON.stringify(it.state)], "%s 读回来" % id)
			read.close_run()
			t.eq([read.def, read.state.has(HandleShape.KEY)], [was, false], "%s 回营变回原样" % id)
	t.check(n >= 40, "长条武器 %d 件" % n)

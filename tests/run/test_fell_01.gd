extends RefCounted
## FELL-01 上回倒下的地方：三种输法各写什么、和战斗记录对得上；三个选项；再败覆盖、看过或撤离就没；没败过时逐字不变。

const T1 := preload("res://tests/run/test_trace_01.gd")
const A1 := preload("res://tests/run/test_achievements_ach01.gd")
const FS := preload("res://tests/run/flow_support.gd")
const PREFIX := "fell01"
const CH := &"free_mode"


static func _flow() -> GameFlow:
	var f := FS.flow(TestSupport.load_content("free_mode", ["events", "loadouts"]), PREFIX)
	f.chapters = GameFlow.load_chapters()
	for c in f.chapters:
		f.meta.grant_unlock(StringName("main:" + String(c.id)))
	f.meta.grant_unlock(&"prologue_done")
	f.meta.grant_unlock(&"prologue2_done")
	return f


static func _begin(f: GameFlow, chapter: StringName = CH, s: int = 7) -> RunState:
	f.meta.board = null
	return T1._begin(f, chapter, s)


static func _end(f: GameFlow, why: StringName) -> void:
	f.run._set_phase(RunState.Phase.EXTRACTED if why == &"extract" else RunState.Phase.DEFEATED, why)
	f._settle_run()


static func _marked(run: RunState) -> Array[int]:
	var out: Array[int] = []
	for id in run.map.node_ids():
		if FellMark.waiting(run.map.get_node(id)) != &"":
			out.append(id)
	return out


## 走上那个点，弹出来
static func _stand(run: RunState) -> MapNode:
	var node := run.map.get_node(_marked(run)[0])
	run.travel.current_id = node.id
	run.events.handle(node)
	return node


## 真打输一场（自己只有 1 点生命，带着 [param salves] 份伤药），体力扣光或当场倒下
static func _lose(run: RunState, type: StringName, salves: int = 0) -> void:
	A1._strip(run)
	for i in salves:
		run.board.try_add(ItemInstance.create(run.items.get_def(&"salve")))
	var pre: CombatantSpec = run.hooks.battle_player_spec()
	pre.max_hp = 1000
	run.hooks.register(&"battle_player_spec", func() -> CombatantSpec: return pre)
	run.events.offer_ransom = false
	var node := A1._node(run, type)
	run.travel.current_id = node.id
	if type != &"core":
		run.vitality.spend(run.vitality.current - 1, &"test")
	run.events._fight(node, type, node.content)


static func run_no_fall(t: TestCase) -> void:
	t.begin("FELL-01 · 没倒下过：六张图逐字不变；倒下过：只多一个记号，点原来的内容不动，走得到")
	for at: StringName in [&"free_mode", &"clockwork_hourglass", &"thunder_ridge", &"sunken_mine", &"frozen_ford", &"tangled_wood", &"stranded_hulk"]:
		var f := _flow()
		var plain := _begin(f, at).map.to_dict()
		t.check(not JSON.stringify(plain).contains(FellMark.KEY + "\""), "%s：一个字也不多" % at)
		f.meta.fell[String(at)] = {"why": "time_out", "char": "marcus", "depth": 50}
		var run := _begin(f, at)
		var spots := _marked(run)
		t.eq(spots.size(), 1, "%s：正好一处" % at)
		if spots.size() != 1:
			continue
		var node := run.map.get_node(spots[0])
		t.check([&"event", &"search"].has(node.type), "%s：在普通点上" % at)
		t.check(MapGenerator.reachable_from(run.map, [run.travel.current_id] as Array[int]).has(node.id), "走得到")
		t.eq(FellMark.marks(run), {node.id: UiText.t("fell.mark")}, "地图上写着")
		node.content.erase(FellMark.KEY)
		run.map.layout_meta.erase(FellMark.KEY)
		t.eq(JSON.stringify(run.map.to_dict()), JSON.stringify(plain), "%s：拿掉记号，和没倒下过一样" % at)
	FS.cleanup(PREFIX)


static func run_fight(t: TestCase) -> void:
	t.begin("FELL-01 · 打输的：句子和战斗记录逐项对得上，下一局在差不多深的地方")
	for type: StringName in [&"battle", &"core"]:
		var f := _flow()
		var run := _begin(f)
		var got: Array = []
		run.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, won: bool) -> void: got.append([res, won]))
		_lose(run, type, 2)
		t.check(got.size() == 1 and not got[0][1] and run.is_over(), "%s：输了，这一局结束" % type)
		if not run.is_over():
			continue
		var r: BattleResult = got[0][0]
		var foe := run.events.last_battle["enemy"] as CombatantSpec
		var died := -1
		var hit: BattleEvent = null
		for e: BattleEvent in r.log:
			if died < 0 and e.name == BattleEvent.DAMAGE and e.side == 0 and e.get_int(&"amount") > 0:
				hit = e
			if died < 0 and e.name == BattleEvent.DIED and e.side == 0:
				died = e.time
		var used := r.log.any(func(e: BattleEvent) -> bool: return e.name == BattleEvent.ITEM_FIRED and e.side == 0)
		var depth := float(EnemyPlacer.depths_of(run.map)[run.travel.current_id])
		f._settle_run()
		var row: Dictionary = f.meta.fell[String(CH)]
		var fight: Dictionary = row["fight"]
		t.eq(int(fight["sec"]), floori(StatMath.to_float(died)), "第几秒")
		t.eq(String(fight["enemy"]), String(run.events.last_battle["content"]["enemy"]), "谁")
		if hit.get_int(&"uid") > 0 and String(fight["how"]) == "hit":
			t.eq(String(fight.get("by", "")), String(foe.item_of(hit.get_int(&"uid")).def_id), "用什么")
		if not used:
			t.eq(int(fight.get("left", 0)), 2, "还剩两份药")
		t.eq(int(row["depth"]), roundi(depth * 100.0), "多深")
		var line := FellMark.line(row, f.enemies, f.items)
		t.check(line.contains(Names.of(f.enemies.enemy(StringName(fight["enemy"])))) and line.contains(str(fight["sec"])), line)
		var back := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items)
		t.eq(FellMark.line(back.fell[String(CH)], f.enemies, f.items), line, "局外档存读：同一句")
		t.eq(JSON.stringify(back.fell), JSON.stringify(f.meta.fell), "逐字节相同")
		var next := _begin(f, CH, 8)
		var node := _stand(next)
		var ctx := TextTemplate.context_for(next, node)
		t.eq(ctx["fell_line"], line, "走上去看见的就是这句")
		for lang in ["zh", "en"]:
			UiText.lang = lang
			ctx = TextTemplate.context_for(next, node)
			var def := next.events.pending_event()
			var all := TextTemplate.plain(def.text_for(), ctx)
			for o in def.options:
				all += TextTemplate.plain((o as EventOption).label_for(), TextTemplate.option_context(ctx, o, node))
			t.check(not all.contains("{"), "%s 没有占位符：%s" % [lang, all])
		UiText.lang = "zh"
	FS.cleanup(PREFIX)


static func run_other_ends(t: TestCase) -> void:
	t.begin("FELL-01 · 行动钟走完、体力在别处用完、缺记录：各写各的，不拿前面那一场来凑")
	var f := _flow()
	_begin(f)
	f.run.gallery["lost"] = {"enemy": "slime", "type": "battle", "sec": 3, "how": "fell", "paid": true}
	_end(f, &"time_out")
	var run := _begin(f)
	_stand(run)
	t.eq([run.events.pending_event().id, FellMark.words(run)["fell_line"]], [FellMark.LATE, "没赶上。"], "行动钟走完")
	var cd := CountdownModule.of(run)
	var before := cd.limit()
	t.check(run.events.choose(0), "记住了")
	t.eq(cd.limit(), before + 1, "行动钟多 1 点")
	run.gallery["lost"] = {"enemy": "slime", "type": "battle", "sec": 3, "how": "fell"}
	run.vitality.spend(1, &"battle_lost")
	run.vitality.spend(1, &"event")
	_end(f, &"vitality_depleted")
	t.check(not (f.meta.fell[String(CH)] as Dictionary).has("fight"), "最后一点体力不是打输扣的：不写那一场")
	t.eq(FellMark.line(f.meta.fell[String(CH)], f.enemies, f.items), "体力用完了，没走出去。", "照实写")
	var old := MetaState.new()
	old.history = [{"chapter": "sunken_mine", "outcome": "defeated", "character": "marcus"}, {"chapter": String(CH), "outcome": "extracted"},
		{"chapter": String(CH), "outcome": "defeated"}]
	t.eq(FellMark.of(old, CH), {}, "旧存档：最近一次是撤离的，没有")
	var row := FellMark.of(old, &"sunken_mine")
	t.eq(FellMark.line(row, f.enemies, f.items), "上回到这儿为止。", "旧存档：最近一次倒在那儿")
	f.meta.fell[String(CH)] = row
	t.eq(_stand(_begin(f)).content[FellMark.KEY], String(FellMark.PLAIN), "缺记录：第一项是对普通敌人")
	FS.cleanup(PREFIX)


static func run_options(t: TestCase) -> void:
	t.begin("FELL-01 · 三个选项：伤害只加给那种敌人；回体力；多一张牌只多一次；选完接着是这个点自己的事")
	var f := _flow()
	var probe := _begin(f)
	var foe := String(A1._node(probe, &"battle").content["enemy"])
	f.meta.fell[String(CH)] = {"why": "boss_lost", "char": "gambler", "depth": 40, "fight": {"enemy": foe, "type": "battle", "sec": 14, "how": "hit"}}
	var keep: Dictionary = f.meta.fell.duplicate(true)
	var run := _begin(f)
	var node := _stand(run)
	var points := JSON.stringify(P06ParcelTrip.points_of(run))
	t.eq(run.events.pending_event().id, FellMark.FOE, "那种敌人这局还有")
	t.check(run.events.choose(0), "记住了")
	t.eq(JSON.stringify(P06ParcelTrip.points_of(run)), points, "遗失的包裹能放哪些点，和它不相干")
	t.eq(f.meta.fell[String(CH)], {}, "看过就没了")
	t.eq(FellMark.marks(run), {}, "地图上的字也没了")
	t.check(not node.is_visited() or node.type == &"event", "点没有白用掉")
	t.check(run.events.pending_event() == null or run.events.pending_event().id == StringName(String(node.content["event"])), "接着是这个点原来的事")
	run = RunState.from_dict(JSON.parse_string(JSON.stringify(run.to_dict())), run.chapter, run.items, run.enemies, run.set_db if "set_db" in run else null)
	for row in [[foe, &"battle", 1], [foe, &"core", 1], ["nobody", &"battle", 0]]:
		var me := CombatantSpec.new()
		FellMark.before_battle(run, me, StringName(row[0]), row[1])
		t.eq(me.amps.size(), row[2], "%s：加不加" % [row])
		if row[2] == 1:
			t.eq(me.amps[0].bonus, StatMath.from_float(0.15), "加 15%")
	f.meta.fell = {String(CH): {"why": "boss_lost", "char": "gambler", "fight": {"enemy": "nobody", "type": "battle", "sec": 1, "how": "time"}}}
	run = _begin(f)
	_stand(run)
	t.eq(run.events.pending_event().id, FellMark.PLAIN, "那种敌人这局没有")
	run.events.choose(0)
	for row in [[&"battle", 1], [&"search", 1], [&"elite", 0], [&"core", 0]]:
		var me := CombatantSpec.new()
		FellMark.before_battle(run, me, &"x", row[0])
		t.eq(me.amps.size(), row[1], "%s：普通敌人才加" % row[0])
	f.meta.fell = keep.duplicate(true)
	run = _begin(f)
	_stand(run)
	run.vitality.spend(2, &"test")
	var hp := run.vitality.current
	t.check(run.events.choose(1), "把棍子拔了")
	t.eq(run.vitality.current, hp + 1, "回 1 点体力")
	f.meta.fell = keep.duplicate(true)
	run = _begin(f)
	_stand(run)
	var clock := run.travel.clock.total
	t.check(run.events.choose(2), "坐一会儿")
	t.eq(run.travel.clock.total, clock + 1, "花 1 点行动钟")
	var lv := LevelModule.of(run)
	var sizes: Array[int] = []
	for i in 3:
		lv.gain(10000 if i == 0 else 0, &"test")
		sizes.append(lv.offer().size())
		lv.pick(0)
	t.eq(sizes, [lv.rules().choices + 1, lv.rules().choices, lv.rules().choices] as Array[int], "只有下一次多一张")
	FS.cleanup(PREFIX)


static func run_real_amp(t: TestCase) -> void:
	t.begin("FELL-01 · 真开打：记住的那种敌人，这一场带着 +15%；打完不留")
	var f := _flow()
	var probe := _begin(f)
	var battle := A1._node(probe, &"battle")
	f.meta.fell[String(CH)] = {"why": "boss_lost", "char": "tamer", "fight": {"enemy": String(battle.content["enemy"]), "type": "battle", "sec": 1, "how": "time"}}
	var run := _begin(f)
	_stand(run)
	run.events.choose(0)
	var node := run.map.get_node(battle.id)
	run.events._fight(node, &"battle", node.content)
	var me := run.events.last_battle["player"] as CombatantSpec
	t.eq(me.amps.filter(func(a: DamageAmp) -> bool: return a.id == FellMark.AMP).size(), 1, "带着")
	t.eq(me.passives.filter(func(n: PassiveNote) -> bool: return n.id == FellMark.AMP).size(), 1, "状态栏看得见")
	t.eq(run.events.fight_enemy, &"", "打完清掉")
	FS.cleanup(PREFIX)


static func run_cover(t: TestCase) -> void:
	t.begin("FELL-01 · 同图再倒下就换成新的；撤离一次就没；教学图不记；坏存档不出错")
	var f := _flow()
	_begin(f)
	_end(f, &"time_out")
	_begin(f)
	_end(f, &"boss_lost")
	t.eq(String((f.meta.fell[String(CH)] as Dictionary)["why"]), "boss_lost", "只留最近一次")
	_begin(f)
	_end(f, &"extract")
	t.eq(_marked(_begin(f)), [] as Array[int], "撤离过一次：没了")
	var lone := RunState.start(f.tutorial_chapters()[0], 3, f.items, f.enemies, null, [] as Array[StringName])
	var meta := MetaState.new()
	lone._set_phase(RunState.Phase.DEFEATED, &"time_out")
	FellMark.after_run(meta, lone, RunResult.settle(lone))
	t.eq(meta.fell, {}, "教学图不记")
	t.eq(FellMark.from_save({"a": 3, "b": {"why": "x"}}), {"b": {"why": "x"}}, "只收认得的形状")
	t.eq(FellMark.from_save("x"), {}, "坏的当没有")
	FS.cleanup(PREFIX)

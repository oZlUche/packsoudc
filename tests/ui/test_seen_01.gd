## SEEN-01：见过的事件、箱子快一点过；上回选的那项有脚印，停上去写上回得到了什么
extends RefCounted

const PREFIX := "user://test_seen_01"
const GAME := "res://ui/game/game.tscn"
const VENDOR := {"kind": "event", "id": "event_clock_vendor", "coins": 50}
const CLOCK := &"event_clock_vendor"


static func _pay(f: GameFlow) -> void:
	NodeTrial.enter(f, VENDOR)
	f.choose_event(0)


## 一局的全部内容；开局编号每局都是新的，不比
static func _text(f: GameFlow) -> String:
	var d := f.run.to_dict()
	d.erase("run_id")
	(d["battle_receipt"] as Dictionary).erase("run_key")
	return JSON.stringify(d).replace(f.run.run_id, "")     # 大地试炼的状态里也写着开局编号


static func run_counts(t: TestCase) -> void:
	t.begin("SEEN-01 · 选完才算见过一次；脚印跟着最近一次，每一项各记各的得失")
	var f := NodeTrial.new_flow(PREFIX)
	NodeTrial.enter(f, VENDOR)
	t.eq(SeenEvents.times(f.meta, CLOCK), 0, "打开没选不算")
	t.eq(SeenEvents.last(f.meta, CLOCK), -1, "没选过没有脚印")
	t.check(not SeenEvents.knows(f.meta, CLOCK, 0), "没选过不写奖励")
	f.choose_event(0)
	t.eq(SeenEvents.last(f.meta, CLOCK), 0, "脚印在投币上")
	t.check(SeenEvents.knows(f.meta, CLOCK, 0) and not SeenEvents.knows(f.meta, CLOCK, 1), "选过的那项写奖励，别的不写")
	t.check(SeenEvents.knows(f.meta, &"rest_default", 0), "路上反复出现的过场照旧写")
	var got := SeenEvents.got(f.meta, CLOCK, 0)
	t.eq(int(got.get("money", 0)), -20, "记下花的钱")
	t.eq((got.get("items", []) as Array).size(), 2, "记下得的零件")
	t.check(not SeenEvents.quick(f.meta, CLOCK, false), "见过一次照常")
	NodeTrial.enter(f, VENDOR)
	f.choose_event(3)
	t.eq(SeenEvents.last(f.meta, CLOCK), 3, "脚印挪到离开")
	t.eq(SeenEvents.got(f.meta, CLOCK, 0), got, "投币那项的得失还在")
	t.check(not SeenEvents.quick(f.meta, CLOCK, false, true), "第二次的结果页照常")
	t.check(SeenEvents.quick(f.meta, CLOCK, false), "第三次起不等")
	t.check(not SeenEvents.quick(f.meta, CLOCK, true), "设了慢慢来就照常")
	var back := MetaSave.read(f.items, f.meta_path)
	t.eq([SeenEvents.times(back, CLOCK), SeenEvents.last(back, CLOCK)], [2, 3], "读档：次数和脚印还在")
	t.eq(int(SeenEvents.got(back, CLOCK, 0).get("money", 0)), -20, "读档：上回的得失还在")
	t.check(not MetaState.new().to_dict().has("event_seen"), "没见过不写键")
	t.eq(SeenEvents.from_save({"a": 3, "b": {"n": 0}, "c": {"n": 2, "got": 1}}), {"c": {"n": 2}}, "认不出的行丢掉")
	NodeTrial.remove_saves(f)


static func run_plain(t: TestCase) -> void:
	t.begin("SEEN-01 · 路上反复的过场和现合成的选项不画脚印，次数照记")
	var m := MetaState.new()
	for id: StringName in [&"search_default", &"event_clock_vendor@look"]:
		SeenEvents.note(m, id, 1, {"xp": 3})
		t.eq(SeenEvents.last(m, id), -1, "%s 没有脚印" % id)
		t.check(SeenEvents.got(m, id, 1).is_empty(), "%s 不写上回" % id)
	t.eq(SeenEvents.times(m, CLOCK), 1, "同一则事件的变体算同一则")


static func run_same_result(t: TestCase) -> void:
	t.begin("SEEN-01 · 见没见过、慢不慢，同一个种子选同一项结果一字不变")
	var f := NodeTrial.new_flow(PREFIX)
	_pay(f)
	var first := _text(f)
	for i in 3:
		_pay(f)
	t.eq(_text(f), first, "第四次和第一次一样")
	f.settings.seen_slow = true
	_pay(f)
	t.eq(_text(f), first, "开着慢慢来也一样")
	NodeTrial.remove_saves(f)


static func frame_screens(t: TestCase, root: Window) -> void:
	t.begin("SEEN-01 · 界面：第三次直接换页、画脚印；箱子第四次 0.2 秒开完")
	var game: GameDirector = (load(GAME) as PackedScene).instantiate()
	game.save_path = PREFIX + "_ui_run.json"
	game.meta_path = PREFIX + "_ui_meta.json"
	game.settings_path = PREFIX + "_ui_settings.json"
	root.add_child(game)
	var f := game.flow
	for i in 3:
		NodeTrial.enter(f, VENDOR)
		var btns: Array = game.overlay().get("_option_btns")
		t.eq((btns[0] as InkOption).stepped, i > 0, "第 %d 次：脚印" % (i + 1))
		t.eq(btns.filter(func(b: InkOption) -> bool: return b.stepped).size(), mini(i, 1), "只有一个脚印")
		t.eq(btns[0].tooltip_text.contains("上回"), i > 0, "停上去的上回")
		t.check(not btns[1].tooltip_text.contains("上回"), "没选过的不说")
		GameDirector.fades_allowed = true
		var event := {"node": f.run.current_node(), "def": f.run.events.pending_event()}
		t.eq(game._page_turn_snapshot(GameFlow.Screen.EVENT, event).has("quick"), i == 2, "第 %d 次：事件页" % (i + 1))
		SeenEvents.note(f.meta, CLOCK, 0, {})     # 选下去就是先记一笔、再换到结果页
		t.eq(game._page_turn_snapshot(GameFlow.Screen.EVENT, {"detail": {}}).has("quick"), i == 2, "第 %d 次：结果页" % (i + 1))
		GameDirector.fades_allowed = false
		(f.meta.event_seen[String(CLOCK)] as Dictionary)["n"] = i
		f.choose_event(0)
	for i in 4:
		NodeTrial.enter(f, {"kind": "chest"})
		var box: Object = game.overlay()
		box.opening = true
		box.step(SeenEvents.SHORT + 0.01)
		t.eq(box.get("_handed"), i == 3, "第 %d 个箱子 0.2 秒后" % (i + 1))
		for n in 100:
			box = game.overlay()
			if box == null or not "hold" in box or box.get("_handed"):
				break
			box.step(0.1)
	game.queue_free()
	NodeTrial.remove_saves(f)

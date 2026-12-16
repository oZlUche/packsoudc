## P07-L1-04 the faithless Andreus in a real run ([P07FaithlessRun]), first part: who counts as faithless (only the
## departure's explicit 「无信者」 pick: never picked, a god, a temple visit, a tutorial, another character and an
## older save are not guessed) and his own cards on the real normal qual slots 6 / 12 / 18 / 24 / 30 next to the real
## general fallback cards (one a slot, the opening slot and extra picks keep the original path, several levels at once
## are settled slot by slot, a general card or a skip on a slot gives nothing back, both orders, all taken → general
## only), a faith taken later pauses the cards, save / load round trip.
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const CS := preload("res://tests/run/test_character_skills.gd")
const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const PREFIX := "p07_l104"


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["loadouts", "events", "characters", "hunter_defs", "buffs", "faiths"])


## A GameFlow with the pantheon in camp and [param god]'s temple open (&"" = none)
static func _flow(c: TestSupport.Content, god: StringName = &"") -> GameFlow:
	var f := Support.flow(c, PREFIX, 0.0)
	var fac := Pantheon.faction()
	if fac != null:
		f.meta.commissions.arrived[String(fac.id)] = 1
	if god != &"" and not f.meta.temples.has(god):
		f.meta.temples.append(god)
	return f


## Depart as [param who] on the first seed that makes a map; stands on the first spawn
static func _begin(c: TestSupport.Content, f: GameFlow, who: StringName = &"andreus") -> RunState:
	var ch := CS._character(c, who)
	for seed_ in range(1, 60):
		if f.begin(c.chapter, null, seed_, [] as Array[int], ch, []) != null:
			if f.run.phase == RunState.Phase.PICK_SPAWN:
				f.pick_spawn(f.run.map.entry_ids[0])
			return f.run
	return null


## A declared faithless Andreus run (the pantheon picker's 「无信者」 first)
static func _faithless(c: TestSupport.Content) -> RunState:
	var f := _flow(c)
	if not f.choose_god(&""):
		return null
	return _begin(c, f)


## Level up to [param to] through the real gain
static func _to_level(lv: LevelModule, to: int) -> void:
	var need := float(lv.rules().total_for(to)) - lv.xp
	if need > 0.0:
		lv.gain(need / lv.mult() + 0.001, &"test")


## Take the first general card of every pick until the pick on show is an own-card slot (or nothing is owed).
## Returns the kinds walked past
static func _walk(run: RunState) -> Array[String]:
	var lv := LevelModule.of(run)
	var out: Array[String] = []
	for _i in 200:
		if lv.pending() <= 0 or String(P07FaithlessRun.slot(run)["kind"]) == F.K_SLOT:
			break
		out.append(String(P07FaithlessRun.slot(run)["kind"]))
		if P07FaithlessRun.pick_generic(lv, 0) == &"":
			break
	return out


static func run_source(t: TestCase) -> void:
	t.begin("P07-L1-04 · 无信来源：只认出发时明确选的「无信者」；没选过、奉神、拜访、教程、别的角色、旧档都不猜")
	var c := _content()
	var run := _faithless(c)
	if run == null:
		t.check(false, "明确无信的安德烈乌斯开得了局")
		return
	t.eq(run.selected_faith, &"", "出发后不奉神")
	t.eq([int(run.faithless_run.get("v", 0)), bool(run.faithless_run.get("declared", false))], [1, true], "出征身份记下：明确无信")
	t.eq(P07FaithlessRun.why(run), "", "这一趟算无信的安德烈乌斯")
	t.check(P07FaithlessChoice.has_system(run, "01P2") and P07FaithlessChoice.has_system(run, "01S2"), "求饶在这一局里（谈判、讨个价有用武之地）")
	# never picked
	var f2 := _flow(c)
	var plain := _begin(c, f2)
	t.eq([bool(plain.faithless_run.get("declared", true)), P07FaithlessRun.why(plain)], [false, F.F_UNDECLARED], "从没选过（字段是默认空）：不算无信")
	# a god picked after the faithless pick
	var f3 := _flow(c, &"brute")
	f3.choose_god(&"")
	var god_ok := f3.choose_god(&"brute")
	var godly := _begin(c, f3)
	t.check(god_ok and godly.selected_faith == &"brute", "后来改选了蛮神，出发奉蛮神")
	t.eq([bool(godly.faithless_run.get("declared", true)), P07FaithlessRun.why(godly)], [false, F.F_FAITH], "奉神：不算无信，旗子也拔掉了")
	t.eq(f3.meta.flag(P07FaithlessRun.FLAG), 0, "选神那一下把无信旗拔掉")
	# a temple visit locks the next run to that god
	var f4 := _flow(c, &"brute")
	f4.choose_god(&"")
	f4.meta.visiting = &"brute"
	var visit := _begin(c, f4)
	t.eq([visit.selected_faith, bool(visit.faithless_run.get("declared", true))], [&"brute", false], "拜访着的神：出发奉祂，不算无信")
	# another character
	var f5 := _flow(c)
	f5.choose_god(&"")
	var marcus := _begin(c, f5, &"marcus")
	t.eq([bool(marcus.faithless_run.get("declared", false)), P07FaithlessRun.why(marcus)], [true, F.F_OTHER], "马库斯明确无信：没有这组专属牌")
	# tutorial / faith not open
	t.eq([P07FaithlessRun.declared(f5.meta, &"", true, true), P07FaithlessRun.declared(f5.meta, &"", false, false),
		P07FaithlessRun.declared(f5.meta, &"", true, false)], [false, false, true], "教程章、存档里还没有信仰：不算；正式章、信仰开着：算")
	# older save: no record
	var d := run.to_dict()
	d.erase("faithless_run")
	var old := RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)
	t.eq([old.faithless_run, P07FaithlessRun.why(old)], [{}, P07FaithlessRun.R_OLD], "旧档没有这一键：不猜，专属牌位不开")
	t.eq([P07FaithlessRun.restore("x"), P07FaithlessRun.restore({"v": 9, "declared": true}), P07FaithlessRun.restore({"v": 1.0, "declared": true, "chosen": ["01P1", "01P2", "01P2"]})["chosen"]],
		[{}, {}, ["01P2"]], "坏档 / 不认识的版本：当没有记录；没接进实局的牌和重复的不读回")
	P07FaithlessRun.start(run, false)
	t.eq(bool(run.faithless_run["declared"]), true, "已经记下的出征身份不被改写")
	var back := RunState.from_dict(run.to_dict(), run.chapter, run.items, run.enemies, run.sets)
	t.eq(JSON.stringify(back.faithless_run), JSON.stringify(run.faithless_run), "存读往返：记录逐字相同")
	var d0 := plain.to_dict()
	plain.faithless_run = {}
	t.check(not plain.to_dict().has("faithless_run") and d0.has("faithless_run"), "没有记录不写键（旧局存档逐字不变）")
	Support.cleanup(PREFIX)


static func run_slots(t: TestCase) -> void:
	t.begin("P07-L1-04 · 真实质变位：开局位照原样；6 级质变位出两张专属牌 + 原通用回退；一位一张，选了占位；12 级选通用不补发；18 级拿剩下那张；24 级都拿完只剩通用")
	var c := _content()
	var run := _faithless(c)
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	t.eq(String(P07FaithlessRun.slot(run)["kind"]), F.K_OPENING, "开局那次质变：照原样，不给专属牌")
	t.eq(P07FaithlessRun.shown(run), [] as Array[String], "开局位不摆专属牌")
	_walk(run)
	_to_level(lv, 6)
	var past := _walk(run)
	t.check(not past.is_empty() and past.all(func(k): return k == F.K_NORMAL), "升到 6 级：先选完 2～6 级的普通牌（%s）" % [past])
	var st := P07FaithlessRun.slot(run)
	t.eq([String(st["kind"]), int(st["level"]), bool(st["open"])], [F.K_SLOT, 6, true], "6 级质变位开专属牌")
	t.eq(P07FaithlessRun.shown(run), ["01P2", "01S2"] as Array[String], "只摆接进实局的两张：谈判、讨个价")
	var general := lv.offer()
	t.eq(general.size(), lv.rules().choices, "原通用回退照摆 %d 张" % lv.rules().choices)
	var qd := lv.qual_done
	var left := lv.pending()
	t.eq(P07FaithlessRun.take(run, "01P1"), F.X_CARD, "没接进实局的牌拿不了")
	t.eq(P07FaithlessRun.take(run, "01P2"), "", "拿谈判")
	t.eq([lv.qual_done, lv.pending(), lv.offer_ids.size()], [qd + 1, left - 1, 0], "占掉这一个质变位，摆着的通用牌撤掉")
	t.eq(P07FaithlessRun.chosen(run), ["01P2"] as Array[String], "记下谈判")
	t.check(P07FaithlessRun.holds(run, "01P2") and not P07FaithlessRun.holds(run, "01S2"), "持有谈判，没有讨个价")
	t.eq(P07FaithlessRun.take(run, "01S2"), F.X_NOT_SLOT, "同一位不能再拿第二张")
	_to_level(lv, 12)
	_walk(run)
	t.eq(P07FaithlessRun.shown(run), ["01S2"] as Array[String], "12 级：只剩讨个价可选")
	var got := P07FaithlessRun.pick_generic(lv, 0)
	t.check(got != &"" and not P07FaithlessRun.chosen(run).has("01S2"), "12 级选通用牌 %s" % got)
	var rows := P07FaithlessRun.slots(run)
	t.eq(rows.map(func(r): return [int(r["level"]), bool(r["card"])]), [[6, true], [12, false]], "本趟记录：6 级专属、12 级通用")
	_to_level(lv, 18)
	_walk(run)
	t.eq(P07FaithlessRun.shown(run), ["01S2"] as Array[String], "通用位不补发：18 级照常只给讨个价这一张")
	t.eq(P07FaithlessRun.take(run, "01S2"), "", "18 级拿讨个价")
	_to_level(lv, 24)
	_walk(run)
	var full := P07FaithlessRun.slot(run)
	t.eq([String(full["kind"]), bool(full["open"]), String(full["reason"])], [F.K_SLOT, false, F.S_ALL_TAKEN], "24 级：能接的都拿完，只剩通用牌")
	t.check(P07FaithlessRun.pick_generic(lv, 0) != &"", "24 级照原样选通用牌")
	t.eq(P07FaithlessRun.slots(run).size(), 3, "没开专属牌的位不记")
	Support.cleanup(PREFIX)


static func run_order_and_jump(t: TestCase) -> void:
	t.begin("P07-L1-04 · 连升逐笔：一次从 1 级升到 13 级，6、12 两位分别结算、各取一张；先讨个价后谈判同样可行；跳过只用掉这一位")
	var c := _content()
	var run := _faithless(c)
	if run == null:
		t.check(false, "开局")
		return
	var lv := LevelModule.of(run)
	_walk(run)
	_to_level(lv, 13)
	t.check(lv.level() >= 13, "一次升到 %d 级" % lv.level())
	_walk(run)
	t.eq(int(P07FaithlessRun.slot(run)["level"]), 6, "先到 6 级那一位")
	t.eq(P07FaithlessRun.take(run, "01S2"), "", "先拿讨个价")
	_walk(run)
	var st := P07FaithlessRun.slot(run)
	t.eq([int(st["level"]), bool(st["open"])], [12, true], "再到 12 级那一位，照样开")
	t.eq(P07FaithlessRun.shown(run), ["01P2"] as Array[String], "12 级只剩谈判")
	t.eq(P07FaithlessRun.take(run, "01P2"), "", "再拿谈判")
	t.eq(P07FaithlessRun.chosen(run), ["01S2", "01P2"] as Array[String], "两张都在，先后照拿的顺序")
	_walk(run)
	t.eq(lv.pending(), 0, "剩下的普通牌选完，不多欠")
	# a skip on a slot (the pantheon gives skips; constructed here)
	var run2 := _faithless(c)
	var lv2 := LevelModule.of(run2)
	run2.faith_skips = 1
	_walk(run2)
	_to_level(lv2, 6)
	_walk(run2)
	t.check(P07FaithlessRun.skip(lv2), "6 级那一位真实跳过")
	t.eq([P07FaithlessRun.chosen(run2), P07FaithlessRun.slots(run2).map(func(r): return String(r["took"]))], [[] as Array[String], [""]], "跳过：不补发，记一笔空")
	Support.cleanup(PREFIX)


static func run_closed(t: TestCase) -> void:
	t.begin("P07-L1-04 · 不开专属牌的：没明确无信、额外位（献祭换来的）、后来奉了神（牌暂停）、读档回来")
	var c := _content()
	var f := _flow(c)
	var plain := _begin(c, f)
	var lv := LevelModule.of(plain)
	_walk(plain)
	_to_level(lv, 6)
	_walk(plain)
	var st := P07FaithlessRun.slot(plain)
	t.eq([String(st["kind"]), bool(st["open"]), String(st["reason"])], [F.K_SLOT, false, F.F_UNDECLARED], "没明确无信：6 级位照原样")
	t.check(bool(lv.current_pick().get("generic", false)), "原通用回退（无信者多选一张通用牌）照旧")
	t.eq(P07FaithlessRun.take(plain, "01P2"), F.F_UNDECLARED, "拿不了专属牌")
	var run := _faithless(c)
	var lv2 := LevelModule.of(run)
	_walk(run)
	_to_level(lv2, 6)
	_walk(run)
	lv2.god_state[LevelModule.SACRIFICE_DUE] = 1
	lv2.offer_ids.clear()
	t.eq([String(P07FaithlessRun.slot(run)["kind"]), P07FaithlessRun.shown(run)], [F.K_EXTRA, [] as Array[String]], "献祭换来的额外位：照原样，不给专属牌")
	lv2.god_state.erase(LevelModule.SACRIFICE_DUE)
	lv2.offer_ids.clear()
	t.eq(P07FaithlessRun.take(run, "01P2"), "", "回到 6 级位拿谈判")
	var text := RunSave.to_text(run)
	var back := RunSave.from_text(text, run.items, run.enemies, run.sets)
	t.check(back != null and P07FaithlessRun.holds(back, "01P2") and P07FaithlessRun.why(back) == "", "读档回来：还是无信、还持有谈判")
	t.eq([JSON.stringify(back.faithless_run), JSON.stringify(P07FaithlessRun.slot(back))], [JSON.stringify(run.faithless_run), JSON.stringify(P07FaithlessRun.slot(run))],
		"存读往返：记录和这一位的判定相同")
	run.select_faith(&"brute")
	t.eq([P07FaithlessRun.why(run), P07FaithlessRun.holds(run, "01P2"), P07FaithlessRun.chosen(run)], [F.F_FAITH, false, ["01P2"] as Array[String]],
		"后来奉了神：牌暂停（记录留着）")
	Support.cleanup(PREFIX)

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
	var f := _faithless_flow(c)
	return f.run if f != null else null


static func _faithless_flow(c: TestSupport.Content) -> GameFlow:
	var f := _flow(c)
	if not f.choose_god(&""):
		return null
	return f if _begin(c, f) != null else null


## A faithless Andreus who took [param cards] on the real slots 6, 12, ... in this order; 2000 coins; a lost fight on
## the scale (the real offer), its total set to [param price] when > 0 (constructed: the card's hand numbers)
static func _holder(c: TestSupport.Content, cards: Array, price: int = 0) -> GameFlow:
	var f := _faithless_flow(c)
	if f == null:
		return null
	var run := f.run
	var lv := LevelModule.of(run)
	var at := 6
	_walk(run)
	for cid in cards:
		_to_level(lv, at)
		_walk(run)
		P07FaithlessRun.take(run, String(cid))
		at += 6
	_walk(run)
	run.wallet.earn(2000)
	run.hooks.register(&"player_spec", func() -> CombatantSpec: return BattleCompiler.compile_board(null))
	var node := CS._battle_node(run)
	run.events.pending_battle = {"node": node.id, "type": "battle", "content": node.content.duplicate(true), "kind": "node"}
	f.start_battle()
	f.resume()
	if price > 0 and not run.events.pending_ransom.is_empty():
		run.events.pending_ransom["price"] = price
	return f


static func _knife(c: TestSupport.Content) -> ItemInstance:
	return ItemInstance.create(c.items.get_def(&"knife"))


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


## 十张专属牌里去掉拿过的（表序）
## 摆出来的正好三张，都在能拿的里面，再问一次不变
static func _three(run: RunState) -> bool:
	var got := P07FaithlessRun.shown(run)
	return got.size() == 3 and got == P07FaithlessRun.shown(run) and got.all(func(c: String) -> bool: return P07FaithlessRun.open_cards(run).has(c))


static func _rest(taken: Array) -> Array[String]:
	var out: Array[String] = []
	for cid in P07AndreusTen.LIVE:
		if not taken.has(cid) and (not P07AndreusTen.AFTER.has(cid) or taken.has(P07AndreusTen.AFTER[cid])):     # 识货：眼力之后才有
			out.append(cid)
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
	t.eq([P07FaithlessRun.restore("x"), P07FaithlessRun.restore({"v": 9, "declared": true}), P07FaithlessRun.restore({"v": 1.0, "declared": true, "chosen": ["01S9", "01P2", "01P2"]})["chosen"]],
		[{}, {}, ["01P2"]], "坏档 / 不认识的版本：当没有记录；表外的牌（十张都接上了）和重复的不读回")
	P07FaithlessRun.start(run, false)
	t.eq(bool(run.faithless_run["declared"]), true, "已经记下的出征身份不被改写")
	var back := RunState.from_dict(run.to_dict(), run.chapter, run.items, run.enemies, run.sets)
	t.eq(JSON.stringify(back.faithless_run), JSON.stringify(run.faithless_run), "存读往返：记录逐字相同")
	var d0 := plain.to_dict()
	plain.faithless_run = {}
	t.check(not plain.to_dict().has("faithless_run") and d0.has("faithless_run"), "没有记录不写键（旧局存档逐字不变）")
	Support.cleanup(PREFIX)


static func run_slots(t: TestCase) -> void:
	t.begin("P07-L1-04 · 真实质变位：开局位照原样；6 级质变位出十张专属牌 + 原通用回退；一位一张，选了占位；12 级选通用不补发；18、24、30 级接着拿")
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
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest([]), true], "十张专属牌都摆，随机摆三张")
	var general := lv.offer()
	t.eq(general.size(), lv.rules().choices, "原通用回退照摆 %d 张" % lv.rules().choices)
	var qd := lv.qual_done
	var left := lv.pending()
	t.eq(P07FaithlessRun.take(run, "01S9"), F.X_CARD, "表里没有的牌拿不了")
	t.eq(P07FaithlessRun.take(run, "01P2"), "", "拿谈判")
	t.eq([lv.qual_done, lv.pending(), lv.offer_ids.size()], [qd + 1, left - 1, 0], "占掉这一个质变位，摆着的通用牌撤掉")
	t.eq(P07FaithlessRun.chosen(run), ["01P2"] as Array[String], "记下谈判")
	t.check(P07FaithlessRun.holds(run, "01P2") and not P07FaithlessRun.holds(run, "01S2"), "持有谈判，没有讨个价")
	t.eq(P07FaithlessRun.take(run, "01S2"), F.X_NOT_SLOT, "同一位不能再拿第二张")
	_to_level(lv, 12)
	_walk(run)
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest(["01P2"]), true], "12 级：拿走谈判后剩九张可选，随机摆三张")
	var got := P07FaithlessRun.pick_generic(lv, 0)
	t.check(got != &"" and not P07FaithlessRun.chosen(run).has("01S2"), "12 级选通用牌 %s" % got)
	var rows := P07FaithlessRun.slots(run)
	t.eq(rows.map(func(r): return [int(r["level"]), bool(r["card"])]), [[6, true], [12, false]], "本趟记录：6 级专属、12 级通用")
	_to_level(lv, 18)
	_walk(run)
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest(["01P2"]), true], "通用位不补发：18 级照常给这九张，随机摆三张")
	t.eq(P07FaithlessRun.take(run, "01S2"), "", "18 级拿讨个价")
	_to_level(lv, 24)
	_walk(run)
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest(["01P2", "01S2"]), true], "24 级：拿走讨个价后剩八张，随机摆三张")
	t.eq(P07FaithlessRun.take(run, "01P1"), "", "24 级拿先手准备")
	_to_level(lv, 30)
	_walk(run)
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest(["01P2", "01S2", "01P1"]), true], "30 级：拿走先手准备后剩七张，随机摆三张")
	t.eq(P07FaithlessRun.take(run, "01S4"), "", "30 级拿 01S4")
	t.eq(P07FaithlessRun.chosen(run), ["01P2", "01S2", "01P1", "01S4"] as Array[String], "四张接进实局的牌按拿的先后都记下")
	t.eq(P07FaithlessRun.slots(run).size(), 5, "五个质变位各记一笔（12 级那笔是通用牌）")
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
	t.eq([P07FaithlessRun.open_cards(run), _three(run)], [_rest(["01S2"]), true], "12 级：拿走讨个价后剩九张，随机摆三张")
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


static func run_ransom_ways(t: TestCase) -> void:
	t.begin("P07-L1-04 · A1 求饶四种用法（原价 100、托盘一件刀）：无牌、只谈判、只讨个价、两张都用，各补多少金；讨个价那两种各耗一次偷袭；钱包、实物唯一去向、休息补次")
	var c := _content()
	t.eq([0, 1, 2, 3].map(func(k): return int(F.offer_quote(100, [40], k % 2 == 1, k >= 2)["due"])), [60, 40, 20, 0], "卡上手算：原价 100、托盘 40：补 60、40、20、0")
	var v := 0
	var rows: Array = []
	var want: Array = []
	for way in [[[], false], [["01P2"], false], [["01S2"], true], [["01P2", "01S2"], true]]:
		var f := _holder(c, way[0], 100)
		if f == null or f.run.events.pending_ransom.is_empty():
			t.check(false, "开出天平（%s）" % [way[0]])
			return
		var run := f.run
		var knife := _knife(c)
		v = run.events.ransom_value_of(knife)
		var neg := mini(floori(v / 2.0), 25) if (way[0] as Array).has("01P2") else 0
		var off := 40 if bool(way[1]) else 0
		want.append([maxi(0, 100 - v - neg - off), 1 if bool(way[1]) else 0])
		var q := P07FaithlessRun.quote(run, [knife], bool(way[1]))
		var m0 := run.wallet.balance
		var a0 := run.skills.uses_of(&"ambush")
		var why := f.pay_ransom(int(q.get("due", 100 - v)), [knife], P07FaithlessRun.stamp(q) if not q.is_empty() else {})
		rows.append([m0 - run.wallet.balance, a0 - run.skills.uses_of(&"ambush")])
		t.check(why == "" and run.events.pending_ransom.is_empty(), "%s：成交（%s）" % [way[0], why])
		if bool(way[1]):
			t.eq(P07FaithlessRun._list(run, "haggled").size(), 1, "讨个价记在这一回上")
			run.skills.on_rest()
			t.eq(run.skills.uses_of(&"ambush"), a0, "休息点补回 1 次，下一战照常能偷袭")
	t.eq(rows, want, "刀估 %d：手算各补多少、耗几次偷袭（无牌 / 只谈判 / 只讨个价 / 两张都用）" % v)
	Support.cleanup(PREFIX)


static func run_ransom_guard(t: TestCase) -> void:
	t.begin("P07-L1-04 · 天平的身份与一次成交：同一张天平一个事件号（合并、存读不变）；换物后旧确认被拒、什么都不动；已抵足不能讨价、自动关；次数不足；重复确认；拒绝不扣次")
	var c := _content()
	var f := _holder(c, ["01P2", "01S2"])
	if f == null or f.run.events.pending_ransom.is_empty():
		t.check(false, "开出天平")
		return
	var run := f.run
	var id := P07FaithlessRun.event_id(run)
	t.eq([id, P07FaithlessRun.event_id(run)], ["r1", "r1"], "第一次读天平给事件号，再读不变")
	var price0 := int(run.events.pending_ransom["price"])
	var node := run.events.ransom_node()
	run.events._offer_ransom(node, &"battle", node.content, 1)
	t.check(int(run.events.pending_ransom["price"]) > price0 and P07FaithlessRun.event_id(run) == id, "又输一场合并到同一张天平：原总报价相加，事件号不变")
	var back := RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets)
	t.eq([P07FaithlessRun.event_id(back, false), int(back.events.pending_ransom["price"]), P07FaithlessRun.chosen(back)], [id, int(run.events.pending_ransom["price"]), ["01P2", "01S2"] as Array[String]],
		"读档回来：同一个事件号、同一个合并原价、两张牌都在")
	var k1 := _knife(c)
	var q := P07FaithlessRun.quote(run, [k1], true)
	t.check(bool(q["haggle"]) and int(q["saving"]) > 0, "讨个价有资格：少付 %d 金" % int(q.get("saving", 0)))
	var m0 := run.wallet.balance
	var a0 := run.skills.uses_of(&"ambush")
	var k2 := _knife(c)
	var stale := f.pay_ransom(int(q["due"]), [k1, k2], P07FaithlessRun.stamp(q))
	t.eq([stale, run.wallet.balance, run.skills.uses_of(&"ambush"), run.events.pending_ransom.is_empty()], [P07FaithlessRun.tx("stale"), m0, a0, false],
		"托盘换了以后的旧确认：拒绝，钱、次数、天平都不动")
	var price := int(run.events.pending_ransom["price"])
	var many: Array = []
	while P07FaithlessRun._owed(run, many, false) > 0 and many.size() < 200:
		many.append(_knife(c))
	t.eq(P07FaithlessRun.haggle_why(run, many), F.H_COVERED, "托盘已抵足：不能讨价（%d 件）" % many.size())
	var covered := P07FaithlessRun.quote(run, many, true)
	t.eq([bool(covered["haggle"]), int(covered["due"])], [false, 0], "开着也自动不算：不交偷袭")
	run.skills.uses_left["ambush"] = 0
	t.eq(P07FaithlessRun.haggle_why(run, [k1]), F.H_NO_AMBUSH, "偷袭用完：不能讨价")
	run.skills.uses_left["ambush"] = a0
	var good := P07FaithlessRun.quote(run, [k1], true)
	t.eq(f.pay_ransom(int(good["due"]), [k1], P07FaithlessRun.stamp(good)), "", "按当前天平确认：成交")
	t.eq([m0 - run.wallet.balance, a0 - run.skills.uses_of(&"ambush"), P07FaithlessRun._list(run, "paid"), P07FaithlessRun._list(run, "haggled")],
		[int(good["due"]), 1, [id], [id]], "只付剩余应付、只扣 1 次偷袭，这一回记一次")
	t.ne(f.pay_ransom(0, [k1], P07FaithlessRun.stamp(good)), "", "重复确认：没有等着的天平")
	t.eq(run.skills.uses_of(&"ambush"), a0 - 1, "重复确认不再扣次")
	t.check(price > 0, "原总报价 %d" % price)
	# refusing spends nothing
	var g := _holder(c, ["01S2"])
	var a1 := g.run.skills.uses_of(&"ambush")
	P07FaithlessRun.quote(g.run, [_knife(c)], true)
	g.refuse_ransom()
	t.eq([g.run.skills.uses_of(&"ambush"), P07FaithlessRun._list(g.run, "haggled")], [a1, []], "不求饶：讨个价不扣次")
	Support.cleanup(PREFIX)


static func run_ransom_a3(t: TestCase) -> void:
	t.begin("P07-L1-04 · A3 判定口径（1T 9fbddaa9e）：报价 30、谈判在手、单件 18 → 讨价少付 5；再加一件 18 → 已抵足、讨价不省钱；同价只算先放的那一件")
	t.eq([int(F.offer_quote(30, [18], true, false)["due"]), int(F.offer_quote(30, [18], true, true)["due"])], [5, 0], "单件 18：不讨价补 5，讨价补 0（少付 5）")
	t.eq([int(F.offer_quote(30, [18, 18], true, false)["due"]), int(F.offer_quote(30, [18, 18], true, true)["due"])], [0, 0], "两件 18：本来就抵足，讨价少付 0")
	var c := _content()
	var f := _holder(c, ["01P2"])
	if f == null or f.run.events.pending_ransom.is_empty():
		t.check(false, "开出天平")
		return
	var a := _knife(c)
	var b := _knife(c)
	t.eq([P07FaithlessRun.neg_uid(f.run, [a, b]), P07FaithlessRun.neg_uid(f.run, [b, a])], [a.uid, b.uid], "同价两件：谈判算先放上托盘的那一件")
	Support.cleanup(PREFIX)


static func run_live(t: TestCase) -> void:
	t.begin("LIVE-ANDREUS-01 · 正式可用：没动过设置的明确无信安德烈乌斯有十牌和它们要的偷袭、偷取、侦察；别的出发没有；旧接法时的存档从空账接手")
	var c := _content()
	var sys := func(r: RunState) -> Array: return [P07EncounterActions.on(r), P07TheftSettlement.on(r), P07AndreusTen.on(r)]
	var f := _faithless_flow(c)
	t.eq(GameSettings.P07_SWITCHES.filter(func(k: String) -> bool: return bool(f.settings.get(k))), [], "三个试摆开关都没开")
	var run := f.run
	t.eq(sys.call(run), [true, true, true], "明确无信的安德烈乌斯：三样都接上")
	t.eq(P07FaithlessRun.WIRED.filter(func(cid: String) -> bool: return not P07AndreusTen.AFTER.has(cid) and not P07AndreusTen.has_system(run, cid)), [], "十张牌要的玩法本趟都有")
	t.eq(sys.call(_begin(c, _flow(c))), [false, false, false], "没点「无信者」的安德烈乌斯：照旧没有")
	var g := _flow(c, &"brute")
	g.choose_god(&"brute")
	t.eq(sys.call(_begin(c, g)), [false, false, false], "奉蛮神的安德烈乌斯：照旧没有")
	var m := _flow(c)
	m.choose_god(&"")
	t.eq(sys.call(_begin(c, m, &"marcus")), [false, false, false], "明确无信的马库斯：照旧没有")
	# 构造：旧接法时的存档 = 只有无信记录和牌号，另有旧抢先的记号
	run.faithless_run["chosen"] = ["01P4", "01S1"]
	var d := run.to_dict()
	for k in ["encounter_actions", "theft_settlement", "andreus_ten"]:
		d.erase(k)
	d["andreus_rush"] = {"marks": {"3": [1, 2]}}
	var old := RunState.from_dict(d, run.chapter, run.items, run.enemies, run.sets)
	t.eq([sys.call(old), P07FaithlessRun.chosen(old)], [[true, true, true], ["01P4", "01S1"] as Array[String]], "旧档：牌号读回，三样从空账接手")
	t.eq([old.andreus_ten["foes"], old.to_dict().has("andreus_rush")], [{}, false], "旧档：不搬旧暗记，旧键不再写")
	t.check(P07AndreusTen.holds(old, "01P4") and P07AndreusTen.holds(old, "01S1"), "旧档：两张牌照用")
	old.select_faith(&"brute")
	t.check(not P07AndreusTen.holds(old, "01P4") and not P07AndreusTen.holds(old, "01S1"), "改奉一位神：两张牌停用")
	Support.cleanup(PREFIX)

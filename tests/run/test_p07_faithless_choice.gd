## P07-1T the faithless Andreus picks his own character cards at the normal qual slots ([P07FaithlessChoice]) on a
## real new run: who may (explicit faithless only), which pick is a slot (6 / 12 / 18 / 24 / 30, not the opening one,
## not repicks), one card a slot and five a trip, the real generic fallback; the eight rows (passives / event cards,
## rules only, hidden without the system); the three paths; the ransom against the real offer and payment: 01P2 layers
## (accepted, deduped, retroactive, at most 3, the current payment only later), 01S2 once an event, -15 %, at least 1
## coin, the higher one never both, not free / core; refusing, short, paying twice; save / load mid-event, a bad save,
## the constructed chapter change and pause; faith change refused; the sample, uid counter, random stream untouched.
extends RefCounted

const F := preload("res://core/run/faith/p07_faithless_choice.gd")
const TOOL := preload("res://tools/p07/p07_faithless_choice.gd")
const J := preload("res://tools/p07/earth_convert.gd")


static func _session(src: RunState, declared: bool = true) -> P07FaithlessChoice:
	var s := F.new(src, declared)
	s.start()
	return s


## Advance to the next slot and take [param cid] there
static func _slot_take(s: P07FaithlessChoice, cid: String) -> String:
	s.advance()
	return String(s.take_card(cid)["reason"])


## One ransom on the copy, paid ([param haggle] = with the haggle); returns the paid quote ({} = not paid)
static func _ransom(s: P07FaithlessChoice, haggle: bool = false) -> Dictionary:
	if String(s.open_event()["reason"]) != "":
		return {}
	if haggle:
		s.set_haggle(true)
	var got := s.pay()
	return got["quote"] if String(got["reason"]) == "" else {}


## Save-round-trip safe compare (ints read back as floats)
static func _norm(d: Variant) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)))


static func _states(s: P07FaithlessChoice) -> Dictionary:
	var out := {}
	for row in s.card_rows():
		out[String(row["id"])] = String(row["state"])
	return out


static func run_rules(t: TestCase) -> void:
	t.begin("P07-1T · 八张牌与报价：表序 01P1～01P4、01S1～01S4，只接谈判和讨个价；谈判每层 8%、最多 3 层；讨个价 15%、最低 1 金；取高不相加；折扣向下取整；免单不打折")
	t.eq(F.card_ids(), ["01P1", "01P2", "01P3", "01P4", "01S1", "01S2", "01S3", "01S4"] as Array[String], "八个编号按表序")
	t.eq(F.card_ids().map(func(c): return F.kind_of(c)), [F.PASSIVE, F.PASSIVE, F.PASSIVE, F.PASSIVE, F.SPECIAL, F.SPECIAL, F.SPECIAL, F.SPECIAL], "前四张局内被动，后四张事件特殊")
	t.eq(F.card_ids().filter(func(c): return F.wired(c)), ["01P2", "01S2"], "只有谈判和讨个价接进演练")
	var cases := [
		[30, 0, false, 30, F.Q_NONE], [30, 1, false, 28, F.Q_NEG], [30, 2, false, 26, F.Q_NEG], [30, 3, false, 23, F.Q_NEG],
		[30, 7, false, 23, F.Q_NEG], [30, 0, true, 26, F.Q_HAGGLE], [30, 1, true, 26, F.Q_HAGGLE], [30, 2, true, 26, F.Q_NEG],
		[30, 3, true, 23, F.Q_NEG], [100, 1, true, 85, F.Q_HAGGLE], [100, 2, true, 84, F.Q_NEG], [7, 0, true, 6, F.Q_HAGGLE],
		[1, 0, true, 1, F.Q_HAGGLE], [1, 3, false, 1, F.Q_NEG], [0, 0, true, 0, F.Q_NONE], [0, 3, false, 0, F.Q_NONE],
	]
	for c in cases:
		var q := F.quote(int(c[0]), int(c[1]), bool(c[2]))
		t.eq([int(q["pay"]), String(q["used"]), int(q["base"]) - int(q["pay"]) == int(q["off"])], [int(c[3]), String(c[4]), true],
			"原价 %d、谈判 %d 层、讨个价 %s → 应付 %d（%s）" % [c[0], c[1], c[2], c[3], c[4]])
	var bad: Array = []
	for base in range(0, 301):
		for n in 4:
			var both := int(F.quote(base, n, true)["pay"])
			var best := mini(int(F.quote(base, n, false)["pay"]), int(F.quote(base, 0, true)["pay"]))
			var summed := maxi(0, base - floori(float(base * (n * F.NEG_PCT + F.HAGGLE_PCT)) / 100.0))
			if both != best or (base > 0 and both < 1) or (base > 20 and both <= summed and summed != best):
				bad.append([base, n, both, best])
	t.eq(bad, [], "原价 0～300 × 谈判 0～3 层：两张都有 = 两种单用里便宜的那个，有价时至少 1 金，从不按相加算")


static func run_who(t: TestCase) -> void:
	t.begin("P07-1T · 谁能拿专属牌：真实新局的安德烈乌斯、不奉神、明确无信才行；没明确选、奉了神、教程章、别的角色、暂停都不行")
	var src := TOOL.make_sample()
	t.check(src != null and src.character_id == F.CHAR and src.selected_faith == &"", "样例：安德烈乌斯，没奉神")
	if src == null:
		return
	t.eq(F.faithless_why(src, true), "", "明确无信（演练给定）：能拿")
	t.eq(F.faithless_why(src, false), F.F_UNDECLARED, "局里只有「没选神」这一个字段：不给定就算没明确选")
	t.eq(F.faithless_why(null, true), F.F_UNDECLARED, "没有局：不算")
	var s := _session(src)
	s.run.selected_faith = &"earth"
	var why := F.faithless_why(s.run, true)
	t.check(why == (F.F_FAITH if s.run.active_faith_id() != &"" else F.F_LAPSED), "奉了大地（构造）：%s，跟神是否生效一致" % why)
	s.run.selected_faith = &""
	var keep := s.run.chapter
	var tut := s.run.chapter.duplicate() as ChapterDef
	tut.hidden_by_unlock = &"p07_1t_probe"
	s.run.chapter = tut
	t.eq(F.faithless_why(s.run, true), F.F_TUTORIAL, "教程章（构造的章定义副本）：不算")
	s.run.chapter = keep
	s.set_suspended(true)
	t.eq([s.faithless(), F.faithless_why(s.run, true)], [F.F_SUSPENDED, ""], "暂停（构造）：局本身仍无信，演练按暂停算")
	s.close()
	var m := TOOL.make_sample(&"marcus")
	t.check(m != null, "马库斯的真实新局开得出来")
	if m != null:
		t.eq(F.faithless_why(m, true), F.F_OTHER, "马库斯：没有这组牌")
		var o := _session(m)
		o.advance()
		t.eq([o.slot_now()["kind"], o.slot_now()["open"], o.slot_now()["reason"]], [F.K_SLOT, false, F.F_OTHER], "马库斯 6 级质变位：照原样，只给通用牌")
		t.eq(o.card_rows().filter(func(r): return String(r["state"]) == F.C_HIDDEN).size(), 8, "马库斯没有偷袭和求饶：八张都隐藏")
		t.eq(o.take_card(F.NEG)["reason"], F.X_CARD, "马库斯选谈判：拒绝")
		t.check(o.generic_ids().size() == 3 and String(o.take_generic(0)["reason"]) == "", "马库斯拿通用牌照常")
		o.close()
		m.dispose()
	src.dispose()


static func run_slots(t: TestCase) -> void:
	t.begin("P07-1T · 质变位：开局那一位照原样；6 / 12 / 18 / 24 / 30 级普通质变位给专属牌和真实通用牌，选了只占这一位；同级普通牌照常；不补位、不补偿；一趟最多五张；选完能演练的只给通用")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	var lv := s.practice_level()
	t.eq(F.pick_kind(lv)["kind"], F.K_OPENING, "开局：开局质变位，不给专属牌")
	t.eq(s.slot_now()["open"], false, "开局那一位不开专属牌")
	t.eq(s.take_card(F.NEG)["reason"], F.X_NOT_SLOT, "开局选谈判：拒绝")
	t.eq(lv.rules().qual_levels, [6, 12, 18, 24, 30], "质变位读牌表：6 / 12 / 18 / 24 / 30")
	var adv := s.advance()
	var kinds: Array = (adv["auto"] as Array).map(func(x): return String(x["kind"]))
	t.check(String(adv["reason"]) == "" and kinds.has(F.K_OPENING) and kinds.has(F.K_NORMAL) and not kinds.has(F.K_SLOT),
		"下一个质变位：路上的开局质变位、普通牌照原样拿第一张（%s）" % [kinds])
	var st := s.slot_now()
	t.eq([st["kind"], st["level"], st["open"]], [F.K_SLOT, 6, true], "停在 6 级质变位，专属牌开着")
	var states := _states(s)
	t.eq(states, {"01P1": F.C_RULES, "01P2": F.C_OPEN, "01P3": F.C_RULES, "01P4": F.C_RULES, "01S1": F.C_RULES, "01S2": F.C_OPEN, "01S3": F.C_RULES, "01S4": F.C_RULES},
		"八张：谈判、讨个价能选，六张只看规则")
	var gen := s.generic_ids()
	t.check(gen.size() == 3 and gen == s.generic_ids(), "同一位上的通用牌是真实发的三张，再看不重发（%s）" % [gen])
	t.eq(s.advance()["reason"], F.X_ON_SLOT, "在质变位上不能跳过去")
	t.eq(s.take_card("01P1")["reason"], F.X_CARD, "只看规则的牌不能选")
	t.eq(s.take_card("01X9")["reason"], F.X_CARD, "不认识的编号不能选")
	var done0 := lv.qual_done
	var nxt := s.preview(F.NEG)
	t.eq([nxt["layers"], s.record.chosen.size(), lv.qual_done], [0, 0, done0], "预览什么也不动")
	t.eq(s.take_card(F.NEG)["reason"], "", "6 级选谈判")
	t.eq([lv.qual_done, s.record.chosen, s.record.slots.size()], [done0 + 1, ["01P2"] as Array[String], 1], "只占这一个质变位，记下谈判")
	t.check(String(s.slot_now()["kind"]) != F.K_SLOT, "这一位用掉了（现在是 %s）" % s.slot_now()["kind"])
	t.eq(s.take_card(F.HAGGLE)["reason"], F.X_NOT_SLOT, "同一位不能再选第二张，不补偿")
	t.eq(_slot_take(s, F.NEG), F.X_CARD, "12 级：谈判已选，不能再选")
	t.eq(_states(s)["01P2"], F.C_TAKEN, "谈判一行写已选")
	t.eq(s.take_card(F.HAGGLE)["reason"], "", "12 级选讨个价")
	s.advance()
	st = s.slot_now()
	t.eq([st["level"], st["open"], st["reason"]], [18, false, F.S_ALL_TAKEN], "18 级：能演练的都选了，只给通用牌")
	t.check(_states(s).values().all(func(v): return v in [F.C_TAKEN, F.C_RULES]), "18 级：已选两张，其余只看规则")
	t.check(String(s.take_generic(0)["reason"]) == "" and not bool(s.record.slots[2]["card"]), "18 级拿通用牌，走真实选牌，记下这一位")
	s.advance()
	t.eq(s.take_generic(1)["reason"], "", "24 级拿通用牌")
	s.advance()
	t.eq(s.take_generic(2)["reason"], "", "30 级拿通用牌")
	t.eq(s.advance()["reason"], F.X_LAST, "30 级以后没有质变位了")
	t.eq(s.record.slots.map(func(x): return int(x["level"])), [6, 12, 18, 24, 30], "五个质变位各用一次，没有补位")
	t.eq(s.record.chosen.size(), 2, "专属牌两张")
	s.close()
	# skip / miss: no compensation; full at five
	var g := _session(src)
	g.advance()
	g.take_generic(0)
	g.advance()
	t.eq([g.slot_now()["level"], g.slot_now()["open"]], [12, true], "6 级拿了通用：12 级照常开")
	g.take_card(F.NEG)
	t.eq(g.take_card(F.HAGGLE)["reason"], F.X_NOT_SLOT, "6 级没拿专属，12 级也只能拿一张")
	g.close()
	var k6 := _session(src)
	k6.advance()
	t.eq(k6.skip_slot()["reason"], F.X_NO_SKIP, "没有跳过次数（样例没开）：真实跳过拒绝，这一位还在")
	t.eq([k6.slot_now()["level"], k6.slot_now()["open"]], [6, true], "跳过被拒：6 级位照旧")
	k6.run.faith_skips = 1
	t.eq(k6.skip_slot()["reason"], "", "构造一次跳过：真实跳过这一位")
	t.eq([k6.record.slots, k6.record.chosen.size(), k6.practice_level().skips_left()], [[{"level": 6, "took": "", "card": false}], 0, 0], "跳过：这一位用掉，什么也没拿")
	k6.advance()
	t.eq([k6.slot_now()["level"], k6.take_card(F.NEG)["reason"], k6.take_card(F.HAGGLE)["reason"]], [12, "", F.X_NOT_SLOT], "跳过不补偿：12 级仍只能拿一张")
	k6.close()
	var full := _session(src)
	full.record.chosen.assign(["01P1", "01P3", "01P4", "01S1", "01S3"])
	full.advance()
	t.eq([full.slot_now()["open"], full.slot_now()["reason"]], [false, F.S_FULL], "记录里已有五张（构造）：6 级只给通用")
	t.eq(full.take_card(F.NEG)["reason"], F.X_CARD, "满五张选谈判：拒绝")
	full.close()
	# repick / sacrifice: extra
	var a := _session(src)
	LevelModule.of(a.run).god_state[LevelModule.REPICK_BASE] = 1
	var k := F.pick_kind(a.practice_level())
	t.eq(k["kind"], F.K_EXTRA, "构造一次改信补选：额外的选牌，不算质变位")
	a.advance()
	t.eq([a.slot_now()["level"], a.slot_now()["open"]], [6, true], "补选照原样拿完，6 级质变位照常")
	a.close()
	var u := _session(src, false)
	u.advance()
	t.eq([u.slot_now()["open"], u.slot_now()["reason"]], [false, F.F_UNDECLARED], "没明确选无信：6 级照原样")
	t.check(_states(u).values().all(func(v): return v in [F.C_CLOSED, F.C_RULES]), "没明确选：能演练的两张写「这一位不给」")
	u.close()
	src.dispose()


static func run_paths(t: TestCase) -> void:
	t.begin("P07-1T · 三条路径（真实开局、真实开价和付款）：被动先、特殊先都跨两个质变位，两张牌一起影响后面的求饶；只取通用不打折")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var p := TOOL.path(src, [F.NEG, F.HAGGLE, "g"], [false, true, true])
	var rows: Array = p["rows"]
	var base := int((rows[0]["quote"] as Dictionary).get("base", 0))
	t.check(base > 0 and rows.all(func(r): return int(r["quote"]["base"]) == base), "每次开价都是真实的 %d 金" % base)
	t.eq(rows.map(func(r): return r["took"]), ["01P2", "01S2", String(rows[2]["took"])], "被动先：6 级谈判、12 级讨个价、18 级通用")
	t.eq(rows.map(func(r): return [int(r["quote"]["pay"]), String(r["quote"]["used"]), int(r["layers_after"])]),
		[[base, F.Q_NONE, 1], [int(F.quote(base, 1, true)["pay"]), F.Q_HAGGLE, 2], [int(F.quote(base, 2, true)["pay"]), F.Q_NEG, 3]],
		"被动先：第一场原价（当前付款只影响以后），第二场讨个价胜过 1 层，第三场 2 层谈判胜过讨个价")
	t.eq((p["session"] as P07FaithlessChoice).record.haggled.keys(), [String(rows[1]["event"])], "讨个价只算用在第二场")
	(p["session"] as P07FaithlessChoice).close()
	var q := TOOL.path(src, [F.HAGGLE, F.NEG, "g"], [true, true, true])
	rows = q["rows"]
	t.eq(rows.map(func(r): return [int(r["quote"]["pay"]), String(r["quote"]["used"]), int(r["layers_after"])]),
		[[int(F.quote(base, 0, true)["pay"]), F.Q_HAGGLE, 0], [int(F.quote(base, 1, true)["pay"]), F.Q_HAGGLE, 2], [int(F.quote(base, 2, true)["pay"]), F.Q_NEG, 3]],
		"特殊先：先讨价；12 级才选谈判，之前那一场无信期间成交也算一层")
	(q["session"] as P07FaithlessChoice).close()
	var gp := TOOL.path(src, ["g", "g", "g"], [true, true, true])
	rows = gp["rows"]
	t.eq(rows.map(func(x): return [int(x["quote"]["pay"]), bool(x["open"])]), [[base, true], [base, true], [base, true]], "只取通用：三场都原价，三位都还开着专属牌")
	t.eq((gp["session"] as P07FaithlessChoice).record.chosen.size(), 0, "只取通用：没有专属牌")
	(gp["session"] as P07FaithlessChoice).close()
	src.dispose()


static func run_ransom(t: TestCase) -> void:
	t.begin("P07-1T · 求饶：真实开价和付款；谈判按无信期间不同场次去重、追认、最多 3 层；讨个价每场一次、取消不扣；不求饶、钱不够、重复付都不算；核心和免单不讨价；暂停不计")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	t.eq(s.pay()["reason"], F.X_NO_EVENT, "没有求饶时付钱：拒绝")
	t.eq(s.open_event()["reason"], "", "开一场求饶（构造的败仗，真实开价）")
	var base := int(s.event["base"])
	t.eq(base, int(s.run.events.pending_ransom["price"]), "原价就是真实开价")
	t.eq(s.open_event()["reason"], F.X_EVENT_OPEN, "等着答复时不能再开一场")
	t.eq(s.advance()["reason"], F.X_EVENT_OPEN, "等着答复时不能往下走")
	t.eq(s.change_chapter()["reason"], F.X_EVENT_OPEN, "等着答复时不能换章")
	t.eq(s.haggle_why(), F.H_NOT_HELD, "没有讨个价")
	t.eq(s.set_haggle(true), F.H_NOT_HELD, "没有讨个价：开不了")
	var coins := s.run.wallet.balance
	t.eq(s.pay()["reason"], "", "付原价")
	t.eq([s.run.wallet.balance, s.record.paid.size(), s.run.events.pending_ransom.is_empty()], [coins - base, 1, true], "真实付款：扣钱、天平清空、记一场（没牌也记，无信期间）")
	t.check(s.run.events.pay_ransom(base) != "" and s.run.wallet.balance == coins - base, "再调一次真实付款：拒绝，钱不动")
	t.eq(s.pay()["reason"], F.X_NO_EVENT, "再按付钱：没有求饶")
	_ransom(s)
	t.eq(_slot_take(s, F.NEG), "", "选谈判")
	t.eq(s.layers(), 2, "追认：选之前无信期间成交的两场，立刻 2 层")
	s.open_event()
	var vit := s.run.vitality.current
	var paid0 := s.record.paid.size()
	t.eq(s.refuse()["reason"], "", "不求饶")
	t.check(s.record.paid.size() == paid0 and s.run.vitality.current <= vit and s.event.is_empty(), "不求饶：不算成交，体力照原样扣（%d → %d）" % [vit, s.run.vitality.current])
	t.eq(s.refuse()["reason"], F.X_NO_EVENT, "没有求饶时不求饶：拒绝")
	t.eq(_slot_take(s, F.HAGGLE), "", "选讨个价")
	s.open_event()
	t.eq(s.haggle_why(), "", "讨个价能用")
	t.eq([s.set_haggle(true), s.haggle_on, s.current_quote()["used"]], ["", true, F.Q_NEG], "2 层谈判 16% 胜过讨个价 15%：开着也按谈判")
	s.set_haggle(false)
	t.eq([s.haggle_on, s.record.haggled.size()], [false, 0], "取消讨个价：不扣")
	var short_by := s.run.wallet.balance
	s.run.wallet.spend(short_by, &"probe")
	t.eq(s.pay()["reason"], F.X_SHORT, "钱不够：拒绝")
	t.check(not s.event.is_empty() and not s.run.events.pending_ransom.is_empty() and s.record.paid.size() == paid0, "钱不够：求饶还在，什么也没记")
	s.run.wallet.earn(short_by, &"probe")
	s.set_haggle(true)
	var q := s.pay()
	t.eq([q["reason"], q["quote"]["used"], s.record.haggled.size()], ["", F.Q_NEG, 0], "按谈判付：讨个价没用上就不算用掉")
	t.eq(s.layers(), 3, "成交三场：3 层")
	_ransom(s)
	_ransom(s)
	t.eq([s.record.paid.size(), s.layers()], [5, 3], "成交五场：仍 3 层（最多）")
	# haggle once per event, free and core
	s.open_event()
	s.record.haggled[String(s.event["id"])] = true
	t.eq(s.haggle_why(), F.H_USED, "这一场已讨过价（构造的记录）：不能再讨")
	s.record.haggled.erase(String(s.event["id"]))
	s.event["base"] = 0
	t.eq(s.haggle_why(), F.H_FREE, "免单（构造）：不讨价")
	s.event["type"] = "core"
	s.event["base"] = base
	t.eq(s.haggle_why(), F.H_CORE, "核心处（构造）：不讨价")
	s.event["type"] = "battle"
	s.refuse()
	var core := -1
	for id in s.run.events.graph.node_ids():
		if s.run.events.graph.get_node(id).type == &"core":
			core = id
	t.check(core < 0 or String(s.open_event(core)["reason"]) == F.X_NO_OFFER, "核心点：真实开价本来就不开（%d）" % core)
	# pause
	s.set_suspended(true)
	s.open_event()
	t.eq([s.layers(), s.haggle_why(), int(s.current_quote()["pay"])], [0, F.H_PAUSED, base], "暂停（构造）：谈判 0 层、讨个价停用、按原价")
	var n := s.record.paid.size()
	s.pay()
	t.eq(s.record.paid.size(), n, "暂停期间成交不计")
	s.set_suspended(false)
	t.eq(s.layers(), 3, "恢复：层数照旧")
	t.eq(s.convert_to(&"earth")["reason"], F.X_LOCKED, "改信：正式无信者现在不能改")
	t.eq(s.run.selected_faith, &"", "改信被拒：神没变")
	s.close()
	t.eq([s.open_event()["reason"], s.pay()["reason"], s.start()["reason"]], [F.X_NO_TRIP, F.X_NO_TRIP, F.X_CLOSED], "关掉以后什么也做不了")
	src.dispose()


static func run_save(t: TestCase) -> void:
	t.begin("P07-1T · 存读与换章：只动演练副本；求饶等待中存读，同一场、同一价、讨个价开关都在；换章（构造）选过的牌和用过的位不变、不再发；坏档不变；旧记录没有成交史从现在算")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	_slot_take(s, F.NEG)
	_ransom(s)
	_slot_take(s, F.HAGGLE)
	s.open_event()
	s.set_haggle(true)
	var d := s.save()
	var o := F.new(src)
	t.eq(o.load_save(d)["reason"], "", "读回到新的演练里")
	t.eq([o.event, o.haggle_on, o.current_quote(), JSON.stringify(o.record.to_dict())], [s.event, true, s.current_quote(), JSON.stringify(s.record.to_dict())],
		"同一场求饶、同一价、讨个价开着、记录一样")
	t.eq(_norm(LevelModule.of(o.run).to_dict()), _norm(LevelModule.of(s.run).to_dict()), "等级和选牌状态一样")
	t.eq(o.pay()["quote"]["used"], F.Q_HAGGLE, "读回后付钱：讨个价用在这一场")
	t.eq(o.record.haggled.size(), 1, "读回那份记下讨个价")
	t.eq(s.record.haggled.size(), 0, "原来那份不受影响")
	t.eq(o.load_save({"run": "{bad", "record": "{}"})["reason"], F.X_BAD_SAVE, "坏档：读不回来")
	t.eq(o.record.haggled.size(), 1, "坏档：什么也没变")
	o.close()
	s.refuse()
	var lv_before := LevelModule.of(s.run).to_dict()
	t.eq(s.change_chapter()["reason"], "", "换章（构造：存档往返加章号）")
	t.eq([s.record.chapter, s.record.chosen, s.record.slots.map(func(x): return int(x["level"]))], [2, ["01P2", "01S2"] as Array[String], [6, 12]], "第 2 章：选过的牌、用过的位都在")
	t.eq(_norm(LevelModule.of(s.run).to_dict()), _norm(lv_before), "换章：等级和选牌状态不变")
	t.eq(s.take_card("01P1")["reason"], F.X_NOT_SLOT, "换章不重发质变位")
	s.open_event()
	t.check(String(s.event["id"]).begins_with("c2:"), "第 2 章的求饶编号另起（%s）" % s.event["id"])
	s.close()
	var bad := P07FaithlessChoice.Record.restore("nope")
	t.eq(bad.notes, ["bad_data"] as Array[String], "记录坏了：记一笔，空记录")
	var old := P07FaithlessChoice.Record.restore({"v": 1, "declared": true, "chosen": ["01P2", "01P2", "zz"]})
	t.eq([old.notes, old.chosen, old.paid.size()], [["no_history"] as Array[String], ["01P2"] as Array[String], 0], "旧记录：没有成交史从现在算，重复和不认识的牌去掉")
	src.dispose()


static func run_isolation(t: TestCase) -> void:
	t.begin("P07-1T · 隔离：整套走完（三位、四场求饶、存读、换章、关掉）样例局、物品编号、全局随机流、user:// 都不动")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var sig := TOOL.sample_sig(src)
	var uid0 := ItemInstance._next_uid
	var files := J.user_files()
	seed(20261217)
	var r0 := randi()
	seed(20261217)
	var s := _session(src)
	_slot_take(s, F.NEG)
	_ransom(s)
	_slot_take(s, F.HAGGLE)
	_ransom(s, true)
	s.load_save(s.save())
	s.change_chapter()
	s.advance()
	s.take_generic(0)
	_ransom(s, true)
	s.open_event()
	s.refuse()
	s.close()
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(TOOL.sample_sig(src), sig, "样例局不动（等级、随机、种子、神、钱、天平、体力）")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(J.user_files(), files, "user:// 下的文件不动")
	src.dispose()

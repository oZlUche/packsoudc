## P07-1T the faithless Andreus picks his own character cards at the normal qual slots ([P07FaithlessChoice]) on a
## real new run: who may (explicit faithless only), which pick is a slot (6 / 12 / 18 / 24 / 30, not the opening one,
## not repicks), one card a slot and five a trip, the real generic fallback, a real skip gives nothing back; the eight
## rows (passives / event cards, rules only, hidden without the system); the three paths; the ransom (12-16 revision)
## against the real offer, valuation and payment: the tray (the ransom screen's own rule), 01P2 counts the dearest
## tray item 1.5 times up to 25 % of the total, 01S2 gives one ambush use for 40 % once an event, all rounded down,
## no change; refusing, short, paying twice, merged offers, no ambush left; save / load mid-event, a bad save, the
## constructed chapter change and pause; faith change refused; the sample, uid counter, random stream untouched.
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


## One ransom on the copy with [param goods] (item ids) on the tray, paid ([param haggle] = with 01S2); returns the
## paid quote ({} = not paid)
static func _ransom(s: P07FaithlessChoice, haggle: bool = false, goods: Array = []) -> Dictionary:
	if String(s.open_event()["reason"]) != "":
		return {}
	for g in goods:
		s.put(TOOL.good_uid(s.run, g))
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
	t.begin("P07-1T · 八张牌与天平规则：表序 01P1～01P4、01S1～01S4，只接谈判和讨个价；谈判托盘最贵一件 1.5 倍、多抵封顶原总报价 25%；讨个价抵 40%；三处向下取整、相加、不找零；卡上手算 100 / 40 → 60、40、20、0")
	t.eq(F.card_ids(), ["01P1", "01P2", "01P3", "01P4", "01S1", "01S2", "01S3", "01S4"] as Array[String], "八个编号按表序")
	t.eq(F.card_ids().map(func(c): return F.kind_of(c)), [F.PASSIVE, F.PASSIVE, F.PASSIVE, F.PASSIVE, F.SPECIAL, F.SPECIAL, F.SPECIAL, F.SPECIAL], "前四张局内被动，后四张事件特殊")
	t.eq(F.card_ids().filter(func(c): return F.wired(c)), ["01P2", "01S2"], "只有谈判和讨个价接进演练")
	var card: Array = []
	for pair in [[false, false], [true, false], [false, true], [true, true]]:
		card.append(int(F.offer_quote(100, [40], pair[0], pair[1])["due"]))
	t.eq(card, [60, 40, 20, 0], "卡上手算：原总报价 100、托盘一件 40：无牌补 60，谈判补 40，讨个价补 20，两张都用补 0")
	var cases := [
		# price, values, neg, haggle -> neg_extra, haggle_off, due, over
		[30, [], true, false, 0, 0, 30, 0], [30, [7], true, false, 3, 0, 20, 0], [30, [18], true, false, 7, 0, 5, 0],
		[30, [18], true, true, 7, 12, 0, 7], [30, [], false, true, 0, 12, 18, 0], [30, [18, 18], true, false, 7, 0, 0, 13],
		[100, [18, 18], true, false, 9, 0, 55, 0], [100, [41], true, false, 20, 0, 39, 0], [101, [], false, true, 0, 40, 61, 0],
		[3, [1], true, true, 0, 1, 1, 0], [0, [10], true, true, 0, 0, 0, 10], [60, [50], true, false, 15, 0, 0, 5],
	]
	for c in cases:
		var q := F.offer_quote(int(c[0]), c[1], bool(c[2]), bool(c[3]))
		t.eq([int(q["neg_extra"]), int(q["haggle_off"]), int(q["due"]), int(q["over"])], [c[4], c[5], c[6], c[7]],
			"原总报价 %d、托盘 %s、谈判 %s、讨个价 %s → 多抵 %d、抵 %d、补 %d、多 %d" % [c[0], c[1], c[2], c[3], c[4], c[5], c[6], c[7]])
	var bad: Array = []
	for price in range(0, 121, 3):
		for top in [0, 1, 5, 17, 40, 90]:
			for pair in [[false, false], [true, false], [false, true], [true, true]]:
				var vals := [top, maxi(0, top - 3)] if top > 0 else []
				var q := F.offer_quote(price, vals, pair[0], pair[1])
				var items := 0
				for v in vals:
					items += v
				var ne := mini(floori(top / 2.0), floori(price / 4.0)) if pair[0] and top > 0 and price > 0 else 0
				var ho := floori(price * 0.4) if pair[1] and price > 0 else 0
				if int(q["neg_extra"]) != ne or int(q["haggle_off"]) != ho or int(q["due"]) != maxi(0, price - items - ne - ho) or int(q["over"]) != maxi(0, items + ne + ho - price):
					bad.append([price, vals, pair])
	t.eq(bad, [], "原总报价 0～120 × 托盘 6 种 × 四种用法：手算（最贵一件的一半、封顶四分之一、四成，各自向下取整再相加）对得上")
	t.eq([int(F.layer_quote(30, 0, false)["pay"]), int(F.layer_quote(30, 2, false)["pay"]), int(F.layer_quote(30, 1, true)["pay"]), int(F.layer_quote(30, 3, true)["pay"])],
		[30, 26, 26, 23], "历史对照（12-15 版层数折扣）还在，只给记录表用")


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
		var mlv := o.practice_level()     # MARCUS-03：马库斯的质变牌会随卡增多，按演练里此刻还能拿的张数算；从里面随机摆三张（作者 12-24）
		var open_quals := mlv.rules().card_ids().filter(func(cid): return mlv.rules().is_qual(cid) and mlv.eligible(cid)).size()
		t.check(o.generic_ids().size() == mini(open_quals, mlv.rules().choices) and open_quals >= 3 and String(o.take_generic(0)["reason"]) == "", "马库斯拿通用牌照常（%d 张，已拿 %s）" % [open_quals, mlv.taken])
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
	var nxt := s.preview(F.HAGGLE)
	t.eq([nxt["ambush"], nxt["why"], s.record.chosen.size(), lv.qual_done], [3, "", 0, done0], "预览讨个价：写偷袭还剩 3 次，什么也不动")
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
	t.begin("P07-1T · 三条路径（真实开局、真实开价、估价和付款）：每位之后一场求饶，托盘依次碎水晶、陶俑、毛皮；被动先、特殊先都跨两个质变位，两张牌一起作用在后面的求饶；只取通用照原价")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var v: Array = []
	for g in TOOL.GOODS:
		v.append(src.events.ransom_value_of(src.board.get_item(TOOL.good_uid(src, g[0]))))
	t.check(v[0] > 0 and v[0] < v[2] and v[2] < v[1], "三件货的真实估价：碎水晶 %d，陶俑 %d，毛皮 %d" % v)
	var p := TOOL.path(src, [F.NEG, F.HAGGLE, "g"], [false, true, true])
	var rows: Array = p["rows"]
	var base := int((rows[0]["quote"] as Dictionary).get("price", 0))
	t.check(base > 0 and rows.all(func(r): return int(r["quote"]["price"]) == base and bool(r["paid"])), "每次开价都是真实的 %d 金，三场都成交" % base)
	var want := [F.offer_quote(base, [v[0]], true, false), F.offer_quote(base, [v[1]], true, true), F.offer_quote(base, [v[2]], true, true)]
	t.eq(rows.map(func(r): return r["took"]), ["01P2", "01S2", String(rows[2]["took"])], "被动先：6 级谈判、12 级讨个价、18 级通用")
	t.eq(rows.map(func(r): return [int(r["quote"]["neg_extra"]), int(r["quote"]["haggle_off"]), int(r["quote"]["due"])]),
		want.map(func(w): return [int(w["neg_extra"]), int(w["haggle_off"]), int(w["due"])]), "被动先：第一场只有谈判，第二、三场两张一起")
	t.eq(rows.map(func(r): return int(r["ambush"])), [3, 2, 1], "被动先：讨个价每场交一次偷袭")
	t.eq(rows.map(func(r): return int(r["wallet"])), [TOOL.FUNDS - int(want[0]["due"]), TOOL.FUNDS - int(want[0]["due"]) - int(want[1]["due"]),
		TOOL.FUNDS - int(want[0]["due"]) - int(want[1]["due"]) - int(want[2]["due"])], "被动先：钱包只少补的金")
	(p["session"] as P07FaithlessChoice).close()
	var q := TOOL.path(src, [F.HAGGLE, F.NEG, "g"], [true, true, true])
	rows = q["rows"]
	want = [F.offer_quote(base, [v[0]], false, true), F.offer_quote(base, [v[1]], true, true), F.offer_quote(base, [v[2]], true, true)]
	t.eq(rows.map(func(r): return [int(r["quote"]["neg_extra"]), int(r["quote"]["haggle_off"]), int(r["quote"]["due"]), int(r["ambush"])]),
		[[0, int(want[0]["haggle_off"]), int(want[0]["due"]), 2], [int(want[1]["neg_extra"]), int(want[1]["haggle_off"]), int(want[1]["due"]), 1],
		[int(want[2]["neg_extra"]), int(want[2]["haggle_off"]), int(want[2]["due"]), 0]], "特殊先：先只讨价；12 级选了谈判之后两张一起；偷袭 3 → 0")
	(q["session"] as P07FaithlessChoice).close()
	var gp := TOOL.path(src, ["g", "g", "g"], [true, true, true])
	rows = gp["rows"]
	t.eq(rows.map(func(x): return [int(x["quote"]["due"]), bool(x["open"]), int(x["ambush"])]),
		[[base - v[0], true, 3], [base - v[1], true, 3], [base - v[2], true, 3]], "只取通用：只按托盘估价抵，三位都还开着专属牌，偷袭不动")
	t.eq((gp["session"] as P07FaithlessChoice).record.chosen.size(), 0, "只取通用：没有专属牌")
	(gp["session"] as P07FaithlessChoice).close()
	src.dispose()


static func run_ransom(t: TestCase) -> void:
	t.begin("P07-1T · 求饶（12-16 版）：真实开价、估价和付款；托盘按求饶屏的规则；谈判自动、只算最贵一件、碎了按碎价、封顶；讨个价每场一次、成交才扣偷袭、撤回不扣；不求饶、钱不够、重复付都不算；合并报价按总价；没偷袭不讨价；暂停不生效")
	var src := TOOL.make_sample()
	if src == null:
		t.check(false, "样例")
		return
	var s := _session(src)
	var crystal := TOOL.good_uid(s.run, TOOL.GOODS[0][0])
	var figure := TOOL.good_uid(s.run, TOOL.GOODS[1][0])
	var fur := TOOL.good_uid(s.run, TOOL.GOODS[2][0])
	t.eq(s.put(figure), F.X_NO_EVENT, "没有求饶时不能放托盘")
	t.eq(s.pay()["reason"], F.X_NO_EVENT, "没有求饶时付钱：拒绝")
	t.eq(s.open_event()["reason"], "", "开一场求饶（构造的败仗，真实开价）")
	var base := int(s.event["base"])
	t.eq([base, int(s.event["parts"])], [int(s.run.events.pending_ransom["price"]), 1], "原总报价就是真实开价，一笔")
	t.eq(s.open_event()["reason"], F.X_EVENT_OPEN, "等着答复时不能再开一场")
	t.eq(s.advance()["reason"], F.X_EVENT_OPEN, "等着答复时不能往下走")
	t.eq(s.change_chapter()["reason"], F.X_EVENT_OPEN, "等着答复时不能换章")
	var rows := s.tray_rows()
	t.eq(rows.filter(func(r): return String(r["why"]) == "").map(func(r): return int(r["uid"])), [crystal, figure, fur], "能上托盘的是三件货")
	t.check(rows.filter(func(r): return String(r["why"]) == F.T_BAG).size() == 2, "装着东西的两只皮包不能上（求饶屏的规则）")
	t.eq([s.put(figure), s.put(figure)], ["", F.T_ON], "陶俑放上去；再放一次：已在托盘")
	t.check(s.take_back(figure) and s.tray.is_empty() and not s.take_back(figure), "拿回来；不在托盘上的拿不回")
	s.run.board.get_item(fur).state[ItemInstance.LOCKED_KEY] = true
	t.eq(s.put(fur), F.T_LOCKED, "玩家锁上的不能上托盘（构造：副本里锁上）")
	s.run.board.get_item(fur).state.erase(ItemInstance.LOCKED_KEY)
	t.eq(s.haggle_why(), F.H_NOT_HELD, "没有讨个价")
	t.eq(s.set_haggle(true), F.H_NOT_HELD, "没有讨个价：开不了")
	s.put(crystal)
	var cv := s.run.events.ransom_value_of(s.run.board.get_item(crystal))
	var q := s.current_quote()
	t.eq([int(q["items"]), int(q["neg_extra"]), int(q["due"])], [cv, 0, base - cv], "没有谈判：托盘只按估价抵")
	var coins := s.run.wallet.balance
	t.eq(s.pay()["reason"], "", "成交")
	t.eq([s.run.wallet.balance, s.run.board.get_item(crystal) == null, s.record.paid.size(), s.run.events.pending_ransom.is_empty()], [coins - (base - cv), true, 1, true],
		"真实付款：补的金从钱包出，水晶归对方，天平清空，记一场")
	t.check(s.run.events.pay_ransom(base) != "" and s.run.wallet.balance == coins - (base - cv), "再调一次真实付款：拒绝，钱不动")
	t.eq(s.pay()["reason"], F.X_NO_EVENT, "再按付钱：没有求饶")
	t.eq(_slot_take(s, F.NEG), "", "选谈判")
	s.open_event()
	s.put(figure)
	s.put(fur)
	var fv := s.run.events.ransom_value_of(s.run.board.get_item(figure))
	q = s.current_quote()
	t.eq([s.neg_item(), int(q["top"]), int(q["neg_extra"])], [figure, fv, mini(floori(fv / 2.0), floori(base / 4.0))], "两件：只按更贵的陶俑多抵一次，封顶原总报价的 25%")
	var vit := s.run.vitality.current
	t.eq(s.refuse()["reason"], "", "不求饶")
	t.check(s.record.paid.size() == 1 and s.run.board.get_item(figure) != null and s.run.board.get_item(fur) != null and s.run.vitality.current <= vit and s.tray.is_empty(),
		"不求饶：不算成交，托盘上的回包里，体力照原样扣（%d → %d）" % [vit, s.run.vitality.current])
	t.eq(s.refuse()["reason"], F.X_NO_EVENT, "没有求饶时不求饶：拒绝")
	t.eq(_slot_take(s, F.HAGGLE), "", "选讨个价")
	s.open_event()
	t.eq([s.haggle_why(), s.ambush_left()], ["", 3], "讨个价能用，偷袭 3 次")
	t.eq([s.set_haggle(true), s.haggle_on, int(s.current_quote()["haggle_off"])], ["", true, floori(base * 0.4)], "开讨个价：抵原总报价的 40%")
	s.set_haggle(false)
	t.eq([s.haggle_on, s.record.haggled.size(), s.ambush_left()], [false, 0, 3], "撤回：不扣")
	s.set_haggle(true)
	var short_by := s.run.wallet.balance
	s.run.wallet.spend(short_by, &"probe")
	t.eq(s.pay()["reason"], F.X_SHORT, "钱不够：拒绝")
	t.check(not s.event.is_empty() and not s.run.events.pending_ransom.is_empty() and s.record.paid.size() == 1 and s.ambush_left() == 3 and s.record.haggled.is_empty(),
		"钱不够：求饶还在，偷袭没扣，什么也没记")
	s.run.wallet.earn(short_by, &"probe")
	s.put(figure)
	q = s.current_quote()
	coins = s.run.wallet.balance
	var got := s.pay()
	t.eq([got["reason"], s.ambush_left(), s.record.haggled.size(), s.run.wallet.balance], ["", 2, 1, coins - int(q["due"])], "成交：交 1 次偷袭，只补剩下的金")
	t.eq(s.run.skills.is_armed(F.AMBUSH), false, "交出的偷袭不会让下一场偷袭")
	# haggle once per event, free and core, no ambush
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
	var left := s.ambush_left()
	s.run.skills.uses_left[String(F.AMBUSH)] = 0
	t.eq(s.haggle_why(), F.H_NO_AMBUSH, "偷袭用完（构造）：讨个价开不了")
	s.run.skills.uses_left[String(F.AMBUSH)] = left
	# merged
	t.eq(s.add_loss()["reason"], "", "同一点再输一场（构造），真实开价相加")
	t.eq([int(s.event["base"]), int(s.event["parts"]), int(s.run.events.pending_ransom["price"])], [base * 2, 2, base * 2], "合并后原总报价 %d，两笔" % [base * 2])
	s.set_haggle(true)
	t.eq(int(s.current_quote()["haggle_off"]), floori(base * 2 * 0.4), "讨个价按合并后的总价")
	s.refuse()
	t.eq([s.ambush_left(), s.record.haggled.size()], [left, 1], "讨个价开着再不求饶：偷袭不扣，不记")
	var core := -1
	for id in s.run.events.graph.node_ids():
		if s.run.events.graph.get_node(id).type == &"core":
			core = id
	t.check(core < 0 or String(s.open_event(core)["reason"]) == F.X_NO_OFFER, "核心点：真实开价本来就不开（%d）" % core)
	# pause
	s.set_suspended(true)
	s.open_event()
	t.eq(s.put(fur), "", "毛皮放上托盘")
	t.eq([int(s.current_quote()["neg_extra"]), s.haggle_why()], [0, F.H_PAUSED], "暂停（构造）：谈判不多抵、讨个价停用")
	s.refuse()
	s.set_suspended(false)
	t.eq(s.convert_to(&"earth")["reason"], F.X_LOCKED, "改信：正式无信者现在不能改")
	t.eq(s.run.selected_faith, &"", "改信被拒：神没变")
	var fi := s.run.board.get_item(fur)
	t.eq(ShopSession.sell_price_for(fi.def, fi, s.run.events.economy), s.run.events.ransom_value_of(fi), "售价没变：毛皮的局内售价就是它在天平上的估价")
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
	_ransom(s, false, [TOOL.GOODS[0][0]])
	_slot_take(s, F.HAGGLE)
	s.open_event()
	s.put(TOOL.good_uid(s.run, TOOL.GOODS[1][0]))
	s.set_haggle(true)
	var d := s.save()
	var o := F.new(src)
	t.eq(o.load_save(d)["reason"], "", "读回到新的演练里")
	t.eq([o.event, o.tray, o.haggle_on, o.current_quote(), JSON.stringify(o.record.to_dict())], [s.event, s.tray, true, s.current_quote(), JSON.stringify(s.record.to_dict())],
		"同一场求饶、同一个托盘、同一价、讨个价开着、记录一样")
	t.eq(_norm(LevelModule.of(o.run).to_dict()), _norm(LevelModule.of(s.run).to_dict()), "等级和选牌状态一样")
	t.check(int(o.pay()["quote"]["haggle_off"]) > 0 and o.ambush_left() == 2, "读回后付钱：讨个价用在这一场，交 1 次偷袭")
	t.eq(o.record.haggled.size(), 1, "读回那份记下讨个价")
	t.eq([s.record.haggled.size(), s.ambush_left()], [0, 3], "原来那份不受影响")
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
	_ransom(s, false, [TOOL.GOODS[0][0]])
	_slot_take(s, F.HAGGLE)
	_ransom(s, true, [TOOL.GOODS[1][0]])
	s.load_save(s.save())
	s.change_chapter()
	s.advance()
	s.take_generic(0)
	_ransom(s, true, [TOOL.GOODS[2][0]])
	s.open_event()
	s.refuse()
	s.close()
	t.eq(randi(), r0, "全局随机流不动")
	t.eq(TOOL.sample_sig(src), sig, "样例局不动（等级、随机、种子、神、钱、天平、体力、包里的东西、偷袭）")
	t.eq(ItemInstance._next_uid, uid0, "物品编号计数器不动")
	t.eq(J.user_files(), files, "user:// 下的文件不动")
	src.dispose()

## 336 W1（阵营与委托，报告 335 第四节）：三张原型单走真实的路 —— 出征带进去、任务信发进背包；撤离点事件的「查验」「交信」只在该出现时出现；
## 交信当场成立、之后败退也算；查验两处不同出口办成；同一处不重复；打造照选的配方记账；委托物不能卖 / 献祭 / 赐福 / 合成、不带回仓库；
## 教程没完 / 切片不显示；结算屏写清谁收到了什么、还差什么
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const ResultScreenScript := preload("res://ui/game/result_screen.gd")
const PREFIX := "commissions_w1_336"
const TWO := &"legion_two_routes"
const LETTER := &"greylamp_unsigned_letter"
const COPY := &"society_copy_recipe"


static func _flow(c: TestSupport.Content) -> GameFlow:
	var f := Support.flow(c, PREFIX)
	f.chapters = [c.chapter] as Array[ChapterDef]
	unlock(f.meta.commissions)
	return f


## 342 B2：三张原型单前面多了剧情 —— 把前置记成办成、三方各 10 点（熟面）
static func unlock(book: CommissionBook) -> void:
	for id in [&"legion_forge_token", &"society_first_survey", &"greylamp_check_scale", &"legion_check_materials", &"legion_clear_road", &"legion_permit"]:
		book.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	for fid in ["legion", "society", "greylamp"]:
		book.rep[fid] = 10
	book.arrived["cartographers"] = 1     # 342 B3：《两条回路》改给地图协会 —— 协会到了、首单办成
	book.entries["cartographers_redraw"] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	book.rep["cartographers"] = 10


static func _extracts(run: RunState, free_only: bool = false) -> Array[MapNode]:
	var out: Array[MapNode] = []
	for id in run.map.node_ids():
		var n := run.map.get_node(id)
		if n.type == &"extract" and (not free_only or PaidExtracts.fee_of(n) <= 0):
			out.append(n)
	return out


static func _letter_on(run: RunState) -> bool:
	for c in [run.board, run.storage]:
		for inst in c.items():
			if (inst as ItemInstance).def.id == &"commission_letter":
				return true
	return false


static func run_loop(t: TestCase) -> void:
	t.begin("336 W1 · 第四节的循环：同时接《两条回路》和《无人署名的信》→ 信发进背包 → 交信当场成立 → 查一处出口后败退 → 回营灰灯已办成、军士还差一处，结算各写一句")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	t.check(f.commissions_visible(), "没有教程章、不是切片：委托簿露出来")
	t.eq(f.take_commission(TWO), "", "接《两条回路》")
	t.eq(f.take_commission(LETTER), "", "接《无人署名的信》")
	t.eq(f.take_commission(COPY, &"x"), Commissions.WHY_PICK, "342 B2：剧情不占位，第三份只差选配方")
	var s := f.begin_direct(c.chapter, 23)
	t.not_null(s, "开局")
	if s == null:
		return
	var mod := CommissionModule.of(s)
	t.not_null(mod, "委托模块装上了")
	t.eq(mod.tracked.size(), 2, "两份都带进来")
	t.check(_letter_on(s), "任务信发进背包（或脚下）")
	var exits := _extracts(s)
	var free := _extracts(s, true)
	t.check(exits.size() >= 2 and not free.is_empty(), "图上至少两处撤离点、有免费的")
	if exits.size() < 2 or free.is_empty():
		return
	var other: MapNode = null
	for n in exits:
		if n != free[0]:
			other = n
			break
	# 交信：事件选项只在能交时出现
	var ctx_hooks := s.hooks
	t.check(ctx_hooks.commission_can(CommissionModule.DELIVER, free[0]), "免费撤离点、信在身上：能交信")
	if other != null and PaidExtracts.fee_of(other) > 0:
		t.check(not ctx_hooks.commission_can(CommissionModule.DELIVER, other), "付费撤离点不收信")
	var got := ctx_hooks.commission_act(CommissionModule.DELIVER, free[0])
	t.eq(got.size(), 1, "交了一封")
	t.check(not _letter_on(s), "信从身上拿走了")
	t.check(not ctx_hooks.commission_can(CommissionModule.DELIVER, free[0]), "交过就不再出现")
	# 查验：同一处只记一次
	t.check(ctx_hooks.commission_can(CommissionModule.INSPECT, free[0]), "能查验")
	ctx_hooks.commission_act(CommissionModule.INSPECT, free[0])
	t.check(not ctx_hooks.commission_can(CommissionModule.INSPECT, free[0]), "这处查过，不再出现")
	t.eq(mod.progress(TWO, 0), 1, "查了一处")
	var line := mod.lines().filter(func(r: Dictionary) -> bool: return String(r["id"]) == String(TWO))
	t.eq([int(line[0]["done"]), int(line[0]["need"])] if not line.is_empty() else [], [1, 2], "小牌：1 / 2")
	# 读档：进度跟这一局的存档走
	var saved := s.to_dict()
	var back := CommissionModule.new()
	back.restore((saved["modules"] as Dictionary).get("commission", {}))
	t.eq(back.rows.size(), 2, "读档回来两条进度都在")
	# 败退
	s.fail(&"time_out")
	f._settle_run()
	var book := f.meta.commissions
	t.check(Commissions.is_ready(book, LETTER), "灰灯：交了就算，败退也办成（等点【完成】）")
	t.eq(book.rep_of(&"greylamp"), 10, "作者 2026-11-21：没点【完成】先不给声望")
	t.eq(book.state_of(TWO), CommissionBook.TAKEN, "军团：还接着")
	t.eq(int(book.entry(TWO)["progress"]), 1, "军团：记了一处")
	var states := {}
	for row: Dictionary in ResultScreenScript.commission_rows(f.last_commissions, f.meta):
		states[StringName(row["id"])] = row
	t.eq(states.size(), 2, "结算两条")
	t.eq(String((states.get(LETTER, {}) as Dictionary).get("state", "")), "ready", "无人署名的信：办成了（盖「已完成」章）")
	t.check(bool(f.claim_commission(LETTER)["done"]), "点【完成】")
	t.check(book.is_done(LETTER), "灰灯：结案")
	t.eq(book.rep_of(&"greylamp"), 15, "灰灯声望 +5（342 B2：后续剧情）")
	var two: Dictionary = states.get(TWO, {})
	t.check(String(two.get("state", "")) == "progress" and int(two.get("done", 0)) == 1 and int(two.get("need", 0)) == 2, "两条回路：1/2（作者 12-04：写 N/M）")
	f._settle_run()
	t.eq(int(book.entry(TWO)["progress"]), 1, "重复结算不重复记账")
	# 第二局：换一处出口查完
	var s2 := f.begin_direct(c.chapter, 23)
	t.not_null(s2, "第二局")
	if s2 == null:
		return
	t.check(not _letter_on(s2), "信送到了：不再发")
	var mod2 := CommissionModule.of(s2)
	var row2 := mod2.lines().filter(func(r: Dictionary) -> bool: return String(r["id"]) == String(TWO))
	t.eq([int(row2[0]["done"]), int(row2[0]["need"])] if not row2.is_empty() else [], [1, 2], "336 修：第二局一进图小牌就是 1 / 2（带上上一局的进度）")
	var exits2 := _extracts(s2)
	var picked: MapNode = exits2[1] if exits2.size() > 1 else exits2[0]
	var got2 := s2.hooks.commission_act(CommissionModule.INSPECT, picked)
	t.check(not got2.is_empty() and bool(got2[0]["finished"]), "336 修：第二处查完，这一局里就算办成")
	row2 = mod2.lines().filter(func(r: Dictionary) -> bool: return String(r["id"]) == String(TWO))
	t.check(not row2.is_empty() and bool(row2[0]["finished"]), "336 修：小牌写「已办成」")
	t.check(not mod2.can_inspect(exits2[0] if exits2[0] != picked else exits2[-1]), "办成了不再出现查验")
	s2.fail(&"time_out")
	f.result = null
	f._settled = false
	f._settle_run()
	t.check(Commissions.is_ready(book, TWO), "两处查完：办成了")
	f.claim_commission(TWO)
	t.check(book.is_done(TWO), "点【完成】结案")
	t.eq(book.rep_of(&"cartographers"), 15, "地图协会声望 +5（342 B3：《两条回路》改给地图协会）")


static func run_event_options(t: TestCase) -> void:
	t.begin("336 W1 · 撤离点事件：没带委托时只有「撤离」「再看看」；带着查验的委托多一项「查验这处出口」，选了记一处、回到同一个事件")
	var ev := load("res://data/events/extract_default.tres") as EventDef
	t.not_null(ev, "撤离点事件")
	if ev == null:
		return
	t.eq(ev.options.size(), 6, "六项（后四项不满足就不显示；415 第五项是接应万神院的代表，第六项是托付）")
	t.check(ev.options[2].hide_when_locked and ev.options[3].hide_when_locked, "查验 / 交信不满足就不显示")
	t.check(ev.options[1].outcomes.any(func(o) -> bool: return o is RevisitLater), "第二项仍是「再看看」")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var s := f.begin_direct(c.chapter, 31)
	var node := _extracts(s)[0]
	var ctx := EventContext.new()
	ctx.node = node
	ctx.hooks = s.hooks
	t.check(not ev.options[2].requires[0].check(ctx), "没带委托：查验不显示")
	var f2 := _flow(c)
	f2.take_commission(TWO)
	var s2 := f2.begin_direct(c.chapter, 31)
	ctx.hooks = s2.hooks
	ctx.node = _extracts(s2)[0]
	t.check(ev.options[2].requires[0].check(ctx), "带着《两条回路》：查验显示")
	t.check(not ev.options[3].requires[0].check(ctx), "没带信：交信不显示")
	for o in ev.options[2].outcomes:
		(o as EventOutcome).apply(ctx)
	t.eq(CommissionModule.of(s2).progress(TWO, 0), 1, "选了记一处")
	t.eq(ctx.next_event, &"extract_default", "回到同一个事件（还能撤）")
	# 336 修（游戏测试 v6.58）：正文的撤离费画金币，免费点不写那一行
	for n in _extracts(s2, true):
		var body_free := TextTemplate.render(ev.text_for(), TextTemplate.context_for(s2, n))
		t.check(not body_free.contains("币") and not body_free.contains("[coin="), "免费撤离点：不写费用那一行，也没有「币」字")
		break
	for n in _extracts(s2):
		if PaidExtracts.fee_of(n) > 0:
			var body_paid := TextTemplate.render(ev.text_for(), TextTemplate.context_for(s2, n))
			t.check(body_paid.contains(CoinShort.coin(PaidExtracts.fee_of(n))) and not body_paid.contains("币"), "付费撤离点：费用画金币（[coin=N]），没有「币」字")
			t.check(CoinLabel.inline_bbcode(body_paid, 16).contains("[img="), "事件屏把它换成金币图")
			break
	t.check(not ctx.log.is_empty(), "结果页写一句")


static func run_forge_credit(t: TestCase) -> void:
	t.begin("336 W1 · 《照抄也要做得出》：作者 2026-11-21 选 A —— 学会的配方都能选、料不够也能接；接下后凑齐料，打的是选的那张才算，成品归玩家，酬金只补劳动")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	f.smith_recipes = SmithRecipeDef.load_all()
	t.eq(f.take_commission(COPY), Commissions.WHY_PICK, "没选配方不能接")
	var picks := f.commission_picks()
	t.check(not picks.is_empty(), "新档空仓库：也有学会的配方可选（%d 张）" % picks.size())
	if picks.is_empty():
		return
	var r0 := SmithRecipeDef.find(f.smith_recipes, picks[0])
	for id in picks:     # 挑一张只要固定素材的（不要按材料档次填的格）
		var r := SmithRecipeDef.find(f.smith_recipes, id)
		if r.slots().is_empty():
			r0 = r
			break
	t.check(Smithy.can_forge(f.meta, r0, f.items) != "", "仓库空：这张现在打不出")
	t.eq(f.take_commission(COPY, &"no_such_recipe"), Commissions.WHY_PICK, "选的不在学会的里不能接")
	t.eq(f.take_commission(COPY, r0.id), "", "料不够也接得下")
	t.eq(String(f.meta.commissions.entry(COPY)["pick"]), String(r0.id), "记下选的配方")
	f.meta.funds = 100000
	for key in r0.inputs:     # 接下以后凑料
		for _i in int(r0.inputs[key]):
			T110._add(f.meta, c.items, StringName(String(key)))
	t.eq(Smithy.can_forge(f.meta, r0, f.items), "", "料凑齐了")
	var funds0 := f.meta.funds
	var before := f.meta.warehouse.item_count()
	t.eq(f.forge(r0.id), "", "照选的那张打一次")
	t.check(Commissions.is_ready(f.meta.commissions, COPY), "办成了，等点【完成】")
	f.claim_commission(COPY)
	t.check(f.meta.commissions.is_done(COPY), "点【完成】结案")
	t.eq(f.meta.commissions.rep_of(&"society"), 15, "协会声望 +5（342 B2：后续剧情）")
	t.eq(f.meta.funds - funds0, Commissions.def(COPY).funds - r0.funds, "酬金只补劳动（扣掉工钱再加酬金）")
	t.check(f.meta.warehouse.item_count() > 0 and before >= 0, "成品进了仓库")


static func run_quest_item_rules(t: TestCase) -> void:
	t.begin("336 W1 · 委托物：不能卖、不献祭、不赐福、不合成、不进随机来源、不带回仓库")
	var c := TestSupport.load_content("free_mode")
	var def := c.items.get_def(&"commission_letter")
	t.not_null(def, "任务信有定义")
	if def == null:
		return
	t.check(def.is_commission(), "带委托物标签")
	t.eq(def.description, "", "说明留空给作者写")
	t.check(not c.items.ids().has(&"commission_letter"), "不进随机来源")
	var inst := ItemInstance.create(def)
	t.check(ItemActions.sell(inst, 10, func(_u): return 0).enabled == false, "出售键灰着")
	t.check(not Blessings.eligible(def), "不受赐福")
	var rule := OfferingRule.new()
	t.check(not rule.matches(def), "献祭规则不认它")
	var f := _flow(c)
	f.take_commission(LETTER)
	var s := f.begin_direct(c.chapter, 41)
	var crafting := CraftingModule.of(s)
	var letter: ItemInstance = null
	for inst2 in s.board.items() + s.storage.items():
		if (inst2 as ItemInstance).def.id == &"commission_letter":
			letter = inst2
	t.not_null(letter, "信在身上")
	if letter == null:
		return
	if crafting != null:
		t.check(not crafting.partner_ok(letter, letter), "不参与合成")
	s.boss_cleared = true
	t.check(s.extract_after_boss(), "撤离（借 BOSS 倒下的直撤）")
	var r := RunResult.settle(s)
	t.check(not r.carried.any(func(i: ItemInstance) -> bool: return i.def.is_commission()), "不带回仓库")


static func run_hidden(t: TestCase) -> void:
	t.begin("336 W1 · 统一教程没走完、试玩切片：委托簿不露、出征不带委托")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var tut := ChapterDef.new()
	tut.id = &"t336_tut"
	tut.hidden_by_unlock = &"t336_done"
	f.chapters = [c.chapter, tut] as Array[ChapterDef]
	t.check(not f.commissions_visible(), "教程没走完：不露")
	t.eq(f.take_commission(LETTER), Commissions.WHY_HIDDEN, "接不了")
	f.meta.grant_unlock(&"t336_done")
	t.check(f.commissions_visible(), "教程走完：露出来")
	f.profile = SliceProfile.SLICE
	t.check(not f.commissions_visible(), "切片档案：不露")
	t.check(not SliceProfile.keeps_tab(SliceProfile.SLICE, "commissions"), "切片基地不列委托页")

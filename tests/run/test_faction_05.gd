## FACTION-05（docs/plans/2026-12-15-faction-rewards.md 第一节）：魔法师协会 75【分段回收】、100【对照试验】；万神院 60【静思】、90【复诵】
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const K2 := preload("res://tests/run/test_kit_02.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const U := preload("res://tests/ui/test_p05_smithy_ui.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func run_nodes(t: TestCase) -> void:
	t.begin("FACTION-05 · 四项各在自己的声望线上，跨过时各提示一次，一口气跨几档也只各一次；说明有中英文")
	for row in [["society", "alchemy_loss_75", 75], ["society", "twin_trial", 100], ["pantheon", "pick_still", 60], ["pantheon", "pick_late", 90]]:
		var fac := Commissions.faction(StringName(row[0]))
		var n := Commissions.node_of(fac, StringName(row[1]))
		t.eq(int(n.get("rep", -1)), row[2], "%s 在 %d" % [row[1], row[2]])
		t.check(Commissions.crossed(fac, row[2] - 1, row[2]).any(func(x: Dictionary) -> bool: return String(x["id"]) == row[1]), "%s：到线提示" % row[1])
		t.eq(Commissions.crossed(fac, 0, 200).filter(func(x: Dictionary) -> bool: return String(x["id"]) == row[1]).size(), 1, "%s：连跨几档只一次" % row[1])
		t.check(not Commissions.crossed(fac, row[2], row[2] + 20).any(func(x: Dictionary) -> bool: return String(x["id"]) == row[1]), "%s：过线以后不再提示" % row[1])
		var keep := UiText.lang
		for lang in ["zh", "en"]:
			UiText.lang = lang
			t.check(Commissions.node_text(n).length() > 4 and not Commissions.node_text(n).begins_with("node."), "%s：%s 说明" % [row[1], lang])
		UiText.lang = keep


static func run_loss(t: TestCase) -> void:
	t.begin("FACTION-05 · 分段回收：75 降到 33%，100 降到 25%，取低的；打造品回收仍不超过封顶")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, "f05_loss")
	f.meta = GameFlow.new_meta(f.meta_rules)
	var book := f.meta.commissions
	for row in [[74, 0.4], [75, 0.33], [99, 0.33], [100, 0.25], [150, 0.25]]:
		book.rep["society"] = row[0]
		t.eq(Alchemy.loss(f.meta), row[1], "%d 声望：折损 %.2f" % row)
	t.eq([Alchemy.yield_of(100, 1, 0.4), Alchemy.yield_of(100, 1, 0.33), Alchemy.yield_of(100, 1, 0.25), Alchemy.yield_of(10, 1, 0.33)], [60, 67, 75, 6], "得尘照原来的取整")
	var seen := 0
	for r in SmithRecipeDef.load_all():
		var def := f.items.get_def(r.output)
		var cap := Alchemy.forged_cap(def, f.items)
		if def == null or cap < 0 or seen >= 20:
			continue
		seen += 1
		var inst := ItemInstance.create(def)
		inst.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(inst, true)
		for rep in [75, 100]:
			book.rep["society"] = rep
			t.check(int(Alchemy.preview(f.meta, [inst.uid], 0.5, null, f.items)["dust"]) <= cap, "%s 在 %d 声望不超过封顶 %d" % [r.output, rep, cap])
		f.meta.warehouse.remove(inst.uid)
	t.check(seen > 0, "查过打造品")
	S.cleanup("f05_loss")


static func _twin_flow(c: TestSupport.Content) -> Array:
	var staff := R._staff(c.items, ["flat", "pct"])
	var f := R._flow(c, [staff])
	f.meta.commissions.rep["society"] = 100
	f.save_meta()
	return [f, staff]


static func run_twin(t: TestCase) -> void:
	t.begin("FACTION-05 · 对照试验：费用 150% 只收一次，两条不同，第一条和平常抽到的一样；读档、重交都不变；三选一；每次回营一次")
	var c := R._content()
	var items := c.items
	for take in ["keep", "first", "second"]:
		var got := _twin_flow(c)
		var f: GameFlow = got[0]
		var staff: ItemInstance = got[1]
		var u := staff.uid
		var plain := AffixRefresh.plan(f.meta, u, 0, items)
		var usual := AffixRefresh.draw(plain["cands"], AffixRefresh.seed_of(1))
		var p := AffixRefresh.plan(f.meta, u, 0, items, ItemAffixes.rules(), true)
		t.eq([String(p["why"]), p["fee"]], ["", {"funds": 120, "dust": 60}], "报价 120 金 60 尘")
		var q := String(p["key"])
		t.eq(f.refresh_affix(u, 0, String(plain["key"]), true), UiText.t("refresh.quote_changed"), "普通报价不能当对照用")
		f.newer_slot = 1
		t.eq(f.refresh_affix(u, 0, q, true), UiText.t("refresh.save_failed"), "写失败：撤回")
		f.newer_slot = 0
		t.check(TwinTrial.ready(f.meta) and f.meta.funds == 1000 and f.meta.process_pending.is_empty(), "写失败：钱和机会都还在")
		t.eq(f.refresh_affix(u, 0, q, true), "", "付费")
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [880, 940, 1], "扣一次")
		t.eq(f.refresh_affix(u, 0, q, true), "", "重交")
		t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [880, 940, 1], "重交不再扣")
		var pend := f.meta.process_pending.duplicate(true)
		t.eq(String(pend["new"]["id"]), String(usual), "第一条和平常抽到的一样")
		t.check(String(pend["alt"]["id"]) != String(pend["new"]["id"]) and String(pend["alt"]["id"]) != "flat", "第二条不同")
		var g := S.flow(c, R.SLOT, 0.0, null, true)
		t.eq(AffixRefresh.canon(g.meta.process_pending), AffixRefresh.canon(pend), "读档：两条都不变")
		t.eq(AffixRefresh.pending_why(g.meta, items), "", "读档：对得上")
		t.check(not TwinTrial.ready(g.meta), "这次回营用掉了")
		t.eq(g.choose_refresh(1, take != "keep", take == "second"), "", take)
		var want: String = {"keep": "flat", "first": String(pend["new"]["id"]), "second": String(pend["alt"]["id"])}[take]
		var rolls: Array = ItemAffixes.of(g.meta.warehouse.get_item(u))["rolls"]
		t.eq([String(rolls[0]["id"]), String(rolls[1]["id"]), rolls.size()], [want, "pct", 2], "%s：只换这一条" % take)
		t.check(g.meta.process_pending.is_empty() and not AffixRefresh.held(g.meta.warehouse.get_item(u)), "结清")
		t.eq(String(AffixRefresh.plan(g.meta, u, 0, items, ItemAffixes.rules(), true)["why"]), UiText.t("refresh.twin_off"), "没有第二次")
		t.eq(String(AffixRefresh.plan(g.meta, u, 0, items)["why"]), "", "普通刷新照常")
		LogisticsDeals.on_return(g.meta, "f05_a")
		LogisticsDeals.on_return(g.meta, "f05_b")
		t.check(TwinTrial.ready(g.meta), "回营以后又有")
		TwinTrial.spend(g.meta)
		t.check(not TwinTrial.ready(g.meta), "攒不下来")
		S.cleanup(R.SLOT)


static func run_twin_gate(t: TestCase) -> void:
	t.begin("FACTION-05 · 对照试验：没到 100 没有；只有一种结果时不卖；待选被改坏只能留旧；不能选没有的第二条")
	ItemAffixes.set_rules_for_test(TestSupport.p04_affix_rules())     # 这里要「只有一种结果」的位子
	var c := R._content()
	var staff := R._staff(c.items, ["flat", "pct", "edge"])
	var f := R._flow(c, [staff])
	var u := staff.uid
	f.meta.commissions.rep["society"] = 99
	t.eq(String(AffixRefresh.plan(f.meta, u, 2, c.items, ItemAffixes.rules(), true)["why"]), UiText.t("refresh.twin_off"), "99 声望：没有")
	f.meta.commissions.rep["society"] = 100
	t.eq(AffixRefresh.drawable(AffixRefresh.plan(f.meta, u, 2, c.items)["cands"]), 1, "这一位只有一种结果")
	t.eq(String(AffixRefresh.plan(f.meta, u, 2, c.items, ItemAffixes.rules(), true)["why"]), UiText.t("refresh.twin_off"), "不卖")
	t.eq(f.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, c.items)["key"])), "", "普通刷新")
	t.eq(f.choose_refresh(1, true, true), UiText.t("refresh.pending_bad"), "普通刷新没有第二条")
	t.eq(f.choose_refresh(1, false), "", "留旧")
	S.cleanup(R.SLOT)
	for bad in ["same", "gone", "value"]:
		var got := _twin_flow(c)
		var g: GameFlow = got[0]
		u = (got[1] as ItemInstance).uid
		g.refresh_affix(u, 0, String(AffixRefresh.plan(g.meta, u, 0, c.items, ItemAffixes.rules(), true)["key"]), true)
		match bad:
			"same":
				g.meta.process_pending["alt"] = g.meta.process_pending["new"].duplicate()
			"gone":
				g.meta.process_pending.erase("alt")
			"value":
				g.meta.process_pending["alt"]["value"] = 99
		t.eq(AffixRefresh.pending_why(g.meta, c.items), UiText.t("refresh.pending_bad"), "%s：对不上" % bad)
		t.eq(g.choose_refresh(1, true), UiText.t("refresh.pending_bad"), "%s：不能换新" % bad)
		t.eq(g.choose_refresh(1, false), "", "%s：能留旧" % bad)
		S.cleanup(R.SLOT)
	ItemAffixes.set_rules_for_test({})


#region 静思、复诵
## 欠着几次普通选牌、有 2 次跳过的一局
static func _pick_run(t: TestCase, tag: String, still := true, late := true) -> RunState:
	var run := K2._begin(t, tag)
	if run == null:
		return null
	run.faith_skips = 2
	run.faith_still = still
	run.faith_late = late
	run.faith_rerolls = 4
	var lv := LevelModule.of(run)
	lv.gain(float(lv.rules().total_for(5)), LevelModule.SRC_BATTLE)
	while lv.current_pick().get("qual", false):
		lv.qual_done += 1
	lv.offer()
	return run


static func _other(lv: LevelModule, cid: String) -> int:
	for i in lv.offer_ids.size():
		if lv.offer_ids[i] != cid and KitTools.plain_of(lv).has(lv.offer_ids[i]):
			return i
	return -1


static func run_still(t: TestCase) -> void:
	t.begin("FACTION-05 · 静思：花 1 次跳过存一张，这次照常选别的，下一次出现；选不选都算用掉；别的牌一张没变；读档不变；每局一次")
	var run := _pick_run(t, "_s1")
	var ctl := _pick_run(t, "_s2")
	var lv := LevelModule.of(run)
	var other := LevelModule.of(ctl)
	t.eq(lv.offer_ids, other.offer_ids, "同一种子，两局一样")
	var cid := lv.offer_ids[0]
	t.check(StillPick.mark(lv, cid), "存第一张")
	t.eq(lv.skips_left(), 1, "用掉 1 次跳过")
	t.check(StillPick.mark(lv, lv.offer_ids[1]) and lv.skips_left() == 1, "换一张不再扣")
	t.check(StillPick.mark(lv, lv.offer_ids[1]) and lv.skips_left() == 2 and StillPick.card(lv) == "", "再点一次松开，退回")
	StillPick.mark(lv, cid)
	var back := K2._reload(run)
	t.eq(LevelModule.of(back).still, lv.still, "选之前读档：还存着")
	back.dispose()
	var i := _other(lv, cid)
	lv.pick(i)
	other.pick(i)
	back = K2._reload(run)
	var bl := LevelModule.of(back)
	t.check(StillPick.waiting(bl), "选完读档：等着出现")
	lv.offer()
	bl.offer()
	other.offer()
	t.eq(bl.offer_ids, lv.offer_ids, "读档后出的一样")
	back.dispose()
	t.check(lv.offer_ids.has(cid), "下一次出现了")
	t.eq(lv.offer_ids.size(), other.offer_ids.size(), "张数不变")
	var differ := range(lv.offer_ids.size()).filter(func(k: int) -> bool: return lv.offer_ids[k] != other.offer_ids[k])
	t.check(differ.size() <= 1, "只顶掉一张")
	t.check(lv.still_used and lv.still.is_empty() and lv.skips_left() == 1, "一出现就用掉，不退")
	t.check(not StillPick.open(lv), "这一局不能再存")
	lv.pick(_other(lv, cid))
	t.check(lv.skips_left() == 1 and not StillPick.open(lv), "没选它也不退")
	back = K2._reload(run)
	t.check(LevelModule.of(back).still_used, "读档记着用过")
	for r in [run, ctl, back]:
		r.dispose()
	S.cleanup(K2.PREFIX + "_s1")
	S.cleanup(K2.PREFIX + "_s2")


static func run_still_back(t: TestCase) -> void:
	t.begin("FACTION-05 · 静思退次数：等着的时候禁用、改信、失去资格、被暂避，都退回 1 次跳过，这一局还能再用；拿走存着的那张等于没存")
	for why in ["remove", "convert", "lost", "shun", "own", "reroll"]:
		var run := _pick_run(t, "_b")
		var lv := LevelModule.of(run)
		var told: Array = []
		lv.still_returned.connect(func(c: StringName): told.append(String(c)))
		var cid := lv.offer_ids[0]
		StillPick.mark(lv, cid)
		if why == "own":
			lv.pick(0)
			t.eq([lv.skips_left(), lv.still, lv.still_used], [2, {}, false], "拿走它：退回，不算用过")
		elif why == "reroll":
			while lv.offer_ids.has(cid) and lv.rerolls_left() > 0:
				lv.reroll()
			if not lv.offer_ids.has(cid):
				t.eq([lv.skips_left(), lv.still], [2, {}], "重选换掉了：松开、退回")
		else:
			lv.pick(_other(lv, cid))
			match why:
				"remove":
					StillPick.on_removed(lv, cid)
					lv.removed.append(cid)
				"convert":
					lv.convert_faith(&"nature", &"sun")
				"lost":
					lv.removed.append(cid)
					lv.offer()
				"shun":
					lv.offer_ids = lv._draw(3, [cid] as Array[String])
					StillPick.on_drawn(lv, [cid] as Array[String])
			t.eq([lv.skips_left(), lv.still, lv.still_used, told], [2, {}, false, [cid]], "%s：退回并说一声" % why)
			t.check(not lv.offer_ids.has(cid) or why == "convert", "%s：没有放进来" % why)
			lv.offer()
			t.check(StillPick.open(lv), "%s：还能再存" % why)
		run.dispose()
		S.cleanup(K2.PREFIX + "_b")


static func run_late(t: TestCase) -> void:
	t.begin("FACTION-05 · 复诵：隔一次再出现；中间那次可以放弃，不退；90 以下没有")
	for drop in [false, true]:
		var run := _pick_run(t, "_l")
		var lv := LevelModule.of(run)
		var cid := lv.offer_ids[0]
		t.check(not StillPick.set_late(lv, true), "没存牌：不能设")
		StillPick.mark(lv, cid)
		t.check(StillPick.set_late(lv, true), "隔一次")
		lv.pick(_other(lv, cid))
		var draws := lv.draws
		lv.offer()
		t.check(StillPick.waiting(lv) and not lv.still_used and lv.draws == draws + 1, "中间那次：照常抽，还等着")
		t.check(StillPick.can_drop(lv) and not StillPick.open(lv), "中间那次：能放弃，不能再存")
		var back := K2._reload(run)
		t.check(StillPick.can_drop(LevelModule.of(back)), "读档还等着")
		back.dispose()
		if drop:
			t.check(StillPick.drop(lv), "放弃")
			t.eq([lv.skips_left(), lv.still_used], [1, true], "不退")
		var j := _other(lv, cid)
		lv.pick(j)
		lv.offer()
		if not drop:
			t.check(lv.offer_ids.has(cid) and lv.still_used, "再下一次出现")
		run.dispose()
		S.cleanup(K2.PREFIX + "_l")
	var low := _pick_run(t, "_l", true, false)
	var ll := LevelModule.of(low)
	StillPick.mark(ll, ll.offer_ids[0])
	t.check(not StillPick.set_late(ll, true), "没到 90：没有复诵")
	low.dispose()
	S.cleanup(K2.PREFIX + "_l")


static func run_gate(t: TestCase) -> void:
	t.begin("FACTION-05 · 万神院的开关：59 没有静思，60 有；89 没有复诵，90 有；没有剩余跳过就没有；没用过的一局选牌、存档一字不差；质变位不能存")
	var c := TestSupport.load_content("free_mode")
	var f := S.flow(c, "f05_gate")
	f.meta = GameFlow.new_meta(f.meta_rules)
	f.meta.commissions.arrived["pantheon"] = 1
	for row in [[59, false, false], [60, true, false], [89, true, false], [90, true, true]]:
		f.meta.commissions.rep["pantheon"] = row[0]
		var a := Pantheon.access(f.meta)
		t.eq([a["still"], a["late"]], [row[1], row[2]], "%d 声望" % row[0])
	S.cleanup("f05_gate")
	var on := _pick_run(t, "_g1", true, true)
	var off := _pick_run(t, "_g2", false, false)
	var a1 := LevelModule.of(on)
	var a2 := LevelModule.of(off)
	t.check(StillPick.open(a1) and not StillPick.open(a2), "开没开")
	for _i in 3:
		t.eq(a1.offer(), a2.offer(), "没用：每一批都一样")
		a1.pick(0)
		a2.pick(0)
	t.eq(JSON.stringify(a1.to_dict()), JSON.stringify(a2.to_dict()), "没用：选牌存档一样")
	t.check(not a1.to_dict().has("still") and not a1.to_dict().has("still_used"), "没用：不多写")
	on.dispose()
	off.dispose()
	S.cleanup(K2.PREFIX + "_g1")
	S.cleanup(K2.PREFIX + "_g2")
	var run := _pick_run(t, "_g1")
	var lv := LevelModule.of(run)
	lv.skips_used = 2
	t.check(not StillPick.open(lv), "跳过用完：没有")
	lv.skips_used = 0
	lv.offer_qual = true
	t.check(not StillPick.open(lv) and not StillPick.mark(lv, lv.offer_ids[0]), "质变位：不能存")
	run.dispose()
	S.cleanup(K2.PREFIX + "_g1")
#endregion


static func frame_pick_panel(t: TestCase, root: Window) -> void:
	t.begin("FACTION-05 · 选牌窗：点【静思】再点一张，牌上写留到下一次；【复诵】改成隔一次；等的那次写明并能放弃；没有跳过就没有这颗键；中英文")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var run := _pick_run(t, "_u")
		var lv := LevelModule.of(run)
		var p := LevelPickPanel.new(lv)
		root.add_child(p)
		var key := p.find_child("Still", true, false) as Button
		var late := p.find_child("StillLate", true, false) as Button
		t.check(key.visible and not late.visible, "%s：有【静思】" % lang)
		var cid := lv.offer_ids[0]
		key.pressed.emit()
		p.choose(0)
		t.eq([StillPick.card(lv), lv.count_of(StringName(cid))], [cid, 0], "%s：存下，没拿走" % lang)
		t.eq((p.find_child("Card0", true, false).find_child("Layer", true, false) as Label).text, UiText.t("still.held"), "%s：牌上写着" % lang)
		t.check(late.visible and late.text == UiText.t("still.late"), "%s：有【复诵】" % lang)
		late.pressed.emit()
		t.eq((p.find_child("Card0", true, false).find_child("Layer", true, false) as Label).text, UiText.t("still.held_late"), "%s：改成隔一次" % lang)
		p.choose(_other(lv, cid))
		t.check(late.visible and late.text == UiText.t("still.drop") and not key.visible, "%s：等的那次能放弃" % lang)
		t.check(p._note.text.contains(p._card_name(StringName(cid))), "%s：写着哪一张" % lang)
		late.pressed.emit()
		t.check(not late.visible and lv.still_used, "%s：放弃了" % lang)
		p.queue_free()
		run.dispose()
		S.cleanup(K2.PREFIX + "_u")
	var none := _pick_run(t, "_u")
	none.faith_skips = 0
	var q := LevelPickPanel.new(LevelModule.of(none))
	root.add_child(q)
	t.check(not (q.find_child("Still", true, false) as Button).visible, "没有跳过：没有这颗键")
	q.queue_free()
	none.dispose()
	S.cleanup(K2.PREFIX + "_u")
	UiText.lang = keep


static func frame_twin_box(t: TestCase, root: Window) -> void:
	t.begin("FACTION-05 · 刷新纸：开【对照试验】报价变 150%，付费后三条并排、三颗键；没到 100 没有这颗键；中英文")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		ItemInstance.reset_uid_counter()
		var f := W178._flow()
		U._ready(f)
		f.meta.funds = 1000
		f.meta.dust = 1000
		var staff := R._staff(f.items, ["flat", "pct"])
		staff.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(staff, true)
		f.meta.commissions.rep["society"] = 99
		var s: Control = W178._screen(f, root)
		s.show_tab("smithy")
		var p = s.smithy_panel()
		p.show_group("refresh")
		var box: RefreshBox = p.refresh_box()
		box.pick_item(staff.uid)
		box.pick_slot(0)
		t.check(box.button("twin") == null, "%s：99 没有" % lang)
		f.meta.commissions.rep["society"] = 100
		box.rebuild()
		t.not_null(box.button("twin"), "%s：100 有" % lang)
		box.button("twin").pressed.emit()
		var fee := UiText.t("refresh.fee") % [120, 60]
		t.check(box.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == fee), "%s：报价 120 / 60" % lang)
		box.button("confirm").pressed.emit()
		t.eq([f.meta.funds, f.meta.dust], [880, 940], "%s：付了" % lang)
		t.check(box.button("keep") != null and box.button("take") != null and box.button("take_b") != null, "%s：三颗键" % lang)
		t.eq(Bare.audit(box, "f05"), [] as Array[String], "%s：字不裸" % lang)
		var want := String(f.meta.process_pending["alt"]["id"])
		box.button("take_b").pressed.emit()
		t.eq(String(ItemAffixes.of(staff)["rolls"][0]["id"]), want, "%s：换成第二条" % lang)
		s.queue_free()
		W178._cleanup()
	UiText.lang = keep

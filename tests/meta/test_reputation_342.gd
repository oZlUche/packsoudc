## 342 B2（报告 348）：五档声望的地基 —— 旧档声望折算；新档教程走完后铁匠铺、科技、集市要三份引导剧情开放（营地一步办完，各 +10）；
## 老档、切片、教程没走完都不门控；剧情自动接上、不占位；委托页三子页；没开放的设施点进去是说明板，有键直达那份剧情。
## 第二步：每方两份基础剧情 + 一份许可单各 +5 到 25；营地交货、击败、到访三种目标；常规委托要受托 + 许可单
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")
const CP := preload("res://ui/game/commission_panel.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "reputation_342"

const OPENERS := {&"smithy": &"legion_forge_token", &"tech": &"society_first_survey", &"market": &"greylamp_check_scale"}


static func run_migration(t: TestCase) -> void:
	t.begin("342 B2 · v5 → v6：声望折算 0 → 0、2 ～ 4 → 10、5 ～ 8 → 25、9 起 → 50，办成过的那方至少 10；老档不门控；回执不动")
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/meta_v5.json")
	var src: Dictionary = JSON.parse_string(raw)
	t.eq(int(src.get("version", 0)), 5, "冻结样本是 v5")
	var up := MetaMigrations.upgrade(src)
	t.eq(int(up["version"]), MetaState.SAVE_VERSION, "升到当前版本")
	var rep: Dictionary = up["commissions"]["rep"]
	t.eq([int(rep["legion"]), int(rep["society"]), int(rep["greylamp"])], [10, 10, 50], "军团 3 → 10；协会 1 但办成过 → 10；灰灯 9 → 50")
	var m := MetaSave.from_text(raw, T110._db(), GameFlow.load_meta_rules(), GameFlow.load_techs())
	t.not_null(m, "读得进来")
	if m == null:
		return
	t.check(not m.commissions.gated, "老档不门控")
	t.eq(m.commissions.receipts.size(), 1, "回执原样")
	t.check(m.commissions.is_done(&"greylamp_unsigned_letter"), "办成的照旧算办成")


static func run_content(t: TestCase) -> void:
	t.begin("342 B2 · 三份引导剧情：各开一处设施、+10、营地当场办；三方改名、各记着开哪处")
	for fac in OPENERS:
		var d := Commissions.opener_of(fac)
		t.check(d != null and d.id == OPENERS[fac], "%s 由《%s》开放" % [fac, Names.of(d) if d != null else "?"])
		if d == null:
			continue
		t.check(Commissions.is_story(d) and Commissions.reputation_of(d) == 10 and Commissions.required_rep(d) == 0, "剧情、+10、0 声望就能接")
		t.check(d.stages.size() == 1 and d.stages[0].goal == &"camp_report" and d.stages[0].where == CommissionStage.CAMP, "营地一步")
		var f := Commissions.faction(d.faction)
		t.check(f != null and StringName(String(f.facilities.get(String(fac), ""))) == d.id, "阵营上记着这处设施")
	t.eq(Names.of(Commissions.faction(&"legion")), "后勤部队", "军团接应队改名后勤部队")
	t.eq(Names.of(Commissions.faction(&"society")), "魔法师协会", "考据所改名魔法师协会")


static func _gated_flow() -> GameFlow:
	var f := W178._flow()
	f.meta.commissions.gated = true
	return f


static func run_gating(t: TestCase) -> void:
	t.begin("342 B2 · 门控：新档教程走完三处都关着 → 自动接上三份引导单 → 各办一次：+10、开放、回执；老档 / 切片不门控")
	var f := _gated_flow()
	for fac in OPENERS:
		t.check(not f.facility_open(fac), "%s 关着" % fac)
	var got := f.sync_commissions()
	for fac in OPENERS:
		t.check(got.has(OPENERS[fac]), "《%s》自动接上" % OPENERS[fac])
	t.eq(f.sync_commissions(), [] as Array[StringName], "再进不重复接")
	var r := f.report_commission(&"legion_forge_token")
	t.check(bool(r["done"]), "办理一次就办成")
	t.check(f.facility_open(&"smithy") and not f.facility_open(&"market"), "铁匠铺开了，集市还关着")
	t.eq(f.meta.commissions.rep_of(&"legion"), 10, "后勤部队 +10")
	t.check(Commissions.has_effect(f.meta.commissions, Commissions.faction(&"legion"), Commissions.EFFECT_INQUIRY), "到 10（调查委托开了）")
	t.check(not bool(f.report_commission(&"legion_forge_token")["ok"]), "办成的不能再办")
	var old := W178._flow()
	t.check(OPENERS.keys().all(func(fac: StringName) -> bool: return old.facility_open(fac)), "老档（不是新档开始的）三处都开着")
	var sl := _gated_flow()
	sl.profile = SliceProfile.SLICE
	t.check(sl.facility_open(&"tech"), "切片不门控")
	W178._cleanup()


static func frame_panel(t: TestCase, root: Window) -> void:
	t.begin("342 B2 · 委托页三子页：教程走完的新档进基地落在剧情；卡上【办理】；声望页列设施；没开放的集市点进去是说明板、键直达剧情；字不裸")
	ItemInstance.reset_uid_counter()
	var f := _gated_flow()
	var s: Control = W178._screen(f, root)
	t.eq(s.tab(), "commissions", "设施没开全：进基地落在委托页")
	var p = s.commission_panel()
	t.check(p != null and p.sub() == "story", "剧情子页")
	if p == null:
		s.queue_free()
		W178._cleanup()
		return
	p.show_faction(&"legion")
	var rb := p.find_child("Finish_legion_forge_token", true, false) as Button
	t.not_null(rb, "《领炉牌》卡上有【完成】（作者 2026-11-21：不再叫【办理】）")
	t.eq(rb.text if rb != null else "", UiText.t("commission.finish"), "键上写「完成」")
	var jumped: Array = []
	p.facility_requested.connect(func(fac: StringName): jumped.append(fac))
	t.check(bool(p.finish(&"legion_forge_token")["done"]), "按【完成】办成")
	t.eq(jumped, [&"smithy"], "办成直接跳到铁匠铺")
	t.check(f.facility_open(&"smithy"), "铁匠铺开了")
	t.eq(s.notice_layer().current_text(), UiText.t("commission.opened") % UiText.t("smithy.title"), "新档：说一句「铁匠铺开放了」")
	t.not_null(p.find_child("Go_smithy", true, false), "389 定稿：设施挪到剧情页 —— 铁匠铺开了，有「去看看」")
	t.not_null(p.find_child("Story_market", true, false), "剧情页：集市没开，有「去办」")
	p.show_sub("reputation")
	t.check(p.find_child("Go_smithy", true, false) == null, "声望页不再放设施")
	var row: Control = p.find_child("Rep_legion", true, false)
	t.check(row != null and row.find_child("RepScale", true, false) == null and row.find_child("RepNext", true, false) != null and row.find_child("Gift_legion", true, false) != null, "FAVOR-01：每方一行，只写下一样 + 【看全部】【赠礼】")
	p.show_all_rep(&"legion")
	row = p.find_child("Rep_legion", true, false)
	t.check(row.find_child("RepScale", true, false) != null, "【看全部】：整条刻度")
	var gift := p.find_child("Gift_legion", true, false) as Button
	var due := Commissions.gifts_due(f.meta, Commissions.faction(&"legion"))
	t.check(gift != null and gift.disabled == (due <= 0), "【赠礼】没有可领就灰着（可领 %d）" % due)
	var medal := p.find_child("Node_finale", true, false) as Control
	t.check(medal != null and medal.tip.contains("25"), "节点圆章：悬停写声望数")
	if medal != null:     # 作者 2026-11-28：悬停弹石刻悬浮窗，不再是系统小黄条
		t.eq(medal.tooltip_text, "", "圆章不挂系统小黄条")
		medal.mouse_entered.emit()
		var host := HoverTip.host_for(medal)
		t.check(host != null and host.is_showing() and host.text().contains("25"), "悬停：悬浮窗写着节点说明")
		medal.mouse_exited.emit()
		t.check(host != null and not host.is_showing(), "移开就收")
	t.eq(Bare.audit(p, "rep342"), [] as Array[String], "声望页字不裸")
	p.show_sub("regular")
	t.not_null(p.find_child("Regular_legion", true, false), "常规页每方一块")
	var subs: Dictionary = s.sub_tab_buttons("commissions")     # 作者 2026-11-28：三个子页挂到左列「委托」底下
	t.eq(subs.keys(), ["commission_story", "commission_regular", "commission_cargo", "commission_reputation"], "左列委托底下四颗小键")
	t.check(subs.has("commission_regular") and (subs["commission_regular"] as Button).button_pressed, "页里翻到告示栏：左列那颗跟着按下")
	s.show_tab("commission_reputation")
	t.check(s.tab() == "commissions" and p.sub() == "reputation", "点左列「阵营」：委托页 + 阵营子页")
	t.check(subs.has("commission_reputation") and (subs["commission_reputation"] as Button).button_pressed and not (subs["commission_regular"] as Button).button_pressed, "按下态跟过去")
	t.eq(UiText.t("commission.sub_reputation"), "阵营", "「声望」改叫「阵营」")
	t.check((subs["commission_story"] as Button).get_parent().is_visible_in_tree(), "在委托页时小键露着")
	s.show_tab("expedition")
	t.check(not (subs["commission_story"] as Button).is_visible_in_tree(), "离开委托页小键收起")
	s.show_tab("commissions")
	s.show_tab("market")
	t.check(s.locked_page().is_visible_in_tree(), "集市没开：说明板")
	t.check(not s._right.visible, "说明板和科技页一样不露右边的仓库")
	var go := s.locked_page().find_child("LockedGo", true, false) as Button
	t.not_null(go, "说明板上有直达键")
	if go != null:
		go.pressed.emit()
		t.check(s.tab() == "commissions" and p.sub() == "story" and p.faction() == &"greylamp", "直达灰灯的剧情")
	s.show_tab("smithy")
	t.check(not s.locked_page().is_visible_in_tree() and s.smithy_panel().is_visible_in_tree(), "铁匠铺开了：照常进")
	CP.last_sub = "story"     # 子页记忆是静态的：别带到别的测试里
	s.queue_free()
	W178._cleanup()



static func frame_rep_notices(t: TestCase, root: Window) -> void:
	t.begin("389 定稿 · 营地：跨过的节点一条一条弹石刻通知（圆章 + 声望 N + 效果、【知道了】）；赠礼红点挂在「委托」导航和「声望」页签；点【赠礼】弹窗列内容、【领取】领一份")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	f.meta.commissions.rep["legion"] = 55
	f.meta.commissions.node_news.assign([{"faction": "legion", "node": "inquiry"}, {"faction": "legion", "node": "finale"}])
	var s: Control = W178._screen(f, root)
	var pop: Control = s.arrival()
	t.check(pop != null and pop.find_child("Plate", true, false) != null and pop.find_child("Slate", true, false) != null, "节点通知：浅石牌 + 深石板")
	t.check(pop != null and pop.find_child("Node_inquiry", true, false) != null, "第一条：调查委托那颗圆章")
	var ok := pop.find_child("Key_0", true, false) as Button if pop != null else null
	if ok != null:
		ok.pressed.emit()
	pop = s.arrival()
	t.check(pop != null and pop.find_child("Node_finale", true, false) != null, "关掉接着放第二条")
	s.close_node_news()
	t.check(s.arrival() == null and f.meta.commissions.node_news.is_empty(), "放完了，清空")
	var nav := s._tab_btns.get("commissions", null) as Button
	var dot := nav.get_node_or_null("RedDot") as Control if nav != null else null
	t.check(dot != null and dot.visible and int(dot.get("count")) == 2, "「委托」导航红点：后勤部队 55 声望两份")
	var g: Control = s.show_gift(&"legion")
	t.check(g != null and g.name == "GiftNotice" and (g.find_child("Key_0", true, false) as Button) != null, "点【赠礼】：弹窗有【领取】")
	var got: Dictionary = s.claim_gift(&"legion")
	t.check(int(got["items"]) >= 2 and Commissions.gifts_due(f.meta, Commissions.faction(&"legion")) == 1, "领一份（450：后勤部队给锻造材料 %s）" % str(got["got"]))
	t.check(s.arrival() != null, "还有一份：窗留着")
	s.claim_gift(&"legion")
	t.check(s.arrival() == null and not (nav.get_node("RedDot") as Control).visible, "领完关窗，红点灭")
	s.queue_free()
	W178._cleanup()


static func _done(book: CommissionBook, ids: Array) -> void:
	for id in ids:
		book.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}


static func run_followups(t: TestCase) -> void:
	t.begin("342 B2 · 后续剧情：每方开放单 10 + 两份基础 5 + 许可单 5 = 25；许可单要两份基础都办完；常规委托要受托且许可单办完")
	for f in Commissions.listed_factions():
		var permit := Commissions.def(f.permit)
		t.check(permit != null and permit.faction == f.id and Commissions.is_story(permit), "%s 有许可单" % Names.of(f))
		if permit == null:
			continue
		var total := 0
		for fac in f.facilities:
			total += Commissions.reputation_of(Commissions.def(StringName(String(f.facilities[fac]))))
		t.eq(permit.requires.size(), 2, "《%s》要两份基础剧情" % Names.of(permit))
		for r in permit.requires:
			var d := Commissions.def(r)
			total += Commissions.reputation_of(d) if d != null else 0
		total += Commissions.reputation_of(permit)
		t.eq(total, Commissions.effect_rep(f, Commissions.EFFECT_FINALE), "%s 的剧情加起来正好到结案那个节点（25）" % Names.of(f))
	var book := CommissionBook.new()
	var legion := Commissions.faction(&"legion")
	book.rep["legion"] = 25
	t.check(not Commissions.regular_open(book, legion), "受托了、许可单没办：常规不开")
	_done(book, [legion.permit])
	t.check(Commissions.regular_open(book, legion), "许可单办完：常规开")
	book.rep["legion"] = 20
	t.check(not Commissions.regular_open(book, legion), "没到受托：常规不开")


static func run_hand_in(t: TestCase) -> void:
	t.begin("342 B2 · 营地交货：《查验材料》要三件金属；按【办理】交仓库里合格的（没锁的、便宜的先交），可以分批；交够办成 +5")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	_done(book, [&"legion_forge_token"])
	book.rep["legion"] = 10
	f.sync_commissions()
	var id := &"legion_check_materials"
	var d := Commissions.def(id)
	t.eq(book.state_of(id), CommissionBook.TAKEN, "开放单办完：《查验材料》自动接上")
	t.check(not Commissions.can_report(book, d, f.meta), "仓库里没有金属：不能办理")
	var a := T110._add(f.meta, c.items, &"iron_ore")
	var b := T110._add(f.meta, c.items, &"iron_ore")
	var locked := T110._add(f.meta, c.items, &"copper_ingot")     # 436：铁钉桶是零件了，换成铜锭
	locked.set_locked(true)
	T110._add(f.meta, c.items, &"bandage")
	t.check(Commissions.can_report(book, d, f.meta), "有两件金属：能办理")
	var r := f.report_commission(id)
	t.eq(int(r.get("handed", 0)), 2, "交了两件（锁着的不交）")
	t.check(not bool(r["done"]), "还差一件")
	t.check(f.meta.warehouse.get_item(a.uid) == null and f.meta.warehouse.get_item(b.uid) == null and f.meta.warehouse.get_item(locked.uid) != null, "交的从仓库拿走，锁着的留着")
	t.eq(int(book.entry(id)["progress"]), 2, "进度 2 / 3")
	t.check(not Commissions.can_report(book, d, f.meta), "没有合格的了：不能办理")
	T110._add(f.meta, c.items, &"iron_ore")
	T110._add(f.meta, c.items, &"iron_ore")
	r = f.report_commission(id)
	t.eq(int(r.get("handed", 0)), 1, "只交还差的一件")
	t.check(bool(r["done"]) and book.is_done(id), "办成")
	t.eq(book.rep_of(&"legion"), 15, "后勤部队 +5")
	Support.cleanup(PREFIX)


static func run_field_goals(t: TestCase) -> void:
	t.begin("342 B2 · 局内两种新目标：《清出一条路》打赢普通的仗（精英、首领、输了不算；同一场只记一次）；《协会登记证》到访搜索点（同一局同一处只记一次）；败退也算")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	_done(book, [&"legion_forge_token", &"society_first_survey", &"society_copy_recipe", &"society_identify_ore"])
	book.rep["legion"] = 10
	book.rep["society"] = 20
	f.sync_commissions()
	var road := &"legion_clear_road"
	var reg := &"society_permit"
	t.check(book.state_of(road) == CommissionBook.TAKEN and book.state_of(reg) == CommissionBook.TAKEN, "两份都自动接上")
	var s := f.begin_direct(c.chapter, 23)
	t.not_null(s, "开局")
	if s == null:
		Support.cleanup(PREFIX)
		return
	var mod := CommissionModule.of(s)
	mod.install(s)     # 再装一次也只接一次信号
	var node: MapNode = s.map.get_node(s.map.node_ids()[0])
	s.events.last_battle = {"type": "battle", "battle_id": "b1", "content": {"enemy": "brute"}}
	s.events.battle_finished.emit(node, BattleResult.new(), true)
	t.eq(mod.progress(road, 0), 1, "打赢一场记一场")
	s.events.battle_finished.emit(node, BattleResult.new(), true)
	t.eq(mod.progress(road, 0), 1, "同一场不重记")
	t.check(mod.on_battle(node, true, {"type": "elite", "battle_id": "b2"}).is_empty(), "精英不算普通敌人")
	t.check(mod.on_battle(node, false, {"type": "battle", "battle_id": "b3"}).is_empty(), "输了不算")
	t.eq(mod.on_battle(node, true, {"type": "search", "battle_id": "b4"}).size(), 1, "搜索里遇上的仗算")
	var searches: Array[MapNode] = []
	var other: MapNode = null
	for nid in s.map.node_ids():
		var n := s.map.get_node(nid)
		if NodeEvents.effective_type(n) == &"search":
			searches.append(n)
		elif other == null:
			other = n
	t.check(searches.size() >= 2, "图上至少两处搜索点")
	if searches.size() < 2:
		Support.cleanup(PREFIX)
		return
	t.eq(mod.on_visit(searches[0]).size(), 1, "到访一处搜索点")
	t.check(mod.on_visit(searches[0]).is_empty(), "同一处不重记")
	if other != null:
		t.check(mod.on_visit(other).is_empty(), "别的点不算")
	t.eq(mod.on_visit(searches[1]).size(), 1, "第二处")
	s.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.entry(road)["progress"]), 2, "败退：打赢的两场照记")
	t.check(Commissions.is_ready(book, reg), "败退：两处到访照记，《协会登记证》办成了（等点【完成】）")
	t.eq(book.rep_of(&"society"), 20, "没点【完成】：声望先不加")
	f.claim_commission(reg)
	t.check(book.is_done(reg), "点【完成】结案")
	t.eq(book.rep_of(&"society"), 25, "魔法师协会到受托")
	t.check(Commissions.regular_open(book, Commissions.faction(&"society")), "协会的常规委托开了")
	Support.cleanup(PREFIX)


static func frame_old_save_no_toast(t: TestCase, root: Window) -> void:
	t.begin("342 B2 · 老档办《领炉牌》：铁匠铺本来就开着，不说「铁匠铺开放了」")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	var s: Control = W178._screen(f, root)
	s.notice_layer().clear()
	s._on_reported({"done": true, "got": {"opens": "smithy"}})
	t.check(s.notice_layer().current_text() == "", "不弹")
	s.queue_free()
	W178._cleanup()


static func _open_legion(book: CommissionBook) -> void:
	_done(book, [&"legion_forge_token", &"legion_check_materials", &"legion_clear_road", &"legion_permit"])
	book.rep["legion"] = 25


static func run_board(t: TestCase) -> void:
	t.begin("342 B2 · 告示栏：有一方开放常规才贴；第一次贴 4 张；没接的 3 局到期、接下的不到期；回营补位、栏上至少 2 张；同种子同结果；放弃的不回栏")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.market_seed = 7
	var book := m.commissions
	t.eq(NoticeBoard.first_fill(m), 0, "谁都没开：不贴")
	_open_legion(book)
	t.eq(NoticeBoard.first_fill(m), NoticeBoard.FIRST_FILL, "后勤部队开了：贴 4 张")
	t.eq(NoticeBoard.first_fill(m), 0, "只贴一次")
	t.eq(book.pins.size(), NoticeBoard.PINS, "6 个钉位")
	var ids := NoticeBoard.posted(book)
	t.check(ids.all(func(id: String) -> bool: return String(book.notes[id]["faction"]) == "legion"), "都是后勤部队的")
	t.check(ids.all(func(id: String) -> bool:
		var n: Dictionary = book.notes[id]
		if SecondNotes.ROWS.values().any(func(r: Dictionary) -> bool: return String(r["goal"]) == String(n["goal"])):
			return int(n["count"]) == 1 and int(n["funds"]) > 0     # NOTE-02 的新纸条不分档
		var span: Array = NoticeBoard.BANDS[StringName(String(n["goal"]))][int(n["band"])]
		return int(n["count"]) >= int(span[0]) and int(n["count"]) <= int(span[1]) and int(n["funds"]) > 0), "件数落在档里、有酬金")
	var m2 := MetaState.new(GameFlow.load_meta_rules())
	m2.market_seed = 7
	_open_legion(m2.commissions)
	NoticeBoard.first_fill(m2)
	t.eq(JSON.stringify(m2.commissions.notes), JSON.stringify(book.notes), "同种子同一局：贴的一样")
	var took := StringName(ids[0])
	var stay := ids[1]
	t.eq(Commissions.why_not(book, Commissions.def(took)), "", "栏上的能接")
	t.check(Commissions.take(book, Commissions.def(took)), "接下")
	t.check(not book.pins.has(String(took)), "接下的离开钉位")
	t.check(not Commissions.pause(book, took), "纸条不暂缓")
	for i in NoticeBoard.LIFE:
		m.runs += 1
		NoticeBoard.refresh(m)
		t.check(NoticeBoard.posted(book).size() >= NoticeBoard.FLOOR, "第 %d 局后栏上至少 2 张" % (i + 1))
	t.check(not book.notes.has(stay), "没接的 3 局后撤下")
	t.eq(book.state_of(took), CommissionBook.TAKEN, "接下的不到期")
	t.check(Commissions.abandon(book, took), "放弃")
	t.check(not book.notes.has(String(took)) and not book.pins.has(String(took)), "放弃的不回栏上")
	var back := CommissionBook.from_dict(JSON.parse_string(JSON.stringify(book.to_dict())))
	t.eq(JSON.stringify(back.to_dict()), JSON.stringify(book.to_dict()), "存档往返相同")


static func run_board_floor(t: TestCase) -> void:
	t.begin("396 第九节 · 告示栏保底：开了常规委托的每一方，每次刷新栏上至少一张自己的纸条；钉位满了顶掉多的那方最快到期的一张")
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.market_seed = 11
	var book := m.commissions
	var was := Commissions.active
	Commissions.active = book
	_open_legion(book)
	NoticeBoard.first_fill(m)
	book.arrived["pantheon"] = 0
	book.rep["pantheon"] = 30     # 25 点开日常委托
	var pan := Commissions.faction(&"pantheon")
	t.check(Commissions.regular_open(book, pan), "万神院开了日常委托")
	var of := func(fid: String) -> int: return NoticeBoard.posted(book).filter(func(nid: String) -> bool: return String(book.notes[nid]["faction"]) == fid).size()
	for i in 3:
		m.runs += 1
		NoticeBoard.refresh(m)
		t.check(of.call("pantheon") >= 1 and of.call("legion") >= 1, "第 %d 局后两方各至少一张" % (i + 1))
	for nid in NoticeBoard.posted(book):     # 栏上换成清一色后勤部队，钉位填满
		if String(book.notes[nid]["faction"]) == "pantheon":
			NoticeBoard.discard(book, StringName(nid))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	while book.pins.has(""):
		if not NoticeBoard._post(book, rng, Commissions.faction(&"legion")):
			break
	t.eq([of.call("pantheon"), book.pins.has("")], [0, false], "钉位满、万神院一张都没有")
	m.runs += 1
	NoticeBoard.refresh(m)
	t.check(of.call("pantheon") >= 1, "刷新后顶掉一张后勤部队的，贴上万神院的")
	Commissions.active = was


static func run_board_hand_in(t: TestCase) -> void:
	t.begin("342 B2 · 告示栏交货单：接下、营地交够办成；声望按这一方 note_rep（389 第八节，现在 3）、酬金；这一局办成的纸条留到下一局结算才清掉")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	_open_legion(book)
	book.board_init = true
	book.pins = ["note_1", "", "", "", "", ""]
	book.note_seq = 1
	book.notes["note_1"] = {"faction": "legion", "goal": "hand_in", "params": {"material": "metal"}, "count": 2, "band": 0, "left": 3,
		"name": "收金属", "text": "交 {n} 件金属材料", "funds": 17}
	var d := Commissions.def(&"note_1")
	t.check(d != null and d.tier == CommissionDef.TEMPLATE and d.stages[0].where == CommissionStage.CAMP, "纸条认成模板、营地交货")
	t.eq(f.take_commission(&"note_1"), "", "接下")
	T110._add(f.meta, c.items, &"iron_ore")
	T110._add(f.meta, c.items, &"iron_ore")
	var funds0 := f.meta.funds
	var r := f.report_commission(&"note_1")
	t.check(bool(r["done"]), "交够办成")
	t.eq(Commissions.reputation_of(d), Commissions.faction(&"legion").note_rep, "纸条的声望取这一方的 note_rep")
	t.eq(book.rep_of(&"legion"), 28, "声望 +3")
	t.eq(f.meta.funds - funds0, 17, "酬金")
	t.check(book.notes.has("note_1"), "这一局还留着（结算屏要写名字）")
	t.eq(String(book.receipts[0].get("name", "")), Names.of(d), "回执记了名字")
	f.meta.runs += 1
	NoticeBoard.refresh(f.meta)
	t.check(not book.notes.has("note_1") and book.state_of(&"note_1") == "", "下一局结算清掉")
	Support.cleanup(PREFIX)


static func frame_board_panel(t: TestCase, root: Window) -> void:
	t.begin("342 B2 · 常规页：手头几份、栏上的纸条（接下、还剩几局）、没开的那方写明差什么；字不裸")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	_open_legion(f.meta.commissions)
	var s: Control = W178._screen(f, root)
	s.show_tab("commissions")
	var p = s.commission_panel()
	p.show_sub("regular")
	var ids := NoticeBoard.posted(f.meta.commissions)
	t.eq(ids.size(), NoticeBoard.FIRST_FILL, "进基地贴了第一批")
	t.not_null(p.find_child("Hand", true, false), "写手头几份")
	t.not_null(p.find_child("Card_" + ids[0], true, false), "栏上的纸条有卡")
	t.not_null(p.find_child("Regular_society", true, false), "协会没开：写明差什么")
	t.check(p.find_child("Regular_legion", true, false) == null, "后勤开了：不写")
	t.eq(p.take(StringName(ids[0])), "", "按【接下】")
	t.not_null(p.find_child("Abandon_" + ids[0], true, false), "手头的有【放弃】")
	t.eq(Bare.audit(p, "board342"), [] as Array[String], "字不裸")
	CP.last_sub = "story"
	s.queue_free()
	W178._cleanup()

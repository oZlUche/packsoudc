## QA-Faithless-Choice（L1-04 实局接入增量，修复线，验收 sun-and-faithless 第 3～5 条）：
## 专属牌圆章里有图（谈判 = 天平，讨个价 = 偷袭标记配金币），牌面写「常驻 / 主动」，首行照裁定原文；
## 天平左栏：上方原报价、托盘、谈判物名与多抵，中段「讨个价 / 取消讨价」并排写省金与偷袭余次，底部突出还需补多少。
extends RefCounted

const Flow := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const Formal := preload("res://tests/run/p04_formal.gd")

const FIRST := {"01P2": {"zh": "托盘中最值钱的一件多抵一半，最多抵原报价的 25%", "en": "Top tray item adds half its value, capped at 25% of the asking price."},
	"01S2": {"zh": "成交时用 1 次偷袭，最多抵原报价的 40%", "en": "Spend 1 Ambush on a deal to cover up to 40% of the asking price."}}
const KIND := {"01P2": {"zh": "常驻", "en": "Passive"}, "01S2": {"zh": "主动", "en": "Active"}}
## sun-preview 定稿的详情
const DETAIL := {"01P2": {"zh": "向下取整。同价取先放的一件。实物不找零。", "en": "Round down. First item wins ties. No change for items."},
	"01S2": {"zh": "向下取整。成交且省金才扣 1 次偷袭。实物不找零。", "en": "Round down. Spend 1 Ambush only if the deal saves gold. No change for items."}}
const RIBBON := {"zh": "专属", "en": "Exclusive"}
const STALE := {"zh": "天平有变，请重新确认。", "en": "Offer changed. Confirm again."}
## acceptance#sun-live 定稿：补足后的最终扣款、旧档提示、提示期间与选后的无信者键
const PAY := {"zh": "成交扣 %d 金", "en": "You will pay %d gold"}
const HINT := {"zh": "再选一次无信者即可启用专属牌", "en": "Choose Faithless again to enable exclusive cards."}
const KEY := {"zh": ["选择", "已选"], "en": ["Select", "Selected"]}


static func run_card_text(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 专属牌首行照裁定原文（中英），详情写向下取整、不找零；牌面常驻 / 主动；圆章图存在")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for cid in ["01P2", "01S2"]:
			var rules := P07FaithlessRun.card_rules(cid).split("\n")
			t.eq(rules[0], String(FIRST[cid][lang]), "%s %s：首行" % [lang, cid])
			t.eq(rules[1] if rules.size() == 2 else "", String(DETAIL[cid][lang]), "%s %s：详情照定稿" % [lang, cid])
			t.eq(P07FaithlessRun.card_kind(cid), String(KIND[cid][lang]), "%s %s：%s" % [lang, cid, KIND[cid][lang]])
		t.eq([P07FaithlessRun.tx("ribbon"), P07FaithlessRun.tx("stale")], [String(RIBBON[lang]), String(STALE[lang])], "%s：牌标、过期提示照定稿" % lang)
	UiText.lang = "zh"
	for cid in ["01P2", "01S2"]:
		t.check(UiTheme.has_art(P07FaithlessRun.card_icon(cid)) and UiTheme.art_cached(P07FaithlessRun.card_icon(cid)) != null, "%s：圆章图在" % cid)
	UiText.lang = was


static func frame_card_face(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 正式场景 6 级质变位：两张专属牌圆章里有图、牌面写常驻 / 主动，不是空圈")
	var g := Flow._depart(root, true)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		Flow._free(g)
		return
	Flow._to_level(LevelModule.of(run), 6)
	var map = g.base()
	map.show_level_pick()
	Flow._past_normals(map.level_pick_panel())
	var panel: LevelPickPanel = map.level_pick_panel()
	if panel == null:
		t.check(false, "到了 6 级质变位")
		Flow._free(g)
		return
	for cid in ["01P2", "01S2"]:
		var card := panel.find_child("Own_" + cid, true, false) as Button
		var icon := card.find_child("Icon", true, false) as TextureRect if card != null else null
		var kind := card.find_child("Kind", true, false) as Label if card != null else null
		t.check(icon != null and icon.texture != null and icon.get_parent().name == "Medallion", "%s：圆章里有图" % cid)
		t.eq(kind.text if kind != null else "", P07FaithlessRun.card_kind(cid), "%s：牌面写%s" % [cid, P07FaithlessRun.card_kind(cid)])
	Flow._free(g)


static func frame_deal_column(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 天平左栏：上方原报价 / 托盘 / 谈判，中段讨个价键与省金、偷袭余次并排，底部还需补；键名讨个价 ↔ 取消讨价")
	var g := Flow._depart(root, true)
	var scr = Flow._to_ransom(g, ["01P2", "01S2"])
	if scr == null or scr.deal_panel() == null:
		t.check(false, "天平窗")
		Flow._free(g)
		return
	var run: RunState = g.flow.run
	var knife := ItemInstance.create(run.items.get_def(&"knife"))
	run.board.try_add(knife, true)
	scr.offer(knife.uid)
	var col: Control = scr.deal_panel()
	var order: Array = []
	for n in ["DealLines", "HaggleRow", "DealDue"]:
		var node := col.find_child(n, true, false) as Control
		order.append(node.get_index() if node != null else -1)
	t.check(order[0] >= 0 and order[0] < order[1] and order[1] < order[2], "上中下：账、讨个价、还需补（%s）" % [order])
	var key: Button = scr.haggle_button()
	var row := col.find_child("HaggleRow", true, false) as Control
	t.check(key != null and key.get_parent() == row and row.find_child("HaggleLine", true, false) != null and row.find_child("HaggleAmbush", true, false) != null,
		"讨个价键与省金、偷袭余次同一行")
	t.eq(key.text, P07FaithlessRun.tx("k_haggle"), "关着：讨个价")
	key.pressed.emit()
	t.eq([scr.haggle_on, key.text], [true, P07FaithlessRun.tx("k_haggle_off")], "开着：取消讨价")
	var q: Dictionary = scr.deal_quote()
	var due := col.find_child("DealDue0", true, false) as Label
	t.eq(due.text if due != null else "", P07FaithlessRun.tx("d_due") % int(q["due"]), "底部：还需补 %d 金" % int(q["due"]))
	t.check(due != null and due.get_theme_font_size("font_size") >= 20, "还需补那行是最大的字")
	t.check(not Flow._lines(scr).any(func(l): return String(l).begins_with(P07FaithlessRun.tx("d_due") % int(q["due"]))), "还需补不再混在上方的账里")
	Flow._free(g)


static func _due_text(scr) -> String:
	var due := scr.deal_panel().find_child("DealDue0", true, false) as Label
	return due.text if due != null else ""


## 点真加键直到按不动，返回每一步落到的金币数
static func _press_up(scr) -> Array:
	var seen: Array = []
	var st: StoneStepper = scr.coin_stepper()
	for _i in 8:
		if st.plus.disabled:
			break
		st.plus.pressed.emit()
		seen.append(scr.coins)
	return seen


static func frame_coin_steps(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 补金步进（sun-preview）：真加减键每步 10、最后一步只补缺口；底部写还差多少、补足后写成交扣多少；讨价 / 换物后金币随应付降、不自动加；成交只付应付")
	var g := Flow._depart(root, true)
	var scr = Flow._to_ransom(g, ["01P2", "01S2"])
	if scr == null or scr.deal_panel() == null:
		t.check(false, "天平窗")
		Flow._free(g)
		return
	var run: RunState = g.flow.run
	var knife := ItemInstance.create(run.items.get_def(&"knife"))
	run.board.try_add(knife, true)
	scr.offer(knife.uid)
	var plain := int(scr.deal_quote()["due"])
	t.eq(scr.set_haggle(true), "", "讨个价能开")
	var due := int(scr.deal_quote()["due"])
	var steps := _press_up(scr)
	var want: Array = []
	var c := 0
	while c < due:
		c = mini(c + 10, due)
		want.append(c)
	t.eq(steps, want, "应付 %d：真加键 %s，最后一步只补缺口" % [due, want])
	t.eq(_due_text(scr), P07FaithlessRun.tx("d_pay") % due, "补足：底部写成交扣 %d 金" % due)
	scr.coin_stepper().minus.pressed.emit()
	var back := due - (due % 10 if due % 10 > 0 else 10)
	t.eq([scr.coins, _due_text(scr)], [back, P07FaithlessRun.tx("d_due") % (due - back)], "减一下：回到 %d，底部写还需补 %d" % [back, due - back])
	_press_up(scr)
	t.eq(scr.set_haggle(false), "", "取消讨价")
	t.eq([scr.coins, int(scr.deal_quote()["due"])], [due, plain], "应付变多：金币不自动加")
	t.eq(_press_up(scr).back(), plain, "再按加键：补到 %d 为止" % plain)
	scr.set_haggle(true)
	t.eq(scr.coins, due, "开讨价，应付变少：已放的 %d 降到 %d" % [plain, due])
	var m0 := run.wallet.balance
	var a0 := run.skills.uses_of(&"ambush")
	t.eq(scr.pay(), "", "成交")
	t.eq([m0 - run.wallet.balance, a0 - run.skills.uses_of(&"ambush")], [due, 1], "只付 %d（比不讨价少 %d），扣 1 次偷袭" % [due, plain - due])
	Flow._free(g)


static func frame_old_save_hint(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Choice · 旧档轻提示（sun-and-faithless 第 1 条）：出发页无信者那一格；开关关不提示；开着、没有选择记录才提示，键能点；点了记下、提示消失；不弹窗")
	var g := Formal.game(root, Flow.PREFIX)
	var flow: GameFlow = g.flow
	var fac := Pantheon.faction()
	if fac != null:
		flow.meta.commissions.arrived[String(fac.id)] = 1
	flow.new_run()
	var setup = g.base()
	setup._sync_faith()
	var panel = setup.faith_panel()
	if panel == null:
		t.check(false, "出发页信仰横条")
		Flow._free(g)
		return
	flow.settings.earth_trial = false
	panel.refresh()
	t.check(panel.find_child("FaithlessHint", true, false) == null, "试验关着：不提示")
	flow.settings.earth_trial = true
	panel.refresh()
	var hint := panel.find_child("FaithlessHint", true, false) as Label
	var key := panel.find_child("Choose_none", true, false) as Button
	t.check(hint != null and hint.text == P07FaithlessRun.tx("hint_old") and hint.get_parent() == key.get_parent(), "开着、旧档没有记录：无信者那一格下写提示")
	t.check(key != null and not key.disabled, "无信者的键能点（再选一次）")
	t.eq(key.text if key != null else "", KEY[UiText.lang][0], "提示期间键写「选择」")
	t.eq(flow.meta.flag(P07FaithlessRun.FLAG), 0, "提示不立旗")
	key.pressed.emit()
	key = panel.find_child("Choose_none", true, false) as Button
	t.eq([flow.meta.flag(P07FaithlessRun.FLAG), panel.find_child("FaithlessHint", true, false) == null, key.disabled if key != null else false], [1, true, true], "点了：记下，提示消失，键回到已选")
	t.eq(key.text if key != null else "", KEY[UiText.lang][1], "选后键写「已选」")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		t.eq([P07FaithlessRun.tx("d_pay"), P07FaithlessRun.tx("hint_old"), UiText.t("pantheon.choose_none"), UiText.t("pantheon.chosen_none")],
			[PAY[lang], HINT[lang], KEY[lang][0], KEY[lang][1]], "%s：扣款、旧档提示、选择 / 已选按定稿" % lang)
	UiText.lang = was
	t.eq(root.get_children().filter(func(n): return n is AcceptDialog or n is ConfirmationDialog).size(), 0, "不弹窗")
	Flow._free(g)

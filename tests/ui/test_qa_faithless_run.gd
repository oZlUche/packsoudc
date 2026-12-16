## QA-Faithless-Choice（L1-04 实局接入增量，修复线，验收 sun-and-faithless 第 3～5 条）：
## 专属牌圆章里有图（谈判 = 天平，讨个价 = 偷袭标记配金币），牌面写「常驻 / 主动」，首行照裁定原文；
## 天平左栏：上方原报价、托盘、谈判物名与多抵，中段「讨个价 / 取消讨价」并排写省金与偷袭余次，底部突出还需补多少。
extends RefCounted

const Flow := preload("res://tests/ui/test_p07_faithless_run_flow.gd")

const FIRST := {"01P2": {"zh": "托盘中最值钱的一件多抵一半，最多抵原报价的 25%", "en": "Top tray item adds half its value, capped at 25% of the asking price."},
	"01S2": {"zh": "成交时用 1 次偷袭，最多抵原报价的 40%", "en": "Spend 1 Ambush on a deal to cover up to 40% of the asking price."}}
const KIND := {"01P2": {"zh": "常驻", "en": "Passive"}, "01S2": {"zh": "主动", "en": "Active"}}


static func run_card_text(t: TestCase) -> void:
	t.begin("QA-Faithless-Choice · 专属牌首行照裁定原文（中英），详情写向下取整、不找零；牌面常驻 / 主动；圆章图存在")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for cid in ["01P2", "01S2"]:
			var rules := P07FaithlessRun.card_rules(cid).split("\n")
			t.eq(rules[0], String(FIRST[cid][lang]), "%s %s：首行" % [lang, cid])
			t.check(rules.size() == 2 and rules[1].contains("向下取整" if lang == "zh" else "Rounded down") and rules[1].contains("不找零" if lang == "zh" else "no change"),
				"%s %s：详情写向下取整、不找零" % [lang, cid])
			t.eq(P07FaithlessRun.card_kind(cid), String(KIND[cid][lang]), "%s %s：%s" % [lang, cid, KIND[cid][lang]])
	UiText.lang = "zh"
	t.check(P07FaithlessRun.card_rules("01P2").split("\n")[1].contains("先放"), "谈判详情：同价先放者")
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

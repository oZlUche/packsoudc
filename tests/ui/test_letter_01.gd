## LETTER-01 守夜人的六封信：第三次撤离起每次出征后三成来一封，没回不来下一封；两种回法改下一封头一句、给的东西不同；
## 弹「获得」；图鉴重看；读档不重抽、不重领；旧存档从第一封开始；信键的红点与那盆花；大字 1280×720 下整封看得全
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const VIEW := preload("res://ui/widgets/letters_view.gd")


static func _run(m: MetaState, id: String, extracted: bool = false) -> void:
	var r := RunResult.new()
	r.run_id = id
	r.outcome = &"extracted" if extracted else &"defeated"
	m.absorb(r)


## 一直出征到来了下一封
static func _until(m: MetaState, tag: String) -> int:
	for i in 80:
		_run(m, "%s-%d" % [tag, i])
		if WatchLetters.waiting(m) >= 0:
			return i + 1
	return -1


static func run_arrive(t: TestCase) -> void:
	t.begin("LETTER-01 来信：不到三次撤离不来；之后约三成；没回的在就不来；六封之后不来；同一局不重抽")
	var content := TestSupport.content()
	var m := MetaState.new()
	m.extractions = 1
	for i in 40:
		_run(m, "early-%d" % i)
	t.eq(m.letters, {}, "撤离不到三次：四十局都没有信")
	t.check(not m.to_dict().has("letters"), "没来过信：存档不写键")
	m.extractions = 2
	_run(m, "third", true)
	t.eq(m.extractions, 3, "第三次撤离（这一局起就会掷）")
	var hits := 0
	for i in 400:
		var probe := MetaState.new()
		probe.extractions = 3
		hits += int(WatchLetters.after_run(probe, "p-%d" % i))
	t.check(hits > 90 and hits < 150, "四百局里 %d 局来信，约三成" % hits)
	for at in 6:
		if WatchLetters.waiting(m) < 0:
			t.check(_until(m, "l%d" % at) > 0, "第 %d 封来了" % (at + 1))
		t.eq(WatchLetters.waiting(m), at, "是第 %d 封" % (at + 1))
		for i in 30:
			_run(m, "wait-%d-%d" % [at, i])
		t.eq(WatchLetters.came(m), at + 1, "没回：三十局不来新的")
		var once := MetaState.from_dict(m.to_dict(), content.items)
		t.eq(once.letters, m.letters, "读档：还是这封")
		t.check(not WatchLetters.reply(m, content.items, at % 2).is_empty(), "回了")
		t.eq(WatchLetters.reply(m, content.items, 0), {}, "回过的不能再回")
	t.check(WatchLetters.bloomed(m), "六封回完：花摆出来")
	t.eq(_until(m, "after"), -1, "六封之后不再来")
	t.eq(WatchLetters.from_save(null), {}, "旧存档没有这一项：从头开始")
	t.eq(WatchLetters.from_save({"came": 2.0, "said": [1.0, 0.0, 1.0]}), {"came": 2, "said": [1, 0]}, "多出来的回信丢掉")


static func run_replies(t: TestCase) -> void:
	t.begin("LETTER-01 两种回法各走一遍：给的东西对得上，下一封头一句对得上，正文不变")
	var content := TestSupport.content()
	var want := [
		[["ale", 1, 0], ["", 0, 10]], [["rope_coil", 1, 0], ["", 0, 15]], [["wild_berry", 2, 0], ["wild_berry", 2, 0]],
		[["", 0, 20], ["ration", 1, 0]], [["", 0, 25], ["bandage", 2, 0]], [["", 0, 0], ["", 0, 0]]]
	for pick in 2:
		var m := MetaState.new()
		for at in 6:
			m.letters = {"came": at + 1, "said": WatchLetters.said(m)}
			var text := WatchLetters.text_of(m, at)
			var body := UiText.pick(WatchLetters.LETTERS[at]["text"])
			t.check(text.ends_with(body), "第 %d 封正文在" % (at + 1))
			if at == 0:
				t.eq(text, body, "第一封没有头一句")
			else:
				t.eq(text.split("\n\n")[0], UiText.pick(WatchLetters.LETTERS[at]["after"][pick]), "头一句照上一封的回法")
			var funds := m.funds
			var id := StringName(want[at][pick][0])
			var had := _count(m, id)
			var got := WatchLetters.reply(m, content.items, pick)
			t.eq(m.funds - funds, want[at][pick][2], "第 %d 封回法 %d：金币" % [at + 1, pick])
			t.eq(_count(m, id) - had, want[at][pick][1], "道具件数")
			t.eq(got["flower"], at == 5, "只有第六封给花")
	t.eq(UiText.pick(WatchLetters.LETTERS[1]["after"][0]), "灯油我没有，酒倒是照登记寄了。", "设计给的第一句")
	for letter in WatchLetters.LETTERS:
		for a in letter.get("after", []):
			t.check(String(a["zh"]).length() <= 30, "头一句不超过三十字")


static func _count(m: MetaState, id: StringName) -> int:
	return m.warehouse.items().filter(func(i: ItemInstance) -> bool: return i.def.id == id).size() if id != &"" else 0


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("LETTER-01 营地：信键带红点；合上信留着；回了弹获得、存了盘；图鉴重看；六封后换成花")
	var game = F._game(root, {})
	var flow: GameFlow = game.flow
	flow.show_meta()
	var home = game.base()
	var key: Button = home.find_child("LetterKey", true, false)
	t.check(not key.visible and not home._flower.visible, "没信：信键和花都不露")
	flow.meta.letters = {"came": 1, "said": []}
	home._refresh()
	t.check(key.visible and (key.get_node("RedDot") as RedDot).visible, "来信：信键露出来，有红点")
	key.pressed.emit()
	t.not_null(home._letter_sheet, "打开信")
	t.check(home.escape(), "Esc 合上")
	t.check(home._letter_sheet == null and key.visible, "不回：信还在")
	home.show_letter()
	(home._letter_sheet.find_child("Reply_0", true, false) as Button).pressed.emit()
	t.not_null(home._camp_gift_popup, "弹获得")
	t.check(not key.visible, "回了：信键收起")
	var saved := MetaSave.read(flow.items, flow.meta_path, flow.meta_rules)
	t.eq([saved.letters, _count(saved, &"ale")], [{"came": 1, "said": [0]}, 1], "存盘：回信和麦酒都在")
	home.reply_letter(0)
	t.eq(_count(flow.meta, &"ale"), 1, "不能再领一次")
	home.close_camp_gift()
	home.open_shelf("codex")
	home.show_codex_filter("letters")
	t.check(home._letters_page.visible, "图鉴有这一页")
	t.eq(VIEW.rows(flow.meta), [[WatchLetters.text_of(flow.meta, 0), "灯油不够，借我点。"]], "写着信和自己的回信")
	home.close_shelf()
	flow.meta.letters = {"came": 6, "said": [0, 0, 0, 0, 0]}
	home._refresh()
	home.show_letter()
	home.reply_letter(1)
	t.not_null(home._camp_gift_popup, "第六封弹花")
	home.close_camp_gift()
	t.check(home._flower.visible and not key.visible, "花摆出来，信键没了")
	flow.show_meta()
	t.check(game.base()._flower.visible, "再回营地还在")
	F._close(game)


static func frame_fits(t: TestCase, root: Window) -> void:
	t.begin("LETTER-01 大字档六封中英都整封装得下")
	var keep := UiTheme.text_size
	var lang := UiText.lang
	UiTheme.set_text_size(&"large")
	for l in ["zh", "en"]:
		UiText.lang = l
		var game = F._game(root, {})
		UiTheme.set_text_size(&"large")
		UiText.lang = l
		game.flow.show_meta()
		var home = game.base()
		for at in 6:
			var said := []
			for i in at:
				said.append(0)
			game.flow.meta.letters = {"came": at + 1, "said": said}
			var sheet: Control = home.show_letter()
			var need := (sheet.get_child(0).get_child(0) as Control).get_combined_minimum_size()
			t.check(need.y < 960.0 and need.x < 1500.0, "%s 第 %d 封 %s" % [l, at + 1, need])
			home.close_letter()
		F._close(game)
	UiText.lang = lang
	UiTheme.set_text_size(keep)

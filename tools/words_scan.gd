## WORDS-01：把玩家看得到的效果文字按显示出来的样子扫一遍：太长的、用了没解释的词的、缺英文的。加了新内容跑一次：
##
##     godot --headless --path . --script res://tools/words_scan.gd -- [--kind=items,cards,events,enemies,ui] [--id=字] [--all]
##
## 不带参数 = 四样都扫，只列有毛病的；`--all` 连没毛病的一起印出来（改字前通读用）；有毛病退出码 1。
## 规矩见 docs/reports/455-description-wording-standard.md 第九节。留下的例外写在 [constant OK_FILE]，一条一个原因。
extends CliTool

const OK_FILE := "res://tools/words_scan_ok.json"
const COLS := 24.0     # 一行几个汉字宽（英文字母算半个）
const ROWS := 4
const ROWS_EN := 6     # 同一句话英文要长出一半
const KINDS: Array[String] = ["items", "cards", "events", "enemies"]

var _flow: GameFlow
var _known := {}
var _bad := 0
var _seen := 0
var _all := false
var _only := ""
var _ok := {}
var _used := {}


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	_all = opts.has("all")
	_only = String(opts.get("id", ""))
	if FileAccess.file_exists(OK_FILE):
		_ok = JSON.parse_string(FileAccess.get_file_as_string(OK_FILE))
	var kinds: PackedStringArray = String(opts.get("kind", ",".join(KINDS))).split(",")
	_flow = NodeTrial.new_flow("user://words_scan")
	var why := NodeTrial.enter(_flow, {"kind": "battle"})
	if why != "":
		push_error(why)
		finish(2)
		return
	for kind in kinds:
		call("_" + kind)
	NodeTrial.leave(_flow)
	NodeTrial.remove_saves(_flow)
	for id: String in _ok:
		if _only == "" and kinds.size() == KINDS.size() and not _used.has(id):
			_bad += 1
			print("✗ %s 例外表里有它，可它没毛病了：删掉这一行" % id)
	print("WORDS_SCAN 看了 %d 段，有毛病 %d 段" % [_seen, _bad])
	finish(1 if _bad > 0 else 0)


## 同一段两种语言各取一遍：[param make] 按当前语言写出那段字
func _look(id: String, make: Callable) -> void:
	if _only != "" and not id.contains(_only):
		return
	_seen += 1
	var ills: Array[String] = []
	UiText.lang = "zh"
	var zh := String(make.call()).strip_edges()
	ills.append_array(ills_of(zh, _terms()))
	UiText.lang = "en"
	var en := String(make.call()).strip_edges()
	UiText.lang = "zh"
	if zh != "":
		if (en == "" and not id.begins_with("items/")) or _han.search(en) != null:
			ills.append("缺英文")
		elif rows_of(en) > ROWS_EN:
			ills.append("英文 %d 行" % rows_of(en))
	if not ills.is_empty():
		if _ok.has(id):
			_used[id] = true
			if not _all:
				return
		else:
			_bad += 1
	if _all or not ills.is_empty():
		print("%s %s　%s\n    %s\n    %s" % ["✗" if not ills.is_empty() else "·", id, "；".join(ills), zh.replace("\n", "\n    "), en.replace("\n", "\n    ")])


static var _han := RegEx.create_from_string("[\\x{4e00}-\\x{9fff}]")
static var _quoted := RegEx.create_from_string("【([^】]+)】")


## 中文这一段的毛病
static func ills_of(text: String, known: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var n := rows_of(text)
	if n > ROWS:
		out.append("%d 行" % n)
	for clause in clauses_of(text):
		if em(clause) > COLS:
			out.append("一口气太长「%s」" % clause)
	for m in _quoted.search_all(text):
		if not known.has(m.get_string(1)) and not text.contains(m.get_string() + "："):     # 「【某某】：……」自己就在解释
			out.append("没解释【%s】" % m.get_string(1))
	return out


## 折成 [constant COLS] 宽以后有几行
static func rows_of(text: String) -> int:
	return ClauseWrap.wrap(text, COLS, em).split("\n", false).size() if text != "" else 0


static func clauses_of(text: String) -> PackedStringArray:
	var s := text
	for c in "，；。：！？、（）":
		s = s.replace(c, "\n")
	return s.split("\n", false)


## 有几个汉字宽
static func em(text: String) -> float:
	var w := 0.0
	for i in text.length():
		w += 1.0 if text.unicode_at(i) > 0x2000 else 0.5
	return w


## 停上去看得到解释的词：词条、机制词、状态、标签、神牌；再加图鉴页名、道具名、敌人名、牌名、地点名
func _terms() -> Dictionary:
	if not _known.is_empty():
		return _known
	for w: String in Glossary.TERMS:
		_known[Glossary.term_name(w)] = true
	for w: String in Glossary.marked_terms():
		_known[w] = true
	for w: String in CardTerms.known(LevelModule.of(_flow.run)):
		_known[w] = true
	for id in _flow.items.all_ids():
		_known[Names.of(_flow.items.get_def(id))] = true
	for p in GameFlow.load_help_pages():
		_known[Names.of(p)] = true
	for id in _flow.buff_defs:
		_known[Names.of(_flow.buff_defs[id])] = true
	for id in _flow.faith_defs:
		_known[Names.of(_flow.faith_defs[id])] = true
	return _known


func _items() -> void:
	for id in _flow.items.all_ids():
		var def := _flow.items.get_def(id)
		_look("items/%s" % id, func() -> String: return plain(String(ItemTooltip.describe_full(ItemInstance.create(def))["body"]), Names.description_of(def)))


## 悬浮窗正文 → 显示出来的几行字。「名称　数值」的表是读数，一眼扫过去，不算在四行里；作者写的说明也不算
static func plain(body: String, desc: String) -> String:
	if UiText.lang == "en" and _han.search(Glossary.strip_bbcode(body).replace(Glossary.strip_bbcode(desc), "") if desc != "" else Glossary.strip_bbcode(body)) != null:
		return Glossary.strip_bbcode(body)     # 表里漏翻的也要看得见
	var s := RegEx.create_from_string("(?s)\\[table=2\\].*?\\[/table\\]").sub(body, "", true)
	s = Glossary.strip_bbcode(s)
	if desc != "":
		s = s.replace(Glossary.strip_bbcode(desc), "")
	var out: Array[String] = []
	for line in s.split("\n", false):
		if line.strip_edges() != "":
			out.append(line.strip_edges())
	return "\n".join(out)


func _cards() -> void:
	var level: LevelModule = LevelModule.of(_flow.run)
	for id: StringName in level.rules().card_ids():
		_look("cards/%s" % id, func() -> String: return Glossary.strip_bbcode(TextTemplate.plain(level.card_text(id))))


func _events() -> void:
	var node := _flow.run.map.get_node(NodeTrial.TARGET)
	var ctx := TextTemplate.context_for(_flow.run, node)
	for id in _flow.event_defs:
		var def: EventDef = _flow.event_defs[id]
		for i in def.options.size():
			var opt := def.options[i] as EventOption
			_look("events/%s#%d" % [id, i + 1], func() -> String: return TextTemplate.plain(opt.label_for(), TextTemplate.option_context(ctx, opt, node)))
			if opt.hint_when_hidden != "":
				_look("events/%s#%d.hint" % [id, i + 1], func() -> String: return TextTemplate.plain(opt.hint_for(), ctx))


func _enemies() -> void:
	for id in _flow.enemies.enemy_ids():
		_look("enemies/%s" % id, func() -> String:
			return "\n".join(StatsStrip.specials_of(EnemyKit.spec_of({"enemy": String(id)}, _flow.enemies, null, _flow.items, true))))

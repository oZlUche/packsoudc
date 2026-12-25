## 升级牌说明的大数字式排版（作者 12-25 选 B，效果写在前、数字在后）：[method CardFace.parse] 的块 → 一段富文本。
## 只有一条效果时数字最大，条数越多越小；时机、补充用小字，几档数字只把现在这一层的放大。
class_name CardFaceText
extends RefCounted

const VALUE := Color("8a4a12")
const SOFT := Color("7a5a30")
const LINE := Color("b8954f")
## 相对说明字号的倍数：一条 / 两条 / 更多条效果时的数字
const BIG: Array[float] = [2.8, 1.9, 1.5]
## 摊开的小牌：数字接在效果后面，不另起一行
const BIG_TILE := 1.5
const BIG_LEAST := 1.4     # 数字至少是正文的几倍
const BIG_STEPS := 1.8     # 有几档时一行要排得下几个数
const BIG_STEPS_BASE := 1.5
const STEP_OFF := 0.5     # 别的层的数字是大数字的几倍
const PAIR_LONG := 13     # 分支超过这么多字：名字单独一行
const PAIR_LONG_EN := 26
const TIERS_ROW := 3
const BASE_SIZE := 1.15
const SMALL := 0.84
## 没有数字的牌（【轻笼】）：字越少排得越大，[最多几个字, 倍数]；西文两个字母算一个字
const PROSE := [[8, 1.8], [14, 1.5], [26, 1.3], [40, 1.15]]
const PUNCH_MAX := 8     # 「兽栏外的宠物，重量减半」：后半句不超过这么多字就单独放大，前半句当时机
const PUNCH_NOT: Array[String] = ["或", "不", "最多", "但", "并", "也", "且", "只"]     # 这些开头的是补充，不单独放大


## [param step] = 拿了是第几层（从 1 起），[param most] = 最多几层；[param fold] = 按字号折行（一段纯文字, 字号 → 折好的），没有就交给自动折行
static func build(text: String, terms: Array, px: int, step: int, most: int, tile: bool = false, fold: Callable = Callable()) -> String:
	var blocks := CardFace.parse(text)
	var rows := CardFace.row_count(blocks)
	var out: Array[String] = []
	var top := ""
	var prose := 0.0 if tile else _prose_scale(blocks)
	if prose > 0.0:
		blocks = _punch(blocks)
		prose = _prose_scale(blocks)
		if blocks[0].kind != "when":
			top = _rule() + "\n"     # 放在 [center] 外面：紧跟在它后面，引擎会先空出一行
	for i in blocks.size():
		var b: Dictionary = blocks[i]
		match String(b.kind):
			"when":
				out.append(_piece(b.text, SMALL, px, terms, fold, SOFT))
				if i == 0 and not tile and blocks.size() > 1:
					out.append(_rule())
			"row":
				out.append(_row(b, rows, px, step, most, terms, tile, fold))
			"pair":
				out.append(_pair(b, px, terms, tile, fold))
			"tiers":
				out.append(_tiers(b.list, px))
			"note":
				out.append(_piece(b.text, SMALL, px, terms, fold, SOFT))
			_:
				out.append(_piece(b.text, maxf(prose, 1.0), px, terms, fold))
	var all := "\n".join(out)
	return all if tile else "%s[center]%s[/center]" % [top, all]


static func _rule() -> String:
	return "[hr width=78%% height=2 color=#%s align=center]" % LINE.to_html(false)


## 整张牌都没有数字行时，正文放大几倍；有数字行、分支、几档的 = 0，照原来排
static func _prose_scale(blocks: Array[Dictionary]) -> float:
	var ems := 0.0
	for b in blocks:
		if b.kind == "text":
			ems += _ems(b.text)
		elif b.kind != "when":
			return 0.0
	for row: Array in PROSE:
		if ems <= row[0]:
			return row[1] if ems > 0.0 else 0.0
	return 0.0 if ems == 0.0 else 1.0


## 只有一句、两个分句、后半句很短：前半句当时机，后半句单独放大
static func _punch(blocks: Array[Dictionary]) -> Array[Dictionary]:
	if blocks.size() != 1 or blocks[0].kind != "text":
		return blocks
	var parts := String(blocks[0].text).split("，")
	if parts.size() != 2 or parts[1].length() > PUNCH_MAX or PUNCH_NOT.any(func(w: String) -> bool: return parts[1].begins_with(w)):
		return blocks
	return [{"kind": "when", "text": parts[0]}, {"kind": "text", "text": parts[1]}]


static func _row(b: Dictionary, rows: int, px: int, step: int, most: int, terms: Array, tile: bool, fold: Callable) -> String:
	var big := BIG_TILE if tile else BIG[clampi(rows, 1, BIG.size()) - 1]
	var steps: Array = b.steps
	if not steps.is_empty():
		big = minf(big, BIG_STEPS if b.base == "" else BIG_STEPS_BASE)
	var lone := false     # 「按什么算」太长，和数字挤一行就把数字压小了：各占一行
	if not tile:
		var fit := _fit(b, big, px, b.base)
		lone = b.base != "" and fit < BIG_LEAST
		big = _fit(b, big, px, "") if lone else fit
	var value := ""
	if steps.is_empty() or step <= 0 or steps.size() != most:     # 不是逐层的几档（「放进 1 / 2 / 3 件」那种）：几个数一样大
		value = _num(b.value, big, px)
	else:
		var at := clampi(step, 1, steps.size()) - 1
		var bits: Array[String] = []
		for i in steps.size():
			bits.append(_num(steps[i], big, px) if i == at else "[font_size=%d][color=#%s]%s[/color][/font_size]" % [_px(px, maxf(big * STEP_OFF, SMALL)), SOFT.to_html(false), steps[i]])
		value = "  ".join(bits)
	if b.unit != "":
		value += "[font_size=%d][color=#%s] %s[/color][/font_size]" % [_px(px, 1.0 if tile else BASE_SIZE), VALUE.to_html(false), b.unit]
	if b.base != "":
		var base := Glossary.mark_rich(b.base, terms)
		var small := "[font_size=%d]%s[/font_size]" % [_px(px, 1.0 if tile else BASE_SIZE), base]
		value = ("%s\n%s" if lone else "%s %s") % ([value, small] if String(b.base).begins_with("of ") else [small, value])
	return _piece(b.name, 1.0, px, terms, fold) + ("  " if tile else "\n") + value


## 数字那一行（按什么算 + 数字 + 单位）一行放得下的倍数。字宽按字估：汉字一个字号，西文半个，大字里的数字六成
static func _fit(b: Dictionary, big: float, px: int, base: String) -> float:
	var room := (LevelPickPanel.CARD_W - LevelPickPanel.CARD_PAD * 2.0 - LevelPickPanel.FACE_SLACK) / UiTheme.sz(px) - 0.5
	var rest: float = (_ems(base) + _ems(b.unit) + 0.6) * BASE_SIZE
	var wide := 0.0
	if b.steps.is_empty():
		wide = _ems(b.value, true)
	else:
		for i in b.steps.size():
			wide += _ems(b.steps[i], true) * (1.0 if i == 0 else STEP_OFF)
		rest += (b.steps.size() - 1) * 0.6
	return clampf((room - rest) / maxf(wide, 0.1), 1.0, big)


static func _ems(s: String, digits: bool = false) -> float:
	var out := 0.0
	for i in s.length():
		var c := s[i]
		out += 1.0 if s.unicode_at(i) >= 0x2e80 or c == "%" else 0.65 if digits else 0.55
	return out


## 分支：名字一行（小字），效果在下面；效果里认得出的数字接着放大
static func _pair(b: Dictionary, px: int, terms: Array, tile: bool, fold: Callable) -> String:
	var name := "[color=#%s]%s[/color]" % [VALUE.to_html(false), Glossary.mark_rich(b.name, terms)]
	var long: bool = (b.name + b.text).length() > (PAIR_LONG_EN if CardFace.is_latin(b.text) else PAIR_LONG)
	if tile or not long:
		return "%s  %s" % [name, _numbers(b.text, 1.0 if tile else 1.3, px, terms)]
	return "%s\n%s" % [name, _piece(b.text, SMALL, px, terms, fold, null)]


## 几档：「铜 10%」一档一组，每行三组
static func _tiers(list: Array, px: int) -> String:
	var lines: Array[String] = []
	var line: Array[String] = []
	for t in list:
		line.append("[font_size=%d][color=#%s]%s[/color][/font_size] %s" % [_px(px, SMALL), SOFT.to_html(false), t[0], _num(String(t[1]).replace(" ", ""), 1.0, px)])
		if line.size() == TIERS_ROW:
			lines.append("  ".join(line))
			line.clear()
	if not line.is_empty():
		lines.append("  ".join(line))
	return "\n".join(lines)


## 一段正文：先折行再上色
static func _piece(text: String, scale: float, px: int, terms: Array, fold: Callable, color: Variant = null) -> String:
	var size := _px(px, scale)
	var laid: String = fold.call(text, size) if fold.is_valid() else text
	var out := _numbers(laid, 1.2 * maxf(scale, 1.0), px, terms) if color == null else Glossary.mark_rich(laid, terms)
	if color != null:
		out = "[color=#%s]%s[/color]" % [(color as Color).to_html(false), out]
	return out if scale == 1.0 else "[font_size=%d]%s[/font_size]" % [size, out]


## 句子里带正负号或百分号的数字放大一点、上色
static func _numbers(text: String, scale: float, px: int, terms: Array) -> String:
	var re := RegEx.create_from_string("(?<!\\d)[+−×]\\s?\\d[\\d.]*%?|(?<![\\d.])\\d[\\d.]*%")
	var marked := Glossary.mark_rich(text, terms)
	var out := ""
	var from := 0
	for hit in re.search_all(marked):
		out += marked.substr(from, hit.get_start() - from) + _num(hit.get_string(), scale, px)
		from = hit.get_end()
	return out + marked.substr(from)


static func _num(text: String, scale: float, px: int) -> String:
	return "[font=%s][font_size=%d][color=#%s]%s[/color][/font_size][/font]" % [_font_path(), _px(px, scale), VALUE.to_html(false), text]


static func _px(px: int, scale: float) -> int:
	return maxi(LevelPickPanel.BODY_MIN, roundi(px * scale))     # [method UiTheme.set_rich] 会再过一遍字号档，这里不过


static func _font_path() -> String:
	return "res://assets/fonts/" + UiPalette.FONT_DISPLAY

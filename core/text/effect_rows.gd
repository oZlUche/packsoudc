## 道具效果的两列排版（作者 12-23）：名称靠左、数值靠右，每项一行，所有行共用窗口右边线。
##
## 生成句仍由各处自己写（[AdjacencyText]、[Glossary]…），这里只在排版前把「名称 数值」的句子拆成一行一项：
## [method mark] 给能拆的句子插入分隔符，[method layout] 把连续的几行排成表。拆不了的长规则原样当正文。
class_name EffectRows
extends RefCounted

const SEP := "\u001f"
## 数值（连单位、后缀）最多多少个字宽：再长就不是数值而是说明，整句留作正文
const VALUE_EMS := 9.5
## 名称最多折几行：再长的留作正文
const NAME_LINES := 2
const SIZE := 20     # 正文字号 = ItemTooltip.BODY_SIZE（core 不引界面）
const ICON_WIDTH := 20.0

static var _tag := RegEx.create_from_string("\\[img[^\\]]*\\][^\\[]*\\[/img\\]|\\[/?(?:b|i|u|color|url|font_size|center|right|table|cell)\\b[^\\]]*\\]")
static var _bracket := RegEx.create_from_string("\\[[^\\]]*\\]")
static var _number := RegEx.create_from_string("[+\\-−×]?\\d+(?:\\.\\d+)?%?(?: / \\d+)?")


## 一行：名称、数值（数值加粗）
static func pair(name: String, value: String) -> String:
	return "%s%s[b]%s[/b]" % [name, SEP, value]


## 附加规则能不能拆：条件里带数的（「若生命不高于 30%」）拆开会让人看错，留作正文
static func rule_splits(rule: AbilityRule) -> bool:
	if rule == null:
		return false
	return _number.search(Glossary.costs_text(rule, true)) == null


## 把生成句拆成行：每个带一个数的分句一行。有一行放不成两列（没有数、数值太长、名称太长）就整句原样返回
static func mark(text: String) -> String:
	if text.contains("\n"):
		var each: Array[String] = []
		for line in _balance(Array(text.split("\n"))):
			each.append(mark(line))
		return "\n".join(each)
	var masked := _mask(text)
	var hits := _number.search_all(masked)
	if hits.is_empty():
		return text
	var out: Array[String] = []
	var indent := "　".repeat(text.length() - text.lstrip("　").length() + 1)
	var from := 0
	for i in hits.size():
		var to := text.length()
		if i + 1 < hits.size():     # 这个数和下一个数之间要有分句符，断在它后面
			to = _clause_end(masked, hits[i].get_end(), hits[i + 1].get_start())
			if to < 0:
				return mark_tail(text)
		var name := text.substr(from, hits[i].get_start() - from).strip_edges(false, true)
		var value := text.substr(hits[i].get_start(), to - hits[i].get_start())
		if i + 1 < hits.size():
			value = value.rstrip("，、；,; ")
		var stop := maxi(masked.rfind("；", hits[i].get_start()), masked.rfind(";", hits[i].get_start())) + 1
		if stop > from:     # 前面还有一条没有数的规则：自己一行
			out.append((indent if i > 0 else "") + text.substr(from, stop - 1 - from).strip_edges(false, true))
			name = indent + text.substr(stop, hits[i].get_start() - stop).strip_edges()
		elif i > 0:     # 同一句的后几项缩进一格，看得出归上一行的时机 / 对象
			name = indent + name
		var tail := ""
		if i + 1 == hits.size() and not _fits(name, value):     # 句尾没有数的半句（「弹开更久」「扎根」）太长：另起一行
			var cut := _clause_end(masked, hits[i].get_end(), text.length())
			if cut > 0:
				tail = indent + text.substr(cut).strip_edges()
				value = text.substr(hits[i].get_start(), cut - 1 - hits[i].get_start())
		out.append(name + SEP + value)
		if tail != "":
			out.append(tail)
		from = to
	out = _balance(out)
	for row in out:
		if not row.contains(SEP):
			continue
		var cells := row.split(SEP)
		if Glossary.strip_bbcode(cells[0]).strip_edges() == "" or not _fits(cells[0], cells[1]):
			return mark_tail(text)
	return "\n".join(out)


## 整句拆不成两列（条件里带数，如「若对手流血至少 3 层」）时，至少把句尾的效果一项一行拆出来：条件自己一行，
## 下面缩进写「自身获得【血怒】 ×2」。句尾不是效果的原样返回
static func mark_tail(text: String) -> String:
	if text.contains("\n"):
		return text
	var masked := _mask(text)
	var cuts: Array[int] = []     # 从后往前，每个效果分句从哪开始
	var to := text.length()
	while true:
		var from := 0
		for sep in ["，", ", ", "；", "; "]:
			var at := masked.rfind(sep, to - sep.length() - 1)
			if at >= 0:
				from = maxi(from, at + sep.length())
		var when := text.rfind("] ", to - 3)     # 时机方括号后面直接跟着效果：从方括号后面拆（中间的「[/url] 」不算）
		while when >= from:
			if _starts_effect(_bare(text.substr(when + 2, to - when - 2))):
				from = when + 2
				break
			when = text.rfind("] ", when - 1) if when > 0 else -1
		var hits := _number.search_all(masked.substr(from, to - from))
		var clause := _bare(text.substr(from, to - from))
		if from == 0 or hits.size() != 1 or not _starts_effect(clause):
			break
		cuts.push_front(from)
		to = from
		for sep in ["，", ", ", "；", "; "]:
			if masked.substr(0, to).ends_with(sep):
				to -= sep.length()
				break
	if cuts.is_empty():
		return text
	var out: Array[String] = [text.left(cuts[0])]
	for i in cuts.size():
		var end := cuts[i + 1] if i + 1 < cuts.size() else text.length()
		var clause := text.substr(cuts[i], end - cuts[i])
		var hit := _number.search(_mask(clause))
		var value := clause.substr(hit.get_start())
		out.append("　" + clause.left(hit.get_start()).strip_edges(false, true) + SEP + value.rstrip("，；,; "))
	out[0] = out[0].strip_edges(false, true).rstrip("，；,;")
	return "\n".join(_balance(out))


static func _bare(text: String) -> String:
	return Glossary.strip_bbcode(text).strip_edges()


## 这一分句是不是 [EffectSays] 写的那种（「自身获得…」「对手失去…」）
static func _starts_effect(clause: String) -> bool:
	for verb in ["gain", "lose", "restore"]:
		for who in ["self", "opp", "both"]:
			if clause.to_lower().begins_with(UiText.t("says.%s_%s" % [verb, who]).trim_suffix("%s")):
				return true
	return false


## 每个「自身获得 / 对手失去…」前面放获得或失去的小图标（作者 12-24），一眼分清是加还是去；图右边自带空隙，不往句子里加空格
static func with_icons(text: String) -> String:
	var out := text
	for verb in ["gain", "restore", "lose"]:
		var img := "[img=%dx%d]res://assets/ui/effects/says_%s.png[/img]" % [int(ICON_WIDTH) + 5, int(ICON_WIDTH), "lose" if verb == "lose" else "gain"]
		for who in ["self", "opp", "both"]:
			var head := UiText.t("says.%s_%s" % [verb, who]).trim_suffix("%s")
			for said in [head] if UiText.lang == "zh" else [head, head.left(1).to_upper() + head.substr(1)]:
				out = out.replace(said, img + said)
	return out


## 正文各行排成 BBCode：连续的「名称 数值」行进表，其余照旧一行一段
static func layout(lines: Array[String]) -> String:
	var out: Array[String] = []
	var rows: Array = []
	for raw in "\n".join(lines).split("\n"):
		var line := with_icons(raw)
		if line.contains(SEP):
			var cells := line.split(SEP)
			var row := [cells[0], cells[1] if cells[1].begins_with("[b]") else "[b]%s[/b]" % cells[1]]
			if not rows.is_empty() and not _together(rows + [row]):     # 长名称另起一张表：不挤前面几行
				out.append(_table(rows))
				rows = []
			rows.append(row)
			continue
		if not rows.is_empty():
			out.append(_table(rows))
			rows = []
		out.append(line)
	if not rows.is_empty():
		out.append(_table(rows))
	return "\n".join(out)


static func _table(rows: Array) -> String:
	return Glossary.columns(rows, _widths(rows))


## 右列刚好放下最长的数值（数值和单位不折行），名称拿剩下的、放不下就折
static func _widths(rows: Array) -> Array[int]:
	var avail := Glossary.TIP_WIDTH - Glossary.COL_SLACK
	var right := 0
	for row in rows:
		right = maxi(right, ceili(_value_width(String(row[1]))))
	right = mini(right, avail >> 1)
	return [avail - right, right] as Array[int]


static func _together(rows: Array) -> bool:
	var left := 0.0
	for row in rows:
		left = maxf(left, _width(String(row[0])))
	return left <= _widths(rows)[0]


static func _fits(name: String, value: String) -> bool:
	var right := _value_width(value)
	if right > VALUE_EMS * SIZE:
		return false
	return _width(name) <= (Glossary.TIP_WIDTH - Glossary.COL_SLACK - right) * 0.9 * NAME_LINES


## 粗体数字比估宽略宽，「%」接近一个字宽：留足，不让数和单位折开
static func _value_width(text: String) -> float:
	return _width(text) * 1.1 + Glossary.strip_bbcode(text).count("%") * SIZE * 0.4


static func _width(text: String) -> float:
	return Glossary.est_width(text, SIZE) + (ICON_WIDTH if text.contains("[img") else 0.0)


## 标签、时机方括号、「每 N 秒最多一次」里的字换成空格（位置不变），剩下的数才是效果的数
static func _mask(text: String) -> String:
	var out := text
	var cooldown := TextTemplate.cached_regex(UiText.t("gloss.every_sec_max_once").replace("%.1f", "[\\d.]+").replace("%s", "[\\d.]+"))
	for re: RegEx in [_tag, _bracket, cooldown]:
		for m in re.search_all(out):
			out = out.left(m.get_start()) + " ".repeat(m.get_end() - m.get_start()) + out.substr(m.get_end())
	return out


## 两个数之间第一个分句符之后的位置；没有返回 -1
static func _clause_end(masked: String, from: int, to: int) -> int:
	for i in range(from, to):
		if masked[i] in ["，", "、", "；", ",", ";"]:
			return i + 1
	return -1


## 一句拆成几段后，跨段的颜色标签在段尾补关、下一段段首重开
static func _balance(parts: Array) -> Array[String]:
	var out: Array[String] = []
	var open: Array[String] = []
	for part: String in parts:
		var text := ""
		for piece in part.split(SEP):
			var line := "".join(open) + piece
			for m in _tag.search_all(piece):
				var tag := m.get_string()
				if tag.begins_with("[img"):
					continue
				if tag.begins_with("[/"):
					open.pop_back()
				else:
					open.append(tag)
			for i in range(open.size() - 1, -1, -1):
				line += "[/%s]" % open[i].trim_prefix("[").trim_suffix("]").get_slice("=", 0)
			text += (SEP if text != "" else "") + line
		out.append(text)
	return out

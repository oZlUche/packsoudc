## 升级牌说明的结构：把牌面那段字拆成大数字式排版要用的几块（作者 12-25 选 B，「第一行是“每只宠物提供护甲”，然后才是 +6 的大字」）。
## 只重排，不改意思：拆不出「效果 + 数字」的句子原样留作正文，界面照正文排，里面的数字放大。
##
## [method parse] → 一串块，照牌面从上到下的顺序：
## - `{"kind": "when", "text"}`　时机，小字
## - `{"kind": "row", "name", "base", "value", "unit", "steps"}`　效果在前，数字在后。`base` = 数字按什么算（「生命上限」），`steps` = 逐层不同的几档
## - `{"kind": "pair", "name", "text"}`　分支：「主食：返还 30% 耐力」
## - `{"kind": "tiers", "list": [[名字, 数字]]}`　「铜 10% / 银 15% / …」
## - `{"kind": "text", "text"}`　正文；`{"kind": "note", "text"}`　数字后面的补充，小字
class_name CardFace
extends RefCounted

const NUM := "[+−×]?\\s?\\d[\\d.]*%?(?:\\s/\\s\\d[\\d.]*%?)*"
const NAME_MAX := 24
const NAME_MAX_EN := 60
const UNITS := "点|件|步|层|秒|倍|格|次|级|档|个百分点|枚金币|金币"
const NOUN := "(?!步|件$|次$|层$|秒$)[^\\d，：；。（）%后 ]{1,12}"
const VERBS := "多得到|多获得|获得|得到|恢复|返还|提供|多得|多给|多掉|多攒|失去|消耗|造成|附带|无视|保留|得"
## 这些开头的是限制，不是效果，不放大
const LIMITS: Array[String] = ["最多", "不超过", "最高", "最早", "up to", "at most"]
const LIMITS_EACH: Array[String] = ["每轮", "每场", "每张图", "每手", "每层", "每局", "每件每场"]

static var _tail := RegEx.create_from_string("^(.*?)\\s*(%s)\\s?(%s)?$" % [NUM, UNITS])
static var _gain := RegEx.create_from_string("^(.*?)(%s)\\s*(%s)\\s?(点|层|枚|个|颗|件|份|张|次)?(%s)$" % [VERBS, NUM, NOUN])
static var _share := RegEx.create_from_string("^(.*?)(%s)([^\\d，：；。每]{1,14}?)的?\\s*(\\d[\\d.]*%%(?:\\s/\\s\\d[\\d.]*%%)*)\\s*的(%s)$" % [VERBS, NOUN])
static var _cond := RegEx.create_from_string("(?:时|后|前|内|里|以后|之后)$|^(?:每(?!层)|本局每|若|出发时)(?!.*(?:使|[+−×]\\d)).*\\d|每[^，层]{0,6}\\s?\\d[^，+−×%]{0,6}$")
## 只说「按什么算」的分句：「每层为生命上限的 5%」并进前一句
static var _by := RegEx.create_from_string("^(每层)?(?:幅度|数值|层数)?为(.+?)的$")
## 先付的代价（「失去 1 点体力，……」）跟时机排在一起
static var _cost := RegEx.create_from_string("(?:失去|消耗)\\s?\\d")
static var _chance := RegEx.create_from_string("^(.*?)有\\s?(%s)\\s?的?概率(.+)$" % NUM)
static var _paren := RegEx.create_from_string("^(.*?)（([^（）]+)）$")
static var _tiers := RegEx.create_from_string("^[^\\d/，。：]{1,8}\\s\\d[\\d.]*%?(?:\\s?点)?(?:\\s/\\s[^\\d/，。：]{1,8}\\s\\d[\\d.]*%?(?:\\s?点)?)+$")
static var _tier := RegEx.create_from_string("^(\\D+?)\\s(.+)$")
static var _tail_en := RegEx.create_from_string("^(.*?)\\s*([+−×]\\d[\\d.]*%?(?:\\s/\\s\\d[\\d.]*%?)*)$")
static var _head_en := RegEx.create_from_string("^([+−]\\d[\\d.]*%?(?:\\s/\\s\\d[\\d.]*%?)*)\\s+([^\\d]+)$")
static var _gain_en := RegEx.create_from_string("^(.*?\\b(?:gains?|restores?|gives?|gets?|refunds?|returns?|adds?))\\s+(\\d[\\d.]*(?:\\s/\\s\\d[\\d.]*)*)\\s+([^\\d]+)$")
static var _mid_en := RegEx.create_from_string("^([^\\d]*?)\\s([+−×]\\d[\\d.]*%?(?:\\s/\\s\\d[\\d.]*%?)*)\\s+([^\\d]+)$")
static var _equal_en := RegEx.create_from_string("^([^\\d]+?) equal to (\\d[\\d.]*%(?:\\s/\\s\\d[\\d.]*%)*) of ([^\\d]+)$")
static var _share_en := RegEx.create_from_string("^([^\\d]*?)\\s?(\\d[\\d.]*%(?:\\s/\\s\\d[\\d.]*%)*) of ([^\\d]+)$")
static var _chance_en := RegEx.create_from_string("^([^\\d]*?)(\\d[\\d.]*%(?:\\s/\\s\\d[\\d.]*%)*) chance (?:to |of |that )?([^\\d]+)$")
static var _end_en := RegEx.create_from_string("^([^\\d]+?)\\s(\\d[\\d.]*%(?:\\s/\\s\\d[\\d.]*%)*)((?:\\s(?:per|each)\\s[^\\d]+| more| faster| less| longer| shorter)*)$")
static var _cond_en := RegEx.create_from_string("^(?i)(?:at|when|after|before|during|while|outside|on|if|with|every|each time|for every|once|in|the first|whenever|per)\\b")


static func parse(text: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var en := is_latin(text)
	for line in text.strip_edges().split("\n", false):
		var plain := line.strip_edges().trim_suffix("。")
		if _tiers.search(plain) != null:
			var list: Array = []
			for one in plain.split(" / "):
				var hit := _tier.search(one)
				list.append([hit.get_string(1), hit.get_string(2)])
			out.append({"kind": "tiers", "list": list})
			continue
		var colon := plain.find(": " if en else "：")
		if text.contains("\n") and colon > 0 and colon <= (28 if en else 8) and colon < plain.length() - 1:
			out.append({"kind": "pair", "name": plain.left(colon), "text": plain.substr(colon + 1).strip_edges()})
			continue
		for sentence in _sentences(line):
			_read(sentence, en, out)
	return out


## 整段只有一条效果时才用最大的字
static func row_count(blocks: Array[Dictionary]) -> int:
	return blocks.filter(func(b: Dictionary) -> bool: return b.kind == "row").size()


## 一句：按逗号分开，认得出「效果 + 数字」的分句成行，前面的分句是时机，后面的是补充
static func _read(sentence: String, en: bool, out: Array[Dictionary]) -> void:
	var bare := sentence.strip_edges().trim_suffix("。").trim_suffix(".").trim_suffix("：").strip_edges()
	var clauses := _clauses(bare, en)
	var aside := ""
	var hit := _paren.search(bare)
	if hit != null:     # 句末括号里的是补充
		clauses = _clauses(hit.get_string(1), en)
		aside = hit.get_string(2)
	var rows: Array[Dictionary] = []
	for i in clauses.size():
		var later := i < clauses.size() - 1
		var cond := (_cond_en if en else _cond).search(clauses[i]) != null
		rows.append({} if later and (cond or _cost.search(clauses[i]) != null) else _row(clauses[i], en))
		if not rows[i].is_empty() and rows[i].name == "" and (i == 0 or _digits(clauses[i - 1])):
			rows[i] = {}
	var first := -1
	for i in rows.size():
		if not rows[i].is_empty():
			first = i
			break
	var comma := ", " if en else "，"
	if first < 0:
		aside = ""
		clauses = _clauses(bare, en)
		var lead := 0
		# 开头的时机单独成行，后面整句是正文
		if clauses.size() > 1 and out.is_empty() and (_cond_en if en else _cond).search(clauses[0]) != null and clauses[0].length() <= (NAME_MAX_EN if en else NAME_MAX):
			out.append({"kind": "when", "text": _cap(clauses[0], en)})
			lead = 1
		var rest := comma.join(clauses.slice(lead))
		var after := row_count(out) > 0
		out.append({"kind": "note" if after else "text", "text": _cap(rest, en)})
		return
	var hold: Array[String] = []
	for i in clauses.size():
		if rows[i].is_empty():
			hold.append(clauses[i])
			continue
		_join_last(rows[i], hold, en)
		if not hold.is_empty():
			out.append({"kind": "when", "text": _cap(comma.join(hold), en)})
			hold.clear()
		out.append(rows[i])
	if not hold.is_empty():
		out.append({"kind": "note", "text": _cap(comma.join(hold), en)})
	if aside != "":
		out.append({"kind": "note", "text": aside})


## 「……的倍率，每层 +0.5」「获得临时护甲，每层为生命上限的 5%」：前半句才是效果，并成一行
static func _join_last(row: Dictionary, hold: Array[String], en: bool) -> void:
	if hold.is_empty():
		return
	if en:
		if row.name == "Worth":     # “gain armor, worth 5% of max health”
			row.name = _cap(hold.pop_back(), true)
		return
	if row.name == "":
		row.name = hold.pop_back()
		return
	if _digits(hold[-1]) or _cond.search(hold[-1]) != null:
		return
	var hit := _by.search(row.name)
	if row.name == "每层":
		row.name = hold.pop_back() + "，每层"
	elif hit != null:
		row.base = hit.get_string(2)
		row.name = hold.pop_back() + ("，每层" if hit.get_string(1) != "" else "")


static func _row(clause: String, en: bool) -> Dictionary:
	for word in LIMITS:
		if clause.to_lower().begins_with(word):
			return {}
	var name := ""
	var base := ""
	var value := ""
	var unit := ""
	if en:
		var hit := _tail_en.search(clause)
		var share := _equal_en.search(clause)
		if share == null:
			share = _share_en.search(clause)
		if hit != null:
			name = hit.get_string(1)
			value = hit.get_string(2)
		elif share != null and share.get_string(1) != "":
			name = share.get_string(1)
			value = share.get_string(2)
			base = "of " + share.get_string(3)
		elif _chance_en.search(clause) != null:
			hit = _chance_en.search(clause)
			name = hit.get_string(3)
			value = hit.get_string(2)
			base = "chance"
		elif _end_en.search(clause) != null:
			hit = _end_en.search(clause)
			name = hit.get_string(1) + hit.get_string(3)
			value = hit.get_string(2)
		elif _mid_en.search(clause) != null:
			hit = _mid_en.search(clause)
			name = "%s %s" % [hit.get_string(1), hit.get_string(3)]
			value = hit.get_string(2)
		else:
			hit = _head_en.search(clause)
			if hit != null:
				value = hit.get_string(1)
				name = hit.get_string(2)
			else:
				hit = _gain_en.search(clause)
				if hit != null:
					name = "%s %s" % [hit.get_string(1), hit.get_string(3)]
					value = "+" + hit.get_string(2)
	else:
		var hit := _chance.search(clause)
		if hit != null:
			name = hit.get_string(1) + hit.get_string(3)
			base = "概率"
			value = hit.get_string(2)
		elif _share.search(clause) != null:
			hit = _share.search(clause)
			name = hit.get_string(1) + hit.get_string(2) + hit.get_string(5)
			base = hit.get_string(3)
			value = hit.get_string(4)
		else:
			hit = _gain.search(clause)
			if hit != null:
				name = hit.get_string(1) + hit.get_string(2) + hit.get_string(5)
				value = hit.get_string(3)
				unit = hit.get_string(4)
				if unit in ["点", "枚"]:
					unit = ""
				if value.is_valid_float() and value[0] >= "0" and value[0] <= "9":
					value = ("−" if hit.get_string(2) in ["失去", "消耗"] else "" if hit.get_string(2) in ["造成", "附带", "无视", "保留"] else "+") + value
			else:
				hit = _tail.search(clause)
				if hit != null:
					name = hit.get_string(1)
					value = hit.get_string(2).strip_edges()
					unit = hit.get_string(3)
					if value[0] >= "0" and value[0] <= "9" and unit == "" and not value.ends_with("%"):     # 光一个数、没有单位和正负号：不是效果
						return {}
	name = name.strip_edges()
	base = base.trim_prefix("等同于").trim_prefix("其").strip_edges()
	for word in LIMITS_EACH:     # 「每局 3 次」「每层 1 次」「每手 1 件」是限制
		if name.begins_with(word) and unit in ["次", "件", "步"] and value[0] >= "0" and value[0] <= "9":
			return {}
	if value == "" or name.ends_with("最多") or name == "" and en or name.length() > (NAME_MAX_EN if en else NAME_MAX) or _digits(name):
		return {}
	var steps := value.split(" / ")
	return {"kind": "row", "name": _cap(name, en), "base": base, "value": value, "unit": unit, "steps": Array(steps) if steps.size() > 1 else []}


static func _clauses(s: String, en: bool) -> Array[String]:
	var out: Array[String] = []
	var depth := 0
	var from := 0
	for i in s.length():
		var c := s[i]
		if c in ["（", "("]:
			depth += 1
		elif c in ["）", ")"]:
			depth -= 1
		elif depth == 0 and (c == "，" or c == "：" and not en or en and c == "," and i + 1 < s.length() and s[i + 1] == " "):
			out.append(s.substr(from, i - from).strip_edges())
			from = i + 1
	out.append(s.substr(from).strip_edges())
	if en:
		for i in range(1, out.size()):
			out[i] = out[i].trim_prefix("and ")
	return out


## 断句：句号、分号后面断。英文句点后面要有空格，免得切开小数
static func _sentences(line: String) -> Array[String]:
	var out: Array[String] = []
	var from := 0
	for i in line.length():
		var c := line[i]
		if c in ["。", "；"] or c in [".", ";"] and i + 1 < line.length() and line[i + 1] == " ":
			out.append(line.substr(from, i - from).strip_edges())
			from = i + 1
	var rest := line.substr(from).strip_edges()
	if rest != "":
		out.append(rest)
	return out


static func _cap(s: String, en: bool) -> String:
	return s.left(1).to_upper() + s.substr(1) if en else s


static func _digits(s: String) -> bool:
	for i in s.length():
		if s[i] >= "0" and s[i] <= "9":
			return true
	return false


static func is_latin(s: String) -> bool:
	for i in s.length():
		if s.unicode_at(i) >= 0x4e00 and s.unicode_at(i) <= 0x9fff:
			return false
	return true

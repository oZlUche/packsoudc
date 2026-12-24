## 437：效果牌说明按分句折行 —— 先在「，」「；」「。」「：」后面和左括号前面断，一句放不下才在句子里面断；
## 数和它的单位（「10 秒」「5 层」「+2%」）、前面隔着空格的那个字（「每 10 秒」）、【术语】永远不拆开。
## 文本里写了换行（`\n`）的地方照断（作者可以在文案里自己摆）；断完各行再收窄到行数不变的最窄宽度，几行长短接近。
## 量宽交给 [param measure]（一段纯文字 → 像素宽），core 不引界面；BBCode 不在这里处理，上色在折完之后。
class_name ClauseWrap
extends RefCounted

## 这些字后面可以断（一句到此结束）
const CLAUSE_END := "，；。：！？、,;:!?"
## 这些字前面可以断（括号里的补充另起一行）
const CLAUSE_START := "（("
const CLOSE_PAREN := "）)"
## 这些字不放行首（宁可让上一行略宽）
const NO_LINE_START := "，；。：！？、）】」』,;:!?)%"
## 数后面跟着的单位：和数连在一起
const UNITS := "经验值|信力|次/每秒|秒|层|点|次|格|件|枚|倍|级|把|颗|张|成"

static var _atom_re: RegEx = null


## 把 [param text] 折成几行，用 `\n` 连起来。[param width] 是一行能放的宽；[param measure] 量一段纯文字的宽
static func wrap(text: String, width: float, measure: Callable) -> String:
	var out: Array[String] = []
	for par in text.split("\n"):
		out.append("\n".join(_balanced(_clauses(par), width, measure)))
	return "\n".join(out)


## 一段 → 若干分句；每句是几截（句里能断的地方：空格、「数 + 单位」后面、【术语】前后、括号里的「，」后面），每截是一串不可拆的小块
static func _clauses(par: String) -> Array:
	if _atom_re == null:
		_atom_re = RegEx.create_from_string(
			"【[^】]*】| ?×\\d+"
			+ "|(?:[\\x{3400}-\\x{9fff}] )?[+\\-−×*]?\\d+(?:\\.\\d+)?(?:%| ?(?:" + UNITS + "))?"
			+ "|[A-Za-z][A-Za-z'’\\-]*"
			+ "|\\s+"
			+ "|.")
	var clauses: Array = []
	var clause: Array = []
	var phrase: Array[String] = []
	var paren := 0
	var words := _word_ids(par)
	var last_end := -1
	for m in _atom_re.search_all(par):
		var a := m.get_string()
		var at := m.get_start()
		# 逐字的块按词典分词连回整词（「立即」「质变」不拆开）
		var glue: bool = a.length() == 1 and at > 0 and at == last_end and words[at] >= 0 and words[at] == words[at - 1] and not phrase.is_empty() and String(phrase.back()).length() < 8
		last_end = m.get_end()
		if glue:
			phrase[phrase.size() - 1] += a
			continue
		var term := a.begins_with("【")
		var blank := a.strip_edges() == ""
		if CLAUSE_START.contains(a) and paren == 0:
			_close(clause, phrase)
			_close(clauses, clause)
		elif not phrase.is_empty() and (blank or term and _num().search(phrase.back()) == null):     # 「5 层【灼伤】」连着
			_close(clause, phrase)
		if CLAUSE_START.contains(a):
			paren += 1
		elif CLOSE_PAREN.contains(a):
			paren = maxi(paren - 1, 0)
		var tail := NO_LINE_START.contains(a) or a.strip_edges().begins_with("×")     # 「【灼伤】×2」的层数跟着名字
		if tail and not phrase.is_empty():
			phrase[phrase.size() - 1] += a     # 标点和前一块连成一块，不落到下一行开头
		elif tail and not clause.is_empty():
			var prev: Array = clause.back()
			prev[prev.size() - 1] += a
		else:
			phrase.append(a)
		if term or _num().search(a) != null:
			_close(clause, phrase)
		elif CLAUSE_END.contains(a):
			_close(clause, phrase)
			if paren == 0:
				_close(clauses, clause)
	_close(clause, phrase)
	_close(clauses, clause)
	return clauses


## 每个字属于第几个词（引擎的分词：中文按词典；没有分词就 -1，逐字断）
static func _word_ids(par: String) -> PackedInt32Array:
	var ids := PackedInt32Array()
	ids.resize(par.length())
	ids.fill(-1)
	var ts := TextServerManager.get_primary_interface()
	if ts == null or not ts.has_feature(TextServer.FEATURE_BREAK_ITERATORS):
		return ids
	var b := ts.string_get_word_breaks(par, "zh")
	for i in range(0, b.size() - 1, 2):
		for k in range(b[i], mini(b[i + 1], par.length())):
			ids[k] = i
	return ids


## 把攒着的 [param part] 收进 [param into]，清空接着攒
static func _close(into: Array, part: Array) -> void:
	if part.is_empty():
		return
	into.append(part.duplicate())
	part.clear()


## 先按满宽排出行数，再往窄里收，只要行数不多、句中断开的代价不多就用更窄的那一版
static func _balanced(clauses: Array, width: float, measure: Callable) -> Array[String]:
	return _balanced_pack(clauses, width, measure)[0]


## 同上，带着代价返回 [行, 代价]
static func _balanced_pack(clauses: Array, width: float, measure: Callable, inner := false) -> Array:
	var best := _pack(clauses, width, measure, inner)
	var n := (best[0] as Array).size()
	if n <= 1:
		return best
	var lo := width * 0.5
	var hi := width
	for _i in 10:
		var mid := (lo + hi) * 0.5
		var r := _pack(clauses, mid, measure, inner)
		if (r[0] as Array).size() <= n and int(r[1]) <= int(best[1]):
			hi = mid
		else:
			lo = mid
	return _pack(clauses, hi, measure, inner)


## 贪心排行：整句放得下就整句放，放不下另起一行；一句比一行还宽，先在句里的空格和「数 + 单位」后面断，还不够才逐字填。
## 返回 [行, 句中断开的代价]（在空格 / 数后面断记 1，逐字断记 3）
## [param inner]：在拆一整句（这一句已经从行首开始了，不再另起）
static func _pack(clauses: Array, width: float, measure: Callable, inner := false) -> Array:
	var st := {"lines": [] as Array[String], "cur": "", "cost": 0, "inner": inner}
	for cl in clauses:
		_place(st, cl, width, measure, 0)
	if String(st["cur"]).strip_edges() != "":
		(st["lines"] as Array[String]).append(String(st["cur"]).strip_edges())
	return [st["lines"], st["cost"]]


static var _num_re: RegEx = null


static func _num() -> RegEx:
	if _num_re == null:
		_num_re = RegEx.create_from_string("\\d")
	return _num_re


## [param piece]：深度 0 是一句（[截, 截…]），1 是一截（[块, 块…]），2 是一块（字串）。
## 接在这一行后面放得下就接；不然这一行有字就另起一行（一截单拿出来也放不下时不另起，就地拆）；还放不下拆细一层。一块单独一行也放不下就让它超出（交给自动折行）
static func _place(st: Dictionary, piece: Variant, width: float, measure: Callable, depth: int) -> void:
	var s := _join(piece)
	var cur := String(st["cur"])
	var empty := cur.strip_edges() == ""
	if _fits(cur + s, width, measure) or depth == 2 and empty:
		st["cur"] = s.strip_edges(true, false) if empty else cur + s
		return
	var alone := _fits(s, width, measure)
	if depth == 0 and not alone and not bool(st["inner"]):
		# 整句比一行宽：另起一行，这一句自己拆成几行、几行长短接近，最后一行留给下一句接着写
		if not empty:
			(st["lines"] as Array[String]).append(cur.strip_edges())
		var r := _balanced_pack([piece], width, measure, true)
		var sub: Array[String] = r[0]
		for k in sub.size() - 1:
			(st["lines"] as Array[String]).append(sub[k])
		st["cur"] = sub.back() if not sub.is_empty() else ""
		st["cost"] = int(st["cost"]) + int(r[1])
		return
	if not empty and (depth != 1 or alone):
		(st["lines"] as Array[String]).append(cur.strip_edges())
		st["cost"] = int(st["cost"]) + [0, 1, 3][depth]
		st["cur"] = ""
		if alone or depth == 2:
			st["cur"] = s.strip_edges(true, false)
			return
		# 整句放不下：另起一行后再往下拆，句子从行首开始
	for sub: Variant in piece:
		_place(st, sub, width, measure, depth + 1)


static func _join(piece: Variant) -> String:
	if piece is String:
		return piece
	var out := ""
	for p: Variant in piece:
		out += _join(p)
	return out


static func _fits(s: String, width: float, measure: Callable) -> bool:
	return float(measure.call(s.strip_edges())) <= width

## MOD-392：通用效果说明的折行与数值保真（只读核查）。
## 用原 ClauseWrap.wrap 和一个可重复的量宽模型（汉字 14、其余 7）折说明；独立找出不可拆块（【术语】、数 + 单位、百分比、
## 带符号小数）、分句边界和显式换行，逐行核宽度、标点行首、不可拆块有没有被拆开、文字有没有丢或多；
## 再比收窄均衡前后的行数。单个不可拆块本身超宽和断行错误分开记。模型宽度只是可重复的对照，不当实屏像素证据。
class_name Mod392Wrap
extends RefCounted

const CJK_W := 14.0
const ASCII_W := 7.0

static var _atom_re: RegEx = null


## 量宽模型
static func model_width(s: String) -> float:
	var w := 0.0
	for ch in s:
		w += CJK_W if ch.unicode_at(0) > 0x2e7f else ASCII_W
	return w


static func measure() -> Callable:
	return func(s: String) -> float: return model_width(s)


## 独立找不可拆块：【术语】、带符号的数（可带小数）+ 单位或百分号
static func atoms(text: String) -> Array:
	if _atom_re == null:
		_atom_re = RegEx.create_from_string("【[^】]*】|[+\\-−×]?\\d+(?:\\.\\d+)?(?:%| ?(?:" + ClauseWrap.UNITS + "))?")
	var out: Array = []
	for m in _atom_re.search_all(text):
		out.append({"text": m.get_string(), "at": m.get_start()})
	return out


## 分句边界（这些字后面可以断）的位置
static func clause_marks(text: String) -> Array:
	var out: Array = []
	for i in text.length():
		if ClauseWrap.CLAUSE_END.contains(text[i]):
			out.append(i)
	return out


static func _squeeze(s: String) -> String:
	return s.replace(" ", "").replace("\n", "").replace("\t", "")


## 在原文里第 k 个字落在折后第几行（按去掉空白后的位置对齐）
static func _line_of_chars(lines: Array) -> PackedInt32Array:
	var map := PackedInt32Array()
	for li in lines.size():
		for ch in _squeeze(String(lines[li])):
			map.append(li)
	return map


## 折一段并逐项核
static func check(text: String, width: float) -> Dictionary:
	var m := measure()
	var wrapped := ClauseWrap.wrap(text, width, m)
	var lines: Array = Array(wrapped.split("\n"))
	var widths: Array = lines.map(func(l: String) -> float: return model_width(l))
	var squeezed := _squeeze(text)
	var same_text := _squeeze(wrapped) == squeezed
	var map := _line_of_chars(lines)
	# 原文每个非空白字在去空白串里的下标
	var pos := PackedInt32Array()
	var k := 0
	for i in text.length():
		if text[i] == " " or text[i] == "\n" or text[i] == "\t":
			pos.append(-1)
		else:
			pos.append(k)
			k += 1
	var broken: Array = []
	var over_atoms: Array = []
	for a in atoms(text):
		var first := -1
		var split := false
		for i in range(int(a["at"]), int(a["at"]) + String(a["text"]).length()):
			if pos[i] < 0 or pos[i] >= map.size():
				continue
			if first < 0:
				first = map[pos[i]]
			elif map[pos[i]] != first:
				split = true
		if split:
			broken.append(a["text"])
		if model_width(String(a["text"])) > width:
			over_atoms.append(a["text"])
	var over_lines: Array = []
	var punct_start: Array = []
	for li in lines.size():
		var l: String = lines[li]
		if float(widths[li]) > width:
			over_lines.append(li)
		if l.length() > 0 and ClauseWrap.NO_LINE_START.contains(l[0]):
			punct_start.append(li)
	# 超宽的行里只有一个不可拆块（块本身比宽还宽）单列；其余超宽算断行问题
	var lone: Array = []
	var wrap_over: Array = []
	for li in over_lines:
		var l: String = lines[li]
		var hit := false
		for a in over_atoms:
			if l.contains(String(a)):
				hit = true
		(lone if hit else wrap_over).append(li)
	# 收窄均衡前后的行数（按段）
	var greedy := 0
	for par in text.split("\n"):
		greedy += (ClauseWrap._pack(ClauseWrap._clauses(par), width, m)[0] as Array).size() if par.strip_edges() != "" else 1
	return {
		"lines": lines, "widths": widths, "same_text": same_text,
		"broken_atoms": broken, "over_atoms": over_atoms, "lone_over": lone, "wrap_over": wrap_over,
		"punct_start": punct_start, "greedy_lines": greedy, "balanced_lines": lines.size(),
		"narrowing_added": lines.size() > greedy, "explicit": text.count("\n"),
	}


## 临界宽度两侧：最宽一行的宽 w，在 w 与 w − 1 各折一次
static func edge(text: String, width: float) -> Dictionary:
	var c := check(text, width)
	var w := 0.0
	for x in c["widths"]:
		w = maxf(w, float(x))
	return {"at": check(text, w), "below": check(text, w - 1.0), "w": w}


## 真实的通用效果说明：所有局内 buff 定义的 summary()，按 id 排
static func real_texts(lang: String) -> Array:
	var keep := UiText.lang
	UiText.lang = lang
	var out: Array = []
	var dir := ContentPaths.asset_file("run_buffs", "x").get_base_dir()
	var files: Array = Array(DirAccess.get_files_at(dir)).filter(func(f: String) -> bool: return f.ends_with(".tres"))
	files.sort()
	for f in files:
		var d := load("%s/%s" % [dir, f]) as RunBuffDef
		if d != null:
			var s := d.summary()
			if s != "":
				out.append({"id": String(d.id), "text": s})
	UiText.lang = keep
	return out


## 开关入口：关了（或值不对）只给开关结果
static func detail(text: String, width: float, raw: Variant = {}) -> Dictionary:
	var k := Mod392Keys.resolve(raw)
	if not bool(k["on"]):
		return k
	var out := check(text, width)
	out["on"] = true
	return out

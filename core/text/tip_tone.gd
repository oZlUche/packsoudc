## 道具说明的亮暗（作者 2027-01-02）：**灰只表示没生效**。
##
## - 生效的用亮色：效果、规则说明、还剩几次都算；说明跟着它讲的那条效果走，不单独压灰。
## - 条件不满足、次数用完、被同类顶掉、不参战：那条效果连同它的说明一起灰。
## - 一件有几条效果就各算各的。
## - 还没放进背包（地上、商店、仓库），或者要打起来才知道的条件，没法说生效没有，按亮色写。
##
## 各处只说「这一条现在算不算」，颜色都从这里出，别处不直接写 `@dim`。
class_name TipTone
extends RefCounted

const DIM := "@dim"
## 灰的几种写法：样式名，和直接写的那个色号
const DIMS: Array[String] = [DIM, "#8b93a1"]

static var _color := RegEx.create_from_string("\\[color=([^\\]]*)\\]|\\[/color\\]")


## 效果、规则说明、剩余次数：生效 = 正文色（不另上色），没生效 = 灰
static func tell(text: String, on: bool) -> String:
	return text if on else dark(text)


## 现在的状态（「穿着」「现在戴在匕首上」）：生效 = 蓝，没生效 = 灰
static func state(text: String, on: bool) -> String:
	return "[color=@grant]%s[/color]" % text if on else dark(text)


## 几行一起
static func tell_all(lines: Array[String], on: bool) -> Array[String]:
	if on:
		return lines
	var out: Array[String] = []
	for line in lines:
		out.append(dark(line))
	return out


## 整段压灰：里面原来的颜色都去掉。一行一段、两列的每列一段，后面照样能拆行排表
static func dark(text: String) -> String:
	var rows: Array[String] = []
	for line in plain(text).split("\n"):
		var cells: Array[String] = []
		for cell in line.split(EffectRows.SEP):
			cells.append("[color=%s]%s[/color]" % [DIM, cell] if cell != "" else "")
		rows.append(EffectRows.SEP.join(cells))
	return "\n".join(rows)


## 去掉颜色的原话：同一句拿去当按钮的灰掉理由时用，那里不认标记
static func plain(text: String) -> String:
	return _color.sub(text, "", true)


## 这一段是不是灰的
static func is_dark(text: String) -> bool:
	return DIMS.any(func(c: String) -> bool: return text.begins_with("[color=%s]" % c))


## 灰段里后来标上的词条色、伤害色去掉（[method Glossary.mark_rich] 之后调）：整句灰就是整句灰，下划线和词条照留
static func flatten(text: String) -> String:
	var out := ""
	var at := 0
	var open: Array[bool] = []     # 每个没关的颜色标签：写出去了没有
	var dim_from := -1     # 最外面那个灰标签在第几层
	for m in _color.search_all(text):
		out += text.substr(at, m.get_start() - at)
		at = m.get_end()
		if m.get_string() == "[/color]":
			if open.is_empty() or open.pop_back():
				out += m.get_string()
			if open.size() <= dim_from:
				dim_from = -1
			continue
		var keep := dim_from < 0
		if keep:
			out += m.get_string()
			if DIMS.has(m.get_string(1)):
				dim_from = open.size()
		open.append(keep)
	return out + text.substr(at)

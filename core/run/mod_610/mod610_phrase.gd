## MOD-610：营地与事件选项的「完整耗时短语」占位符 {pass_time_phrase}（独立副本）。值是整段已本地化的短语：
## 有倒计时 =「耗时 2 · 倒计时 −3」/「Time 2 · Countdown −3」（基础行动 + 同一起点实扣）；倒计时暂停或这一章没有 =「耗时 2」/「Time 2」。
## 复用宿主的选项上下文（TextTemplate.option_context + option_params）与渲染入口（TextTemplate.plain / render）：
## 只在上下文副本里多放这一个键，旧键（{pass_time_actions} 等）一个不动，所以旧模板渲染结果与宿主逐字相同。
## 新写法的模板草稿（副本，不写正式译表）：按标点把模板切成分句，含 {pass_time_actions…} 的那一句整句换成 {pass_time_phrase}——
## 只认占位符和标点，不认「倒计时」「Countdown」之类的字，换别的写法、别的语言照样成立。
## 几个原地耗时先合计；之后另算的（开搜索、开神坛……）单列，不进短语。
class_name Mod610Phrase
extends RefCounted

const OLD := "pass_time_actions"
const PARAM := "pass_time_phrase"
## 分句的标点（中英）：切句只看这些
const BREAKS := ["，", ",", "；", ";", "（", "）", "(", ")", "：", ":", "。"]
## 短语用词（副本自带一份；正式落地时进译表）
const WORDS := {
	"zh": {"time": "耗时 %d", "cd": "倒计时 −%d", "sep": " · ", "then": "之后另算：%s", "join": "、"},
	"en": {"time": "Time %d", "cd": "Countdown −%d", "sep": " · ", "then": "Then: %s", "join": ", "},
}
const FOLLOW := {
	"NextEvent": {"zh": "接下一个事件", "en": "another event"}, "NextEventRandom": {"zh": "随机接下一个事件", "en": "a random event"},
	"OpenSearch": {"zh": "开搜索", "en": "a search"}, "StartBattle": {"zh": "开战", "en": "a battle"}, "HunterFight": {"zh": "和猎手打", "en": "a hunter fight"},
	"OpenShop": {"zh": "开店", "en": "a shop"}, "OpenAltar": {"zh": "开神坛", "en": "the altar"}, "OpenForge": {"zh": "开铸炉", "en": "the forge"},
	"OpenSafe": {"zh": "开保险箱", "en": "a safe"}, "Teleport": {"zh": "传送", "en": "a teleport"},
}


## 选项原始耗时：{base（各原地耗时之和）, first, count, follow[类名]}
static func parts(opt: EventOption) -> Dictionary:
	var base := 0
	var first := -1
	var count := 0
	var follow: Array[String] = []
	if opt != null:
		for o in opt.outcomes:
			if o is PassTime:
				var a := maxi(0, (o as PassTime).actions)
				base += a
				count += 1
				if first < 0:
					first = a
			else:
				var s: Script = (o as Object).get_script() if o != null else null
				var cls := String(s.get_global_name()) if s != null else ""
				if FOLLOW.has(cls) and not follow.has(cls):
					follow.append(cls)
	return {"base": base, "first": maxi(0, first), "count": count, "follow": follow}


## 同一起点原地耗 [param n]：{base, has_cd, paused, countdown（无 -1）, extra, preview_cd, agree}（spent_at 前后差与 ActionPreview.waiting 双向核）
static func cost(run: RunState, n: int) -> Dictionary:
	var out := {"base": n, "has_cd": false, "paused": false, "countdown": -1, "extra": 0, "preview_cd": -1, "agree": true}
	if run == null or run.travel == null or run.travel.clock == null or n <= 0:
		return out
	var cd := CountdownModule.of(run)
	out["paused"] = (cd != null and cd.paused) or run.module_paused(&"countdown")
	if cd != null and cd.has_countdown() and not cd.paused:
		var total := run.travel.clock.total
		out["has_cd"] = true
		out["countdown"] = cd.spent_at(total + n) - cd.spent_at(total)
		out["extra"] = int(out["countdown"]) - n
	var pv := ActionPreview.waiting(run, n)
	if not pv.is_empty():
		out["preview_cd"] = int(pv.get(ActionPreview.COUNTDOWN, -1))
		out["agree"] = int(out["preview_cd"]) == int(out["countdown"]) and int(pv.get(ActionPreview.ACTIONS, 0)) == n
	return out


## 整段短语（[param lang]）；不耗时 = ""
static func phrase(c: Dictionary, lang: String) -> String:
	if int(c["base"]) <= 0:
		return ""
	var w: Dictionary = WORDS[lang if WORDS.has(lang) else "zh"]
	var s := String(w["time"]) % int(c["base"])
	if bool(c["has_cd"]):
		s += String(w["sep"]) + String(w["cd"]) % int(c["countdown"])
	return s


## 条件后果单列（不进短语、不写成确定扣时）
static func follow_line(follow: Array, lang: String) -> String:
	if follow.is_empty():
		return ""
	var w: Dictionary = WORDS[lang if WORDS.has(lang) else "zh"]
	var names: Array[String] = []
	for f in follow:
		names.append(String((FOLLOW.get(String(f), {}) as Dictionary).get(lang, String(f))))
	return String(w["then"]) % String(w["join"]).join(names)


## 宿主上下文的副本 + {pass_time_phrase}（别的键原样）
static func context(ctx: Dictionary, c: Dictionary, lang: String) -> Dictionary:
	var out := ctx.duplicate()
	out[PARAM] = phrase(c, lang)
	return out


## 新写法的模板草稿：含 {pass_time_actions…} 的分句整句换成 {pass_time_phrase}。
## {template, changed, clauses（被换掉的原分句）, other（被换的分句里还有别的占位符 → 不换，原样留）}
static func draft(tpl: String) -> Dictionary:
	var out := {"template": tpl, "changed": false, "clauses": [] as Array[String], "other": false}
	if not tpl.contains("{" + OLD):
		return out
	var pieces: Array[String] = []
	var cur := ""
	for i in tpl.length():
		var ch := tpl.substr(i, 1)
		if BREAKS.has(ch):
			pieces.append(cur)
			pieces.append(ch)
			cur = ""
		else:
			cur += ch
	pieces.append(cur)
	var built := ""
	for p in pieces:
		if p.contains("{" + OLD):
			var others := TextTemplate.cached_regex("\\{([a-z_]+)").search_all(p).filter(func(m: RegExMatch) -> bool: return m.get_string(1) != OLD)
			if not others.is_empty():
				out["other"] = true
				built += p
				continue
			var lead := p.substr(0, p.length() - p.strip_edges(true, false).length())
			var tail := p.substr(p.strip_edges(false, true).length())
			built += lead + "{" + PARAM + "}" + tail
			(out["clauses"] as Array[String]).append(p.strip_edges())
			out["changed"] = true
		else:
			built += p
	out["template"] = built
	return out


## 一个选项在 [param lang] 下：old = 旧模板 + 带短语的上下文（应与宿主逐字同），fresh = 草稿模板 + 带短语的上下文
static func render(opt: EventOption, ctx: Dictionary, c: Dictionary, lang: String) -> Dictionary:
	var tpl := opt.label_for(lang) if opt != null else ""
	var full := context(ctx, c, lang)
	var d := draft(tpl)
	var old := TextTemplate.plain(tpl, full)
	var fresh := TextTemplate.plain(String(d["template"]), full)
	return {"old": old, "host": TextTemplate.plain(tpl, ctx), "fresh": fresh, "draft": d, "phrase": String(full[PARAM])}


## 宿主原文（同一条路：模板 + 原上下文）
static func original(opt: EventOption, ctx: Dictionary, lang: String) -> String:
	return TextTemplate.plain(opt.label_for(lang), ctx) if opt != null else ""


## 看得见的数（样式码先剥）：{cd:[], time:[]}
static func numbers(text: String) -> Dictionary:
	var plain := TextTemplate.strip_bbcode(text)
	var out := {"cd": [] as Array[int], "time": [] as Array[int]}
	for m in TextTemplate.cached_regex("(?:倒计时|Countdown)\\s*[−\\-]\\s*(\\d+)").search_all(plain):
		(out["cd"] as Array[int]).append(int(m.get_string(1)))
	for m in TextTemplate.cached_regex("(?:耗时|Time)\\s+(\\d+)").search_all(plain):
		(out["time"] as Array[int]).append(int(m.get_string(1)))
	return out


## 文字毛病：没替换的占位符、残留负号（负号后面不是数）、连着两个负号、短语出现不止一次（重复扣费的说法）
static func defects(text: String, phrase_: String) -> Array[String]:
	var out: Array[String] = []
	var plain := TextTemplate.strip_bbcode(text)
	if plain.contains("{") or plain.contains("}"):
		out.append("leftover_placeholder")
	if TextTemplate.cached_regex("[−\\-](?!\\s*\\d)").search(plain) != null:
		out.append("dangling_minus")
	if plain.contains("−−") or plain.contains("--") or plain.contains("−-"):
		out.append("double_minus")
	if phrase_ != "" and plain.count(phrase_) > 1:
		out.append("phrase_twice")
	var n := numbers(plain)
	if (n["cd"] as Array).size() > 1:
		out.append("countdown_twice")
	return out


## 一行字在 [param width] 宽、[param px] 号下排几行、最宽多少（宽 ≤ 0 = 不折行）
static func measure(font: Font, text: String, px: int, width: float) -> Dictionary:
	if font == null:
		return {"lines": -1, "w": 0.0}
	var one := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px)
	var lines := 1
	if width > 0.0:
		var sz := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px)
		var lh := font.get_height(px)
		lines = maxi(1, roundi(sz.y / lh)) if lh > 0.0 else 1
	return {"lines": lines, "w": one.x}


## 事件按钮的缩字规则（宿主 _fit_option：一行，从原字号往下缩到放得下，最小 [param floor_px]，还放不下就裁）
static func fit_one_line(font: Font, text: String, base_px: int, room: float, floor_px: int = 14) -> Dictionary:
	var px := base_px
	if font == null or room <= 0.0:
		return {"px": px, "clipped": false, "w": 0.0}
	while px > floor_px and font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	var w := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return {"px": px, "clipped": w > room, "w": w}
